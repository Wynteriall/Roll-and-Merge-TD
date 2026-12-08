--!strict
-- Pure, Roblox-independent Player Save Profile schema, sequential migrations,
-- sanitization, match reward crediting, device-bucket settings helpers, and receipt ledger.

local GameConfig = require("./GameConfig")
local MatchRewards = require("./MatchRewards")
local MatchTypes = require("./MatchTypes")
local PlayerSettings = require("./PlayerSettings")

type Rarity = MatchTypes.Rarity
type MatchRewardBreakdown = MatchRewards.MatchRewardBreakdown
type DeviceBucket = PlayerSettings.DeviceBucket
type PlayerSettingsData = PlayerSettings.PlayerSettingsData
type StoredPlayerSettings = PlayerSettings.StoredPlayerSettings

export type ClassId = "Tactician" | "Breaker" | "Broker"

export type ProfileWallet = {
	lobbyGold: number,
	gems: number,
	scrolls: number,
	charmDust: number,
	doubleTickets: number,
}

export type ProfileProgression = {
	level: number,
	xp: number,
	highestWave: number,
	totalMatches: number,
	totalWins: number,
	mothershipBreachDeck: number,
	firstClearMilestones: { [string]: boolean },
}

export type ProfileEntitlements = {
	coalitionPassOwned: boolean,
}

export type UnitProgress = {
	level: number,
	copies: number,
}

export type ClassProgress = {
	level: number,
	xp: number,
	perks: { [string]: boolean },
}

export type UtilityCharmsState = {
	levels: { [string]: number },
	rollCount: number,
	focusCharmId: string?,
	focusProgress: number,
}

export type PullableCharmProgress = {
	level: number,
	copies: number,
}

export type CoreCharmsState = {
	items: { [string]: PullableCharmProgress },
	legendaryPity: number,
	championPity: number,
}

export type ChampionCharmsState = {
	items: { [string]: PullableCharmProgress },
	wishlist: { string },
}

export type ProfileCharmsState = {
	utility: UtilityCharmsState,
	core: CoreCharmsState,
	champion: ChampionCharmsState,
}

export type PatrolPlacement = {
	tileIndex: number,
	unitId: string,
}

export type AfkPatrolState = {
	board: { PatrolPlacement },
	bestCalibrationScore: number,
	lastClaimUtc: number,
	quickPatrolUsedToday: number,
	lastDailyResetUtcDay: number,
}

export type PlayerProfileData = {
	schemaVersion: number,
	createdAtUtc: number,
	lastSeenUtc: number,
	wallet: ProfileWallet,
	progression: ProfileProgression,
	entitlements: ProfileEntitlements,
	units: { [string]: UnitProgress },
	selectedClassId: ClassId,
	classes: {
		Tactician: ClassProgress,
		Breaker: ClassProgress,
		Broker: ClassProgress,
	},
	charms: ProfileCharmsState,
	afkPatrol: AfkPatrolState,
	settings: StoredPlayerSettings,
	processedReceipts: { string },
}

export type ProfileTemplateOptions = {
	unlockAllForPlaytest: boolean?,
	nowUtc: number?,
}

export type MatchRewardCreditResult = {
	credited: boolean,
	levelsGained: number,
	newLevel: number,
	newXp: number,
	rewards: MatchRewardBreakdown,
}

export type ProfileSummaryView = {
	schemaVersion: number,
	profileLevel: number,
	profileXp: number,
	nextLevelXp: number,
	lobbyGold: number,
	gems: number,
	scrolls: number,
	charmDust: number,
	doubleTickets: number,
	coalitionPassOwned: boolean,
	highestWave: number,
	totalMatches: number,
	totalWins: number,
	selectedClassId: ClassId,
}

local PlayerProfile = {}

PlayerProfile.SCHEMA_VERSION = 1
PlayerProfile.LIVE_STORE_NAME = "PlayerData_v1"
PlayerProfile.DEV_STORE_NAME = "PlayerData_Dev_v1"
PlayerProfile.STUDIO_UNLOCK_ALL_FOR_PLAYTEST = false

PlayerProfile.DEFAULT_WEEKDAY_DOUBLE_TICKETS = 3
PlayerProfile.MAX_CHAMPION_WISHLIST = 3
PlayerProfile.MAX_PROCESSED_RECEIPTS = 100
PlayerProfile.MAX_UNIT_LEVEL = 12
PlayerProfile.MAX_CLASS_LEVEL = 5

PlayerProfile.PROFILE_XP_BASE = 250
PlayerProfile.PROFILE_XP_STEP = 100

local VALID_CLASS_IDS: { [string]: boolean } = {
	Tactician = true,
	Breaker = true,
	Broker = true,
}

local function sanitizeNonNegInt(raw: any, fallback: number): number
	if type(raw) == "number" and raw == raw and raw < math.huge and raw > -math.huge then
		return math.max(0, math.floor(raw))
	end
	return fallback
end

local function sanitizePosInt(raw: any, fallback: number, maxVal: number?): number
	local n = sanitizeNonNegInt(raw, fallback)
	if n < 1 then
		n = fallback
	end
	if maxVal ~= nil then
		n = math.min(n, maxVal)
	end
	return n
end

local function sanitizeBool(raw: any, fallback: boolean): boolean
	if type(raw) == "boolean" then
		return raw
	end
	return fallback
end

local function sanitizeClassId(raw: any): ClassId
	if type(raw) == "string" and VALID_CLASS_IDS[raw] then
		return raw :: ClassId
	end
	return "Tactician"
end

local function sanitizeBoolMap(raw: any): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(raw) ~= "table" then
		return out
	end
	for key, val in pairs(raw :: { [any]: any }) do
		if type(key) == "string" and key ~= "" and val == true then
			out[key] = true
		end
	end
	return out
end

local function sanitizeNumberMap(raw: any, minVal: number): { [string]: number }
	local out: { [string]: number } = {}
	if type(raw) ~= "table" then
		return out
	end
	for key, val in pairs(raw :: { [any]: any }) do
		if type(key) == "string" and key ~= "" then
			local n = sanitizeNonNegInt(val, -1)
			if n >= minVal then
				out[key] = n
			end
		end
	end
	return out
end

local function sanitizePullableCharmMap(raw: any): { [string]: PullableCharmProgress }
	local out: { [string]: PullableCharmProgress } = {}
	if type(raw) ~= "table" then
		return out
	end
	for key, entry in pairs(raw :: { [any]: any }) do
		if type(key) == "string" and key ~= "" and type(entry) == "table" then
			local src = entry :: { [string]: any }
			local level = sanitizePosInt(src.level, 1, nil)
			local copies = sanitizeNonNegInt(src.copies, 0)
			out[key] = {
				level = level,
				copies = copies,
			}
		end
	end
	return out
end

local function sanitizeClassProgress(raw: any): ClassProgress
	if type(raw) ~= "table" then
		return {
			level = 1,
			xp = 0,
			perks = {},
		}
	end
	local src = raw :: { [string]: any }
	return {
		level = sanitizePosInt(src.level, 1, PlayerProfile.MAX_CLASS_LEVEL),
		xp = sanitizeNonNegInt(src.xp, 0),
		perks = sanitizeBoolMap(src.perks),
	}
end

local function buildStarterUnits(unlockAllForPlaytest: boolean): { [string]: UnitProgress }
	local units: { [string]: UnitProgress } = {}
	if unlockAllForPlaytest then
		for i = 1, #GameConfig.RARITY_ORDER do
			local rarity: Rarity = GameConfig.RARITY_ORDER[i]
			local list = GameConfig.UNITS_BY_RARITY[rarity]
			if list ~= nil then
				for j = 1, #list do
					units[list[j]] = {
						level = 1,
						copies = 0,
					}
				end
			end
		end
	else
		local commons = GameConfig.UNITS_BY_RARITY["Common" :: Rarity]
		if commons ~= nil then
			for i = 1, #commons do
				units[commons[i]] = {
					level = 1,
					copies = 0,
				}
			end
		end
	end
	return units
end

local function sanitizeUnitsMap(
	raw: any,
	starterUnits: { [string]: UnitProgress }
): { [string]: UnitProgress }
	local out: { [string]: UnitProgress } = {}
	-- Always guarantee starter units exist so a profile can never be left with zero unlocked units
	for unitId, starter in pairs(starterUnits) do
		out[unitId] = {
			level = starter.level,
			copies = starter.copies,
		}
	end
	if type(raw) ~= "table" then
		return out
	end
	for key, entry in pairs(raw :: { [any]: any }) do
		if type(key) == "string" and key ~= "" and type(entry) == "table" then
			local src = entry :: { [string]: any }
			out[key] = {
				level = sanitizePosInt(src.level, 1, PlayerProfile.MAX_UNIT_LEVEL),
				copies = sanitizeNonNegInt(src.copies, 0),
			}
		end
	end
	return out
end

local function sanitizeWishlist(raw: any): { string }
	local out: { string } = {}
	if type(raw) ~= "table" then
		return out
	end
	local seen: { [string]: boolean } = {}
	for _, entry in ipairs(raw :: { any }) do
		if type(entry) == "string" and entry ~= "" and not seen[entry] then
			seen[entry] = true
			table.insert(out, entry)
			if #out >= PlayerProfile.MAX_CHAMPION_WISHLIST then
				break
			end
		end
	end
	return out
end

local function sanitizePatrolBoard(raw: any): { PatrolPlacement }
	local out: { PatrolPlacement } = {}
	if type(raw) ~= "table" then
		return out
	end
	local usedTiles: { [number]: boolean } = {}
	for _, entry in ipairs(raw :: { any }) do
		if type(entry) == "table" then
			local src = entry :: { [string]: any }
			local tileIdx = sanitizeNonNegInt(src.tileIndex, 0)
			if
				tileIdx >= 1
				and tileIdx <= GameConfig.GRID_SIZE
				and not usedTiles[tileIdx]
				and type(src.unitId) == "string"
				and src.unitId ~= ""
			then
				usedTiles[tileIdx] = true
				table.insert(out, {
					tileIndex = tileIdx,
					unitId = src.unitId,
				})
			end
		end
	end
	return out
end

local function sanitizeProcessedReceipts(raw: any): { string }
	local out: { string } = {}
	if type(raw) ~= "table" then
		return out
	end
	local seen: { [string]: boolean } = {}
	for _, entry in ipairs(raw :: { any }) do
		if type(entry) == "string" and entry ~= "" and not seen[entry] then
			seen[entry] = true
			table.insert(out, entry)
		end
	end
	-- Keep only the newest MAX_PROCESSED_RECEIPTS entries
	while #out > PlayerProfile.MAX_PROCESSED_RECEIPTS do
		table.remove(out, 1)
	end
	return out
end

-- Sequential migration steps indexed by source schemaVersion (v -> v + 1).
-- Add `[1] = function(data, nowUtc) ... end` when advancing to SCHEMA_VERSION = 2.
local MIGRATORS: { [number]: (data: { [string]: any }, nowUtc: number) -> () } = {
	[0] = function(data: { [string]: any }, nowUtc: number)
		-- Upgrade legacy scaffold `{ Version = 1 }` (or unversioned tables) cleanly into v1.
		data.Version = nil
		if type(data.createdAtUtc) ~= "number" or data.createdAtUtc <= 0 then
			data.createdAtUtc = nowUtc
		end
		data.schemaVersion = 1
	end,
}

function PlayerProfile.getStoreName(isStudio: boolean): string
	if isStudio then
		return PlayerProfile.DEV_STORE_NAME
	end
	return PlayerProfile.LIVE_STORE_NAME
end

function PlayerProfile.getXpRequiredForLevel(level: number): number
	local clampedLevel = math.max(1, math.floor(level))
	return PlayerProfile.PROFILE_XP_BASE + (clampedLevel - 1) * PlayerProfile.PROFILE_XP_STEP
end

function PlayerProfile.createTemplate(options: ProfileTemplateOptions?): PlayerProfileData
	local unlockAll = if options ~= nil and options.unlockAllForPlaytest ~= nil
		then options.unlockAllForPlaytest
		else PlayerProfile.STUDIO_UNLOCK_ALL_FOR_PLAYTEST
	local nowUtc = if options ~= nil and options.nowUtc ~= nil
		then sanitizeNonNegInt(options.nowUtc, 0)
		else 0

	return {
		schemaVersion = PlayerProfile.SCHEMA_VERSION,
		createdAtUtc = nowUtc,
		lastSeenUtc = nowUtc,
		wallet = {
			lobbyGold = 0,
			gems = 0,
			scrolls = 0,
			charmDust = 0,
			doubleTickets = PlayerProfile.DEFAULT_WEEKDAY_DOUBLE_TICKETS,
		},
		progression = {
			level = 1,
			xp = 0,
			highestWave = 0,
			totalMatches = 0,
			totalWins = 0,
			mothershipBreachDeck = 0,
			firstClearMilestones = {},
		},
		entitlements = {
			coalitionPassOwned = false,
		},
		units = buildStarterUnits(unlockAll),
		selectedClassId = "Tactician",
		classes = {
			Tactician = { level = 1, xp = 0, perks = {} },
			Breaker = { level = 1, xp = 0, perks = {} },
			Broker = { level = 1, xp = 0, perks = {} },
		},
		charms = {
			utility = {
				levels = {},
				rollCount = 0,
				focusCharmId = nil,
				focusProgress = 0,
			},
			core = {
				items = {},
				legendaryPity = 0,
				championPity = 0,
			},
			champion = {
				items = {},
				wishlist = {},
			},
		},
		afkPatrol = {
			board = {},
			bestCalibrationScore = 0,
			lastClaimUtc = 0,
			quickPatrolUsedToday = 0,
			lastDailyResetUtcDay = 0,
		},
		settings = PlayerSettings.createDefaultStored(),
		processedReceipts = {},
	}
end

function PlayerProfile.clone(profile: PlayerProfileData): PlayerProfileData
	local unitsCopy: { [string]: UnitProgress } = {}
	for unitId, progress in pairs(profile.units) do
		unitsCopy[unitId] = {
			level = progress.level,
			copies = progress.copies,
		}
	end

	local coreItemsCopy: { [string]: PullableCharmProgress } = {}
	for charmId, item in pairs(profile.charms.core.items) do
		coreItemsCopy[charmId] = {
			level = item.level,
			copies = item.copies,
		}
	end

	local championItemsCopy: { [string]: PullableCharmProgress } = {}
	for charmId, item in pairs(profile.charms.champion.items) do
		championItemsCopy[charmId] = {
			level = item.level,
			copies = item.copies,
		}
	end

	local patrolBoardCopy: { PatrolPlacement } = {}
	for i = 1, #profile.afkPatrol.board do
		local slot = profile.afkPatrol.board[i]
		patrolBoardCopy[i] = {
			tileIndex = slot.tileIndex,
			unitId = slot.unitId,
		}
	end

	return {
		schemaVersion = profile.schemaVersion,
		createdAtUtc = profile.createdAtUtc,
		lastSeenUtc = profile.lastSeenUtc,
		wallet = table.clone(profile.wallet),
		progression = {
			level = profile.progression.level,
			xp = profile.progression.xp,
			highestWave = profile.progression.highestWave,
			totalMatches = profile.progression.totalMatches,
			totalWins = profile.progression.totalWins,
			mothershipBreachDeck = profile.progression.mothershipBreachDeck,
			firstClearMilestones = table.clone(profile.progression.firstClearMilestones),
		},
		entitlements = table.clone(profile.entitlements),
		units = unitsCopy,
		selectedClassId = profile.selectedClassId,
		classes = {
			Tactician = {
				level = profile.classes.Tactician.level,
				xp = profile.classes.Tactician.xp,
				perks = table.clone(profile.classes.Tactician.perks),
			},
			Breaker = {
				level = profile.classes.Breaker.level,
				xp = profile.classes.Breaker.xp,
				perks = table.clone(profile.classes.Breaker.perks),
			},
			Broker = {
				level = profile.classes.Broker.level,
				xp = profile.classes.Broker.xp,
				perks = table.clone(profile.classes.Broker.perks),
			},
		},
		charms = {
			utility = {
				levels = table.clone(profile.charms.utility.levels),
				rollCount = profile.charms.utility.rollCount,
				focusCharmId = profile.charms.utility.focusCharmId,
				focusProgress = profile.charms.utility.focusProgress,
			},
			core = {
				items = coreItemsCopy,
				legendaryPity = profile.charms.core.legendaryPity,
				championPity = profile.charms.core.championPity,
			},
			champion = {
				items = championItemsCopy,
				wishlist = table.clone(profile.charms.champion.wishlist),
			},
		},
		afkPatrol = {
			board = patrolBoardCopy,
			bestCalibrationScore = profile.afkPatrol.bestCalibrationScore,
			lastClaimUtc = profile.afkPatrol.lastClaimUtc,
			quickPatrolUsedToday = profile.afkPatrol.quickPatrolUsedToday,
			lastDailyResetUtcDay = profile.afkPatrol.lastDailyResetUtcDay,
		},
		settings = PlayerSettings.cloneStored(profile.settings),
		processedReceipts = table.clone(profile.processedReceipts),
	}
end

function PlayerProfile.migrate(
	raw: any,
	options: ProfileTemplateOptions?
): (PlayerProfileData, boolean)
	local defaults = PlayerProfile.createTemplate(options)
	local nowUtc = if options ~= nil and options.nowUtc ~= nil
		then sanitizeNonNegInt(options.nowUtc, 0)
		else defaults.createdAtUtc

	if type(raw) ~= "table" then
		return defaults, true
	end

	local working: { [string]: any } = table.clone(raw :: { [string]: any })
	local rawVersion = if type(working.schemaVersion) == "number"
			and working.schemaVersion == working.schemaVersion
		then math.floor(working.schemaVersion)
		else 0

	local didMigrate = false
	if working.Version ~= nil then
		didMigrate = true
	end

	local currentVersion = math.max(0, rawVersion)
	while currentVersion < PlayerProfile.SCHEMA_VERSION do
		local stepFn = MIGRATORS[currentVersion]
		if stepFn ~= nil then
			stepFn(working, nowUtc)
		end
		currentVersion += 1
		working.schemaVersion = currentVersion
		didMigrate = true
	end

	-- Preserve higher schemaVersion on staggered rollouts so older servers never downgrade saves
	local finalVersion = math.max(PlayerProfile.SCHEMA_VERSION, currentVersion)

	local rawWallet: { [string]: any } = if type(working.wallet) == "table"
		then working.wallet :: { [string]: any }
		else {}
	local rawProg: { [string]: any } = if type(working.progression) == "table"
		then working.progression :: { [string]: any }
		else {}
	local rawEntitlements: { [string]: any } = if type(working.entitlements) == "table"
		then working.entitlements :: { [string]: any }
		else {}
	local rawClasses: { [string]: any } = if type(working.classes) == "table"
		then working.classes :: { [string]: any }
		else {}
	local rawCharms: { [string]: any } = if type(working.charms) == "table"
		then working.charms :: { [string]: any }
		else {}
	local rawUtility: { [string]: any } = if type(rawCharms.utility) == "table"
		then rawCharms.utility :: { [string]: any }
		else {}
	local rawCore: { [string]: any } = if type(rawCharms.core) == "table"
		then rawCharms.core :: { [string]: any }
		else {}
	local rawChamp: { [string]: any } = if type(rawCharms.champion) == "table"
		then rawCharms.champion :: { [string]: any }
		else {}
	local rawPatrol: { [string]: any } = if type(working.afkPatrol) == "table"
		then working.afkPatrol :: { [string]: any }
		else {}

	local focusCharmId: string? = nil
	if type(rawUtility.focusCharmId) == "string" and rawUtility.focusCharmId ~= "" then
		focusCharmId = rawUtility.focusCharmId
	end

	local sanitized: PlayerProfileData = {
		schemaVersion = finalVersion,
		createdAtUtc = sanitizeNonNegInt(working.createdAtUtc, nowUtc),
		lastSeenUtc = sanitizeNonNegInt(working.lastSeenUtc, nowUtc),
		wallet = {
			lobbyGold = sanitizeNonNegInt(rawWallet.lobbyGold, defaults.wallet.lobbyGold),
			gems = sanitizeNonNegInt(rawWallet.gems, defaults.wallet.gems),
			scrolls = sanitizeNonNegInt(rawWallet.scrolls, defaults.wallet.scrolls),
			charmDust = sanitizeNonNegInt(rawWallet.charmDust, defaults.wallet.charmDust),
			doubleTickets = sanitizeNonNegInt(
				rawWallet.doubleTickets,
				defaults.wallet.doubleTickets
			),
		},
		progression = {
			level = sanitizePosInt(rawProg.level, defaults.progression.level, nil),
			xp = sanitizeNonNegInt(rawProg.xp, defaults.progression.xp),
			highestWave = math.clamp(
				sanitizeNonNegInt(rawProg.highestWave, defaults.progression.highestWave),
				0,
				GameConfig.MAX_WAVES
			),
			totalMatches = sanitizeNonNegInt(
				rawProg.totalMatches,
				defaults.progression.totalMatches
			),
			totalWins = sanitizeNonNegInt(rawProg.totalWins, defaults.progression.totalWins),
			mothershipBreachDeck = sanitizeNonNegInt(
				rawProg.mothershipBreachDeck,
				defaults.progression.mothershipBreachDeck
			),
			firstClearMilestones = sanitizeBoolMap(rawProg.firstClearMilestones),
		},
		entitlements = {
			coalitionPassOwned = sanitizeBool(
				rawEntitlements.coalitionPassOwned,
				defaults.entitlements.coalitionPassOwned
			),
		},
		units = sanitizeUnitsMap(working.units, defaults.units),
		selectedClassId = sanitizeClassId(working.selectedClassId),
		classes = {
			Tactician = sanitizeClassProgress(rawClasses.Tactician),
			Breaker = sanitizeClassProgress(rawClasses.Breaker),
			Broker = sanitizeClassProgress(rawClasses.Broker),
		},
		charms = {
			utility = {
				levels = sanitizeNumberMap(rawUtility.levels, 1),
				rollCount = sanitizeNonNegInt(rawUtility.rollCount, 0),
				focusCharmId = focusCharmId,
				focusProgress = sanitizeNonNegInt(rawUtility.focusProgress, 0),
			},
			core = {
				items = sanitizePullableCharmMap(rawCore.items),
				legendaryPity = sanitizeNonNegInt(rawCore.legendaryPity, 0),
				championPity = sanitizeNonNegInt(rawCore.championPity, 0),
			},
			champion = {
				items = sanitizePullableCharmMap(rawChamp.items),
				wishlist = sanitizeWishlist(rawChamp.wishlist),
			},
		},
		afkPatrol = {
			board = sanitizePatrolBoard(rawPatrol.board),
			bestCalibrationScore = sanitizeNonNegInt(rawPatrol.bestCalibrationScore, 0),
			lastClaimUtc = sanitizeNonNegInt(rawPatrol.lastClaimUtc, 0),
			quickPatrolUsedToday = sanitizeNonNegInt(rawPatrol.quickPatrolUsedToday, 0),
			lastDailyResetUtcDay = sanitizeNonNegInt(rawPatrol.lastDailyResetUtcDay, 0),
		},
		settings = PlayerSettings.sanitizeStored(working.settings),
		processedReceipts = sanitizeProcessedReceipts(working.processedReceipts),
	}

	return sanitized, didMigrate
end

function PlayerProfile.creditMatchRewards(
	profile: PlayerProfileData,
	rewards: MatchRewardBreakdown,
	nowUtc: number?
): MatchRewardCreditResult
	if nowUtc ~= nil then
		profile.lastSeenUtc = sanitizeNonNegInt(nowUtc, profile.lastSeenUtc)
	end

	profile.progression.totalMatches += 1
	local clampedWave = math.clamp(math.floor(rewards.waveCleared), 0, GameConfig.MAX_WAVES)
	if clampedWave > profile.progression.highestWave then
		profile.progression.highestWave = clampedWave
	end
	if rewards.isVictory then
		profile.progression.totalWins += 1
	end

	if not rewards.eligible then
		return {
			credited = false,
			levelsGained = 0,
			newLevel = profile.progression.level,
			newXp = profile.progression.xp,
			rewards = rewards,
		}
	end

	profile.wallet.lobbyGold += sanitizeNonNegInt(rewards.lobbyGold, 0)
	profile.wallet.scrolls += sanitizeNonNegInt(rewards.scrolls, 0)
	profile.wallet.charmDust += sanitizeNonNegInt(rewards.charmDust, 0)

	local levelsGained = 0
	profile.progression.xp += sanitizeNonNegInt(rewards.profileXp, 0)
	while true do
		local required = PlayerProfile.getXpRequiredForLevel(profile.progression.level)
		if profile.progression.xp < required then
			break
		end
		profile.progression.xp -= required
		profile.progression.level += 1
		levelsGained += 1
	end

	return {
		credited = true,
		levelsGained = levelsGained,
		newLevel = profile.progression.level,
		newXp = profile.progression.xp,
		rewards = rewards,
	}
end

function PlayerProfile.getResolvedSettings(
	profile: PlayerProfileData,
	deviceBucket: DeviceBucket
): PlayerSettingsData
	return PlayerSettings.resolveForDevice(profile.settings, deviceBucket)
end

function PlayerProfile.applySettingsForDevice(
	profile: PlayerProfileData,
	flatSettings: PlayerSettingsData,
	deviceBucket: DeviceBucket
): PlayerSettingsData
	profile.settings = PlayerSettings.applyForDevice(profile.settings, flatSettings, deviceBucket)
	return PlayerSettings.resolveForDevice(profile.settings, deviceBucket)
end

function PlayerProfile.hasProcessedReceipt(profile: PlayerProfileData, receiptId: string): boolean
	if receiptId == "" then
		return false
	end
	for i = 1, #profile.processedReceipts do
		if profile.processedReceipts[i] == receiptId then
			return true
		end
	end
	return false
end

function PlayerProfile.recordProcessedReceipt(
	profile: PlayerProfileData,
	receiptId: string
): boolean
	if receiptId == "" then
		return false
	end
	if PlayerProfile.hasProcessedReceipt(profile, receiptId) then
		return false
	end
	table.insert(profile.processedReceipts, receiptId)
	while #profile.processedReceipts > PlayerProfile.MAX_PROCESSED_RECEIPTS do
		table.remove(profile.processedReceipts, 1)
	end
	return true
end

function PlayerProfile.buildSummary(profile: PlayerProfileData): ProfileSummaryView
	return {
		schemaVersion = profile.schemaVersion,
		profileLevel = profile.progression.level,
		profileXp = profile.progression.xp,
		nextLevelXp = PlayerProfile.getXpRequiredForLevel(profile.progression.level),
		lobbyGold = profile.wallet.lobbyGold,
		gems = profile.wallet.gems,
		scrolls = profile.wallet.scrolls,
		charmDust = profile.wallet.charmDust,
		doubleTickets = profile.wallet.doubleTickets,
		coalitionPassOwned = profile.entitlements.coalitionPassOwned,
		highestWave = profile.progression.highestWave,
		totalMatches = profile.progression.totalMatches,
		totalWins = profile.progression.totalWins,
		selectedClassId = profile.selectedClassId,
	}
end

export type ProfileSummaryNetPayload = {
	SchemaVersion: number,
	ProfileLevel: number,
	ProfileXp: number,
	NextLevelXp: number,
	LobbyGold: number,
	Gems: number,
	Scrolls: number,
	CharmDust: number,
	DoubleTickets: number,
	CoalitionPassOwned: boolean,
	HighestWave: number,
	TotalMatches: number,
	TotalWins: number,
	SelectedClassId: ClassId,
}

function PlayerProfile.toNetSummaryPayload(summary: ProfileSummaryView): ProfileSummaryNetPayload
	return {
		SchemaVersion = math.clamp(math.floor(summary.schemaVersion), 0, 65535),
		ProfileLevel = math.clamp(math.floor(summary.profileLevel), 1, 65535),
		ProfileXp = math.max(0, math.floor(summary.profileXp)),
		NextLevelXp = math.max(1, math.floor(summary.nextLevelXp)),
		LobbyGold = math.max(0, math.floor(summary.lobbyGold)),
		Gems = math.max(0, math.floor(summary.gems)),
		Scrolls = math.max(0, math.floor(summary.scrolls)),
		CharmDust = math.max(0, math.floor(summary.charmDust)),
		DoubleTickets = math.clamp(math.floor(summary.doubleTickets), 0, 65535),
		CoalitionPassOwned = summary.coalitionPassOwned == true,
		HighestWave = math.clamp(math.floor(summary.highestWave), 0, 65535),
		TotalMatches = math.max(0, math.floor(summary.totalMatches)),
		TotalWins = math.max(0, math.floor(summary.totalWins)),
		SelectedClassId = sanitizeClassId(summary.selectedClassId),
	}
end

function PlayerProfile.fromNetSummaryPayload(payload: ProfileSummaryNetPayload): ProfileSummaryView
	return {
		schemaVersion = sanitizePosInt(payload.SchemaVersion, PlayerProfile.SCHEMA_VERSION, nil),
		profileLevel = sanitizePosInt(payload.ProfileLevel, 1, nil),
		profileXp = sanitizeNonNegInt(payload.ProfileXp, 0),
		nextLevelXp = sanitizePosInt(payload.NextLevelXp, PlayerProfile.PROFILE_XP_BASE, nil),
		lobbyGold = sanitizeNonNegInt(payload.LobbyGold, 0),
		gems = sanitizeNonNegInt(payload.Gems, 0),
		scrolls = sanitizeNonNegInt(payload.Scrolls, 0),
		charmDust = sanitizeNonNegInt(payload.CharmDust, 0),
		doubleTickets = sanitizeNonNegInt(payload.DoubleTickets, 0),
		coalitionPassOwned = payload.CoalitionPassOwned == true,
		highestWave = math.clamp(
			sanitizeNonNegInt(payload.HighestWave, 0),
			0,
			GameConfig.MAX_WAVES
		),
		totalMatches = sanitizeNonNegInt(payload.TotalMatches, 0),
		totalWins = sanitizeNonNegInt(payload.TotalWins, 0),
		selectedClassId = sanitizeClassId(payload.SelectedClassId),
	}
end

table.freeze(PlayerProfile)

return PlayerProfile
