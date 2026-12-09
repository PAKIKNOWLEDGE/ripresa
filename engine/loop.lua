local Observable = require("Observable")
local thread = require("thread")
local delay = require("delay")
local asynckey = require("asynckey")
local just = require("just")
local flux = require("flux")
local reqprof = require("reqprof")
local sleep = require("sleep")
local jit = require("jit")

local MidiInputFactory = require("native.midi.MidiInputFactory")

if jit.os == "Windows" then
	-- aqua's sleep waits on a high-resolution waitable timer (~0.5ms) instead
	-- of SDL_Delay (~1-2ms with jitter). Create the timer up front so the first
	-- paced frame is not delayed by timer creation.
	sleep(0)
end

-- Static class

---@class sphere.Loop: util.Observable
---@operator call: sphere.Loop
local Loop = Observable + {}

Loop.fpslimit = 240
Loop.unlimited_fps = false
Loop.time = 0
Loop.dt = 0
Loop.eventTime = 0
Loop.startTime = 0
Loop.stats = {}
Loop.asynckey = false
Loop.dwmflush = false
-- Presentation pacing (see the frame loop): anchor each frame to
-- frame_start + 1/refresh so presentation cannot bunch two frames together.
Loop.presentPacing = true
Loop.refreshRate = 0
Loop.vsync = 0
Loop.timings = {
	event = 0,
	update = 0,
	draw = 0,
}

local dwmapi
if love.system.getOS() == "Windows" then
	local ffi = require("ffi")
	dwmapi = ffi.load("dwmapi")
	ffi.cdef("void DwmFlush();")
end

Loop.quitting = false

do
	local ok, _, _, flags = pcall(love.window.getMode)
	if ok and flags and flags.refreshrate then
		Loop.refreshRate = flags.refreshrate
	end
end

-- Frame-time profiler: enable by placing an empty "frametime" file in the
-- write directory; each frame's schedule is appended to frametime.log
-- (t = seconds since start, dt = last frame delta, sleep = limiter sleep).
local frametime_profiling = jit.os == "Windows"
	and love.filesystem.getInfo("frametime", "file")
local frametime_log
if frametime_profiling then
	frametime_log = assert(io.open("frametime.log", "w"))
end
local frame_start_time = 0
---@return number?
function Loop:quittingLoop()
	love.event.pump()

	for name, a, b, c, d, e, f in love.event.poll() do
		if name == "quit" then
			Loop:send({name = "quit"})
			return 0
		end
	end

	thread.update()
	delay.update()

	if thread.current == 0 then
		Loop:send({name = "quit"})
		return 0
	end

	if love.graphics and love.graphics.isActive() then
		love.graphics.clear(love.graphics.getBackgroundColor())
		love.graphics.setColor(1, 1, 1, 1)
		love.graphics.printf("waiting for " .. thread.current .. " coroutines", 0, 0, 1000, "left")
		love.graphics.present()
	end

	love.timer.sleep(0.1)
end

local framestarted = {name = "framestarted"}
---@return function
function Loop:run()
	love.math.setRandomSeed(os.time())
	math.randomseed(os.time())
	love.timer.step()

	local fpsLimitTime = love.timer.getTime()
	Loop.prevTime = fpsLimitTime
	Loop.time = fpsLimitTime
	Loop.startTime = fpsLimitTime
	Loop.dt = 0

	local midiInputFactory = MidiInputFactory()
	local midiInput = midiInputFactory:getMidiInput()

	setmetatable(_G, {
		__newindex = function(a, b, c)
			print("__newindex", a, b, c, debug.traceback())
			rawset(a, b, c)
		end
	})

	return function()
		if Loop.quitting then
			return Loop:quittingLoop()
		end

		reqprof.start()

		if Loop.asynckey and asynckey.start then
			asynckey.start()
		end

		love.timer.step()
		local time = love.timer.getTime()

		local last_frame_dt = time - Loop.time
		Loop.dt = last_frame_dt
		Loop.prevTime, Loop.time = Loop.time, time

		local timingsEvent = Loop.time

		love.event.pump()

		local textInputActive = love.keyboard and love.keyboard.hasTextInput and love.keyboard.hasTextInput()
		local asynckeyWorking = Loop.asynckey and asynckey.events and not textInputActive
		if asynckeyWorking then
			if love.window.hasFocus() then
				for event in asynckey.events do
					Loop.eventTime = event.time
					if event.state then
						love.keypressed(event.key, event.key)
					else
						love.keyreleased(event.key, event.key)
					end
				end
			else
				asynckey.clear()
			end
		end

		Loop.eventTime = (Loop.prevTime + Loop.time) / 2
		for name, a, b, c, d, e, f in love.event.poll() do
			if name == "quit" then
				if not love.quit or not love.quit() then
					Loop:quit()
					return a or 0
				end
			end
			if not asynckeyWorking or name ~= "keypressed" and name ~= "keyreleased" then
				love.handlers[name](a, b, c, d, e, f)
			end
		end

		for port, note, status in midiInput:events() do
			if status then
				love.midipressed(note)
			else
				love.midireleased(note)
			end
		end

		framestarted.time = Loop.time
		framestarted.dt = Loop.dt
		Loop:send(framestarted)

		local timingsUpdate = love.timer.getTime()
		Loop.timings.event = timingsUpdate - timingsEvent

		thread.update()
		delay.update()
		flux.update(math.min(Loop.dt, 1 / 60))
		love.update(Loop.dt)

		local timingsDraw = love.timer.getTime()
		Loop.timings.update = timingsDraw - timingsUpdate

		local frameEndTime
		if love.graphics and love.graphics.isActive() then
			love.graphics.origin()
			love.graphics.clear(love.graphics.getBackgroundColor())
			love.draw()
			just._end()
			love.graphics.origin()
			love.graphics.getStats(Loop.stats)
			love.graphics.present() -- all new events are read when present is called
			if dwmapi and Loop.dwmflush then
				dwmapi.DwmFlush()
			end
			frameEndTime = love.timer.getTime()
		end

		local timingsSleep = love.timer.getTime()
		Loop.timings.draw = timingsSleep - timingsDraw

		-- Present pacing: keep one frame per display period. Some presentation
		-- paths (Vulkan swapchain, DWM queues) return early on one frame and
		-- then let the next frame reach the display almost immediately, which
		-- shows up as uneven 12.9ms/1ms output pairs even though the average
		-- rate matches the refresh rate. Anchoring each frame to
		-- frame_start + period removes that bunching. unlimited_fps is the
		-- opt-out (it means uncapped output).
		--
		-- The refresh rate is queried until it is known: at module load the
		-- window may not exist yet, and some drivers report no refresh rate
		-- for borderless windows. The configured fps limit is the fallback.
		if Loop.refreshRate <= 0 and love.window and love.window.getMode then
			local ok, _, _, flags = pcall(love.window.getMode)
			if ok and flags and flags.refreshrate and flags.refreshrate > 0 then
				Loop.refreshRate = flags.refreshrate
			end
		end
		local pace_rate = Loop.refreshRate > 0 and Loop.refreshRate or Loop.fpslimit
		if pace_rate > 0 and not Loop.paceRateReported then
			Loop.paceRateReported = true
			print(("present pacing: %.2f Hz (refresh %s, fps limit %s)"):format(
				pace_rate, tostring(Loop.refreshRate), tostring(Loop.fpslimit)))
		end
		local paced = false
		if Loop.presentPacing and not Loop.unlimited_fps and pace_rate > 0 then
			paced = true
			local target = time + 1 / pace_rate
			local remaining = target - love.timer.getTime()
			if remaining > 0 then
				local busy = math.min(remaining, 0.0005)
				if remaining - busy > 0 then
					sleep(remaining - busy)
				end
				while love.timer.getTime() < target do end
			end
		end

		if not paced and Loop.fpslimit > 0 and not Loop.unlimited_fps then
			fpsLimitTime = math.max(fpsLimitTime + 1 / Loop.fpslimit, frameEndTime)
			sleep(fpsLimitTime - frameEndTime)
		end

		if frametime_log then
			frame_start_time = frame_start_time + 1
			-- Keep the probe passive: only read the GC counter (stepping the GC
			-- here would change the very thing being measured) and flush in
			-- batches so per-frame disk I/O cannot hide or cause stalls.
			local gc_kbytes = math.floor(collectgarbage("count"))
			frametime_log:write(("%.6f %.6f %d %.6f %.6f %.6f %d 0\n"):format(
				time, last_frame_dt,
				math.max(0, (fpsLimitTime or 0) - frameEndTime or 0) * 1e6,
				Loop.timings.event, Loop.timings.update, Loop.timings.draw,
				gc_kbytes))
			if frame_start_time % 30 == 0 then
				frametime_log:flush()
			end
		end
	end
end

Loop.callbacks = {
	"update",
	"draw",
	"textinput",
	"keypressed",
	"keyreleased",
	"mousepressed",
	"gamepadaxis",
	"gamepadpressed",
	"gamepadreleased",
	"joystickaxis",
	"joystickpressed",
	"joystickreleased",
	"midipressed",
	"midireleased",
	"mousemoved",
	"mousereleased",
	"wheelmoved",
	"resize",
	-- "quit",
	"filedropped",
	"directorydropped",
	"focus",
	"mousefocus",
}

-- all events are from [time - dt, time]

---@param time number
---@return number
local function clampEventTime(time)
	return math.min(math.max(time, Loop.prevTime), Loop.time)
end

local function transformInputEvent(name, ...)
	if name == "keypressed" then
		return "keyboard", 1, select(2, ...), true
	elseif name == "keyreleased" then
		return "keyboard", 1, select(2, ...), false
	elseif name == "gamepadpressed" then
		return "gamepad", select(1, ...):getID(), select(2, ...), true
	elseif name == "gamepadreleased" then
		return "gamepad", select(1, ...):getID(), select(2, ...), false
	elseif name == "joystickpressed" then
		return "joystick", select(1, ...):getID(), select(2, ...), true
	elseif name == "joystickreleased" then
		return "joystick", select(1, ...):getID(), select(2, ...), false
	elseif name == "midipressed" then
		return "midi", 1, select(1, ...), true
	elseif name == "midireleased" then
		return "midi", 1, select(1, ...), false
	end
end

local re = {}
local function resend_transformed(...)
	if not ... then
		return
	end
	local name = "inputchanged"
	local icb = just.callbacks[name]
	if icb and icb(...) then return end
	re[1], re[2], re[3], re[4], re[5], re[6] = ...
	re.name = name
	re.time = clampEventTime(Loop.eventTime)
	return Loop:send(re)
end

function Loop:init()
	local e = {}
	for _, name in pairs(Loop.callbacks) do
		love[name] = function(...)
			resend_transformed(transformInputEvent(name, ...))
			local icb = just.callbacks[name]
			if icb and icb(...) then return end
			e[1], e[2], e[3], e[4], e[5], e[6] = ...
			e.name = name
			e.time = clampEventTime(Loop.eventTime)
			return Loop:send(e)
		end
	end
	love.quit = function(...)
		print("Quitting")
		Loop.quitting = true
		return true
	end
end

function Loop:quit()
	LuaMidi.gc()
end

return Loop
