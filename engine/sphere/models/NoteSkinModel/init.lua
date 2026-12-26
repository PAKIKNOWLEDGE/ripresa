local class = require("class")
local path_util = require("path_util")
local BaseNoteSkin = require("sphere.models.NoteSkinModel.BaseNoteSkin")
local LuaSkinInfo = require("sphere.models.NoteSkinModel.LuaSkinInfo")
local OsuSkinInfo = require("sphere.models.NoteSkinModel.OsuSkinInfo")
local BaseSkinInfo = require("sphere.models.NoteSkinModel.BaseSkinInfo")
local OsuSpriteRepo = require("sphere.models.NoteSkinModel.osu.OsuSpriteRepo")
local path_util = require("path_util")

---@class sphere.NoteSkinModel
---@operator call: sphere.NoteSkinModel
local NoteSkinModel = class()

---@param configModel sphere.ConfigModel
---@param packageManager sphere.PackageManager
function NoteSkinModel:new(configModel, packageManager)
	self.configModel = configModel
	self.packageManager = packageManager
	self.items = {}
end

NoteSkinModel.path = "userdata/skins"

function NoteSkinModel:load()
	self.inputMode = nil
	self.noteSkin = nil
	self.config = self.configModel.configs.settings

	local tree = {}
	self:lookupTree(self.path, tree)

	self:loadOsuSpritesRepo()

	self.skinInfos = {}
	self:lookupSkins(tree, nil, true)

	self:loadSkins()
	self:markDuplicateNames()
end

---@param tree table
---@param list table
---@param prefix string?
local function tree_to_list(tree, list, prefix)
	for _, item in ipairs(tree) do
		if type(item) == "string" then
			table.insert(list, path_util.join(prefix, item))
		elseif type(item) == "table" then
			tree_to_list(item, list, path_util.join(prefix, item.name))
		end
	end
end

function NoteSkinModel:loadOsuSpritesRepo()
	local osu_ui_dir = self.packageManager:getPackageDir("osu_ui")
	if not osu_ui_dir then
		return
	end

	local path = path_util.join(osu_ui_dir, "osu_ui", "assets")

	local tree = {}
	self:lookupTree(path, tree)

	local list = {}
	tree_to_list(tree, list)

	self.osuSpriteRepo = OsuSpriteRepo(path, list)
end

---@param directoryPath string
---@param tree table
function NoteSkinModel:lookupTree(directoryPath, tree)
	local items = love.filesystem.getDirectoryItems(directoryPath)

	for _, name in ipairs(items) do
		local path = directoryPath .. "/" .. name
		local info = love.filesystem.getInfo(path)
		if info and info.type == "file" then
			table.insert(tree, name)
		elseif info and info.type == "directory" and name ~= "__MACOSX" then
			local dir = {name = name}
			table.insert(tree, dir)
			self:lookupTree(path, dir)
		end
	end
end

---@param path string
---@return sphere.SkinInfo?
function NoteSkinModel:newSkinInfo(path)
	path = path:lower()

	---@type sphere.SkinInfo?
	local skin_info

	if path:find("^.+%.lua$") then
		skin_info = LuaSkinInfo()
	elseif path:find("^.+%.ini$") then
		skin_info = OsuSkinInfo()
		skin_info:setDefaultSpritesRepo(self.osuSpriteRepo)
	end

	return skin_info
end

---@param tree table
---@param prefix string?
---@param is_root boolean?
function NoteSkinModel:lookupSkins(tree, prefix, is_root)
	-- A skin is a root folder holding skin.ini / skin.lua. Sub-folder inis are
	-- author drafts or extras (e.g. Sujak_CirclE/123/skin.ini with no textures
	-- of its own) and must not be listed as separate skins. Lua skins
	-- (*.skin.lua) are still discovered recursively, matching by inputMode.
	local found = {}
	for _, item in ipairs(tree) do
		local litem = type(item) == "string" and item:lower() or ""
		local is_lua_skin = litem:find("%.skin%.lua$") ~= nil
		local is_root_ini = is_root and litem == "skin.ini"
		if is_lua_skin or is_root_ini then
			local info = self:newSkinInfo(item)
			if info then
				info.file_name = item
				info.dir = path_util.join(self.path, prefix)
				info.rel_dir = prefix or ""
				info.dir_label = (prefix or ""):match("^[^/]+") or ""
				table.insert(found, info)
				table.insert(self.skinInfos, info)
			end
		end
	end

	if #found > 0 then
		local list = {}
		tree_to_list(tree, list)
		table.sort(list)

		for _, info in ipairs(found) do
			info.files = list
		end
	end

	for _, item in ipairs(tree) do
		if type(item) == "table" then
			self:lookupSkins(item, path_util.join(prefix, item.name), false)
		end
	end
end

---Mark skins sharing the same display Name so the UI can disambiguate them.
function NoteSkinModel:markDuplicateNames()
	local counts = {}
	for _, info in ipairs(self.skinInfos) do
		local name = info.name or info.file_name or ""
		counts[name] = (counts[name] or 0) + 1
	end
	for _, info in ipairs(self.skinInfos) do
		local name = info.name or info.file_name or ""
		info.duplicate_name = (counts[name] or 0) > 1
	end
end

function NoteSkinModel:loadSkins()
	for _, skinInfo in ipairs(self.skinInfos) do
		skinInfo:load()
	end
end

---@param inputMode string
---@return table
function NoteSkinModel:getSkinInfos(inputMode)
	if self.inputMode == inputMode then
		return self.items
	end
	self.inputMode = inputMode

	local items = {}
	self.items = items

	items[1] = BaseSkinInfo()
	for _, skinInfo in ipairs(self.skinInfos) do
		if skinInfo:matchInput(inputMode) then
			table.insert(items, skinInfo)
		end
	end

	return items
end

---@param inputMode string
---@param path string
function NoteSkinModel:setDefaultNoteSkin(inputMode, path)
	self.config.gameplay["noteskin" .. inputMode] = path
	self.noteSkin = nil
end

---@param inputMode string
---@return sphere.NoteSkin
function NoteSkinModel:getNoteSkin(inputMode)
	local skinInfos = self:getSkinInfos(inputMode)

	local sel_path = self.config.gameplay["noteskin" .. inputMode]
	local skinInfo = self:findSkinInfo(inputMode, sel_path) or skinInfos[1]
	if not skinInfo then
		return nil
	end
	self:setDefaultNoteSkin(inputMode, skinInfo:getPath())
	return self:loadSkinCached(inputMode, skinInfo)
end

---@param inputMode string
---@return sphere.SkinInfo?
function NoteSkinModel:getSkinInfo(inputMode)
	local skinInfos = self:getSkinInfos(inputMode)
	local sel_path = self.config.gameplay["noteskin" .. inputMode]
	return self:findSkinInfo(inputMode, sel_path) or skinInfos[1]
end

---@param inputMode string
---@param sel_path string?
---@return sphere.SkinInfo?
function NoteSkinModel:findSkinInfo(inputMode, sel_path)
	if not sel_path then
		return
	end
	for _, skinInfo in ipairs(self:getSkinInfos(inputMode)) do
		if skinInfo:getPath() == sel_path then
			return skinInfo
		end
	end
end

---@param inputMode string
---@param skinInfo sphere.SkinInfo
---@return sphere.NoteSkin?
function NoteSkinModel:loadSkinCached(inputMode, skinInfo)
	local path = skinInfo:getPath()
	if self.noteSkin and self.noteSkin_path == path and self.noteSkin_mode == inputMode then
		return self.noteSkin
	end
	local noteSkin = skinInfo:loadSkin(inputMode)
	if noteSkin then
		self.noteSkin = noteSkin
		self.noteSkin_path = path
		self.noteSkin_mode = inputMode
	end
	return noteSkin
end

---@param inputMode string
---@return sphere.NoteSkin?
function NoteSkinModel:loadNoteSkin(inputMode)
	local skinInfo = self:getSkinInfo(inputMode)
	if not skinInfo then
		return BaseSkinInfo():loadSkin(inputMode)
	end
	-- Gameplay/editor views read noteSkinModel.noteSkin directly; keep it in
	-- sync with path+mode so the preview cache cannot mix key modes.
	local noteSkin = skinInfo:loadSkin(inputMode) or BaseSkinInfo():loadSkin(inputMode)
	self.noteSkin = noteSkin
	self.noteSkin_path = noteSkin.path
	self.noteSkin_mode = inputMode
	return noteSkin
end

return NoteSkinModel
