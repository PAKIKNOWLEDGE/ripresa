local class = require("class")

---@class sphere.SkinInfo
---@operator call: sphere.SkinInfo
local SkinInfo = class()

---@param inputMode string
---@return boolean
function SkinInfo:matchInput(inputMode)
	return true
end

---@return string
function SkinInfo:getPath()
	return self.dir .. "/" .. self.file_name
end

---@param s string
---@param max_chars number
---@return string
local function shortUtf8(s, max_chars)
	local ok, chars = pcall(require("utf8").len, s)
	if ok and chars and chars <= max_chars then
		return s
	end
	local pos = require("utf8").offset(s, max_chars + 1)
	if pos then
		return s:sub(1, pos - 1) .. "..."
	end
	return s
end

---@param input_mode string
---@return string
function SkinInfo:getLabel(input_mode)
	local Format = require("sphere.views.Format")
	local mode_text = Format.inputMode(input_mode)
	local name = tostring(self.name or self.file_name or "Unknown")
	name = shortUtf8(name, 34)

	if self.duplicate_name then
		local dir = self.rel_dir or self.file_name
		-- Only append the folder hint when folders themselves differ.
		name = ("%s (%s)"):format(shortUtf8(name, 26), shortUtf8(dir, 24))
	end
	return ("[%s] %s"):format(mode_text, name)
end

return SkinInfo
