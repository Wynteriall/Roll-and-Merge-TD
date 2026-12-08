--!strict
--#selene: allow(mixed_table)
-- Root Vide 0.4.1 Match HUD composing TopStatusBar, bottom docks, MatchEndOverlay, and SettingsModal.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")
local MatchStateController = require("../Controllers/MatchStateController")
local BossWarningBanner = require("./BossWarningBanner")
local BottomControlsBar = require("./BottomControlsBar")
local BountyMissionBar = require("./BountyMissionBar")
local MatchEndOverlay = require("./MatchEndOverlay")
local PostBossDraftModal = require("./PostBossDraftModal")
local SelectedTileBar = require("./SelectedTileBar")
local SettingsModal = require("./SettingsModal")
local TopStatusBar = require("./TopStatusBar")
local UpgradesPanel = require("./UpgradesPanel")

type UpgradeTrack = MatchTypes.UpgradeTrack
type ClientMatchView = MatchStateController.ClientMatchView
type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type PerformancePreset = PlayerSettings.PerformancePreset
type SettingsTab = PlayerSettings.SettingsTab

export type MatchHudProps = {
	matchState: () -> ClientMatchView,
	selectedTile: () -> number?,
	avatarMoveMode: () -> boolean,
	settings: () -> PlayerSettingsData,
	settingsOpen: () -> boolean,
	viewportScale: () -> number,
	fpsPingText: () -> string,
	onSummon: () -> (),
	onMerge: (number) -> (),
	onPeelReroll: (number) -> (),
	onSell: (number) -> (),
	onPurchaseUpgrade: (UpgradeTrack) -> (),
	onSelectDraftPick: (number) -> (),
	onTriggerBounty: () -> (),
	onCastAvatarSkill: () -> (),
	onToggleAvatarMoveMode: () -> (),
	onRestart: () -> (),
	onReturnToLobby: () -> (),
	onToggleSettings: () -> (),
	onCloseSettings: () -> (),
	onUpdateSetting: ({ [string]: any }) -> (),
	onApplyPreset: (PerformancePreset) -> (),
	onResetSettingsTab: (SettingsTab) -> (),
	onResetAllSettings: () -> (),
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
			settings = props.settings,
			fpsPingText = props.fpsPingText,
			onToggleSettings = props.onToggleSettings,
			onReturnToLobby = props.onReturnToLobby,
		}),

		BossWarningBanner({
			matchState = props.matchState,
		}),

		PostBossDraftModal({
			matchState = props.matchState,
			onSelectDraftPick = props.onSelectDraftPick,
		}),

		BountyMissionBar({
			matchState = props.matchState,
			onTriggerBounty = props.onTriggerBounty,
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
				avatarMoveMode = props.avatarMoveMode,
				onSummon = props.onSummon,
				onCastAvatarSkill = props.onCastAvatarSkill,
				onToggleAvatarMoveMode = props.onToggleAvatarMoveMode,
				onToggleUpgrades = function()
					upgradesOpen(not upgradesOpen())
				end,
			}),
		}),

		MatchEndOverlay({
			matchState = props.matchState,
			settings = props.settings,
			onRestart = props.onRestart,
			onReturnToHq = props.onReturnToLobby,
		}),

		SettingsModal({
			visible = props.settingsOpen,
			settings = props.settings,
			onClose = props.onCloseSettings,
			onUpdateSetting = props.onUpdateSetting,
			onApplyPreset = props.onApplyPreset,
			onResetTab = props.onResetSettingsTab,
			onResetAll = props.onResetAllSettings,
		}),
	})
end

return MatchHud
