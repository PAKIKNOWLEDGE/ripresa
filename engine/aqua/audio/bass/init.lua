local BassSoundData = require("audio.bass.BassSoundData")
local StreamMemoryTempo = require("audio.bass.StreamMemoryTempo")
local Sample = require("audio.bass.Sample")
local BassStream = require("audio.bass.BassStream")
local bass = require("bass")

local audio = {}

audio.SoundData = BassSoundData

---@param soundData audio.bass.BassSoundData
---@param _type string?
---@return audio.bass.BassSource
function audio.newSource(soundData, _type)
	if _type == "bass_fx_tempo" then
		return StreamMemoryTempo(soundData)
	end
	return Sample(soundData)
end

---@param path string
---@return audio.bass.BassSource
function audio.newFileSource(path)
	return BassStream(path)
end

audio.init = bass.init
audio.reinit = bass.reinit

audio.default_dev_period = bass.default_dev_period
-- Ripresa default: 20ms is the practical minimum on Windows (buffer >= 2x the
-- fixed 10ms device period). BASS's own default is 30ms; the UI Reset button
-- and the AudioModel migration both target this tighter value.
audio.default_dev_buffer = 20
audio.setDevicePeriod = bass.setDevicePeriod
audio.setDeviceBuffer = bass.setDeviceBuffer

audio.getInfo = bass.getInfo

return audio
