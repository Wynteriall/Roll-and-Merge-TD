--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local HudHelpers = require("./HudHelpers")
local LobbyShortcutBar = require("./LobbyShortcutBar")

return {
	vide = Vide,
	controls = {
		activeStation = "units",
	},
	story = function(props: { controls: { [string]: any } })
		local activeDerived = Vide.derive(function(): string?
			local station = HudHelpers.readControl(props.controls.activeStation, "units")
			if type(station) == "string" and station ~= "" and station ~= "none" then
				return station
			end
			return nil
		end)

		return LobbyShortcutBar({
			activeStationId = activeDerived,
			onToggleStation = function() end,
		})
	end,
}
