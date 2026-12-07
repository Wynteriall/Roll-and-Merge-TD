--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local LobbyInteractionCatalog =
	require("@game/ReplicatedStorage/Shared/Modules/LobbyInteractionCatalog")
local HudHelpers = require("./HudHelpers")
local LobbyStationPanel = require("./LobbyStationPanel")

return {
	vide = Vide,
	controls = {
		activeStation = "command_tablet",
	},
	story = function(props: { controls: { [string]: any } })
		local stateDerived = Vide.derive(function(): LobbyInteractionCatalog.LobbyInteractionView
			local view = LobbyInteractionCatalog.createInitialView()
			local station = HudHelpers.readControl(props.controls.activeStation, "command_tablet")
			if type(station) == "string" and station ~= "" and station ~= "none" then
				view = LobbyInteractionCatalog.openStation(view, station)
			end
			return view
		end)

		return LobbyStationPanel({
			interactionState = stateDerived,
			onCloseStation = function() end,
			onStationAction = function() end,
		})
	end,
}
