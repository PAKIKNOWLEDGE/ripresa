local class = require("class")
local string_util = require("string_util")
local dpairs = require("dpairs")
local table_util = require("table_util")
local path_util = require("path_util")

---@class sphere.CollectionLibrary
---@operator call: sphere.CollectionLibrary
local CollectionLibrary = class()

---@param cacheModel sphere.CacheModel
function CollectionLibrary:new(cacheModel)
	self.cacheModel = cacheModel
end

local function process_chartfile_set(dir, tree, location_id)
	local t = tree
	t.count = t.count + 1
	if dir then
		local tpath = {}
		local depth = tree.depth
		for i, k in ipairs(string_util.split(dir, "/")) do
			depth = depth + 1
			tpath[i] = k
			local index = t.indexes[k]
			local item = t.items[index]
			if not item then
				item = {
					count = 0,
					selected = 2,
					depth = depth,
					path = path_util.join(unpack(tpath)),
					location_id = location_id,
					name = k,
					indexes = {},
					items = {t},
				}
				index = #t.items + 1
				t.indexes[k] = index
				t.items[index] = item
			end
			t = item
			t.count = t.count + 1
		end
	end
end

---@param locations_in_collections boolean
function CollectionLibrary:getTree(locations_in_collections)
	local tree = {
		count = 0,
		selected = 1,
		depth = 0,
		path = nil,
		location_id = nil,
		name = "/",
		indexes = {},
		items = {},
	}
	tree.items[1] = tree

	local chartfilesRepo = self.cacheModel.chartfilesRepo
	local locationsRepo = self.cacheModel.locationsRepo
	local filter = self.filter_set_ids
	if not locations_in_collections then
		for _, chartfile_set in ipairs(chartfilesRepo:selectChartfileSets()) do
			if not filter or filter[chartfile_set.id] then
				process_chartfile_set(chartfile_set.dir, tree)
			end
		end
	else
		local locations = locationsRepo:selectLocations()
		for _, location in ipairs(locations) do
			local subtree = {
				count = 0,
				selected = 2,
				depth = 1,
				path = nil,
				location_id = location.id,
				name = location.name,
				indexes = {},
				items = {tree},
			}
			table.insert(tree.items, subtree)
			for _, chartfile_set in ipairs(chartfilesRepo:selectChartfileSetsAtLocation(location.id)) do
				if not filter or filter[chartfile_set.id] then
					process_chartfile_set(chartfile_set.dir, subtree, location.id)
				end
			end
		end
	end

	return tree
end

function CollectionLibrary:enter()
	local node = self.tree.items[self.tree.selected]
	if #node.items > 1 then
		self.tree = node
	end
end

function CollectionLibrary:rebuild()
	local tree = self:getTree(self.locations_in_collections)
	self.root_tree = tree
	self.tree = tree
end

---@param locations_in_collections boolean
function CollectionLibrary:load(locations_in_collections)
	self.locations_in_collections = locations_in_collections
	self.filter_set_ids = nil
	self:rebuild()
end

---@param set_ids table? set of chartfile_set ids that matched the search, or nil to clear
function CollectionLibrary:setSearchFilter(set_ids)
	if not set_ids and not self.filter_set_ids then
		return
	end

	local selected_item = self.tree and self.tree.items[self.tree.selected]
	local old_path = selected_item and selected_item.path
	local old_location_id = selected_item and selected_item.location_id

	if set_ids then
		if not self.filter_set_ids then
			self.saved_path = old_path
			self.saved_location_id = old_location_id
		end
		self.filter_set_ids = set_ids
		self:rebuild()
		if old_path then
			self:setPath(old_path, old_location_id)
		end
	else
		self.filter_set_ids = nil
		self:rebuild()
		if self.saved_path then
			self:setPath(self.saved_path, self.saved_location_id)
		end
		self.saved_path = nil
		self.saved_location_id = nil
	end
end

function CollectionLibrary:setPath(path, location_id)
	self.tree = self.root_tree
	if self.locations_in_collections then
		return self:setPathLic(path, location_id)
	end
	return self:setPathP(path)
end

function CollectionLibrary:setPathLic(path, location_id)
	local tree = self.tree

	if not location_id then
		return
	end

	local index = table_util.indexof(tree.items, location_id, function(node)
		return node.location_id
	end)
	tree.selected = index or 1

	if not path then
		return
	end

	self.tree = tree.items[tree.selected]

	self:setPathP(path)
end

function CollectionLibrary:setPathP(path)
	if not path then
		return
	end

	local tree = self.tree

	local keys = string_util.split(path, "/")
	for i = 1, #keys do
		local index = tree.indexes[keys[i]]
		if index then
			tree.selected = index
			if i < #keys then
				tree = tree.items[index]
				self.tree = tree
			end
		else
			return
		end
	end
end

return CollectionLibrary
