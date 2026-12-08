--!strict
-- Offline Lune unit tests validating SessionLogic launch pad resolution and isolated arena slot allocation.

local frktest = require("../vendor/frktest/frktest")
local SessionLogic = require("../../src/shared/Modules/SessionLogic")

local test = frktest.test
local check = frktest.assert.check

test.suite("SessionLogic", function()
	test.case("allows mothership_breach_main for Solo launch", function()
		local res = SessionLogic.resolveLaunchPad("mothership_breach_main")
		check.is_true(res.allowed)
		check.equal(res.padId, "mothership_breach_main")
		check.equal(res.modeId, "mothership_breach")
		check.is_true(#res.message > 0)
	end)

	test.case("rejects Co-op and PvP launch pads with Coming Soon messaging", function()
		local nonSoloCases = {
			{ padId = "coop_2p_pod_1", expectedMode = "coop_2p" },
			{ padId = "coop_4p_squad_a", expectedMode = "coop_4p" },
			{ padId = "pvp_duel_1", expectedMode = "pvp_arena" },
		}

		for _, entry in ipairs(nonSoloCases) do
			local res = SessionLogic.resolveLaunchPad(entry.padId)
			check.is_false(res.allowed)
			check.equal(res.padId, entry.padId)
			check.equal(res.modeId, entry.expectedMode)
			local foundIdx = string.find(string.lower(res.message), "coming soon", 1, true)
			check.not_nil(foundIdx)
		end
	end)

	test.case("rejects unknown launch pads cleanly", function()
		local res = SessionLogic.resolveLaunchPad("unknown_pad_99")
		check.is_false(res.allowed)
		check.equal(res.padId, "unknown_pad_99")
		check.equal(res.modeId, nil)
		check.is_true(#res.message > 0)
	end)

	test.case("allocates, recycles, and spaces isolated arena origins without overlap", function()
		local allocator = SessionLogic.createSlotAllocator()

		local slotA = SessionLogic.allocateSlot(allocator, "player_a")
		local slotB = SessionLogic.allocateSlot(allocator, "player_b")
		local slotC = SessionLogic.allocateSlot(allocator, "player_c")

		check.equal(slotA, 0)
		check.equal(slotB, 1)
		check.equal(slotC, 2)

		-- Idempotent re-allocation for an existing key
		check.equal(SessionLogic.allocateSlot(allocator, "player_b"), 1)

		-- Release middle slot and verify recycling
		check.equal(SessionLogic.releaseSlot(allocator, "player_b"), 1)
		check.equal(SessionLogic.releaseSlot(allocator, "player_b"), nil)
		check.equal(SessionLogic.releaseSlot(allocator, "unknown_player"), nil)

		local slotD = SessionLogic.allocateSlot(allocator, "player_d")
		check.equal(slotD, 1)

		-- Verify origin spacing and base offset >= 1200
		local origin0 = SessionLogic.getOriginForSlot(0)
		local origin1 = SessionLogic.getOriginForSlot(1)
		local origin2 = SessionLogic.getOriginForSlot(2)

		check.is_true(origin0.x >= 1200)
		check.equal(origin0.x, SessionLogic.ARENA_BASE_ORIGIN.x)
		check.equal(origin0.y, SessionLogic.ARENA_BASE_ORIGIN.y)
		check.equal(origin0.z, SessionLogic.ARENA_BASE_ORIGIN.z)
		check.equal(origin1.x - origin0.x, SessionLogic.ARENA_SLOT_STRIDE_X)
		check.equal(origin2.x - origin1.x, SessionLogic.ARENA_SLOT_STRIDE_X)
		check.is_true(origin1.x ~= origin0.x and origin2.x ~= origin1.x)
	end)
end)
