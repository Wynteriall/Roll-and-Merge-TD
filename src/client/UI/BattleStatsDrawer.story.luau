--!strict

local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local CombatTelemetry = require("@game/ReplicatedStorage/Shared/Modules/CombatTelemetry")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")
local BattleStatsDrawer = require("./BattleStatsDrawer")
local HudHelpers = require("./HudHelpers")

return {
	vide = Vide,
	controls = {
		isOpen = true,
		isSandbox = false,
		isCoop = false,
		window = "FullMatch",
		scope = "Mine",
	},
	story = function(props: { controls: { [string]: any } })
		local settingsSource = Vide.source(HudHelpers.createMockSettings())
		local localOpen = Vide.source(true)
		local windowSource = HudHelpers.createWindowSource("FullMatch")
		local scopeSource = HudHelpers.createScopeSource("Mine")
		local resetCleared = Vide.source(false)

		local isOpenDerived = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.isOpen, true) and localOpen()
		end)
		local isSandboxDerived = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.isSandbox, false)
		end)
		local isCoopDerived = Vide.derive(function(): boolean
			return HudHelpers.readControl(props.controls.isCoop, false)
		end)
		local telemetryDerived = Vide.derive(function(): MatchTypes.TelemetrySnapshotView
			local win: MatchTypes.TelemetryWindowId = if props.controls.window ~= nil
				then HudHelpers.parseTelemetryWindow(
					HudHelpers.readControl(props.controls.window, "FullMatch"),
					windowSource()
				)
				else windowSource()
			local scp: MatchTypes.TelemetryBoardScope = if props.controls.scope ~= nil
				then HudHelpers.parseTelemetryScope(
					HudHelpers.readControl(props.controls.scope, "Mine"),
					scopeSource()
				)
				else scopeSource()
			if resetCleared() then
				return CombatTelemetry.createEmptySnapshot(win, scp)
			end
			return CombatTelemetry.createMockSnapshot(win, scp)
		end)

		return BattleStatsDrawer({
			telemetry = telemetryDerived,
			settings = settingsSource,
			isOpen = isOpenDerived,
			isSandbox = isSandboxDerived,
			isCoop = isCoopDerived,
			onReset = function()
				resetCleared(not resetCleared())
			end,
			onToggleOpen = function()
				localOpen(not localOpen())
			end,
			onSelectWindow = function(win, scp)
				resetCleared(false)
				windowSource(win)
				scopeSource(scp)
			end,
		})
	end,
}
