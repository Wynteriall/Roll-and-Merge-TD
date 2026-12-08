--!strict
--#selene: allow(mixed_table)
-- Compact mobile-safe Bounty trigger pill + expandable Static In-Match Missions tracker (>= 48x48 targets).

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local GameConfig = require("@game/ReplicatedStorage/Shared/Modules/GameConfig")
local MatchStateController = require("../Controllers/MatchStateController")

type ClientMatchView = MatchStateController.ClientMatchView

export type BountyMissionBarProps = {
	matchState: () -> ClientMatchView,
	onTriggerBounty: () -> (),
}

local create = Vide.create

local function countCompletedMissions(mask: number): number
	local count = 0
	for i = 1, #GameConfig.IN_MATCH_MISSIONS do
		local m = GameConfig.IN_MATCH_MISSIONS[i]
		if bit32.band(mask, m.bit) ~= 0 then
			count += 1
		end
	end
	return count
end

local function BountyMissionBar(props: BountyMissionBarProps): Frame
	local matchState = props.matchState
	local missionsOpen = Vide.source(false)

	local function bountyReady(): boolean
		local s = matchState()
		return s.status == "Active"
			and not s.bountyActive
			and s.bountyCooldown <= 0
			and s.bountyTier <= #GameConfig.BOUNTY_TIERS
	end

	local missionRows: { any } = {
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i = 1, #GameConfig.IN_MATCH_MISSIONS do
		local m = GameConfig.IN_MATCH_MISSIONS[i]
		table.insert(
			missionRows,
			create("TextLabel")({
				Name = "Mission_" .. m.id,
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundTransparency = 1,
				Font = Theme.Typography.BodyFont,
				TextSize = Theme.Typography.CaptionSize,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextColor3 = function()
					local done = bit32.band(matchState().missionsCompletedMask, m.bit) ~= 0
					return if done then Theme.Colors.Success else Theme.Colors.TextPrimary
				end,
				Text = function()
					local done = bit32.band(matchState().missionsCompletedMask, m.bit) ~= 0
					local tag = if done then "[DONE]" else "[ ]"
					return string.format(
						"%s %s — %s (+%dG/+%dD)",
						tag,
						m.title,
						m.description,
						m.goldReward,
						m.diceReward
					)
				end,
			})
		)
	end

	return create("Frame")({
		Name = "BountyMissionBar",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -Theme.Spacing.Sm, 0, 128),
		Size = UDim2.fromOffset(248, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = function()
			return matchState().status == "Active"
		end,

		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, Theme.Spacing.Xs),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		create("Frame")({
			Name = "ButtonRow",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, Theme.Touch.MinTargetPx),
			BackgroundTransparency = 1,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				Padding = UDim.new(0, Theme.Spacing.Xs),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			create("TextButton")({
				Name = "BountyButton",
				LayoutOrder = 1,
				Size = UDim2.fromOffset(116, Theme.Touch.MinTargetPx),
				BackgroundColor3 = function()
					local s = matchState()
					if s.bountyActive then
						return Theme.Colors.Danger
					end
					return if bountyReady() then Theme.Colors.Warning else Theme.Colors.Surface
				end,
				BorderSizePixel = 0,
				AutoButtonColor = bountyReady,
				Active = true,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.CaptionSize,
				TextWrapped = true,
				TextColor3 = function()
					local s = matchState()
					return if s.bountyActive or bountyReady()
						then Theme.Colors.Background
						else Theme.Colors.TextSecondary
				end,
				Text = function()
					local s = matchState()
					if s.bountyActive then
						return string.format(
							"BOUNTY T%d\n%.1fs",
							s.bountyTier,
							s.bountyTimerRemaining
						)
					elseif s.bountyCooldown > 0 then
						return string.format(
							"BOUNTY T%d\nCD %.0fs",
							s.bountyTier,
							math.ceil(s.bountyCooldown)
						)
					end
					return string.format("BOUNTY T%d\nREADY", s.bountyTier)
				end,
				Activated = function()
					if bountyReady() then
						props.onTriggerBounty()
					end
				end,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),

				create("UIStroke")({
					Color = Theme.Colors.Border,
					Thickness = 1,
				}),
			}),

			create("TextButton")({
				Name = "MissionsButton",
				LayoutOrder = 2,
				Size = UDim2.fromOffset(96, Theme.Touch.MinTargetPx),
				BackgroundColor3 = function()
					return if missionsOpen() then Theme.Colors.Accent else Theme.Colors.Surface
				end,
				BorderSizePixel = 0,
				AutoButtonColor = bountyReady,
				Active = true,
				Font = Theme.Typography.HeadingFont,
				TextSize = Theme.Typography.CaptionSize,
				TextWrapped = true,
				TextColor3 = function()
					return if missionsOpen()
						then Theme.Colors.Background
						else Theme.Colors.TextPrimary
				end,
				Text = function()
					local s = matchState()
					return string.format(
						"MISSIONS\n%d / %d",
						countCompletedMissions(s.missionsCompletedMask),
						s.missionTotalCount
					)
				end,
				Activated = function()
					missionsOpen(not missionsOpen())
				end,

				create("UICorner")({
					CornerRadius = Theme.Radii.Small,
				}),

				create("UIStroke")({
					Color = Theme.Colors.Border,
					Thickness = 1,
				}),
			}),
		}),

		create("Frame")({
			Name = "MissionsDrawer",
			LayoutOrder = 2,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Theme.Colors.Surface,
			BorderSizePixel = 0,
			Visible = missionsOpen,

			create("UICorner")({
				CornerRadius = Theme.Radii.Small,
			}),

			create("UIStroke")({
				Color = Theme.Colors.Border,
				Thickness = 1,
			}),

			create("UIPadding")({
				PaddingLeft = UDim.new(0, Theme.Spacing.Sm),
				PaddingRight = UDim.new(0, Theme.Spacing.Sm),
				PaddingTop = UDim.new(0, Theme.Spacing.Xs),
				PaddingBottom = UDim.new(0, Theme.Spacing.Xs),
			}),

			missionRows,
		}),
	})
end

return BountyMissionBar
