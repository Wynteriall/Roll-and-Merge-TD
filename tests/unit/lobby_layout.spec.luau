--!strict
-- Offline Lune unit tests validating the pure-Luau Sky-Carrier Lobby layout manifest (Ticket 01).

local frktest = require("../vendor/frktest/frktest")
local LobbyLayoutConfig = require("../../src/shared/Modules/LobbyLayoutConfig")

local test = frktest.test
local check = frktest.assert.check

local EXPECTED_MODULE_IDS = {
	"hq_spawn",
	"command_tablet",
	"mothership_breach",
	"coop_2p",
	"coop_4p",
	"server_buffs",
	"leaderboards",
	"pvp_arena",
	"units",
	"classes",
	"charms",
	"afk_patrol",
	"shop",
	"battlepass",
	"clan_hall",
}

local EXPECTED_STATIONS = {
	"spawn_photo",
	"hero",
	"command_tablet",
	"north_launch",
	"nw_pier",
	"west_loadout",
	"east_patrol",
	"se_rewards",
	"clan_hall",
}

local EPS = 1e-4

local function approxEqual(a: number, b: number): boolean
	return math.abs(a - b) <= EPS
end

test.suite("LobbyLayoutConfig", function()
	test.case(
		"contains all 15 locked modules with valid tiers, signs, and distinct accents",
		function()
			check.equal(#LobbyLayoutConfig.MODULES, 15)

			local seenIds: { [string]: boolean } = {}
			local stationAccents: { [string]: string } = {}

			for _, mod in ipairs(LobbyLayoutConfig.MODULES) do
				check.is_false(seenIds[mod.id] == true, "Duplicate module id: " .. mod.id)
				seenIds[mod.id] = true

				check.is_true(#mod.signText > 0, "Missing signText for " .. mod.id)
				local expectedTierY = LobbyLayoutConfig.TIERS[mod.tier]
				check.not_nil(expectedTierY)
				check.equal(mod.pos.y, expectedTierY)

				check.is_true(
					mod.size.x > 0 and mod.size.y > 0 and mod.size.z > 0,
					"Invalid size for " .. mod.id
				)
				local rgb = LobbyLayoutConfig.hexToRgb(mod.accentHex)
				check.is_true(rgb.r >= 0 and rgb.r <= 255)
				check.is_true(rgb.g >= 0 and rgb.g <= 255)
				check.is_true(rgb.b >= 0 and rgb.b <= 255)

				-- All 14 functional stations have distinct accent colors (hq_spawn uses HQ primary #06B6D4)
				if mod.id ~= "hq_spawn" then
					local upperHex = string.upper(mod.accentHex)
					check.equal(stationAccents[upperHex], nil)
					stationAccents[upperHex] = mod.id
				end
			end

			for _, expectedId in ipairs(EXPECTED_MODULE_IDS) do
				check.is_true(seenIds[expectedId] == true)
				check.not_nil(LobbyLayoutConfig.getModuleById(expectedId))
			end
		end
	)

	test.case("encodes locked Palette A and low-end safe Twilight Lighting constants", function()
		check.equal(string.upper(LobbyLayoutConfig.PALETTE.hq.deckBase), "#CBD5E1")
		check.equal(string.upper(LobbyLayoutConfig.PALETTE.hq.deckMid), "#94A3B8")
		check.equal(string.upper(LobbyLayoutConfig.PALETTE.hq.hullTrim), "#3B485E")
		check.equal(string.upper(LobbyLayoutConfig.PALETTE.hq.primaryAccent), "#06B6D4")
		check.equal(string.upper(LobbyLayoutConfig.PALETTE.hq.thrusterGlow), "#38BDF8")

		check.equal(string.upper(LobbyLayoutConfig.PALETTE.mothership.hullPrimary), "#141620")
		check.equal(string.upper(LobbyLayoutConfig.PALETTE.mothership.armorRibs), "#242838")
		check.equal(string.upper(LobbyLayoutConfig.PALETTE.mothership.emberAccent), "#FF453A")
		check.equal(string.upper(LobbyLayoutConfig.PALETTE.mothership.secondaryVent), "#FF8A3D")

		check.is_true(LobbyLayoutConfig.LIGHTING.prioritizeLightingQuality)
		check.is_true(LobbyLayoutConfig.LIGHTING.atmosphereDensity >= 0.12)
		check.is_true(LobbyLayoutConfig.LIGHTING.atmosphereDensity <= 0.24)
	end)

	test.case("permanent lobby dusk frames the starfield and both discs from arrival", function()
		local sky = LobbyLayoutConfig.SKYBOX
		check.is_true(
			LobbyLayoutConfig.DUSK.clockTime > 18 and LobbyLayoutConfig.DUSK.clockTime < 19
		)
		check.is_true(LobbyLayoutConfig.LIGHTING.clockTime < 18)
		check.is_true(sky.starCount > 0 and sky.starCount <= 5000)
		check.is_true(sky.sunsetSun.pos.x < 0 and sky.brightMoon.pos.x > 0)
		for _, body in ipairs({ sky.sunsetSun, sky.brightMoon }) do
			local depth = 88 - body.pos.z
			local height = body.pos.y - 15
			check.is_true(height > body.radius)
			check.is_true(height + body.radius < depth * math.tan(math.rad(32)))
			check.is_true(math.abs(body.pos.x) + body.radius < depth * math.tan(math.rad(35)))
		end
	end)

	test.case("higher decks have visibly lighter concrete even without color cues", function()
		local function brightness(slab: LobbyLayoutConfig.DeckSlabSpec): number
			local rgb = LobbyLayoutConfig.hexToRgb(slab.colorHex)
			return 0.299 * rgb.r + 0.587 * rgb.g + 0.114 * rgb.b
		end

		for _, lower in ipairs(LobbyLayoutConfig.DECK_SLABS) do
			for _, upper in ipairs(LobbyLayoutConfig.DECK_SLABS) do
				if LobbyLayoutConfig.TIERS[upper.tier] > LobbyLayoutConfig.TIERS[lower.tier] then
					check.is_true(
						brightness(upper) - brightness(lower) >= 24,
						upper.id .. " blends with " .. lower.id
					)
				end
			end
		end
	end)

	test.case("arrival landing fills both stair flanks from dais to photo deck", function()
		local slabs: { [string]: LobbyLayoutConfig.DeckSlabSpec } = {}
		for _, slab in ipairs(LobbyLayoutConfig.DECK_SLABS) do
			slabs[slab.id] = slab
		end
		local dais = slabs.CenterCommandDais
		local landing = slabs.SouthArrivalPromenade
		local arrival = slabs.SouthArrivalDeck
		check.equal(landing.pos.x, arrival.pos.x)
		check.equal(landing.size.x, arrival.size.x)
		check.equal(landing.pos.z - landing.size.z / 2, dais.pos.z + dais.size.z / 2)
		check.equal(landing.pos.z + landing.size.z / 2, arrival.pos.z + arrival.size.z / 2)
		check.equal(landing.pos.y + landing.size.y / 2, LobbyLayoutConfig.TIERS.mid)
		check.equal(landing.pos.y + landing.size.y / 2, arrival.pos.y - arrival.size.y / 2)
		for _, terrace in ipairs({ slabs.SwClanTerrace, slabs.SeBattlepassTerrace }) do
			check.equal(
				math.abs(terrace.pos.x - landing.pos.x),
				(terrace.size.x + landing.size.x) / 2
			)
			check.equal(
				terrace.pos.z - terrace.size.z / 2,
				slabs.CoreMainDeck.pos.z + slabs.CoreMainDeck.size.z / 2
			)
		end
	end)

	test.case("concrete slabs have no overlapping top faces on the same tier", function()
		for i, slab in ipairs(LobbyLayoutConfig.DECK_SLABS) do
			for j = 1, i - 1 do
				local other = LobbyLayoutConfig.DECK_SLABS[j]
				if slab.tier == other.tier then
					local dx = math.abs(slab.pos.x - other.pos.x)
					local dz = math.abs(slab.pos.z - other.pos.z)
					check.is_true(
						dx >= (slab.size.x + other.size.x) / 2
							or dz >= (slab.size.z + other.size.z) / 2,
						slab.id .. " overlaps " .. other.id
					)
				end
			end
		end
	end)

	test.case("enforces mirror symmetry across X = 0 and exact 192x184 deck footprint", function()
		local minX = math.huge
		local maxX = -math.huge
		local minZ = math.huge
		local maxZ = -math.huge

		for _, slab in ipairs(LobbyLayoutConfig.DECK_SLABS) do
			minX = math.min(minX, slab.pos.x - slab.size.x * 0.5)
			maxX = math.max(maxX, slab.pos.x + slab.size.x * 0.5)
			minZ = math.min(minZ, slab.pos.z - slab.size.z * 0.5)
			maxZ = math.max(maxZ, slab.pos.z + slab.size.z * 0.5)

			if not approxEqual(slab.pos.x, 0) then
				local foundMirror = false
				for _, other in ipairs(LobbyLayoutConfig.DECK_SLABS) do
					if
						approxEqual(other.pos.x, -slab.pos.x)
						and approxEqual(other.pos.y, slab.pos.y)
						and approxEqual(other.pos.z, slab.pos.z)
						and approxEqual(other.size.x, slab.size.x)
						and approxEqual(other.size.y, slab.size.y)
						and approxEqual(other.size.z, slab.size.z)
					then
						foundMirror = true
						break
					end
				end
				check.is_true(foundMirror, "Deck slab lacks X=0 mirror twin: " .. slab.id)
			end
		end

		check.equal(minX, LobbyLayoutConfig.FOOTPRINT.minX)
		check.equal(maxX, LobbyLayoutConfig.FOOTPRINT.maxX)
		check.equal(minZ, LobbyLayoutConfig.FOOTPRINT.minZ)
		check.equal(maxZ, LobbyLayoutConfig.FOOTPRINT.maxZ)
		check.equal(maxX - minX, LobbyLayoutConfig.FOOTPRINT.width)
		check.equal(maxZ - minZ, LobbyLayoutConfig.FOOTPRINT.depth)

		for _, stair in ipairs(LobbyLayoutConfig.STAIRS) do
			if not approxEqual(stair.pos.x, 0) then
				local foundMirror = false
				for _, other in ipairs(LobbyLayoutConfig.STAIRS) do
					if
						approxEqual(other.pos.x, -stair.pos.x)
						and approxEqual(other.pos.y, stair.pos.y)
						and approxEqual(other.pos.z, stair.pos.z)
						and approxEqual(other.width, stair.width)
						and approxEqual(other.run, stair.run)
						and approxEqual(other.dir.x, -stair.dir.x)
						and approxEqual(other.dir.z, stair.dir.z)
					then
						foundMirror = true
						break
					end
				end
				check.is_true(foundMirror, "Stair lacks X=0 mirror twin: " .. stair.id)
			end
		end

		check.equal(#LobbyLayoutConfig.HOVER_THRUSTERS, 4)
		for _, thruster in ipairs(LobbyLayoutConfig.HOVER_THRUSTERS) do
			local foundMirror = false
			for _, other in ipairs(LobbyLayoutConfig.HOVER_THRUSTERS) do
				if
					approxEqual(other.pos.x, -thruster.pos.x)
					and approxEqual(other.pos.y, thruster.pos.y)
					and approxEqual(other.pos.z, thruster.pos.z)
				then
					foundMirror = true
					break
				end
			end
			check.is_true(foundMirror, "Hover thruster lacks X=0 mirror twin: " .. thruster.id)
		end
	end)

	test.case("has zero overlapping 2D module footprints across all 15 modules", function()
		local mods = LobbyLayoutConfig.MODULES
		for i = 1, #mods do
			for j = i + 1, #mods do
				local a = mods[i]
				local b = mods[j]
				local overlaps = LobbyLayoutConfig.modulesOverlap2D(a, b)
				check.is_false(
					overlaps,
					string.format("Module footprints overlap: %s and %s", a.id, b.id)
				)
			end
		end
	end)

	test.case(
		"keeps Battlepass >= 60 studs from HQ Spawn and Mothership <= 280 studs from Spawn",
		function()
			local spawnMod = LobbyLayoutConfig.getModuleById("hq_spawn")
			local bpMod = LobbyLayoutConfig.getModuleById("battlepass")
			check.not_nil(spawnMod)
			check.not_nil(bpMod)
			assert(spawnMod ~= nil and bpMod ~= nil)

			local bpDist2D = LobbyLayoutConfig.distance2D(spawnMod.pos, bpMod.pos)
			check.is_true(
				bpDist2D >= 60,
				string.format("Battlepass too close to HQ Spawn: %.2f studs", bpDist2D)
			)

			local mothershipDist3D =
				LobbyLayoutConfig.distance3D(spawnMod.pos, LobbyLayoutConfig.SKYBOX.mothership.pos)
			check.is_true(
				mothershipDist3D <= 280,
				string.format(
					"Mothership exceeds low-end render safety: %.2f studs",
					mothershipDist3D
				)
			)
		end
	)

	test.case("defines all 9 Sky-Carrier benchmark camera stations (including QA tour)", function()
		local byId: { [string]: boolean } = {}
		for _, station in ipairs(LobbyLayoutConfig.BENCHMARK_STATIONS) do
			byId[station.id] = true
			check.is_true(#station.title > 0)
		end
		for _, expectedId in ipairs(EXPECTED_STATIONS) do
			check.is_true(byId[expectedId] == true, "Missing benchmark station: " .. expectedId)
		end
	end)
end)
