--!strict
--#selene: allow(mixed_table)
-- Unified End-of-Match overlay for Wave-50 Victory and Defeat states:
-- displays outcome reason, run stats, itemized rewards (with 2x badge), Match Report tab stub,
-- and Play Again / Return to HQ actions.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local CombatTelemetry = require("@game/ReplicatedStorage/Shared/Modules/CombatTelemetry")
local MatchRewards = require("@game/ReplicatedStorage/Shared/Modules/MatchRewards")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local HudHelpers = require("./HudHelpers")

type MatchView = MatchViewCodec.MatchView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type TelemetryEntryView = MatchTypes.TelemetryEntryView
type TelemetryRoleTab = MatchTypes.TelemetryRoleTab
type TelemetrySnapshotView = MatchTypes.TelemetrySnapshotView

export type MatchEndOverlayProps = {
	matchState: () -> MatchView,
	settings: () -> PlayerSettingsData,
	telemetry: (() -> TelemetrySnapshotView)?,
	doubleRewards: (() -> boolean)?,
	onRestart: () -> (),
	onReturnToHq: (() -> ())?,
}

local create = Vide.create

local function makeMetricRow(
	name: string,
	layoutOrder: number,
	label: string,
	valueText: () -> string,
	valueColor: Color3,
	settings: () -> PlayerSettingsData
): Frame
	return create("Frame")({
		Name = name,
		LayoutOrder = layoutOrder,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Theme.Colors.Background,
		BorderSizePixel = 0,

		create("UICorner")({
			CornerRadius = Theme.Radii.Small,
		}),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Spacing.Md),
			PaddingRight = UDim.new(0, Theme.Spacing.Md),
		}),

		create("TextLabel")({
			Name = "Label",
			Size = UDim2.fromScale(0.6, 1),
			BackgroundTransparency = 1,
			Font = Theme.Typography.BodyFont,
			TextSize = function()
				return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(settings())
			end,
			TextColor3 = Theme.Colors.TextSecondary,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = label,
		}),

		create("TextLabel")({
			Name = "Value",
			Position = UDim2.fromScale(0.6, 0),
			Size = UDim2.fromScale(0.4, 1),
			BackgroundTransparency = 1,
			Font = Theme.Typography.HeadingFont,
			TextSize = function()
				return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(settings())
			end,
			TextColor3 = valueColor,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = valueText,
		}),
	})
end

local INACTIVE_REWARDS = table.freeze(MatchRewards.calculateRewards("Active", 1, false))
local INACTIVE_BOARD_SUMMARY: HudHelpers.BoardSummary = table.freeze({
	totalUnits = 0,
	occupiedTiles = 0,
	highestRarity = "None",
	totalUpgradeLevels = 0,
})

local function MatchEndOverlay(props: MatchEndOverlayProps): Frame
	local matchState = props.matchState
	local settings = props.settings
	local activeTab = Vide.source("Rewards" :: "Rewards" | "Report")

	local getRewards = Vide.derive(function(): MatchRewards.MatchRewardBreakdown
		local s = matchState()
		if s.status ~= "Won" and s.status ~= "Lost" then
			return INACTIVE_REWARDS
		end
		local isDouble = if props.doubleRewards ~= nil then props.doubleRewards() else false
		return MatchRewards.calculateRewards(s.status, s.wave, isDouble)
	end)

	local boardSummary = Vide.derive(function(): HudHelpers.BoardSummary
		local s = matchState()
		if s.status ~= "Won" and s.status ~= "Lost" then
			return INACTIVE_BOARD_SUMMARY
		end
		return HudHelpers.summarizeBoard(s)
	end)

	local function isVictory(): boolean
		return matchState().status == "Won"
	end

	return create("Frame")({
		Name = "MatchEndOverlay",
		Size = UDim2.fromScale(1, 1),
		Visible = function()
			local status = matchState().status
			return status == "Won" or status == "Lost"
		end,
		Active = true,
		BackgroundColor3 = Theme.Colors.Background,
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		ZIndex = 20,

		create("Frame")({
			Name = "Card",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.92, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Theme.Colors.Surface,
			BorderSizePixel = 0,

			create("UISizeConstraint")({
				MaxSize = Vector2.new(480, 560),
			}),

			create("UICorner")({
				CornerRadius = Theme.Radii.Large,
			}),

			create("UIStroke")({
				Color = function()
					return if isVictory() then Theme.Colors.Success else Theme.Colors.Danger
				end,
				Thickness = 2,
			}),

			create("UIPadding")({
				PaddingLeft = UDim.new(0, Theme.Spacing.Lg),
				PaddingRight = UDim.new(0, Theme.Spacing.Lg),
				PaddingTop = UDim.new(0, Theme.Spacing.Lg),
				PaddingBottom = UDim.new(0, Theme.Spacing.Lg),
			}),

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("TextLabel")({
				Name = "Headline",
				LayoutOrder = 1,
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundTransparency = 1,
				Font = Theme.Typography.HeadingFont,
				TextSize = 26,
				TextColor3 = function()
					return if isVictory() then Theme.Colors.Success else Theme.Colors.Danger
				end,
				Text = function()
					local s = matchState()
					return MatchRewards.getEndReasonHeadline(s.status, s.endReason)
				end,
			}),

			create("TextLabel")({
				Name = "Subtitle",
				LayoutOrder = 2,
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				Font = Theme.Typography.BodyFont,
				TextSize = function()
					return Theme.Typography.BodySize + PlayerSettings.getTextSizeDelta(settings())
				end,
				TextColor3 = Theme.Colors.TextPrimary,
				Text = function()
					local s = matchState()
					return MatchRewards.getEndReasonSubtitle(s.status, s.endReason)
				end,
			}),

			create("TextLabel")({
				Name = "RunSummary",
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, 24),
				BackgroundTransparency = 1,
				Font = Theme.Typography.MonoFont,
				TextSize = Theme.Typography.BodySize,
				TextColor3 = Theme.Colors.Accent,
				Text = function()
					local s = matchState()
					return string.format(
						"Wave %d / %d  |  Time %s  |  Mobs %d/%d",
						s.wave,
						s.maxWaves,
						MatchRewards.formatDuration(s.elapsedSeconds),
						s.aliveMobs,
						s.mobCap
					)
				end,
			}),

			-- Tab Switcher (Rewards | Match Report)
			create("Frame")({
				Name = "TabBar",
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
					Name = "RewardsTabButton",
					LayoutOrder = 1,
					Size = UDim2.fromOffset(180, Theme.Touch.MinTargetPx),
					BackgroundColor3 = function()
						return if activeTab() == "Rewards"
							then Theme.Colors.Accent
							else Theme.Colors.SurfaceHover
					end,
					BorderSizePixel = 0,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.BodySize,
					TextColor3 = function()
						return if activeTab() == "Rewards"
							then Theme.Colors.Background
							else Theme.Colors.TextPrimary
					end,
					Text = "REWARDS",
					Activated = function()
						activeTab("Rewards")
					end,

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),

				create("TextButton")({
					Name = "ReportTabButton",
					LayoutOrder = 2,
					Size = UDim2.fromOffset(180, Theme.Touch.MinTargetPx),
					BackgroundColor3 = function()
						return if activeTab() == "Report"
							then Theme.Colors.Accent
							else Theme.Colors.SurfaceHover
					end,
					BorderSizePixel = 0,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.BodySize,
					TextColor3 = function()
						return if activeTab() == "Report"
							then Theme.Colors.Background
							else Theme.Colors.TextPrimary
					end,
					Text = "MATCH REPORT",
					Activated = function()
						activeTab("Report")
					end,

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),
			}),

			-- Rewards Tab Body
			create("Frame")({
				Name = "RewardsBody",
				LayoutOrder = 5,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Visible = function()
					return activeTab() == "Rewards"
				end,
				BackgroundTransparency = 1,

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Vertical,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Top,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				create("TextLabel")({
					Name = "RewardBanner",
					LayoutOrder = 1,
					Size = UDim2.new(1, 0, 0, 26),
					BackgroundColor3 = Theme.Colors.Background,
					BorderSizePixel = 0,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.CaptionSize,
					TextColor3 = function()
						local r = getRewards()
						if not r.eligible then
							return Theme.Colors.TextSecondary
						end
						return if r.multiplier > 1
							then Theme.Colors.Warning
							else Theme.Colors.Success
					end,
					Text = function()
						local r = getRewards()
						if not r.eligible then
							return string.format(
								"Clear Wave %d+ to earn match rewards",
								MatchRewards.MIN_REWARD_WAVE
							)
						end
						local multTag = if r.multiplier > 1 then "  [2x REWARDS ACTIVE]" else ""
						return string.format(
							"Chapter Milestones: %d / 4%s",
							r.milestonesHit,
							multTag
						)
					end,

					create("UICorner")({
						CornerRadius = Theme.Radii.Small,
					}),
				}),

				makeMetricRow("LobbyGoldRow", 2, "Lobby Gold", function()
					return string.format("+%d", getRewards().lobbyGold)
				end, Theme.Colors.Warning, settings),

				makeMetricRow("ScrollsRow", 3, "Recruitment Scrolls", function()
					return string.format("+%d", getRewards().scrolls)
				end, Theme.Colors.Accent, settings),

				makeMetricRow("CharmDustRow", 4, "Charm Dust", function()
					return string.format("+%d", getRewards().charmDust)
				end, Theme.Colors.Success, settings),

				makeMetricRow("ProfileXpRow", 5, "Profile / Class XP", function()
					return string.format("+%d", getRewards().profileXp)
				end, Theme.Colors.TextPrimary, settings),
			}),

			-- Match Report Tab (Full-Match 4-Role Combat Telemetry)
			create("Frame")({
				Name = "ReportBody",
				LayoutOrder = 6,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Visible = function()
					return activeTab() == "Report"
				end,
				BackgroundTransparency = 1,

				Vide.show(function()
					return activeTab() == "Report"
				end, function()
					local activeRole = HudHelpers.createRoleSource("Damage")
					local EMPTY_SNAPSHOT: TelemetrySnapshotView =
						table.freeze(CombatTelemetry.createEmptySnapshot("FullMatch", "Mine"))
					local EMPTY_ENTRIES: { TelemetryEntryView } =
						table.freeze({}) :: { TelemetryEntryView }
					local ROLE_TABS: { { id: TelemetryRoleTab, label: string } } = table.freeze({
						{ id = "Damage" :: TelemetryRoleTab, label = "DMG" },
						{ id = "BossShield" :: TelemetryRoleTab, label = "BOSS" },
						{ id = "SupportControl" :: TelemetryRoleTab, label = "SUP" },
						{ id = "EconomyUtility" :: TelemetryRoleTab, label = "ECO" },
					})
					local MAX_REPORT_ROWS = 12
					local REPORT_ROLE_MIN_WIDTH_PX = 72
					local REPORT_SUMMARY_HEIGHT_PX = 22
					local REPORT_EMPTY_HEIGHT_PX = 28
					local REPORT_ROW_HEIGHT_PX = 34
					local REPORT_SCROLL_HEIGHT_PX = 176
					local REPORT_SHARE_TRANSPARENCY = 0.78
					local REPORT_SCROLLBAR_THICKNESS = 4

					local getSnapshot = Vide.derive(function(): TelemetrySnapshotView
						if props.telemetry == nil then
							return EMPTY_SNAPSHOT
						end
						return props.telemetry()
					end)

					local sortedEntries = Vide.derive(function(): { TelemetryEntryView }
						local snap = getSnapshot()
						if #snap.entries == 0 then
							return EMPTY_ENTRIES
						end
						return CombatTelemetry.sortEntriesForRole(snap.entries, activeRole())
					end)

					local totalRoleValue = Vide.derive(function(): number
						local list = sortedEntries()
						local role: TelemetryRoleTab = activeRole()
						local sum = 0
						for i = 1, #list do
							sum += math.max(0, CombatTelemetry.getRoleMetricValue(list[i], role))
						end
						return sum
					end)

					local roleButtons: { Instance } = {
						create("UIListLayout")({
							FillDirection = Enum.FillDirection.Horizontal,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							VerticalAlignment = Enum.VerticalAlignment.Center,
							Padding = UDim.new(0, Theme.Spacing.Xs),
							SortOrder = Enum.SortOrder.LayoutOrder,
						}),
					}
					for i = 1, #ROLE_TABS do
						local tab = ROLE_TABS[i]
						table.insert(
							roleButtons,
							create("TextButton")({
								Name = "ReportRole_" .. tab.id,
								LayoutOrder = i,
								Size = UDim2.fromOffset(
									REPORT_ROLE_MIN_WIDTH_PX,
									Theme.Touch.MinTargetPx
								),
								BackgroundColor3 = function()
									return if activeRole() == tab.id
										then Theme.Colors.Accent
										else Theme.Colors.Background
								end,
								BorderSizePixel = 0,
								Font = Theme.Typography.HeadingFont,
								TextSize = function()
									return Theme.Typography.CaptionSize
										+ PlayerSettings.getTextSizeDelta(settings())
								end,
								TextColor3 = function()
									return if activeRole() == tab.id
										then Theme.Colors.Background
										else Theme.Colors.TextPrimary
								end,
								Text = tab.label,
								Activated = function()
									activeRole(tab.id)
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

					local rowNodes: { Instance } = {
						create("UIListLayout")({
							FillDirection = Enum.FillDirection.Vertical,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							VerticalAlignment = Enum.VerticalAlignment.Top,
							Padding = UDim.new(0, Theme.Spacing.Xs),
							SortOrder = Enum.SortOrder.LayoutOrder,
						}),

						create("TextLabel")({
							Name = "EmptyReportNotice",
							LayoutOrder = 0,
							Size = UDim2.new(1, 0, 0, REPORT_EMPTY_HEIGHT_PX),
							Visible = function()
								return #sortedEntries() == 0
							end,
							BackgroundTransparency = 1,
							Font = Theme.Typography.BodyFont,
							TextSize = function()
								return Theme.Typography.CaptionSize
									+ PlayerSettings.getTextSizeDelta(settings())
							end,
							TextColor3 = function()
								return HudHelpers.getMutedTextColor(settings())
							end,
							Text = "No combat telemetry recorded during this run.",
						}),
					}

					for rank = 1, MAX_REPORT_ROWS do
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
							return HudHelpers.getTelemetrySourceAccent(entry.sourceId, settings())
						end

						table.insert(
							rowNodes,
							create("Frame")({
								Name = string.format("ReportRow_%d", rank),
								LayoutOrder = rank,
								Size = UDim2.new(1, 0, 0, REPORT_ROW_HEIGHT_PX),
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
									BackgroundTransparency = REPORT_SHARE_TRANSPARENCY,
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
									Name = "SourceLabel",
									Size = UDim2.fromScale(0.45, 1),
									BackgroundTransparency = 1,
									ZIndex = 2,
									Font = Theme.Typography.HeadingFont,
									TextSize = function()
										return Theme.Typography.CaptionSize
											+ PlayerSettings.getTextSizeDelta(settings())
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
											settings()
										)
									end,
								}),

								create("TextLabel")({
									Name = "ValueLabel",
									Position = UDim2.fromScale(0.45, 0),
									Size = UDim2.fromScale(0.55, 1),
									BackgroundTransparency = 1,
									ZIndex = 2,
									Font = Theme.Typography.MonoFont,
									TextSize = function()
										return Theme.Typography.CaptionSize
											+ PlayerSettings.getTextSizeDelta(settings())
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
						Name = "ReportContent",
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						BackgroundTransparency = 1,

						create("UIListLayout")({
							FillDirection = Enum.FillDirection.Vertical,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							VerticalAlignment = Enum.VerticalAlignment.Top,
							Padding = UDim.new(0, Theme.Spacing.Xs),
							SortOrder = Enum.SortOrder.LayoutOrder,
						}),

						create("TextLabel")({
							Name = "BoardCompactSummary",
							LayoutOrder = 1,
							Size = UDim2.new(1, 0, 0, REPORT_SUMMARY_HEIGHT_PX),
							BackgroundTransparency = 1,
							Font = Theme.Typography.MonoFont,
							TextSize = function()
								return Theme.Typography.CaptionSize
									+ PlayerSettings.getTextSizeDelta(settings())
							end,
							TextColor3 = function()
								return HudHelpers.getMutedTextColor(settings())
							end,
							Text = function()
								local summary = boardSummary()
								local totalDmg = getSnapshot().totalDamage
								return string.format(
									"Units %d/%d | Tiles %d/18 | Best %s | Total %s DMG",
									summary.totalUnits,
									matchState().boardUnitCap,
									summary.occupiedTiles,
									summary.highestRarity,
									HudHelpers.formatCompactNumber(totalDmg)
								)
							end,
						}),

						create("Frame")({
							Name = "ReportRoleBar",
							LayoutOrder = 2,
							Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
							BackgroundTransparency = 1,
							table.unpack(roleButtons),
						}),

						create("ScrollingFrame")({
							Name = "ReportEntriesScroll",
							LayoutOrder = 3,
							Size = UDim2.new(1, 0, 0, REPORT_SCROLL_HEIGHT_PX),
							BackgroundTransparency = 1,
							BorderSizePixel = 0,
							ScrollBarThickness = REPORT_SCROLLBAR_THICKNESS,
							AutomaticCanvasSize = Enum.AutomaticSize.Y,
							CanvasSize = UDim2.fromOffset(0, 0),
							table.unpack(rowNodes),
						}),
					})
				end),
			}),

			-- Action Footer (Play Again | Return to HQ)
			create("Frame")({
				Name = "FooterActions",
				LayoutOrder = 7,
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
					Name = "PlayAgainButton",
					LayoutOrder = 1,
					Size = UDim2.fromOffset(180, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.Accent,
					BorderSizePixel = 0,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.BodySize,
					TextColor3 = Theme.Colors.Background,
					Text = "PLAY AGAIN",
					Activated = function()
						activeTab("Rewards")
						props.onRestart()
					end,

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
					create("UICorner")({
						CornerRadius = Theme.Radii.Medium,
					}),
				}),

				create("TextButton")({
					Name = "ReturnToHqButton",
					LayoutOrder = 2,
					Size = UDim2.fromOffset(180, Theme.Touch.MinTargetPx),
					BackgroundColor3 = Theme.Colors.SurfaceHover,
					BorderSizePixel = 0,
					AutoButtonColor = props.onReturnToHq ~= nil,
					Font = Theme.Typography.HeadingFont,
					TextSize = Theme.Typography.BodySize,
					TextColor3 = if props.onReturnToHq ~= nil
						then Theme.Colors.TextPrimary
						else Theme.Colors.TextSecondary,
					Text = if props.onReturnToHq ~= nil then "RETURN TO HQ" else "HQ (SOON)",
					Activated = function()
						if props.onReturnToHq ~= nil then
							props.onReturnToHq()
						end
					end,

					create("UIFlexItem")({
						FlexMode = Enum.UIFlexMode.Fill,
					}),
					create("UICorner")({
						CornerRadius = Theme.Radii.Medium,
					}),
					create("UIStroke")({
						Color = Theme.Colors.Border,
						Thickness = 1,
					}),
				}),
			}),
		}),
	})
end

return MatchEndOverlay
