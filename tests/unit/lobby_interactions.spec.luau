--!strict
-- Offline Lune unit tests validating Ticket 09 LobbyInteractionCatalog data & state transitions.

local frktest = require("../vendor/frktest/frktest")
local LobbyLayoutConfig = require("../../src/shared/Modules/LobbyLayoutConfig")
local LobbyInteractionCatalog = require("../../src/shared/Modules/LobbyInteractionCatalog")

local test = frktest.test
local check = frktest.assert.check

local REQUIRED_PROMPT_STATIONS = {
	"command_tablet",
	"units",
	"classes",
	"charms",
	"afk_patrol",
	"shop",
	"battlepass",
	"clan_hall",
	"leaderboards",
	"server_buffs",
}

local EXPECTED_SHORTCUT_STATIONS = {
	"units",
	"classes",
	"charms",
	"shop",
	"battlepass",
	"clan_hall",
	"command_tablet",
}

test.suite("LobbyInteractionCatalog", function()
	test.case("defines all 7 launch pads referencing valid LobbyLayoutConfig modules", function()
		check.equal(#LobbyInteractionCatalog.LAUNCH_PADS, 7)

		local countsByModule: { [string]: number } = {}
		local seenPadIds: { [string]: boolean } = {}
		for _, pad in ipairs(LobbyInteractionCatalog.LAUNCH_PADS) do
			check.is_false(seenPadIds[pad.padId] == true, "Duplicate padId: " .. pad.padId)
			seenPadIds[pad.padId] = true

			check.not_nil(LobbyLayoutConfig.getModuleById(pad.moduleId))
			check.not_nil(LobbyInteractionCatalog.getLaunchPad(pad.padId))
			check.is_true(#pad.label > 0)
			check.is_true(#pad.modeHint > 0)
			check.is_true(pad.capacity >= 1 and pad.capacity <= 4)

			countsByModule[pad.moduleId] = (countsByModule[pad.moduleId] or 0) + 1
		end

		check.equal(countsByModule["mothership_breach"], 1)
		check.equal(countsByModule["coop_2p"], 2)
		check.equal(countsByModule["coop_4p"], 2)
		check.equal(countsByModule["pvp_arena"], 2)
	end)

	test.case("defines walk-up station prompts for all meta, social, and buff stations", function()
		for _, stationId in ipairs(REQUIRED_PROMPT_STATIONS) do
			check.not_nil(LobbyLayoutConfig.getModuleById(stationId))
			local prompt = LobbyInteractionCatalog.getStationPrompt(stationId)
			check.not_nil(prompt)
			assert(prompt ~= nil)
			check.equal(prompt.stationId, stationId)
			check.is_true(#prompt.actionText > 0)
			check.is_true(#prompt.objectText > 0)
			check.is_true(#prompt.panelTitle > 0)
			check.is_true(#prompt.panelSubtitle > 0)
			check.is_true(#prompt.stubActions >= 2 and #prompt.stubActions <= 3)
			check.is_true(prompt.maxActivationDistance > 0)
		end
	end)

	test.case("defines all 7 compact mobile HUD shortcuts mapping to valid stations", function()
		check.equal(#LobbyInteractionCatalog.HUD_SHORTCUTS, 7)

		for idx, expectedStationId in ipairs(EXPECTED_SHORTCUT_STATIONS) do
			local shortcut = LobbyInteractionCatalog.HUD_SHORTCUTS[idx]
			check.not_nil(shortcut)
			check.equal(shortcut.stationId, expectedStationId)
			check.is_true(#shortcut.label > 0)
			check.is_true(#shortcut.fullLabel > 0)
			check.not_nil(LobbyInteractionCatalog.getStationPrompt(shortcut.stationId))
			check.not_nil(LobbyInteractionCatalog.getShortcutByStationId(shortcut.stationId))
		end
	end)

	test.case("transitions station panel and launch pad ready states deterministically", function()
		local state = LobbyInteractionCatalog.createInitialView()
		check.equal(state.activeStationId, nil)
		check.equal(state.activePadId, nil)
		check.equal(state.padStatus, "Idle")

		-- Reject unknown station id
		local unchanged = LobbyInteractionCatalog.openStation(state, "nonexistent_station")
		check.equal(unchanged.activeStationId, nil)

		-- Open, toggle closed, and reopen valid station
		state = LobbyInteractionCatalog.openStation(state, "command_tablet")
		check.equal(state.activeStationId, "command_tablet")

		state = LobbyInteractionCatalog.toggleStation(state, "command_tablet")
		check.equal(state.activeStationId, nil)

		state = LobbyInteractionCatalog.toggleStation(state, "units")
		check.equal(state.activeStationId, "units")

		-- Trigger station stub action
		state = LobbyInteractionCatalog.triggerStationAction(state, "units", "Defenders Roster")
		check.not_nil(state.lastStubMessage)
		assert(state.lastStubMessage ~= nil)
		check.is_true(string.find(state.lastStubMessage, "Defenders Roster", 1, true) ~= nil)

		state = LobbyInteractionCatalog.closeStation(state)
		check.equal(state.activeStationId, nil)

		-- Enter launch pad -> Ready -> Trigger launch stub -> Queued
		state = LobbyInteractionCatalog.enterLaunchPad(state, "mothership_breach_main")
		check.equal(state.activePadId, "mothership_breach_main")
		check.equal(state.padStatus, "Ready")

		state = LobbyInteractionCatalog.triggerLaunchStub(state)
		check.equal(state.padStatus, "Queued")
		check.not_nil(state.lastStubMessage)

		-- Leaving a different pad ID does not clobber the active pad
		local stillOnPad = LobbyInteractionCatalog.leaveLaunchPad(state, "coop_2p_pod_1")
		check.equal(stillOnPad.activePadId, "mothership_breach_main")
		check.equal(stillOnPad.padStatus, "Queued")

		-- Leaving the active pad resets cleanly to Idle and clears pad stub message
		state = LobbyInteractionCatalog.leaveLaunchPad(state, "mothership_breach_main")
		check.equal(state.activePadId, nil)
		check.equal(state.padStatus, "Idle")
		check.equal(state.lastStubMessage, nil)

		-- Opening a station after stepping on a launch pad does not leak pad stub message
		state = LobbyInteractionCatalog.enterLaunchPad(state, "mothership_breach_main")
		check.not_nil(state.lastStubMessage)
		state = LobbyInteractionCatalog.openStation(state, "shop")
		check.equal(state.activeStationId, "shop")
		check.equal(state.lastStubMessage, nil)
	end)
end)
