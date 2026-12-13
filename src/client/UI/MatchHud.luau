--!strict
--#selene: allow(mixed_table)
-- Root Vide 0.4.1 Match HUD composing TopStatusBar, bottom docks, MatchEndOverlay, and SettingsModal.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local BossWarningBanner = require("./BossWarningBanner")
local BottomControlsBar = require("./BottomControlsBar")
local BountyMissionBar = require("./BountyMissionBar")
local MatchEndOverlay = require("./MatchEndOverlay")
local PostBossDraftModal = require("./PostBossDraftModal")
local SelectedTileBar = require("./SelectedTileBar")
local SettingsModal = require("./SettingsModal")
local TopStatusBar = require("./TopStatusBar")
local UpgradesPanel = require("./UpgradesPanel")

type MatchView = MatchViewCodec.MatchView
type MatchActionSink = MatchViewCodec.MatchActionSink
type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type SettingsActionSink = PlayerSettings.SettingsActionSink

export type MatchHudProps = {
	matchState: () -> MatchView,
	selectedTile: () -> number?,
	avatarMoveMode: () -> boolean,
	settings: () -> PlayerSettingsData,
	settingsOpen: () -> boolean,
	viewportScale: () -> number,
	fpsPingText: () -> string,
	matchActions: MatchActionSink,
	settingsActions: SettingsActionSink,
}

local create = Vide.create

local function MatchHud(props: MatchHudProps): Frame
	local upgradesOpen = Vide.source(false)
	local matchActions = props.matchActions
	local settingsActions = props.settingsActions

	return create("Frame")({
		Name = "MatchHudRoot",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,

		create("UIScale")({
			Scale = props.viewportScale,
		}),

		TopStatusBar({
			matchState = props.matchState,
			settings = props.settings,
			fpsPingText = props.fpsPingText,
			onToggleSettings = settingsActions.toggleOpen,
			onReturnToLobby = matchActions.returnToLobby,
		}),

		BossWarningBanner({
			matchState = props.matchState,
		}),

		BountyMissionBar({
			matchState = props.matchState,
			onTriggerBounty = matchActions.triggerBounty,
		}),

		PostBossDraftModal({
			matchState = props.matchState,
			onSelectDraftPick = matchActions.selectDraftPick,
		}),

		create("Frame")({
			Name = "BottomDock",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -Theme.Spacing.Sm),
			Size = UDim2.fromScale(0.96, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,

			create("UISizeConstraint")({
				MaxSize = Vector2.new(820, 320),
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
				settings = props.settings,
				onMerge = matchActions.mergeTile,
				onPeelReroll = matchActions.peelRerollTile,
				onSell = matchActions.sellTileUnit,
			}),

			UpgradesPanel({
				matchState = props.matchState,
				visible = function()
					return upgradesOpen() and props.matchState().status == "Active"
				end,
				onPurchaseUpgrade = matchActions.purchaseUpgrade,
			}),

			BottomControlsBar({
				matchState = props.matchState,
				upgradesOpen = upgradesOpen,
				avatarMoveMode = props.avatarMoveMode,
				onSummon = matchActions.summon,
				onCastAvatarSkill = matchActions.castAvatarSkill,
				onToggleAvatarMoveMode = matchActions.toggleAvatarMoveMode,
				onToggleUpgrades = function()
					upgradesOpen(not upgradesOpen())
				end,
			}),
		}),

		MatchEndOverlay({
			matchState = props.matchState,
			settings = props.settings,
			onRestart = matchActions.restartMatch,
			onReturnToHq = matchActions.returnToLobby,
		}),

		SettingsModal({
			visible = props.settingsOpen,
			settings = props.settings,
			onClose = settingsActions.close,
			onUpdateSetting = settingsActions.updateSetting,
			onApplyPreset = settingsActions.applyPerformancePreset,
			onResetTab = settingsActions.resetTab,
			onResetAll = settingsActions.resetAll,
		}),
	})
end

return MatchHud
