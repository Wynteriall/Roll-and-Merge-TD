--!strict
--#selene: allow(mixed_table)
-- Mobile-first 4-tab Settings & Accessibility modal:
-- Display & HUD | Accessibility | Performance & Graphics | Audio & Controls.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type SettingsTab = PlayerSettings.SettingsTab
type PerformancePreset = PlayerSettings.PerformancePreset

type ChoiceItem = {
	label: string,
	value: any,
}

export type SettingsModalProps = {
	visible: () -> boolean,
	settings: () -> PlayerSettingsData,
	onClose: () -> (),
	onUpdateSetting: ({ [string]: any }) -> (),
	onApplyPreset: (PerformancePreset) -> (),
	onResetTab: (SettingsTab) -> (),
	onResetAll: () -> (),
}

local create = Vide.create

local function makeChoiceRow(
	name: string,
	layoutOrder: number,
	title: string,
	description: string,
	choices: { ChoiceItem },
	getSelected: () -> any,
	settings: () -> PlayerSettingsData,
	onSelect: (any) -> ()
): Frame
	local pillChildren: { any } = {
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}

	for i = 1, #choices do
		local item = choices[i]
		table.insert(
			pillChildren,
			create("TextButton")({
				Name = string.format("Opt_%d", i),
				LayoutOrder = i,
				Size = UDim2.fromOffset(92, Theme.Touch.MinTargetPx),
				BackgroundColor3 = function()
					return if getSelected() == item.value
						then Theme.Colors.Accent
						else Theme.Colors.SurfaceHover
				end,
				BorderSizePixel = 0,
				Active = true,
				Font = Theme.Typography.HeadingFont,
				TextSize = function()
					return Theme.Typography.CaptionSize
						+ PlayerSettings.getTextSizeDelta(settings())
				end,
				TextColor3 = function()
					return if getSelected() == item.value
						then Theme.Colors.Background
						else Theme.Colors.TextPrimary
				end,
				TextWrapped = true,
				Text = item.label,
				Activated = function()
					onSelect(item.value)
				end,

				create("UIFlexItem")({
					FlexMode = Enum.UIFlexMode.Fill,
				}),
				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),
			})
		)
	end

	return create("Frame")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Colors.Background,
		BorderSizePixel = 0,

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Md),
			PaddingRight = UDim.new(0, Theme.Spacing.Md),
			PaddingTop = UDim.new(0, Theme.Spacing.Sm),
			PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextLabel")({
			Name = "Title",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = function()
				return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(settings())
			end,
			TextColor3 = Theme.Colors.TextPrimary,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = title,
		}),

		create("TextLabel")({
			Name = "Description",
			LayoutOrder = 2,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Theme.Typography.BodyFont,
			TextSize = function()
				return Theme.Typography.CaptionSize + PlayerSettings.getTextSizeDelta(settings())
			end,
			TextColor3 = function()
				return if settings().highContrastText
					then Theme.Colors.TextPrimary
					else Theme.Colors.TextSecondary
			end,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = description,
		}),

		create("Frame")({
			Name = "Choices",
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
			BackgroundTransparency = 1,
			table.unpack(pillChildren),
		}),
	})
end

local function makeBoolRow(
	name: string,
	layoutOrder: number,
	title: string,
	description: string,
	getValue: () -> boolean,
	settings: () -> PlayerSettingsData,
	onSelect: (boolean) -> ()
): Frame
	return makeChoiceRow(
		name,
		layoutOrder,
		title,
		description,
		{
			{ label = "ON", value = true },
			{ label = "OFF", value = false },
		},
		getValue,
		settings,
		function(v: any)
			onSelect(v == true)
		end
	)
end

local function makeVolumeRow(
	name: string,
	layoutOrder: number,
	title: string,
	volumeKey: string,
	mutedKey: string,
	getVolume: () -> number,
	getMuted: () -> boolean,
	settings: () -> PlayerSettingsData,
	onUpdateSetting: ({ [string]: any }) -> ()
): Frame
	return create("Frame")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Colors.Background,
		BorderSizePixel = 0,

		create("UICorner")({
			CornerRadius = Theme.Radii.Medium,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Md),
			PaddingRight = UDim.new(0, Theme.Spacing.Md),
			PaddingTop = UDim.new(0, Theme.Spacing.Sm),
			PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
		}),

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextLabel")({
			Name = "Title",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = function()
				return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(settings())
			end,
			TextColor3 = Theme.Colors.TextPrimary,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = function()
				local stateStr = if getMuted() then "MUTED" else string.format("%d%%", getVolume())
				return string.format("%s — %s", title, stateStr)
			end,
		}),

		create("Frame")({
			Name = "Controls",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Spacing.Xs),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("TextButton")({
				Name = "MinusButton",
				LayoutOrder = 1,
				Size = UDim2.fromOffset(72, Theme.Touch.MinTargetPx),
				BackgroundColor3 = Theme.Colors.SurfaceHover,
				BorderSizePixel = 0,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.BodySize,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = "-10%",
				Activated = function()
					onUpdateSetting({
						[volumeKey] = math.clamp(getVolume() - 10, 0, 100),
						[mutedKey] = false,
					})
				end,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),
			}),

			create("Frame")({
				Name = "BarTrack",
				LayoutOrder = 2,
				Size = UDim2.fromOffset(140, 14),
				BackgroundColor3 = Theme.Colors.Surface,
				BorderSizePixel = 0,

				create("UIFlexItem")({
					FlexMode = Enum.UIFlexMode.Fill,
				}),
				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),

				create("Frame")({
					Name = "BarFill",
					Size = function()
						local ratio = if getMuted() then 0 else math.clamp(getVolume() / 100, 0, 1)
						return UDim2.fromScale(ratio, 1)
					end,
					BackgroundColor3 = Theme.Colors.Accent,
					BorderSizePixel = 0,

					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),
			}),

			create("TextButton")({
				Name = "PlusButton",
				LayoutOrder = 3,
				Size = UDim2.fromOffset(72, Theme.Touch.MinTargetPx),
				BackgroundColor3 = Theme.Colors.SurfaceHover,
				BorderSizePixel = 0,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.BodySize,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = "+10%",
				Activated = function()
					onUpdateSetting({
						[volumeKey] = math.clamp(getVolume() + 10, 0, 100),
						[mutedKey] = false,
					})
				end,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),
			}),

			create("TextButton")({
				Name = "MuteButton",
				LayoutOrder = 4,
				Size = UDim2.fromOffset(82, Theme.Touch.MinTargetPx),
				BackgroundColor3 = function()
					return if getMuted() then Theme.Colors.Danger else Theme.Colors.SurfaceHover
				end,
				BorderSizePixel = 0,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.CaptionSize,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = function()
					return if getMuted() then "UNMUTE" else "MUTE"
				end,
				Activated = function()
					onUpdateSetting({
						[mutedKey] = not getMuted(),
					})
				end,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),
			}),
		}),
	})
end

local function makeTabButton(
	name: string,
	layoutOrder: number,
	label: string,
	tab: SettingsTab,
	activeTab: () -> SettingsTab,
	onSelect: (SettingsTab) -> ()
): TextButton
	return create("TextButton")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(110, Theme.Touch.MinTargetPx),
		BackgroundColor3 = function()
			return if activeTab() == tab then Theme.Colors.Accent else Theme.Colors.SurfaceHover
		end,
		BorderSizePixel = 0,
		Active = true,
		Font = Theme.Typography.HeadingFont,
		TextSize = Theme.Typography.CaptionSize,
		TextColor3 = function()
			return if activeTab() == tab then Theme.Colors.Background else Theme.Colors.TextPrimary
		end,
		TextWrapped = true,
		Text = label,
		Activated = function()
			onSelect(tab)
		end,

		create("UIFlexItem")({
			FlexMode = Enum.UIFlexMode.Fill,
		}),
		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),
	})
end

local function SettingsModal(props: SettingsModalProps): Frame
	local settings = props.settings
	local activeTabSource = Vide.source("Display" :: SettingsTab)
	local function getActiveTab(): SettingsTab
		return activeTabSource() :: SettingsTab
	end
	local function setActiveTab(nextTab: SettingsTab): ()
		activeTabSource(nextTab)
	end

	local function patch(key: string, value: any): ()
		props.onUpdateSetting({
			[key] = value,
		})
	end

	return create("Frame")({
		Name = "SettingsModalBackdrop",
		Size = UDim2.fromScale(1, 1),
		Visible = props.visible,
		Active = true,
		BackgroundColor3 = Theme.Colors.Background,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 30,

		create("Frame")({
			Name = "SettingsWindow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.94, 0.88),
			BackgroundColor3 = Theme.Colors.Surface,
			BorderSizePixel = 0,

			create("UISizeConstraint")({
				MaxSize = Vector2.new(660, 560),
			}),

			create("UICorner")({
				CornerRadius = Theme.Radii.Large,
			}),

			create("UIStroke")({
				Color = Theme.Colors.Accent,
				Thickness = 2,
			}),

			create("UIPadding")({
				PaddingLeft = UDim.new(0, Theme.Spacing.Md),
				PaddingRight = UDim.new(0, Theme.Spacing.Md),
				PaddingTop = UDim.new(0, Theme.Spacing.Md),
				PaddingBottom = UDim.new(0, Theme.Spacing.Md),
			}),

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			-- Header Row
			create("Frame")({
				Name = "Header",
				LayoutOrder = 1,
				Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
				BackgroundTransparency = 1,

				create("TextLabel")({
					Name = "Title",
					Size = UDim2.new(1, -56, 1, 0),
					BackgroundTransparency = 1,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.TitleSize,
					TextColor3 = Theme.Colors.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = "SETTINGS & ACCESSIBILITY",
				}),

				create("TextButton")({
					Name = "CloseButton",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.fromScale(1, 0.5),
					Size = UDim2.fromOffset(Theme.Touch.MinTargetPx, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.SurfaceHover,
					BorderSizePixel = 0,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.TitleSize,
					TextColor3 = Theme.Colors.TextPrimary,
					Text = "X",
					Activated = props.onClose,

					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),
			}),

			-- 4 Category Tabs
			create("Frame")({
				Name = "TabBar",
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
				BackgroundTransparency = 1,

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				makeTabButton(
					"DisplayTab",
					1,
					"DISPLAY\n& HUD",
					"Display",
					getActiveTab,
					setActiveTab
				),
				makeTabButton(
					"AccessTab",
					2,
					"ACCESS-\nIBILITY",
					"Accessibility",
					getActiveTab,
					setActiveTab
				),
				makeTabButton(
					"PerfTab",
					3,
					"PERF &\nGRAPHICS",
					"Performance",
					getActiveTab,
					setActiveTab
				),
				makeTabButton(
					"AudioTab",
					4,
					"AUDIO &\nCONTROLS",
					"AudioControls",
					getActiveTab,
					setActiveTab
				),
			}),

			-- Scrollable Content Body
			create("ScrollingFrame")({
				Name = "SettingsScroll",
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, 260),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 6,
				ScrollBarImageColor3 = Theme.Colors.Accent,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromOffset(0, 0),

				create("UIFlexItem")({
					FlexMode = Enum.UIFlexMode.Fill,
				}),

				-- TAB 1: DISPLAY & HUD
				create("Frame")({
					Name = "DisplayPage",
					Size = UDim2.new(1, -10, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Visible = function()
						return getActiveTab() == "Display"
					end,
					BackgroundTransparency = 1,

					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Vertical,
						Padding = UDim.new(0, Theme.Spacing.Sm),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),

					makeChoiceRow(
						"HudScaleRow",
						1,
						"HUD Scale",
						"Scales all HUD panels for phone, tablet, or desktop comfort.",
						{
							{ label = "Compact\n90%", value = "Compact" },
							{ label = "Standard\n100%", value = "Standard" },
							{ label = "Large\n115%", value = "Large" },
						},
						function()
							return settings().hudScale
						end,
						settings,
						function(v)
							patch("hudScale", v)
						end
					),

					makeChoiceRow(
						"StackVisualsRow",
						2,
						"Stack Visuals",
						"Choose 3D mini-trio units or a single clean model + stack badge.",
						{
							{ label = "3D Trio", value = "Trio3D" },
							{ label = "Single + Badge", value = "SingleCompact" },
						},
						function()
							return settings().stackVisuals
						end,
						settings,
						function(v)
							patch("stackVisuals", v)
						end
					),

					makeChoiceRow(
						"UnitBadgesRow",
						3,
						"Unit Overhead Badges",
						"Customize floating unit names and stack labels above tiles.",
						{
							{ label = "Name + Stack", value = "NameAndStack" },
							{ label = "Stack Only", value = "StackOnly" },
							{ label = "Off", value = "Off" },
						},
						function()
							return settings().unitBadges
						end,
						settings,
						function(v)
							patch("unitBadges", v)
						end
					),

					makeChoiceRow(
						"EnemyHpBarsRow",
						4,
						"Enemy Health Bars",
						"Control when overhead health bars appear on track enemies.",
						{
							{ label = "Always", value = "Always" },
							{ label = "Damaged", value = "DamagedOnly" },
							{ label = "Bosses", value = "BossesOnly" },
							{ label = "Off", value = "Off" },
						},
						function()
							return settings().enemyHealthBars
						end,
						settings,
						function(v)
							patch("enemyHealthBars", v)
						end
					),

					makeChoiceRow(
						"DamageNumbersRow",
						5,
						"Damage Numbers",
						"Choose which floating hit numbers appear during combat.",
						{
							{ label = "All", value = "All" },
							{ label = "Crits & Skills", value = "CritsAndSkills" },
							{ label = "Off", value = "Off" },
						},
						function()
							return settings().damageNumbers
						end,
						settings,
						function(v)
							patch("damageNumbers", v)
						end
					),

					makeChoiceRow(
						"RangeRingRow",
						6,
						"Range Ring Display",
						"Show attack range radius when selecting or dragging a unit.",
						{
							{ label = "Drag & Select", value = "DragAndSelect" },
							{ label = "Select Only", value = "OnSelect" },
							{ label = "Off", value = "Off" },
						},
						function()
							return settings().rangeRing
						end,
						settings,
						function(v)
							patch("rangeRing", v)
						end
					),

					makeChoiceRow(
						"GridContrastRow",
						7,
						"Grid Border Contrast",
						"Brighten and thicken the 6x3 tile borders for clarity.",
						{
							{ label = "Subtle", value = "Subtle" },
							{ label = "High Contrast", value = "HighContrast" },
						},
						function()
							return settings().gridContrast
						end,
						settings,
						function(v)
							patch("gridContrast", v)
						end
					),

					makeChoiceRow(
						"CoopVfxRow",
						8,
						"Co-op Teammate VFX",
						"Dim or hide teammate attack effects in 2P/4P Co-op matches.",
						{
							{ label = "Full", value = "Full" },
							{ label = "Dimmed", value = "Dimmed" },
							{ label = "Hidden", value = "Hidden" },
						},
						function()
							return settings().coopVfx
						end,
						settings,
						function(v)
							patch("coopVfx", v)
						end
					),

					makeChoiceRow(
						"BannerDensityRow",
						9,
						"Wave Clock & Banners",
						"Show full countdowns/timers or compact minimal wave headers.",
						{
							{ label = "Full", value = "Full" },
							{ label = "Compact", value = "Compact" },
						},
						function()
							return settings().bannerDensity
						end,
						settings,
						function(v)
							patch("bannerDensity", v)
						end
					),
				}),

				-- TAB 2: ACCESSIBILITY
				create("Frame")({
					Name = "AccessibilityPage",
					Size = UDim2.new(1, -10, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Visible = function()
						return getActiveTab() == "Accessibility"
					end,
					BackgroundTransparency = 1,

					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Vertical,
						Padding = UDim.new(0, Theme.Spacing.Sm),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),

					makeChoiceRow(
						"ColorblindRow",
						1,
						"Colorblind Palette",
						"Remaps unit rarity and accent hues for clear visual separation.",
						{
							{ label = "Off", value = "Off" },
							{ label = "Deutan", value = "Deuteranopia" },
							{ label = "Protan", value = "Protanopia" },
							{ label = "Tritan", value = "Tritanopia" },
						},
						function()
							return settings().colorblindMode
						end,
						settings,
						function(v)
							patch("colorblindMode", v)
						end
					),

					makeBoolRow(
						"ShapeBadgesRow",
						2,
						"Shape Badges Everywhere",
						"Pairs rarity colors and damage types with distinct text/shape tags.",
						function()
							return settings().shapeBadges
						end,
						settings,
						function(v)
							patch("shapeBadges", v)
						end
					),

					makeBoolRow(
						"HighContrastTextRow",
						3,
						"High-Contrast Text & Borders",
						"Strengthens HUD outlines and text contrast for bright outdoor play.",
						function()
							return settings().highContrastText
						end,
						settings,
						function(v)
							patch("highContrastText", v)
						end
					),

					makeChoiceRow(
						"TextSizeRow",
						4,
						"Text Size Boost",
						"Increases HUD labels, tooltips, and descriptions for readability.",
						{
							{ label = "Normal", value = "Normal" },
							{ label = "Large", value = "Large" },
						},
						function()
							return settings().textSize
						end,
						settings,
						function(v)
							patch("textSize", v)
						end
					),

					makeBoolRow(
						"ReducedMotionRow",
						5,
						"Reduced Motion & Flash",
						"Disables screen shake, alarm strobes, and bright summon flashes.",
						function()
							return settings().reducedMotion
						end,
						settings,
						function(v)
							patch("reducedMotion", v)
						end
					),

					makeBoolRow(
						"VisualAudioCuesRow",
						6,
						"Visual Audio Cues (Muted / Deaf Play)",
						"Adds explicit alert captions for Overflow Countdown, Bosses, and big rolls.",
						function()
							return settings().visualAudioCues
						end,
						settings,
						function(v)
							patch("visualAudioCues", v)
						end
					),
				}),

				-- TAB 3: PERFORMANCE & GRAPHICS
				create("Frame")({
					Name = "PerformancePage",
					Size = UDim2.new(1, -10, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Visible = function()
						return getActiveTab() == "Performance"
					end,
					BackgroundTransparency = 1,

					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Vertical,
						Padding = UDim.new(0, Theme.Spacing.Sm),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),

					makeChoiceRow(
						"PerfPresetRow",
						1,
						"One-Tap Performance Preset",
						"Applies balanced graphics defaults while letting you override any toggle below.",
						{
							{ label = "Quality", value = "Quality" },
							{ label = "Balanced", value = "Balanced" },
							{ label = "Battery\nSaver", value = "BatterySaver" },
						},
						function()
							return settings().performancePreset
						end,
						settings,
						function(v)
							props.onApplyPreset(v :: PerformancePreset)
						end
					),

					makeChoiceRow(
						"VfxDensityRow",
						2,
						"Combat VFX Density",
						"Thins or hides rapid projectile beams during heavy late-wave swarms.",
						{
							{ label = "Full", value = "Full" },
							{ label = "Reduced", value = "Reduced" },
							{ label = "Minimal", value = "Minimal" },
						},
						function()
							return settings().vfxDensity
						end,
						settings,
						function(v)
							patch("vfxDensity", v)
						end
					),

					makeBoolRow(
						"ShadowsPostFxRow",
						3,
						"Shadows & Post-Processing",
						"Disabling global shadows saves battery and improves low-end FPS.",
						function()
							return settings().shadowsAndPostFx
						end,
						settings,
						function(v)
							patch("shadowsAndPostFx", v)
						end
					),

					makeBoolRow(
						"ShowFpsPingRow",
						4,
						"Show FPS / Ping Overlay",
						"Displays a compact live frame-rate and network ping badge.",
						function()
							return settings().showFpsPing
						end,
						settings,
						function(v)
							patch("showFpsPing", v)
						end
					),
				}),

				-- TAB 4: AUDIO & CONTROLS
				create("Frame")({
					Name = "AudioControlsPage",
					Size = UDim2.new(1, -10, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Visible = function()
						return getActiveTab() == "AudioControls"
					end,
					BackgroundTransparency = 1,

					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Vertical,
						Padding = UDim.new(0, Theme.Spacing.Sm),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),

					makeVolumeRow(
						"MasterVolRow",
						1,
						"Master Volume",
						"masterVolume",
						"masterMuted",
						function()
							return settings().masterVolume
						end,
						function()
							return settings().masterMuted
						end,
						settings,
						props.onUpdateSetting
					),

					makeVolumeRow(
						"MusicVolRow",
						2,
						"Music Volume",
						"musicVolume",
						"musicMuted",
						function()
							return settings().musicVolume
						end,
						function()
							return settings().musicMuted
						end,
						settings,
						props.onUpdateSetting
					),

					makeVolumeRow(
						"CombatSfxRow",
						3,
						"Combat SFX",
						"combatSfxVolume",
						"combatSfxMuted",
						function()
							return settings().combatSfxVolume
						end,
						function()
							return settings().combatSfxMuted
						end,
						settings,
						props.onUpdateSetting
					),

					makeVolumeRow(
						"UiSfxRow",
						4,
						"UI & Roll SFX",
						"uiSfxVolume",
						"uiSfxMuted",
						function()
							return settings().uiSfxVolume
						end,
						function()
							return settings().uiSfxMuted
						end,
						settings,
						props.onUpdateSetting
					),

					makeVolumeRow(
						"AlertSfxRow",
						5,
						"Boss & Alert Cues",
						"alertSfxVolume",
						"alertSfxMuted",
						function()
							return settings().alertSfxVolume
						end,
						function()
							return settings().alertSfxMuted
						end,
						settings,
						props.onUpdateSetting
					),

					makeChoiceRow(
						"SafeSellRow",
						6,
						"Safe-Sell Guard",
						"Requires a second tap before selling protected rare units.",
						{
							{ label = "Off", value = "Off" },
							{ label = "Leg & Champ", value = "LegendaryAndChampion" },
							{ label = "Epic+", value = "EpicPlus" },
						},
						function()
							return settings().safeSellGuard
						end,
						settings,
						function(v)
							patch("safeSellGuard", v)
						end
					),

					makeBoolRow(
						"ConfirmPeelRow",
						7,
						"Confirm Legendary Peel-Reroll",
						"Asks for a second tap before rerolling a Legendary recipe unit.",
						function()
							return settings().confirmLegendaryPeel
						end,
						settings,
						function(v)
							patch("confirmLegendaryPeel", v)
						end
					),

					makeChoiceRow(
						"TooltipsRow",
						8,
						"Tap-to-Explain Keywords",
						"Choose how inline Field Manual keyword popovers open.",
						{
							{ label = "Tap", value = "Tap" },
							{ label = "Hold", value = "Hold" },
							{ label = "Off", value = "Off" },
						},
						function()
							return settings().keywordTooltips
						end,
						settings,
						function(v)
							patch("keywordTooltips", v)
						end
					),

					makeChoiceRow(
						"HapticsRow",
						9,
						"Mobile Haptics",
						"Tactile vibration feedback on mobile devices.",
						{
							{ label = "On", value = "On" },
							{ label = "Boss & Merge", value = "BossAndMerge" },
							{ label = "Off", value = "Off" },
						},
						function()
							return settings().mobileHaptics
						end,
						settings,
						function(v)
							patch("mobileHaptics", v)
						end
					),

					makeBoolRow(
						"Default2xRow",
						10,
						"Default 2x Speed",
						"Auto-enables 2x Speed at match start when you have 2x access.",
						function()
							return settings().defaultDoubleSpeed
						end,
						settings,
						function(v)
							patch("defaultDoubleSpeed", v)
						end
					),

					makeChoiceRow(
						"DragSnapRow",
						11,
						"Drag Snap Assist",
						"Magnetic mode snaps slightly off-center mobile drops to the nearest tile.",
						{
							{ label = "Standard", value = "Standard" },
							{ label = "Magnetic", value = "Magnetic" },
						},
						function()
							return settings().dragSnapAssist
						end,
						settings,
						function(v)
							patch("dragSnapAssist", v)
						end
					),
				}),
			}),

			-- Footer Controls (Reset Tab | Reset All | Done)
			create("Frame")({
				Name = "Footer",
				LayoutOrder = 4,
				Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
				BackgroundTransparency = 1,

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, Theme.Spacing.Sm),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				create("TextButton")({
					Name = "ResetTabButton",
					LayoutOrder = 1,
					Size = UDim2.fromOffset(130, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.SurfaceHover,
					BorderSizePixel = 0,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.CaptionSize,
					TextColor3 = Theme.Colors.TextPrimary,
					Text = "RESET TAB",
					Activated = function()
						props.onResetTab(getActiveTab())
					end,

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),

				create("TextButton")({
					Name = "ResetAllButton",
					LayoutOrder = 2,
					Size = UDim2.fromOffset(130, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.SurfaceHover,
					BorderSizePixel = 0,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.CaptionSize,
					TextColor3 = Theme.Colors.Warning,
					Text = "RESET ALL",
					Activated = props.onResetAll,

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),

				create("TextButton")({
					Name = "DoneButton",
					LayoutOrder = 3,
					Size = UDim2.fromOffset(140, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.Accent,
					BorderSizePixel = 0,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.BodySize,
					TextColor3 = Theme.Colors.Background,
					Text = "DONE",
					Activated = props.onClose,

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),
			}),
		}),
	})
end

return SettingsModal
