--!strict

local frktest = require("../vendor/frktest/frktest")
local PlayerSettings = require("../../src/shared/Modules/PlayerSettings")

local test = frktest.test
local check = frktest.assert.check

test.suite("PlayerSettings", function()
	test.case(
		"creates valid defaults across all 4 tabs and sanitizes invalid/corrupted saved data safely",
		function()
			local defaults = PlayerSettings.createDefault()
			check.equal(defaults.version, PlayerSettings.SETTINGS_VERSION)
			check.equal(defaults.hudScale, "Standard")
			check.equal(defaults.stackVisuals, "Trio3D")
			check.equal(defaults.colorblindMode, "Off")
			check.is_true(defaults.shapeBadges)
			check.equal(defaults.performancePreset, "Quality")
			check.equal(defaults.safeSellGuard, "LegendaryAndChampion")
			check.is_true(defaults.confirmLegendaryPeel)

			-- Corrupted or partial tables reconcile cleanly without errors
			local sanitized = PlayerSettings.sanitize({
				hudScale = "InvalidHuge",
				colorblindMode = "Tritanopia",
				masterVolume = 999,
				musicVolume = -25,
				combatSfxVolume = 0 / 0, -- NaN
				shapeBadges = "not-a-bool",
				vfxDensity = "Minimal",
				stackVisuals = "SingleCompact",
				shadowsAndPostFx = false,
			})
			check.equal(sanitized.hudScale, "Standard")
			check.equal(sanitized.colorblindMode, "Tritanopia")
			check.equal(sanitized.masterVolume, 100)
			check.equal(sanitized.musicVolume, 0)
			check.equal(sanitized.combatSfxVolume, defaults.combatSfxVolume)
			check.is_true(sanitized.shapeBadges)
			check.equal(sanitized.performancePreset, "BatterySaver")

			-- Non-table input falls back to defaults
			local fallback = PlayerSettings.sanitize("corrupt")
			check.equal(fallback.hudScale, "Standard")
			check.equal(fallback.performancePreset, "Quality")
		end
	)

	test.case(
		"applies Performance presets cleanly, detects Custom overrides, and resets individual tabs without disturbing others",
		function()
			local s = PlayerSettings.createDefault()

			local balanced = PlayerSettings.applyPerformancePreset(s, "Balanced")
			check.equal(balanced.performancePreset, "Balanced")
			check.equal(balanced.vfxDensity, "Reduced")
			check.equal(balanced.stackVisuals, "Trio3D")
			check.is_false(balanced.shadowsAndPostFx)

			local battery = PlayerSettings.applyPerformancePreset(balanced, "BatterySaver")
			check.equal(battery.performancePreset, "BatterySaver")
			check.equal(battery.vfxDensity, "Minimal")
			check.equal(battery.stackVisuals, "SingleCompact")
			check.is_false(battery.shadowsAndPostFx)

			-- Manual tweak turns preset into Custom
			local tweaked = PlayerSettings.clone(battery)
			tweaked.vfxDensity = "Full"
			check.equal(PlayerSettings.inferPerformancePreset(tweaked), "Custom")

			-- Resetting Accessibility tab leaves Display & AudioControls edits intact
			tweaked.hudScale = "Large"
			tweaked.colorblindMode = "Deuteranopia"
			tweaked.highContrastText = true
			tweaked.masterVolume = 40

			local afterAccessReset = PlayerSettings.resetTab(tweaked, "Accessibility")
			check.equal(afterAccessReset.colorblindMode, "Off")
			check.is_false(afterAccessReset.highContrastText)
			check.equal(afterAccessReset.hudScale, "Large")
			check.equal(afterAccessReset.masterVolume, 40)
		end
	)

	test.case(
		"evaluates colorblind palettes, shape badges, HUD scale, HP bars, range rings, safe-sell guards, and audio channels",
		function()
			local s = PlayerSettings.createDefault()

			-- HUD scale multipliers
			check.equal(PlayerSettings.getHudScaleMultiplier(s), 1.0)
			s.hudScale = "Compact"
			check.equal(PlayerSettings.getHudScaleMultiplier(s), 0.9)
			s.hudScale = "Large"
			check.equal(PlayerSettings.getHudScaleMultiplier(s), 1.15)

			-- Colorblind palettes remap Champion accent cleanly
			local offChamp = PlayerSettings.getRarityColor("Champion", "Off")
			local protChamp = PlayerSettings.getRarityColor("Champion", "Protanopia")
			check.is_true(
				offChamp.r ~= protChamp.r or offChamp.g ~= protChamp.g or offChamp.b ~= protChamp.b
			)

			-- Unit overhead badge formatting obeys mode + shapeBadges
			check.equal(PlayerSettings.formatUnitBadge(s, "EpicA", "Epic", 3), "[E] EpicA x3")
			s.unitBadges = "StackOnly"
			check.equal(PlayerSettings.formatUnitBadge(s, "EpicA", "Epic", 3), "[E] x3")
			s.shapeBadges = false
			check.equal(PlayerSettings.formatUnitBadge(s, "EpicA", "Epic", 3), "x3")
			s.unitBadges = "Off"
			check.equal(PlayerSettings.formatUnitBadge(s, "EpicA", "Epic", 3), nil)

			-- Safe-sell & Legendary peel confirmation rules
			check.is_false(PlayerSettings.requiresSellConfirmation(s, "Epic"))
			check.is_true(PlayerSettings.requiresSellConfirmation(s, "Legendary"))
			check.is_true(PlayerSettings.requiresSellConfirmation(s, "Champion"))
			s.safeSellGuard = "EpicPlus"
			check.is_true(PlayerSettings.requiresSellConfirmation(s, "Epic"))
			s.safeSellGuard = "Off"
			check.is_false(PlayerSettings.requiresSellConfirmation(s, "Champion"))

			check.is_true(PlayerSettings.requiresPeelConfirmation(s, "Legendary"))
			check.is_false(PlayerSettings.requiresPeelConfirmation(s, "Epic"))
			s.confirmLegendaryPeel = false
			check.is_false(PlayerSettings.requiresPeelConfirmation(s, "Legendary"))

			-- Enemy HP bar visibility rules
			s.enemyHealthBars = "DamagedOnly"
			check.is_false(PlayerSettings.shouldShowEnemyHpBar(s, 100, 100, false))
			check.is_true(PlayerSettings.shouldShowEnemyHpBar(s, 80, 100, false))
			s.enemyHealthBars = "BossesOnly"
			check.is_false(PlayerSettings.shouldShowEnemyHpBar(s, 50, 100, false))
			check.is_true(PlayerSettings.shouldShowEnemyHpBar(s, 50, 100, true))
			s.enemyHealthBars = "Off"
			check.is_false(PlayerSettings.shouldShowEnemyHpBar(s, 50, 100, true))

			-- Range ring modes
			s.rangeRing = "OnSelect"
			check.is_true(PlayerSettings.shouldShowRangeRing(s, true, false))
			check.is_false(PlayerSettings.shouldShowRangeRing(s, false, true))
			s.rangeRing = "DragAndSelect"
			check.is_true(PlayerSettings.shouldShowRangeRing(s, false, true))
			s.rangeRing = "Off"
			check.is_false(PlayerSettings.shouldShowRangeRing(s, true, true))

			-- Effective audio volumes & mute cascade
			s.masterVolume = 50
			s.musicVolume = 80
			check.is_true(math.abs(PlayerSettings.getEffectiveVolume(s, "Music") - 0.4) < 1e-6)
			s.musicMuted = true
			check.equal(PlayerSettings.getEffectiveVolume(s, "Music"), 0)
			s.musicMuted = false
			s.masterMuted = true
			check.equal(PlayerSettings.getEffectiveVolume(s, "AlertSfx"), 0)
		end
	)

	test.case(
		"resolves device buckets, upgrades legacy flat settings to StoredPlayerSettings, and round-trips net payloads",
		function()
			check.equal(PlayerSettings.resolveDeviceBucket(true, false, false, nil), "Touch")
			check.equal(PlayerSettings.resolveDeviceBucket(false, false, true, nil), "Gamepad")
			check.equal(
				PlayerSettings.resolveDeviceBucket(false, true, false, "MouseMovement"),
				"Desktop"
			)
			check.equal(PlayerSettings.resolveDeviceBucket(true, true, false, "Touch"), "Touch")
			check.equal(
				PlayerSettings.resolveDeviceBucket(false, true, true, "Gamepad1"),
				"Gamepad"
			)
			check.equal(PlayerSettings.sanitizeDeviceBucket("Invalid"), "Desktop")

			-- Legacy flat settings table upgrades seamlessly into StoredPlayerSettings
			local upgraded = PlayerSettings.sanitizeStored({
				hudScale = "Compact",
				colorblindMode = "Protanopia",
				vfxDensity = "Reduced",
				stackVisuals = "Trio3D",
				shadowsAndPostFx = false,
			})
			local desktopResolved = PlayerSettings.resolveForDevice(upgraded, "Desktop")
			check.equal(desktopResolved.hudScale, "Compact")
			check.equal(desktopResolved.colorblindMode, "Protanopia")
			check.equal(desktopResolved.performancePreset, "Balanced")

			-- Wire payload round-trip preserves all 35 settings identically
			local customized =
				PlayerSettings.applyPerformancePreset(desktopResolved, "BatterySaver")
			customized.masterVolume = 42
			customized.safeSellGuard = "EpicPlus"
			customized.dragSnapAssist = "Magnetic"
			local wire = PlayerSettings.toNetPayload(customized)
			local decoded = PlayerSettings.fromNetPayload(wire)
			check.is_true(PlayerSettings.areEqual(customized, decoded))
		end
	)

	test.case(
		"provides colorblind-safe combat status palettes, shape-prefixed debuff badges, and shield-aware enemy HP visibility",
		function()
			local offPal = PlayerSettings.getCombatStatusColors("Off")
			local deutPal = PlayerSettings.getCombatStatusColors("Deuteranopia")
			local protPal = PlayerSettings.getCombatStatusColors("Protanopia")
			local tritPal = PlayerSettings.getCombatStatusColors("Tritanopia")

			check.is_true(
				offPal.hp.r ~= deutPal.hp.r
					or offPal.hp.g ~= deutPal.hp.g
					or offPal.hp.b ~= deutPal.hp.b
			)
			check.is_true(
				offPal.shield.r ~= tritPal.shield.r
					or offPal.shield.g ~= tritPal.shield.g
					or offPal.shield.b ~= tritPal.shield.b
			)
			check.is_true(
				offPal.boss.r ~= protPal.boss.r
					or offPal.boss.g ~= protPal.boss.g
					or offPal.boss.b ~= protPal.boss.b
			)

			-- Debuff badges obey shapeBadges toggle across all flags
			local allMask = 1 + 2 + 4 + 16 + 32 + 64
			local withShapes = PlayerSettings.formatDebuffBadges(allMask, true)
			local plain = PlayerSettings.formatDebuffBadges(allMask, false)
			check.is_true(string.find(withShapes, "[!]WND", 1, true) ~= nil)
			check.is_true(string.find(withShapes, "[#]ACD", 1, true) ~= nil)
			check.is_true(string.find(withShapes, "[*]BRN", 1, true) ~= nil)
			check.is_true(string.find(withShapes, "[^]FRZ", 1, true) ~= nil)
			check.is_true(string.find(withShapes, "[X]STN", 1, true) ~= nil)
			check.is_true(string.find(withShapes, "[=]ROT", 1, true) ~= nil)
			check.equal(plain, "WND FRZ ACD BRN STN ROT")
			check.equal(PlayerSettings.formatDebuffBadges(8, true), "[~]CHL")
			check.equal(PlayerSettings.formatDebuffBadges(0, true), "")

			-- Damaged shield counts as damaged under DamagedOnly HP bar mode
			local s = PlayerSettings.createDefault()
			s.enemyHealthBars = "DamagedOnly"
			check.is_false(PlayerSettings.shouldShowEnemyHpBar(s, 100, 100, false, 50, 50))
			check.is_true(PlayerSettings.shouldShowEnemyHpBar(s, 100, 100, false, 30, 50))
		end
	)
end)
