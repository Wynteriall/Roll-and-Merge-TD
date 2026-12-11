--!strict
--#selene: allow(mixed_table)
-- Unified End-of-Match overlay for Wave-50 Victory and Defeat states:
-- displays outcome reason, run stats, itemized rewards (with 2x badge), Match Report tab stub,
-- and Play Again / Return to HQ actions.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchRewards = require("@game/ReplicatedStorage/Shared/Modules/MatchRewards")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local MatchStateController = require("../Controllers/MatchStateController")
local HudHelpers = require("./HudHelpers")

type ClientMatchView = MatchStateController.ClientMatchView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData

export type MatchEndOverlayProps = {
	matchState: () -> ClientMatchView,
	settings: () -> PlayerSettingsData,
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

			-- Match Report Tab Stub (ready for P2 Combat Telemetry)
			create("Frame")({
				Name = "ReportBody",
				LayoutOrder = 6,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Visible = function()
					return activeTab() == "Report"
				end,
				BackgroundTransparency = 1,

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Vertical,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Top,
					Padding = UDim.new(0, Theme.Spacing.Xs),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),

				makeMetricRow("BoardUnitsRow", 1, "Final Units Placed", function()
					local summary = boardSummary()
					return string.format("%d / %d", summary.totalUnits, matchState().boardUnitCap)
				end, Theme.Colors.TextPrimary, settings),

				makeMetricRow("OccupiedTilesRow", 2, "Occupied Grid Tiles", function()
					local summary = boardSummary()
					return string.format("%d / 18", summary.occupiedTiles)
				end, Theme.Colors.Accent, settings),

				makeMetricRow("HighestRarityRow", 3, "Highest Rarity", function()
					return boardSummary().highestRarity
				end, Theme.Colors.Warning, settings),

				makeMetricRow("UpgradesBoughtRow", 4, "In-Match Upgrades Bought", function()
					return tostring(boardSummary().totalUpgradeLevels)
				end, Theme.Colors.Success, settings),

				create("TextLabel")({
					Name = "TelemetryNotice",
					LayoutOrder = 5,
					Size = UDim2.new(1, 0, 0, 32),
					BackgroundTransparency = 1,
					Font = Theme.Typography.BodyFont,
					TextSize = Theme.Typography.CaptionSize,
					TextColor3 = Theme.Colors.TextSecondary,
					TextWrapped = true,
					Text = "Full multi-role Combat Telemetry (DPS, Boss/Shield impact & debuff uptime) ships in P2.",
				}),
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
