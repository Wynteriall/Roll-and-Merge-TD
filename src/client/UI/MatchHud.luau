--!strict
--#selene: allow(mixed_table)
-- Root Vide 0.4.1 Match HUD composing TopStatusBar, bottom docks, and LossOverlay.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local MatchStateController = require("../Controllers/MatchStateController")
local BottomControlsBar = require("./BottomControlsBar")
local LossOverlay = require("./LossOverlay")
local SelectedTileBar = require("./SelectedTileBar")
local TopStatusBar = require("./TopStatusBar")
local UpgradesPanel = require("./UpgradesPanel")

type UpgradeTrack = MatchTypes.UpgradeTrack
type ClientMatchView = MatchStateController.ClientMatchView

export type MatchHudProps = {
	matchState: () -> ClientMatchView,
	selectedTile: () -> number?,
	performanceMode: () -> boolean,
	viewportScale: () -> number,
	onSummon: () -> (),
	onMerge: (number) -> (),
	onPeelReroll: (number) -> (),
	onSell: (number) -> (),
	onPurchaseUpgrade: (UpgradeTrack) -> (),
	onRestart: () -> (),
	onReturnToLobby: () -> (),
	onTogglePerformanceMode: () -> (),
}

local create = Vide.create

local function MatchHud(props: MatchHudProps): Frame
	local upgradesOpen = Vide.source(false)

	return create("Frame")({
		Name = "MatchHudRoot",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,

		create("UIScale")({
			Scale = props.viewportScale,
		}),

		TopStatusBar({
			matchState = props.matchState,
			performanceMode = props.performanceMode,
			onTogglePerformanceMode = props.onTogglePerformanceMode,
			onReturnToLobby = props.onReturnToLobby,
		}),

		create("Frame")({
			Name = "BottomDock",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -Theme.Spacing.Sm),
			Size = UDim2.fromScale(0.96, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,

			create("UISizeConstraint")({
				MaxSize = Vector2.new(780, 340),
			}),

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			SelectedTileBar({
				matchState = props.matchState,
				selectedTile = props.selectedTile,
				onMerge = props.onMerge,
				onPeelReroll = props.onPeelReroll,
				onSell = props.onSell,
			}),

			UpgradesPanel({
				matchState = props.matchState,
				visible = function()
					return upgradesOpen() and props.matchState().status == "Active"
				end,
				onPurchaseUpgrade = props.onPurchaseUpgrade,
			}),

			BottomControlsBar({
				matchState = props.matchState,
				upgradesOpen = upgradesOpen,
				onSummon = props.onSummon,
				onToggleUpgrades = function()
					upgradesOpen(not upgradesOpen())
				end,
			}),
		}),

		LossOverlay({
			matchState = props.matchState,
			onRestart = props.onRestart,
			onReturnToLobby = props.onReturnToLobby,
		}),
	})
end

return MatchHud
