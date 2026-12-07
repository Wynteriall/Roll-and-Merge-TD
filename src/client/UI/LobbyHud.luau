--!strict
--#selene: allow(mixed_table)
-- Root Vide 0.4.1 Mobile Lobby HUD composing StationPanel, LaunchBanner, and ShortcutBar.

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local LobbyInteractionCatalog =
	require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog")
local LobbyLaunchBanner = require("./LobbyLaunchBanner")
local LobbyShortcutBar = require("./LobbyShortcutBar")
local LobbyStationPanel = require("./LobbyStationPanel")

type LobbyInteractionView = LobbyInteractionCatalog.LobbyInteractionView

export type LobbyHudProps = {
	interactionState: () -> LobbyInteractionView,
	viewportScale: () -> number,
	onToggleStation: (string) -> (),
	onCloseStation: () -> (),
	onStationAction: (string, string) -> (),
	onTriggerLaunch: (string) -> (),
}

local create = Vide.create

local function LobbyHud(props: LobbyHudProps): Frame
	local function activeStationId(): string?
		return props.interactionState().activeStationId
	end

	return create("Frame")({
		Name = "LobbyHudRoot",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,

		create("UIScale")({
			Scale = props.viewportScale,
		}),

		create("Frame")({
			Name = "BottomDock",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -Theme.Spacing.Sm),
			Size = UDim2.fromScale(0.96, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,

			create("UISizeConstraint")({
				MaxSize = Vector2.new(760, 460),
			}),

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
				Padding = UDim.new(0, Theme.Spacing.Sm),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			LobbyStationPanel({
				interactionState = props.interactionState,
				onCloseStation = props.onCloseStation,
				onStationAction = props.onStationAction,
			}),

			LobbyLaunchBanner({
				interactionState = props.interactionState,
				onTriggerLaunch = props.onTriggerLaunch,
			}),

			LobbyShortcutBar({
				activeStationId = activeStationId,
				onToggleStation = props.onToggleStation,
			}),
		}),
	})
end

return LobbyHud
