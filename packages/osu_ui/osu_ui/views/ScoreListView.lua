local Component = require("ui.Component")
local StencilComponent = require("ui.StencilComponent")
local ScrollAreaContainer = require("osu_ui.ui.ScrollAreaContainer")
local Image = require("ui.Image")

local ScoreEntryView = require("osu_ui.views.ScoreEntryView")
local Scoring = require("osu_ui.Scoring")

local getModifierString = require("osu_ui.views.modifier_string")
local math_util = require("math_util")
local flux = require("flux")

---@alias osu.ui.ScoreListViewParams { game: sphere.GameController }

---@class osu.ui.ScoreListView : ui.Component
---@overload fun(params: osu.ui.ScoreListViewParams): osu.ui.ScoreListView
---@field scores osu.ui.ScrollAreaContainer
---@field selectApi game.SelectAPI
---@field onOpenScore fun(index: integer)
---@field screen "select" | "result"
local ScoreListView = Component + {}

ScoreListView.panelHeight = 58
ScoreListView.panelSpacing = 53
ScoreListView.panelSlideInDelay = 0.08

function ScoreListView:event_nicknameChanged()
	self.items = nil
	self:reload()
end

function ScoreListView:bindEvents()
	self:getViewport():listenForEvent(self, "event_nicknameChanged")
end

function ScoreListView:load()
	local scene = self:findComponent("scene") ---@cast scene osu.ui.Scene
	self.scene = scene
	self.selectApi = scene.ui.selectApi
	self.playerProfile = scene.ui.pkgs.playerProfile

	local configs = self.selectApi:getConfigs()
	self.localNickname = configs.osu_ui.offlineNickname ---@type string

	local stencil_x = 0
	local stencil_y = 0
	local stencil_h = 0
	if self.screen == "select" then
		self.rows = 8
		self.recentIconSide = "right"
		stencil_x = 0
		stencil_y = -64
		stencil_h = self.height + 64
	elseif self.screen == "result" then
		self.rows = 5
		self.recentIconSide = "left"
		stencil_x = -200
		stencil_y = 0
		stencil_h = self.height
	else
		error("Not implemented")
	end

	self:addChild("noScores", Image({
		x = self.width / 2, y = self.height / 2,
		origin = { x = 0.5, y = 0.5 },
		image = scene.assets:loadImage("selection-norecords"),
		alpha = 0
	}))

	local stencil = self:addChild("stencil", StencilComponent({
		stencilFunction = function ()
			love.graphics.rectangle("fill", stencil_x, stencil_y, self.width + 300, stencil_h)
		end
	}))

	local min_x = -80
	local max_x = self.height
	self.scores = stencil:addChild("scores", ScrollAreaContainer({
		width = self.width,
		height = self.height,
		drawChildren = function(this)
			love.graphics.translate(0, -this.scrollPosition)
			for i = #this.childrenOrder, 1, -1 do
				local child = this.children[this.childrenOrder[i]]
				if child.y > this.scrollPosition + min_x and child.y < this.scrollPosition + max_x then
					love.graphics.push("all")
					child:drawTree()
					love.graphics.pop()
				end
			end
		end
	}))
end

local function commaValue(n) -- credit http://richard.warburton.it
	local left,num,right = string.match(n,'^([^%d]*%d)(%d*)(.-)$')
	return left..(num:reverse():gsub('(%d%d%d)','%1,'):reverse())..right
end

local grade_images = {
	X = "ranking-X-small",
	S = "ranking-S-small",
	A = "ranking-A-small",
	B = "ranking-B-small",
	C = "ranking-C-small",
	D = "ranking-D-small"
}

---@param score_index integer
---@param score table
---@return boolean added
function ScoreListView:getSoundsphereScore(score_index, score)
	local mods_line = getModifierString(score.modifiers)

	if score.rate ~= 1 and score.rate ~= 0 then
		mods_line = ("%s %0.02fx"):format(mods_line, score.rate)
	end

	local grade = grade_images.D

	local score_num = score.score
	if score.judged_accuracy and score.timings then
		local g = Scoring.getGrade(score.timings.name, score.judged_accuracy)
		if score.timings.name ~= "osuod" then
			g = Scoring.convertGradeToOsu(g)
		end
		if g and grade_images[g] then
			grade = grade_images[g]
		end
	elseif score.normal_score then
		local n = score.normal_score
		if n > 9800 then
			grade = grade_images.X
		elseif n > 8000 then
			grade = grade_images.S
		elseif n > 7000 then
			grade = grade_images.A
		elseif n > 6000 then
			grade = grade_images.B
		elseif n > 5000 then
			grade = grade_images.C
		end
	end

	local improvement = "-"
	local next_score = self.items[score_index + 1] ---@type table?
	if next_score and score_num and next_score.score then
		local d = score_num - next_score.score
		if d > 0 then
			improvement = ("+%i"):format(d)
		end
	end

	local score_text
	if score_num then
		score_text = ("Score: %s (%ix)"):format(commaValue(math_util.round(score_num, 1)), score.max_combo)
	else
		score_text = ("Score: - (%ix)"):format(score.max_combo)
	end

	local accuracy_text
	if score.judged_accuracy then
		accuracy_text = ("%0.02f%%"):format(score.judged_accuracy * 100)
	else
		accuracy_text = ("%0.02fNS"):format(score.accuracy * 1000)
	end

	self.scores:addChild(tostring(score_index), ScoreEntryView({
		y = self.panelSpacing * (score_index - 1),
		rank = score_index,
		gradeImageName = grade,
		username = score.user_name or self.localNickname,
		score = score_text,
		accuracy = accuracy_text,
		mods = mods_line,
		improvement = improvement,
		slideInDelay = self.panelSlideInDelay * (score_index - 1),
		z = 1 - (score_index * 0.0001),
		time = score.created_at,
		recentIconSide = self.recentIconSide,
		slide = self.screen == "select",
		tooltip = ("Date: %s"):format(os.date("%d/%m/%Y", score.submitted_at)),
		onClick = function()
			self:openScore(score_index)
		end
	}))

	return true
end

function ScoreListView:update(dt)
	self:loadScores()
end

function ScoreListView:loadScores()
	local items = self.selectApi:getScores()
	if self.items == items then
		return
	end

	self.items = items

	local score_container = self.scores
	score_container.children = {}
	score_container.childrenOrder = {}
	score_container.scrollPosition = 0

	local score_index = 1
	for _, score in ipairs(self.items) do
		local added = self:getSoundsphereScore(score_index, score)
		if added then
			score_index = score_index + 1
		end
	end

	local prev_score_count = self.scoreCount
	self.scoreCount = score_index - 1

	if prev_score_count ~= self.scoreCount and self.screen == "select" then
		local no_scores_img = self.children.noScores
		if self.noScoresTween then
			self.noScoresTween:stop()
		end
		if self.scoreCount > 0 then
			self.noScoresTween = flux.to(no_scores_img, 0.5, { alpha = 0 }):ease("quadout")
		else
			self.noScoresTween = flux.to(no_scores_img, 0.5, { alpha = 1 }):ease("quadout")
		end
	end

	local h = self.panelHeight
	self.scores.scrollLimit = math.max(0, (self.scoreCount - self.rows) * h)
end

---@param id integer
function ScoreListView:openScore(id)
	self.onOpenScore(id)
end

return ScoreListView
