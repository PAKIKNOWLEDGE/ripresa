local version = require("version")
local ConfirmationModal = require("osu_ui.views.modals.Confirmation")
local ChartImport = require("osu_ui.views.ChartImport")

---@param section osu.ui.OptionsSection
return function(section)
	local configs = section.options:getConfigs()
	local osu = configs.osu_ui ---@cast osu osu.ui.OsuConfig
	local ss = configs.settings.select
	local gf = configs.settings.graphics
	local dim = gf.dim

	local scene = section:findComponent("scene") ---@cast scene osu.ui.Scene
	local text = scene.localization.text

	section:group(text.Options_Other, function(group)
		local nickname_textbox = group:textBox({
			label = text.Options_OfflineNickname,
			value = osu.offlineNickname
		})

		if nickname_textbox then
			group:button({
				label = text.General_Apply,
				onClick = function()
					local nickname = nickname_textbox.input:sub(1, 20)
					if osu.offlineNickname ~= nickname then
						osu.offlineNickname = nickname
						section:getViewport():triggerEvent("event_nicknameChanged")
					end
				end
			})
		end
	end)

	section:group(text.Options_Graphics_Language, function(group)
		local localization_list = scene.ui.assetModel:getLocalizationNames()
		group:combo({
			label = text.Options_Graphics_SelectLanguage,
			items = localization_list,
			getValue = function()
				return osu.language
			end,
			setValue = function(index)
				local lang = localization_list[index]
				osu.language = lang.name
				scene:reloadUI()
			end,
			format = function(v)
				return v.name
			end
		})
	end)

	section:group(text.Options_Updates, function(group)
		local git = love.filesystem.getInfo(".git")
		group:label({
			label = git and text.Update_Git or text.Update_Complete:format(version.commit:sub(1, 6)),
			alignX = "left",
		})

		group:button({
			label = text.Options_OpenOsuFolder,
			onClick = function()
				love.system.openURL(love.filesystem.getSource())
			end
		})
	end)

	section:group(text.Options_OtherGames, function(group)
		local other_games = scene.ui.otherGames

		if other_games.gamesFound == 0 then
			return
		end

		local s = text.Options_GamesInstalled:format(other_games.gamesFound)
		for k, _ in pairs(other_games.games) do
			s = s .. "\n" .. k
		end

		group:label({
			label = s
		})

		group:button({
			label = text.Options_OtherGames_AddSongsFromOtherGames,
			onClick = function ()
				local modal = scene:addChild("confirmation", ConfirmationModal({
					text = text.Options_OtherGames_AddSongsConfirm,
					z = 0.5,
					onClickYes = function()
						scene.ui:mountOtherGamesCharts()
						scene:addChild("chartImport", ChartImport({ z = 0.6, cacheAll = true }))
					end
				}))
				modal:open()
			end
		})

		if other_games.games["osu!"] then
			group:checkbox({
				label = text.Options_OtherGames_OsuSkins,
				getValue = function ()
					return osu.dangerous.mountOsuSkins
				end,
				clicked = function ()
					osu.dangerous.mountOsuSkins = not osu.dangerous.mountOsuSkins
					scene.ui:mountOsuSkins()
					scene:reloadUI()
				end,
			})
		end
	end)

	section:group(text.Options_MainMenu, function(group)
		group:checkbox({
			label = text.Options_Menu_DisableIntro,
			key = { osu.mainMenu, "disableIntro" }
		})

		group:checkbox({
			label = text.Options_Menu_ShowTips,
			key = { osu.mainMenu, "hideGameTips" }
		})
	end)

	section:group(text.Options_SongSelect, function(group)
		local diff_columns = {
			"enps_diff",
			"osu_diff",
			"msd_diff",
			"user_diff",
		}

		local diff_columns_names = {
			enps_diff = "ENPS",
			osu_diff = "OSU",
			msd_diff = "MSD",
			user_diff = "USER",
		}

		group:combo({
			label = text.Options_DifficultyCalculator,
			items = diff_columns,
			getValue = function()
				return ss.diff_column
			end,
			setValue = function(index)
				ss.diff_column = diff_columns[index]
				scene.ui.selectApi:debouncePullNoteChartSet()
				scene:reloadUI()
			end,
			format = function(v)
				return diff_columns_names[v]
			end
		})

		group:slider({
			label = text.FunSpoiler_BackgroundDim,
			min = 0,
			max = 1,
			step = 0.01,
			getValue = function()
				return dim.select
			end,
			setValue = function(v)
				dim.select = v
				if scene.currentScreenId == "select" then
					scene.background.dim = v
				end
			end,
			format = function(v)
				return ("%i%%"):format(v * 100)
			end
		})

		group:checkbox({
			label = text.Options_SongSelect_DisplayDifficultyTable,
			getValue = function ()
				return osu.songSelect.diffTable
			end,
			clicked = function ()
				osu.songSelect.diffTable = not osu.songSelect.diffTable
				scene:reloadUI()
			end
		})

		group:checkbox({
			label = text.Options_SongSelect_Thumbnails,
			getValue = function ()
				return osu.songSelect.previewIcon
			end,
			clicked = function ()
				osu.songSelect.previewIcon = not osu.songSelect.previewIcon
				scene:reloadUI()
			end
		})

		group:checkbox({
			label = text.Options_SongSelect_BeatmapPreview,
			key = { ss, "chart_preview" }
		})

		group:checkbox({
			label = text.Options_SongSelect_PreciseRates,
			key = { osu.songSelect, "preciseRates" }
		})
	end)

	section:group(text.Options_Result, function(group)
		group:slider({
			label = text.FunSpoiler_BackgroundDim,
			min = 0,
			max = 1,
			step = 0.01,
			getValue = function()
				return dim.result
			end,
			setValue = function(v)
				dim.result = v
				if scene.currentScreenId == "result" then
					scene.background.dim = v
				end
			end,
			format = function(v)
				return ("%i%%"):format(v * 100)
			end
		})

		group:checkbox({
			label = text.Options_Result_AlwaysDisplayScores,
			key = { osu.result, "alwaysDisplayScores" }
		})

		group:checkbox({
			label = text.Options_Result_DisplayJudgmentName,
			key = { osu.result, "judgmentName" }
		})

		group:checkbox({
			label = text.Options_Result_DisplayDifficultyAndRate,
			key = { osu.result, "difficultyAndRate" }
		})

		group:checkbox({
			label = text.Options_Result_DisplayHitGraph,
			key = { osu.result, "hitGraph" }
		})
	end)
end
