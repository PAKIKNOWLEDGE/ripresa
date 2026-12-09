local Component = require("ui.Component")

local Label = require("ui.Label")
local Image = require("ui.Image")
local HoverState = require("ui.HoverState")

---@class osu.ui.PlayerInfoView : ui.Component
---@operator call: osu.ui.PlayerInfoView
---@field onClick function
local PlayerInfoView = Component + {}

function PlayerInfoView:bindEvents()
	self:getViewport():listenForEvent(self, "event_nicknameChanged")
end

function PlayerInfoView:setProfileInfo()
	local configs = self.scene.ui.selectApi:getConfigs()
	self.username = configs.osu_ui.offlineNickname
end

function PlayerInfoView:event_nicknameChanged()
	self:reload()
end

function PlayerInfoView:load()
	local scene = self:findComponent("scene") ---@cast scene osu.ui.Scene
	local assets = scene.assets
	local fonts = scene.fontManager

	self.selectApi = scene.ui.selectApi
	self.scene = scene
	self.rating = self.selectApi:getConfigs().osu_ui.playerInfoRating ---@type string

	self:getViewport():listenForEvent(self, "event_nicknameChanged")

	self:setProfileInfo()

	self.width, self.height = 330, 86

	local avatar = assets:loadAvatar()
	local iw, ih = avatar:getDimensions()
	self:addChild("avatar", Image({
		x = 6, y = 6,
		image = avatar,
		scaleX = 74 / iw,
		scaleY = 74 / ih,
		z = 0.1,
	}))
	self:addChild("username", Label({
		x = 86, y = 4,
		text = self.username,
		font = fonts:loadFont("Regular", 18),
		z = 0.1,
	}))

	local bg = 40 / 255
	self:addChild("background", Image({
		image = assets:loadImage("user-bg"),
		update = function(this)
			local p = self.hoverState.progress
			this.color = { bg, bg, bg, self.alpha * p }
		end,
	}))
	self:addChild("border", Image({
		image = assets:loadImage("user-border"),
		update = function(this)
			local p = self.hoverState.progress
			this.color = { bg, bg, bg, self.alpha * p }
		end,
		z = 0.05
	}))
	self:addChild("mode", Image({
		x = self.width - 6, y = 6,
		origin = { x = 1, y = 0 },
		image = assets:loadImage("mode-mania-small-for-charts"),
		alpha = 0.15,
		z = 0.1
	}))

	self.hoverState = HoverState("quadout", 0.25)
end

function PlayerInfoView:setMouseFocus(mx, my)
	self.mouseOver = self.hoverState:checkMouseFocus(self.width, self.height, mx, my)
end

function PlayerInfoView:noMouseFocus()
	self.mouseOver = false
	self.hoverState:loseFocus()
end

return PlayerInfoView
