--!strict
--#selene: allow(mixed_table)
-- Collapsible top-left live Combat Telemetry / Battle Stats drawer with window toggles,
-- 4-role metric tabs, normalized share bars, optional Co-op scope switcher, and Sandbox reset.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local CombatTelemetry = require("@game/ReplicatedStorage/Shared/Modules/CombatTelemetry")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")

type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type TelemetryBoardScope = MatchTypes.TelemetryBoardScope
type TelemetryEntryView = MatchTypes.TelemetryEntryView
type TelemetryRoleTab = MatchTypes.TelemetryRoleTab
type TelemetrySnapshotView = MatchTypes.TelemetrySnapshotView
type TelemetryWindowId = MatchTypes.TelemetryWindowId

export type BattleStatsDrawerProps = {
	telemetry: () -> TelemetrySnapshotView,
	settings: () -> PlayerSettingsData,
	isOpen: () -> boolean,
	onToggleOpen: () -> (),
	onSelectWindow: (windowId: TelemetryWindowId, scope: TelemetryBoardScope) -> (),
	isSandbox: (() -> boolean)?,
	onReset: (() -> ())?,
	isCoop: (() -> boolean)?,
}

local DRAWER_ZINDEX = 15
local DRAWER_TOP_Y = 136
local TOGGLE_WIDTH_PX = 128
local SEGMENT_MIN_WIDTH_PX = 58
local PANEL_WIDTH_SCALE = 0.32
local PANEL_MIN_WIDTH_PX = 256
local PANEL_MAX_WIDTH_PX = 308
local PANEL_MAX_HEIGHT_PX = 304
local SCROLL_HEIGHT_PX = 148
local ROW_HEIGHT_PX = 36
local SHARE_FILL_TRANSPARENCY = 0.78
local SCROLLBAR_THICKNESS = 4
local SUMMARY_ROW_HEIGHT_PX = 20
local EMPTY_NOTICE_HEIGHT_PX = 28
local MAX_VISIBLE_ROWS = 12

local EMPTY_SNAPSHOT: TelemetrySnapshotView =
	table.freeze(CombatTelemetry.createEmptySnapshot("FullMatch", "Mine"))
local EMPTY_ENTRIES: { TelemetryEntryView } = table.freeze({}) :: { TelemetryEntryView }

local WINDOW_OPTIONS: { { id: TelemetryWindowId, label: string } } = table.freeze({
	{ id = "CurrentWave" :: TelemetryWindowId, label = "WAVE" },
	{ id = "CurrentBoss" :: TelemetryWindowId, label = "BOSS" },
	{ id = "FullMatch" :: TelemetryWindowId, label = "MATCH" },
})

local ROLE_OPTIONS: { { id: TelemetryRoleTab, label: string } } = table.freeze({
	{ id = "Damage" :: TelemetryRoleTab, label = "DMG" },
	{ id = "BossShield" :: TelemetryRoleTab, label = "BOSS" },
	{ id = "SupportControl" :: TelemetryRoleTab, label = "SUP" },
	{ id = "EconomyUtility" :: TelemetryRoleTab, label = "ECO" },
})

local SCOPE_OPTIONS: { { id: TelemetryBoardScope, label: string } } = table.freeze({
	{ id = "Mine" :: TelemetryBoardScope, label = "MINE" },
	{ id = "Teammate" :: TelemetryBoardScope, label = "ALLY" },
	{ id = "Combined" :: TelemetryBoardScope, label = "TEAM" },
})

local create = Vide.create

local function makeSmallSegmentButton(
	name: string,
	layoutOrder: number,
	label: string,
	isActive: () -> boolean,
	onClick: () -> (),
	settings: () -> PlayerSettingsData
): TextButton
	return create("TextButton")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(SEGMENT_MIN_WIDTH_PX, Theme.Touch.MinTargetPx),
		BackgroundColor3 = function()
			return if isActive() then Theme.Colors.Accent else Theme.Colors.Background
		end,
		BorderSizePixel = 0,
		Active = true,
		Font = Theme.Typography.HeadingFont,
		TextSize = function()
			return Theme.Typography.CaptionSize + PlayerSettings.getTextSizeDelta(settings())
		end,
		TextColor3 = function()
			return if isActive() then Theme.Colors.Background else Theme.Colors.TextPrimary
		end,
		Text = label,
		Activated = onClick,

		create("UIFlexItem")({
			FlexMode = Enum.UIFlexMode.Fill,
		}),
		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),
	})
end

local function BattleStatsDrawer(props: BattleStatsDrawerProps): Frame
	local activeWindow = HudHelpers.createWindowSource("FullMatch")
	local activeRole = HudHelpers.createRoleSource("Damage")
	local activeScope = HudHelpers.createScopeSource("Mine")

	local effectiveSnapshot = Vide.derive(function(): TelemetrySnapshotView
		if not props.isOpen() then
			return EMPTY_SNAPSHOT
		end
		return props.telemetry()
	end)

	local sortedEntries = Vide.derive(function(): { TelemetryEntryView }
		if not props.isOpen() then
			return EMPTY_ENTRIES
		end
		return CombatTelemetry.sortEntriesForRole(effectiveSnapshot().entries, activeRole())
	end)

	local totalRoleValue = Vide.derive(function(): number
		if not props.isOpen() then
			return 0
		end
		local list = sortedEntries()
		local role: TelemetryRoleTab = activeRole()
		local sum = 0
		for i = 1, #list do
			sum += math.max(0, CombatTelemetry.getRoleMetricValue(list[i], role))
		end
		return sum
	end)

	return create("Frame")({
		Name = "BattleStatsDrawer",
		Position = UDim2.fromOffset(Theme.Spacing.Sm, DRAWER_TOP_Y),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		ZIndex = DRAWER_ZINDEX,

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("TextButton")({
			Name = "ToggleButton",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(TOGGLE_WIDTH_PX, Theme.Touch.MinTargetPx),
			BackgroundColor3 = function()
				return if props.isOpen() then Theme.Colors.Accent else Theme.Colors.Surface
			end,
			BorderSizePixel = 0,
			Active = true,
			Font = Theme.Typography.HeadingFont,
			TextSize = function()
				return Theme.Typography.CaptionSize
					+ PlayerSettings.getTextSizeDelta(props.settings())
			end,
			TextColor3 = function()
				return if props.isOpen() then Theme.Colors.Background else Theme.Colors.TextPrimary
			end,
			Text = function()
				return if props.isOpen() then "STATS [-]" else "STATS [+]"
			end,
			Activated = props.onToggleOpen,

			create("UICorner")({
				CornerRadius = Theme.Radii.Small,
			}),
			create("UIStroke")({
				Color = Theme.Colors.Border,
				Thickness = 1,
			}),
		}),

		Vide.show(props.isOpen, function()
			local windowButtons: { Instance } = {
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Left,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			}
			for i = 1, #WINDOW_OPTIONS do
				local opt = WINDOW_OPTIONS[i]
				table.insert(
					windowButtons,
					makeSmallSegmentButton("Window_" .. opt.id, i, opt.label, function()
						return activeWindow() == opt.id
					end, function()
						activeWindow(opt.id)
						props.onSelectWindow(opt.id, activeScope())
					end, props.settings)
				)
			end
			if props.onReset ~= nil then
				table.insert(
					windowButtons,
					create("TextButton")({
						Name = "Window_Reset",
						LayoutOrder = #WINDOW_OPTIONS + 1,
						Size = UDim2.fromOffset(SEGMENT_MIN_WIDTH_PX, Theme.Touch.MinTargetPx),
						Visible = function()
							return props.isSandbox ~= nil and props.isSandbox()
						end,
						BackgroundColor3 = Theme.Colors.SurfaceHover,
						BorderSizePixel = 0,
						Active = true,
						Font = Theme.Typography.HeadingFont,
						TextSize = function()
							return Theme.Typography.CaptionSize
								+ PlayerSettings.getTextSizeDelta(props.settings())
						end,
						TextColor3 = Theme.Colors.Warning,
						Text = "RST",
						Activated = function()
							if props.onReset ~= nil then
								props.onReset()
							end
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

			local scopeButtons: { Instance } = {
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Left,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			}
			for i = 1, #SCOPE_OPTIONS do
				local opt = SCOPE_OPTIONS[i]
				table.insert(
					scopeButtons,
					makeSmallSegmentButton("Scope_" .. opt.id, i, opt.label, function()
						return activeScope() == opt.id
					end, function()
						activeScope(opt.id)
						props.onSelectWindow(activeWindow(), opt.id)
					end, props.settings)
				)
			end

			local roleButtons: { Instance } = {
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Left,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			}
			for i = 1, #ROLE_OPTIONS do
				local opt = ROLE_OPTIONS[i]
				table.insert(
					roleButtons,
					makeSmallSegmentButton("Role_" .. opt.id, i, opt.label, function()
						return activeRole() == opt.id
					end, function()
						activeRole(opt.id)
					end, props.settings)
				)
			end

			local rowNodes: { Instance } = {
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Vertical,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Top,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				create("TextLabel")({
					Name = "EmptyNotice",
					LayoutOrder = 0,
					Size = UDim2.new(1, 0, 0, EMPTY_NOTICE_HEIGHT_PX),
					Visible = function()
						return #sortedEntries() == 0
					end,
					BackgroundTransparency = 1,
					Font = Theme.Typography.BodyFont,
					TextSize = function()
						return Theme.Typography.CaptionSize
							+ PlayerSettings.getTextSizeDelta(props.settings())
					end,
					TextColor3 = function()
						return HudHelpers.getMutedTextColor(props.settings())
					end,
					Text = "No combat telemetry recorded yet in this window.",
				}),
			}

			for rank = 1, MAX_VISIBLE_ROWS do
				local function getEntry(): TelemetryEntryView?
					return sortedEntries()[rank]
				end

				local function getShareRatio(): number
					local entry = getEntry()
					if entry == nil then
						return 0
					end
					local role: TelemetryRoleTab = activeRole()
					if role == "Damage" then
						return math.clamp(entry.damageSharePct / 100, 0, 1)
					end
					local denom = totalRoleValue()
					if denom <= 0 then
						return 0
					end
					return math.clamp(
						math.max(0, CombatTelemetry.getRoleMetricValue(entry, role)) / denom,
						0,
						1
					)
				end

				local function getAccentColor(): Color3
					local entry = getEntry()
					if entry == nil then
						return Theme.Colors.Accent
					end
					return HudHelpers.getTelemetrySourceAccent(entry.sourceId, props.settings())
				end

				table.insert(
					rowNodes,
					create("Frame")({
						Name = string.format("TelemetryRow_%d", rank),
						LayoutOrder = rank,
						Size = UDim2.new(1, 0, 0, ROW_HEIGHT_PX),
						Visible = function()
							return getEntry() ~= nil
						end,
						BackgroundColor3 = Theme.Colors.Background,
						BorderSizePixel = 0,

						create("UICorner")({
							CornerRadius = Theme.Radii.Small,
						}),

						create("Frame")({
							Name = "ShareFill",
							Size = function()
								return UDim2.fromScale(getShareRatio(), 1)
							end,
							BackgroundColor3 = getAccentColor,
							BackgroundTransparency = SHARE_FILL_TRANSPARENCY,
							BorderSizePixel = 0,
							ZIndex = 1,

							create("UICorner")({
								CornerRadius = Theme.Radii.Small,
							}),
						}),

						create("UIPadding")({
							PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
							PaddingRight = UDim.new(0, Theme.Spacing.Sm),
						}),

						create("TextLabel")({
							Name = "SourceName",
							Size = UDim2.fromScale(0.44, 1),
							BackgroundTransparency = 1,
							ZIndex = 2,
							Font = Theme.Typography.HeadingFont,
							TextSize = function()
								return Theme.Typography.CaptionSize
									+ PlayerSettings.getTextSizeDelta(props.settings())
							end,
							TextColor3 = getAccentColor,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Enum.TextTruncate.AtEnd,
							Text = function()
								local entry = getEntry()
								if entry == nil then
									return ""
								end
								return HudHelpers.formatTelemetrySourceLabel(
									entry.sourceId,
									props.settings()
								)
							end,
						}),

						create("TextLabel")({
							Name = "MetricText",
							Position = UDim2.fromScale(0.44, 0),
							Size = UDim2.fromScale(0.56, 1),
							BackgroundTransparency = 1,
							ZIndex = 2,
							Font = Theme.Typography.MonoFont,
							TextSize = function()
								return Theme.Typography.CaptionSize
									+ PlayerSettings.getTextSizeDelta(props.settings())
							end,
							TextColor3 = Theme.Colors.TextPrimary,
							TextXAlignment = Enum.TextXAlignment.Right,
							Text = function()
								local entry = getEntry()
								if entry == nil then
									return ""
								end
								return HudHelpers.formatTelemetryEntryValue(
									entry,
									activeRole(),
									getShareRatio()
								)
							end,
						}),
					})
				)
			end

			return create("Frame")({
				Name = "DrawerPanel",
				LayoutOrder = 2,
				Size = UDim2.fromScale(PANEL_WIDTH_SCALE, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Active = true,
				BackgroundColor3 = Theme.Colors.Surface,
				BorderSizePixel = 0,

				create("UISizeConstraint")({
					MinSize = Vector2.new(PANEL_MIN_WIDTH_PX, 0),
					MaxSize = Vector2.new(PANEL_MAX_WIDTH_PX, PANEL_MAX_HEIGHT_PX),
				}),
				create("UICorner")({
					CornerRadius = Theme.Radii.Medium,
				}),
				create("UIStroke")({
					Color = Theme.Colors.Border,
					Thickness = 1,
				}),
				create("UIPadding")({
					PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
					PaddingRight = UDim.new(0, Theme.Spacing.Sm),
					PaddingTop = UDim.new(0, Theme.Spacing.Sm),
					PaddingBottom = UDim.new(0, Theme.Spacing.Sm),
				}),
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Vertical,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Top,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				create("Frame")({
					Name = "WindowBar",
					LayoutOrder = 1,
					Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
					BackgroundTransparency = 1,
					table.unpack(windowButtons),
				}),

				create("Frame")({
					Name = "ScopeBar",
					LayoutOrder = 2,
					Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
					Visible = function()
						return props.isCoop ~= nil and props.isCoop()
					end,
					BackgroundTransparency = 1,
					table.unpack(scopeButtons),
				}),

				create("Frame")({
					Name = "RoleBar",
					LayoutOrder = 3,
					Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
					BackgroundTransparency = 1,
					table.unpack(roleButtons),
				}),

				create("TextLabel")({
					Name = "SummaryHeader",
					LayoutOrder = 4,
					Size = UDim2.new(1, 0, 0, SUMMARY_ROW_HEIGHT_PX),
					BackgroundTransparency = 1,
					Font = Theme.Typography.MonoFont,
					TextSize = function()
						return Theme.Typography.CaptionSize
							+ PlayerSettings.getTextSizeDelta(props.settings())
					end,
					TextColor3 = function()
						return HudHelpers.getMutedTextColor(props.settings())
					end,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = function()
						local snap = effectiveSnapshot()
						local count = #sortedEntries()
						return string.format(
							"Time: %.1fs | Total: %s | Sources: %d",
							snap.elapsedSeconds,
							HudHelpers.formatCompactNumber(snap.totalDamage),
							count
						)
					end,
				}),

				create("ScrollingFrame")({
					Name = "EntriesScroll",
					LayoutOrder = 5,
					Size = UDim2.new(1, 0, 0, SCROLL_HEIGHT_PX),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ScrollBarThickness = SCROLLBAR_THICKNESS,
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					CanvasSize = UDim2.fromOffset(0, 0),
					table.unpack(rowNodes),
				}),
			})
		end),
	})
end

return BattleStatsDrawer
