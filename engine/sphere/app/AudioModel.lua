local class = require("class")
local audio = require("audio")
local bass = require("bass")

---@class sphere.AudioModel
---@operator call: sphere.AudioModel
local AudioModel = class()

-- Ripresa defaults: tighter than BASS's 30ms. The device buffer must be at
-- least twice the device update period (10ms on Vista+ Windows, where the
-- period itself is fixed by the OS), so 20ms is the practical minimum.
local default_buffer = 20
local default_period = 10

---@param device table
function AudioModel:load(device)
	-- Migration: configs written by gucci-mania saved BASS's stock defaults
	-- (buffer=30, period=10) as explicit values. Anyone who actually tuned
	-- these in the Options sliders has a buffer that differs from that, so
	-- only the untouched stock buffer is upgraded (period=0 means "default"
	-- in configs written before the sliders saved explicit values).
	if device.buffer == bass.default_dev_buffer and (device.period == bass.default_dev_period or device.period == 0) then
		device.buffer = default_buffer
	end
	if device.period == 0 then
		device.period = default_period
	end
	if device.buffer == 0 then
		device.buffer = default_buffer
	end
	audio.setDevicePeriod(device.period)
	audio.setDeviceBuffer(device.buffer)
	audio.init()
end

return AudioModel
