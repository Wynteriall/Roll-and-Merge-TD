--!strict

local frktest = require("../vendor/frktest/frktest")
local GameConfig = require("../../src/shared/Modules/GameConfig")
local MatchRewards = require("../../src/shared/Modules/MatchRewards")
local MatchTypes = require("../../src/shared/Modules/MatchTypes")
local PlayerProfile = require("../../src/shared/Modules/PlayerProfile")
local PlayerSettings = require("../../src/shared/Modules/PlayerSettings")

local test = frktest.test
local check = frktest.assert.check

type Rarity = MatchTypes.Rarity

test.suite("PlayerProfile", function()
	test.case(
		"selects Dev vs Live DataStore names and constructs clean starter defaults + Studio playtest unlock flag",
		function()
			check.equal(PlayerProfile.getStoreName(true), "PlayerData_Dev_v1")
			check.equal(PlayerProfile.getStoreName(false), "PlayerData_v1")

			local launchProfile = PlayerProfile.createTemplate({ nowUtc = 1700000000 })
			check.equal(launchProfile.schemaVersion, PlayerProfile.SCHEMA_VERSION)
			check.equal(launchProfile.createdAtUtc, 1700000000)
			check.equal(launchProfile.wallet.lobbyGold, 0)
			check.equal(launchProfile.wallet.gems, 0)
			check.equal(launchProfile.wallet.scrolls, 0)
			check.equal(launchProfile.wallet.charmDust, 0)
			check.equal(launchProfile.wallet.doubleTickets, 3)
			check.equal(launchProfile.progression.level, 1)
			check.equal(launchProfile.progression.xp, 0)
			check.equal(launchProfile.progression.highestWave, 0)
			check.is_false(launchProfile.entitlements.coalitionPassOwned)
			check.equal(launchProfile.selectedClassId, "Tactician")
			check.equal(launchProfile.classes.Tactician.level, 1)
			check.equal(launchProfile.classes.Breaker.level, 1)
			check.equal(launchProfile.classes.Broker.level, 1)

			-- Launch default unlocks only Common starters at Lv 1
			local commons = GameConfig.UNITS_BY_RARITY["Common" :: Rarity]
			for i = 1, #commons do
				local u = launchProfile.units[commons[i]]
				check.not_nil(u)
				if u ~= nil then
					check.equal(u.level, 1)
					check.equal(u.copies, 0)
				end
			end
			check.equal(launchProfile.units["L1_Goliath"], nil)
			check.equal(launchProfile.units["CH1"], nil)

			-- Playtest toggle unlocks every unit across all rarities
			local playtestProfile = PlayerProfile.createTemplate({ unlockAllForPlaytest = true })
			for i = 1, #GameConfig.RARITY_ORDER do
				local rarity = GameConfig.RARITY_ORDER[i]
				local ids = GameConfig.UNITS_BY_RARITY[rarity]
				for j = 1, #ids do
					local u = playtestProfile.units[ids[j]]
					check.not_nil(u)
					if u ~= nil then
						check.equal(u.level, 1)
					end
				end
			end
		end
	)

	test.case(
		"migrates legacy Version=1 scaffolds, preserves valid fields, sanitizes corruption, and never downgrades future versions",
		function()
			local legacyMigrated, didMigrateLegacy = PlayerProfile.migrate(
				{ Version = 1 },
				{ nowUtc = 1700000100 }
			)
			check.is_true(didMigrateLegacy)
			check.equal(legacyMigrated.schemaVersion, PlayerProfile.SCHEMA_VERSION)
			check.equal(legacyMigrated.createdAtUtc, 1700000100)
			check.equal((legacyMigrated :: any).Version, nil)
			check.equal(legacyMigrated.wallet.doubleTickets, 3)
			check.not_nil(legacyMigrated.units["C1_Trooper"])

			-- Partial & corrupted fields sanitize safely without wiping sibling progress
			local messy, didMigrateMessy = PlayerProfile.migrate({
				schemaVersion = 1,
				wallet = {
					lobbyGold = 1250.9,
					gems = -50,
					scrolls = 0 / 0,
					charmDust = 80,
					doubleTickets = 5,
				},
				progression = {
					level = 0,
					xp = -10,
					highestWave = 999,
					totalMatches = 12,
					totalWins = 3,
				},
				selectedClassId = "InvalidClass",
				units = {
					L1_Goliath = { level = 99, copies = -4 },
				},
				charms = {
					champion = {
						wishlist = { "CH1", "CH1", "CH5", "CH6", "CH7" },
					},
				},
				afkPatrol = {
					board = {
						{ tileIndex = 0, unitId = "C1_Trooper" },
						{ tileIndex = 5, unitId = "C1_Trooper" },
						{ tileIndex = 5, unitId = "C2_Marksman" },
						{ tileIndex = 18, unitId = "C5_Relay" },
						{ tileIndex = 19, unitId = "C6_Coolant" },
					},
				},
			}, { nowUtc = 1700000200 })

			check.is_false(didMigrateMessy)
			check.equal(messy.wallet.lobbyGold, 1250)
			check.equal(messy.wallet.gems, 0)
			check.equal(messy.wallet.scrolls, 0)
			check.equal(messy.wallet.charmDust, 80)
			check.equal(messy.wallet.doubleTickets, 5)
			check.equal(messy.progression.level, 1)
			check.equal(messy.progression.xp, 0)
			check.equal(messy.progression.highestWave, GameConfig.MAX_WAVES)
			check.equal(messy.progression.totalMatches, 12)
			check.equal(messy.progression.totalWins, 3)
			check.equal(messy.selectedClassId, "Tactician")
			check.not_nil(messy.units["C1_Trooper"])
			check.equal(messy.units["L1_Goliath"].level, PlayerProfile.MAX_UNIT_LEVEL)
			check.equal(messy.units["L1_Goliath"].copies, 0)
			check.equal(#messy.charms.champion.wishlist, 3)
			check.equal(messy.charms.champion.wishlist[1], "CH1")
			check.equal(messy.charms.champion.wishlist[2], "CH5")
			check.equal(messy.charms.champion.wishlist[3], "CH6")
			check.equal(#messy.afkPatrol.board, 2)
			check.equal(messy.afkPatrol.board[1].tileIndex, 5)
			check.equal(messy.afkPatrol.board[2].tileIndex, 18)

			-- Higher schemaVersion is preserved cleanly (staggered server rollout protection)
			local futureProfile, didMigrateFuture = PlayerProfile.migrate({
				schemaVersion = 4,
				wallet = { lobbyGold = 900 },
			})
			check.is_false(didMigrateFuture)
			check.equal(futureProfile.schemaVersion, 4)
			check.equal(futureProfile.wallet.lobbyGold, 900)

			-- Deep clone isolates nested tables
			local cloned = PlayerProfile.clone(messy)
			cloned.wallet.lobbyGold = 99999
			cloned.units["L1_Goliath"].level = 1
			cloned.settings.byDevice.Touch.hudScale = "Large"
			check.equal(messy.wallet.lobbyGold, 1250)
			check.equal(messy.units["L1_Goliath"].level, PlayerProfile.MAX_UNIT_LEVEL)
			check.equal(messy.settings.byDevice.Touch.hudScale, "Standard")
		end
	)

	test.case(
		"credits MatchRewards respecting Wave 5+ threshold, multi-level Profile XP rollovers, and stats tracking",
		function()
			local profile = PlayerProfile.createTemplate({ nowUtc = 1000 })

			-- Early defeat (Wave 4): tracks match + highestWave, credits 0 currencies/XP
			local earlyRewards = MatchRewards.calculateRewards("Lost", 4, false)
			local earlyRes = PlayerProfile.creditMatchRewards(profile, earlyRewards, 1050)
			check.is_false(earlyRes.credited)
			check.equal(earlyRes.levelsGained, 0)
			check.equal(profile.progression.totalMatches, 1)
			check.equal(profile.progression.totalWins, 0)
			check.equal(profile.progression.highestWave, 4)
			check.equal(profile.wallet.lobbyGold, 0)
			check.equal(profile.lastSeenUtc, 1050)

			-- Mid-run defeat (Wave 20, 1x): credits Gold/Scrolls/Dust + levels Profile XP
			local midRewards = MatchRewards.calculateRewards("Lost", 20, false)
			local midRes = PlayerProfile.creditMatchRewards(profile, midRewards, 1200)
			check.is_true(midRes.credited)
			check.equal(profile.wallet.lobbyGold, midRewards.lobbyGold)
			check.equal(profile.wallet.scrolls, midRewards.scrolls)
			check.equal(profile.wallet.charmDust, midRewards.charmDust)
			check.equal(profile.progression.totalMatches, 2)
			check.equal(profile.progression.totalWins, 0)
			check.equal(profile.progression.highestWave, 20)
			-- Wave 20 1x XP = 20*15 + 2*75 = 450 -> Lv1 requires 250 -> Lv2 with 200 XP remainder
			check.equal(midRes.levelsGained, 1)
			check.equal(profile.progression.level, 2)
			check.equal(profile.progression.xp, 200)

			-- Wave 50 Victory (2x): increments wins, highestWave=50, handles multi-level-up
			local winRewards = MatchRewards.calculateRewards("Won", 50, true)
			local winRes = PlayerProfile.creditMatchRewards(profile, winRewards, 2000)
			check.is_true(winRes.credited)
			check.equal(profile.progression.totalMatches, 3)
			check.equal(profile.progression.totalWins, 1)
			check.equal(profile.progression.highestWave, 50)
			check.equal(profile.wallet.lobbyGold, midRewards.lobbyGold + winRewards.lobbyGold)
			check.is_true(winRes.levelsGained >= 3)
			check.is_true(
				profile.progression.xp
					< PlayerProfile.getXpRequiredForLevel(profile.progression.level)
			)
		end
	)

	test.case(
		"persists shared settings account-wide while isolating HUD/performance buckets across Touch, Desktop, and Gamepad",
		function()
			local profile = PlayerProfile.createTemplate()

			-- Player switches to BatterySaver + Large HUD + Deuteranopia on phone (Touch)
			local phoneSettings = PlayerProfile.getResolvedSettings(profile, "Touch")
			phoneSettings = PlayerSettings.applyPerformancePreset(phoneSettings, "BatterySaver")
			phoneSettings.hudScale = "Large"
			phoneSettings.colorblindMode = "Deuteranopia"
			phoneSettings.masterVolume = 60

			PlayerProfile.applySettingsForDevice(profile, phoneSettings, "Touch")

			-- Phone sees BatterySaver + Large + shared accessibility/audio
			local resolvedTouch = PlayerProfile.getResolvedSettings(profile, "Touch")
			check.equal(resolvedTouch.performancePreset, "BatterySaver")
			check.equal(resolvedTouch.vfxDensity, "Minimal")
			check.equal(resolvedTouch.stackVisuals, "SingleCompact")
			check.equal(resolvedTouch.hudScale, "Large")
			check.equal(resolvedTouch.colorblindMode, "Deuteranopia")
			check.equal(resolvedTouch.masterVolume, 60)

			-- PC (Desktop) inherits Deuteranopia + masterVolume=60, but keeps Quality + Standard HUD!
			local resolvedDesktop = PlayerProfile.getResolvedSettings(profile, "Desktop")
			check.equal(resolvedDesktop.performancePreset, "Quality")
			check.equal(resolvedDesktop.vfxDensity, "Full")
			check.equal(resolvedDesktop.stackVisuals, "Trio3D")
			check.equal(resolvedDesktop.hudScale, "Standard")
			check.equal(resolvedDesktop.colorblindMode, "Deuteranopia")
			check.equal(resolvedDesktop.masterVolume, 60)
		end
	)

	test.case(
		"enforces ProcessReceipt idempotency with FIFO cap and round-trips ProfileSummary network payloads",
		function()
			local profile = PlayerProfile.createTemplate()

			check.is_false(PlayerProfile.recordProcessedReceipt(profile, ""))
			check.is_true(PlayerProfile.recordProcessedReceipt(profile, "rcpt-001"))
			check.is_true(PlayerProfile.hasProcessedReceipt(profile, "rcpt-001"))
			check.is_false(PlayerProfile.recordProcessedReceipt(profile, "rcpt-001"))

			for i = 2, PlayerProfile.MAX_PROCESSED_RECEIPTS + 5 do
				check.is_true(
					PlayerProfile.recordProcessedReceipt(profile, string.format("rcpt-%03d", i))
				)
			end
			check.equal(#profile.processedReceipts, PlayerProfile.MAX_PROCESSED_RECEIPTS)
			check.is_false(PlayerProfile.hasProcessedReceipt(profile, "rcpt-001"))
			check.is_true(
				PlayerProfile.hasProcessedReceipt(
					profile,
					string.format("rcpt-%03d", PlayerProfile.MAX_PROCESSED_RECEIPTS + 5)
				)
			)

			-- Summary round-trip
			profile.wallet.lobbyGold = 777
			profile.wallet.gems = 150
			profile.entitlements.coalitionPassOwned = true
			profile.selectedClassId = "Breaker"

			local summary = PlayerProfile.buildSummary(profile)
			local wire = PlayerProfile.toNetSummaryPayload(summary)
			local decoded = PlayerProfile.fromNetSummaryPayload(wire)
			check.equal(decoded.schemaVersion, summary.schemaVersion)
			check.equal(decoded.lobbyGold, 777)
			check.equal(decoded.gems, 150)
			check.is_true(decoded.coalitionPassOwned)
			check.equal(decoded.selectedClassId, "Breaker")
			check.equal(decoded.nextLevelXp, PlayerProfile.getXpRequiredForLevel(1))
		end
	)
end)

return {}
