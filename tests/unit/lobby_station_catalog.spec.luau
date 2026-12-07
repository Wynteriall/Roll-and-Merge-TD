--!strict
-- Offline Lune unit tests validating Stage 2 LobbyStationCatalog metadata & signage budgets.

local frktest = require("../vendor/frktest/frktest")
local PerfBudget = require("../../src/shared/Devkit/PerfBudget")
local LobbyLayoutConfig = require("../../src/shared/Modules/LobbyLayoutConfig")
local LobbyStationCatalog = require("../../src/shared/Modules/LobbyStationCatalog")

local test = frktest.test
local check = frktest.assert.check

test.suite("LobbyStationCatalog", function()
	test.case("covers all 15 LobbyLayoutConfig modules with valid signage settings", function()
		for _, mod in ipairs(LobbyLayoutConfig.MODULES) do
			local meta = LobbyStationCatalog.getStation(mod.id)
			check.not_nil(meta)
			assert(meta ~= nil)
			check.equal(meta.id, mod.id)
			check.is_true(#meta.subtitle > 0)

			if mod.id == "hq_spawn" then
				check.is_false(meta.hasOverheadSign)
			else
				check.is_true(meta.hasOverheadSign)
				check.is_true(meta.signYOffset > 0)
				check.is_true(meta.signWidth >= 8 and meta.signWidth <= 18)
			end
		end
	end)

	test.case("enforces WorldAuditCore SurfaceGui signage thresholds", function()
		local limits = LobbyStationCatalog.SIGNAGE_LIMITS
		check.is_true(limits.maxDistance > 0)
		check.is_true(limits.maxDistance <= PerfBudget.THRESHOLDS.SurfaceGuiMaxDistanceStuds)
		check.is_true(limits.pixelsPerStud > 0)
		check.is_true(limits.pixelsPerStud <= PerfBudget.THRESHOLDS.SurfaceGuiMaxPixelsPerStud)
	end)

	test.case("matches Tickets 04-08 sub-label and Mothership part budget specs", function()
		check.equal(#LobbyStationCatalog.COOP_2P_PODS, 2)
		check.equal(#LobbyStationCatalog.COOP_4P_SQUADS, 2)
		check.equal(#LobbyStationCatalog.CLASS_PODS, 3)
		check.equal(#LobbyStationCatalog.CHARM_CORES, 3)
		check.equal(#LobbyStationCatalog.LEADERBOARD_BOARDS, 3)
		check.is_true(#LobbyStationCatalog.SERVER_BUFF_LINES >= 3)

		local msBudget = LobbyStationCatalog.MOTHERSHIP_PART_BUDGET
		check.is_true(msBudget.min >= 30)
		check.is_true(msBudget.max <= 45)
		check.is_true(LobbyStationCatalog.CLOUD_DRIFT.speedX > 0)
	end)
end)
