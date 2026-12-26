local path_util = require("path_util")

---@param section osu.ui.OptionsSection
return function(section)
	local configs = section.options:getConfigs()
	local settings = configs.settings
	local gameplay = settings.gameplay
	local osu = configs.osu_ui ---@cast osu osu.ui.OsuConfig
	local p = settings.graphics.perspective

	local select_api = section.options.ui.selectApi

	local scene = section:findComponent("scene") ---@cast scene osu.ui.Scene
	local text = scene.localization.text

	section:group(text.Options_TabSkin, function(group)
		-- Explicit key mode for note skin editing, independent of modifiers or
		-- which chart happens to be selected. Never reloaded per frame.
		local str_im = section._noteSkinMode or select_api:getChartInputMode() or "4key"

		group:combo({
			label = text.Options_SkinKeyMode or "Key mode:",
			items = select_api:getSkinInputModes(),
			getValue = function()
				return str_im
			end,
			setValue = function(index)
				local items = select_api:getSkinInputModes()
				section._noteSkinMode = items[index]
				group:reload()
				section.options:recalcPositions()
			end,
			format = function(v)
				return tostring(v)
			end
		})

		if select_api:notechartExists() or select_api:getSkinInputModes() then
			local skins = select_api:getNoteSkinInfos(str_im)
			local selected_info = select_api:getNoteSkinInfo(str_im)

			group:combo({
				label = text.Options_SkinSelect,
				items = skins,
				getValue = function()
					return selected_info
				end,
				setValue = function(index)
					local skin = skins[index]
					select_api:setNoteSkin(str_im, skin:getPath())
					selected_info = select_api:getNoteSkinInfo(str_im)
				end,
				format = function(v)
					return v and v.getLabel and v:getLabel(str_im) or "Failed to load skin"
				end
			})
		end

		if select_api:notechartExists() then
			group:button({
				label = text.Options_SkinPreview,
				color = { 0.84, 0.38, 0.47, 1 },
				onClick = function()
					local current_screen = scene:getChild(scene.currentScreenId)
					if current_screen then
						---@cast current_screen osu.ui.Screen
						scene:hideOverlay()
						section.options:fade(0)
						current_screen:transitOut({
							onComplete = function ()
								select_api:setAutoplay(true)
								scene:transitInScreen("gameplay")
							end
						})
					end
				end
			})
		end

		group:button({
			label = text.Options_SkinSettings,
			onClick = function()
				scene.notification:show("Not implemented")
			end
		})

		group:button({
			label = text.Options_OpenSkinFolder,
			onClick = function ()
				local path = settings.gameplay[("noteskin%s"):format(str_im)]
				if path and type(path) == "string" then
					love.system.openURL(path_util.join(love.filesystem.getSource(), path:match("^(.*/)")))
				end
			end
		})

		group:slider({
			label = text.Options_LongNoteShortening,
			min = -300,
			max = 0,
			step = 10,
			getValue = function ()
				return gameplay.longNoteShortening * 1000
			end,
			setValue = function(v)
				gameplay.longNoteShortening = v / 1000
			end,
			format = function (v)
				return ("%ims"):format(v)
			end
		})
	end)

	section:group(text.Options_Cursor, function(group)
		group:slider({
			label = text.Options_CursorSize,
			min = 0.1,
			max = 2,
			step = 0.01,
			getValue = function ()
				return osu.cursor.size
			end,
			setValue = function(v)
				osu.cursor.size = v
			end,
			format = function(v)
				return ("%0.02fx"):format(v)
			end
		})

		group:slider({
			label = text.Options_TrailDensity,
			min = 1,
			max = 30,
			step = 1,
			getValue = function ()
				return osu.cursor.trailDensity
			end,
			setValue = function(v)
				osu.cursor.trailDensity = v
			end
		})

		group:slider({
			label = text.Options_TrailQuality,
			min = 10,
			max = 400,
			step = 10,
			getValue = function ()
				return osu.cursor.trailMaxImages
			end,
			setValue = function(v)
				osu.cursor.trailMaxImages = v
				scene.cursor:updateSpriteBatch()
			end
		})

		group:slider({
			label = text.Options_TrailLifetime,
			min = 1,
			max = 10,
			step = 1,
			getValue = function ()
				return osu.cursor.trailLifetime
			end,
			setValue = function (v)
				osu.cursor.trailLifetime = v
			end
		})

		local styles = { "Vanishing", "Shrinking" }
		group:combo({
			label = text.Options_TrailStyle,
			items = styles,
			getValue = function ()
				return osu.cursor.trailStyle
			end,
			setValue = function(index)
				osu.cursor.trailStyle = styles[index]
			end,
			format = function(v)
				if v == "Vanishing" then
					return text.Options_Cursor_Vanishing
				elseif v == "Shrinking" then
					return text.Options_Cursor_Shrinking
				end
				return v
			end
		})

		group:checkbox({
			label =  text.Options_ShowTrail,
			key = { osu.cursor, "showTrail" }
		})
	end)

	section:group(text.Options_Camera, function(group)
		group:label({
			label = text.Options_CameraInstructions,
		})
		group:checkbox({
			label = text.Options_EnableCamera,
			key = { p, "camera" }
		})
		group:checkbox({
			label = text.Options_CameraXRotation,
			key = { p, "rx" },
		})
		group:checkbox({
			label = text.Options_CameraYRotation,
			key = { p, "ry" },
		})
	end)


end
