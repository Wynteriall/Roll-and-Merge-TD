--!strict
-- Pure, Roblox-independent Combat Telemetry engine:
-- O(1) per-source accumulators across CurrentWave / CurrentBoss / FullMatch windows,
-- 4-role ranking (Damage/DPS, Boss & Shield, Support/Debuff/Control, Economy/Utility),
-- and Blink wire encode/decode helpers.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")
local UnitCatalog = require("./UnitCatalog")

export type ClassId = MatchTypes.ClassId
export type Rarity = MatchTypes.Rarity
export type TelemetryWindowId = MatchTypes.TelemetryWindowId
export type TelemetryRoleTab = MatchTypes.TelemetryRoleTab
export type TelemetryBoardScope = MatchTypes.TelemetryBoardScope
export type TelemetrySourceId = MatchTypes.TelemetrySourceId
export type UnitTelemetryCounters = MatchTypes.UnitTelemetryCounters
export type TelemetryWindowBucket = MatchTypes.TelemetryWindowBucket
export type TelemetryState = MatchTypes.TelemetryState
export type TelemetryEntryView = MatchTypes.TelemetryEntryView
export type TelemetrySnapshotView = MatchTypes.TelemetrySnapshotView

export type TelemetryEntryNetPayload = {
	SourceId: TelemetrySourceId,
	TotalDamage: number,
	Dps: number,
	DamageSharePct: number,
	BossDamage: number,
	ShieldDamage: number,
	DebuffHits: number,
	DebuffUptimeSeconds: number,
	EnergyGranted: number,
	AuraUptimeSeconds: number,
	GoldGenerated: number,
	DiceGenerated: number,
	Kills: number,
	SkillCasts: number,
}

export type TelemetrySnapshotNetPayload = {
	Window: TelemetryWindowId,
	Scope: TelemetryBoardScope,
	ElapsedSeconds: number,
	TotalDamage: number,
	Entries: { TelemetryEntryNetPayload },
}

local CombatTelemetry = {}

local AVATAR_SOURCE_TO_CLASS: { [string]: ClassId } = table.freeze({
	Avatar_Tactician = "Tactician" :: ClassId,
	Avatar_Breaker = "Breaker" :: ClassId,
	Avatar_Broker = "Broker" :: ClassId,
})

function CombatTelemetry.getClassSourceId(classId: ClassId): TelemetrySourceId
	if classId == "Breaker" then
		return "Avatar_Breaker"
	elseif classId == "Broker" then
		return "Avatar_Broker"
	end
	return "Avatar_Tactician"
end

local function createEmptyBucket(): TelemetryWindowBucket
	return {
		elapsedSeconds = 0,
		sourceIds = {},
		entries = {},
	}
end

local function clearBucket(bucket: TelemetryWindowBucket): ()
	bucket.elapsedSeconds = 0
	table.clear(bucket.sourceIds)
	table.clear(bucket.entries)
end

local function createCounters(sourceId: TelemetrySourceId): UnitTelemetryCounters
	return {
		sourceId = sourceId,
		totalDamage = 0,
		bossDamage = 0,
		shieldDamage = 0,
		debuffHits = 0,
		debuffUptimeSeconds = 0,
		energyGranted = 0,
		auraUptimeSeconds = 0,
		goldGenerated = 0,
		diceGenerated = 0,
		kills = 0,
		skillCasts = 0,
	}
end

local function getOrCreateCounters(
	bucket: TelemetryWindowBucket,
	sourceId: TelemetrySourceId
): UnitTelemetryCounters
	local existing = bucket.entries[sourceId]
	if existing ~= nil then
		return existing
	end
	local created = createCounters(sourceId)
	bucket.entries[sourceId] = created
	table.insert(bucket.sourceIds, sourceId)
	return created
end

function CombatTelemetry.createState(): TelemetryState
	return {
		fullMatch = createEmptyBucket(),
		currentWave = createEmptyBucket(),
		currentBoss = createEmptyBucket(),
		bossWindowActive = false,
		lastWaveNumber = 0,
	}
end

function CombatTelemetry.resetAll(telemetry: TelemetryState): ()
	clearBucket(telemetry.fullMatch)
	clearBucket(telemetry.currentWave)
	clearBucket(telemetry.currentBoss)
	telemetry.bossWindowActive = false
	telemetry.lastWaveNumber = 0
end

function CombatTelemetry.beginWave(telemetry: TelemetryState, waveNumber: number): ()
	telemetry.lastWaveNumber = waveNumber
	clearBucket(telemetry.currentWave)
end

function CombatTelemetry.beginBossEncounter(telemetry: TelemetryState): ()
	telemetry.bossWindowActive = true
	clearBucket(telemetry.currentBoss)
end

function CombatTelemetry.stepTime(telemetry: TelemetryState, dt: number, hasActiveBoss: boolean): ()
	if dt <= 0 then
		return
	end
	telemetry.fullMatch.elapsedSeconds += dt
	telemetry.currentWave.elapsedSeconds += dt
	if hasActiveBoss then
		telemetry.bossWindowActive = true
		telemetry.currentBoss.elapsedSeconds += dt
	else
		telemetry.bossWindowActive = false
	end
end

function CombatTelemetry.recordDamage(
	telemetry: TelemetryState,
	sourceId: TelemetrySourceId?,
	totalDamage: number,
	shieldDamage: number,
	isBossOrBounty: boolean,
	isKill: boolean
): ()
	if sourceId == nil then
		return
	end
	local dmg = math.max(0, totalDamage)
	local shield = math.max(0, math.min(dmg, shieldDamage))
	if dmg <= 0 and not isKill then
		return
	end

	local full = getOrCreateCounters(telemetry.fullMatch, sourceId)
	local wave = getOrCreateCounters(telemetry.currentWave, sourceId)
	full.totalDamage += dmg
	wave.totalDamage += dmg
	full.shieldDamage += shield
	wave.shieldDamage += shield
	if isBossOrBounty then
		full.bossDamage += dmg
		wave.bossDamage += dmg
	end
	if isKill then
		full.kills += 1
		wave.kills += 1
	end

	if telemetry.bossWindowActive then
		local boss = getOrCreateCounters(telemetry.currentBoss, sourceId)
		boss.totalDamage += dmg
		boss.shieldDamage += shield
		if isBossOrBounty then
			boss.bossDamage += dmg
		end
		if isKill then
			boss.kills += 1
		end
	end
end

function CombatTelemetry.recordDebuff(
	telemetry: TelemetryState,
	sourceId: TelemetrySourceId?,
	hits: number,
	uptimeSeconds: number
): ()
	if sourceId == nil then
		return
	end
	local safeHits = math.max(0, math.floor(hits))
	local safeUptime = math.max(0, uptimeSeconds)
	if safeHits <= 0 and safeUptime <= 0 then
		return
	end

	local full = getOrCreateCounters(telemetry.fullMatch, sourceId)
	local wave = getOrCreateCounters(telemetry.currentWave, sourceId)
	full.debuffHits += safeHits
	wave.debuffHits += safeHits
	full.debuffUptimeSeconds += safeUptime
	wave.debuffUptimeSeconds += safeUptime

	if telemetry.bossWindowActive then
		local boss = getOrCreateCounters(telemetry.currentBoss, sourceId)
		boss.debuffHits += safeHits
		boss.debuffUptimeSeconds += safeUptime
	end
end

function CombatTelemetry.recordEnergyGrant(
	telemetry: TelemetryState,
	sourceId: TelemetrySourceId?,
	energyAmount: number
): ()
	if sourceId == nil or energyAmount <= 0 then
		return
	end
	local full = getOrCreateCounters(telemetry.fullMatch, sourceId)
	local wave = getOrCreateCounters(telemetry.currentWave, sourceId)
	full.energyGranted += energyAmount
	wave.energyGranted += energyAmount

	if telemetry.bossWindowActive then
		local boss = getOrCreateCounters(telemetry.currentBoss, sourceId)
		boss.energyGranted += energyAmount
	end
end

function CombatTelemetry.recordAuraUptime(
	telemetry: TelemetryState,
	sourceId: TelemetrySourceId?,
	uptimeSeconds: number
): ()
	if sourceId == nil or uptimeSeconds <= 0 then
		return
	end
	local full = getOrCreateCounters(telemetry.fullMatch, sourceId)
	local wave = getOrCreateCounters(telemetry.currentWave, sourceId)
	full.auraUptimeSeconds += uptimeSeconds
	wave.auraUptimeSeconds += uptimeSeconds

	if telemetry.bossWindowActive then
		local boss = getOrCreateCounters(telemetry.currentBoss, sourceId)
		boss.auraUptimeSeconds += uptimeSeconds
	end
end

function CombatTelemetry.recordEconomy(
	telemetry: TelemetryState,
	sourceId: TelemetrySourceId?,
	goldAmount: number,
	diceAmount: number
): ()
	if sourceId == nil then
		return
	end
	local safeGold = math.max(0, math.floor(goldAmount))
	local safeDice = math.max(0, math.floor(diceAmount))
	if safeGold <= 0 and safeDice <= 0 then
		return
	end

	local full = getOrCreateCounters(telemetry.fullMatch, sourceId)
	local wave = getOrCreateCounters(telemetry.currentWave, sourceId)
	full.goldGenerated += safeGold
	wave.goldGenerated += safeGold
	full.diceGenerated += safeDice
	wave.diceGenerated += safeDice

	if telemetry.bossWindowActive then
		local boss = getOrCreateCounters(telemetry.currentBoss, sourceId)
		boss.goldGenerated += safeGold
		boss.diceGenerated += safeDice
	end
end

function CombatTelemetry.recordSkillCast(
	telemetry: TelemetryState,
	sourceId: TelemetrySourceId?
): ()
	if sourceId == nil then
		return
	end
	local full = getOrCreateCounters(telemetry.fullMatch, sourceId)
	local wave = getOrCreateCounters(telemetry.currentWave, sourceId)
	full.skillCasts += 1
	wave.skillCasts += 1

	if telemetry.bossWindowActive then
		local boss = getOrCreateCounters(telemetry.currentBoss, sourceId)
		boss.skillCasts += 1
	end
end

function CombatTelemetry.getBucket(
	telemetry: TelemetryState,
	windowId: TelemetryWindowId
): TelemetryWindowBucket
	if windowId == "CurrentWave" then
		return telemetry.currentWave
	elseif windowId == "CurrentBoss" then
		return telemetry.currentBoss
	end
	return telemetry.fullMatch
end

function CombatTelemetry.buildSnapshotFromBucket(
	bucket: TelemetryWindowBucket,
	windowId: TelemetryWindowId,
	scope: TelemetryBoardScope?
): TelemetrySnapshotView
	local resolvedScope: TelemetryBoardScope = scope or "Mine"
	local elapsed = math.max(0, bucket.elapsedSeconds)
	local dpsDivisor = math.max(0.1, elapsed)

	local totalDamage = 0
	local sourceIds = bucket.sourceIds
	local list: { TelemetryEntryView } = table.create(#sourceIds) :: { TelemetryEntryView }
	for i = 1, #sourceIds do
		local sourceId: TelemetrySourceId = sourceIds[i]
		local c = bucket.entries[sourceId]
		if c ~= nil then
			totalDamage += c.totalDamage
			table.insert(list, {
				sourceId = sourceId,
				totalDamage = c.totalDamage,
				dps = if elapsed > 0 then c.totalDamage / dpsDivisor else 0,
				damageSharePct = 0,
				bossDamage = c.bossDamage,
				shieldDamage = c.shieldDamage,
				debuffHits = c.debuffHits,
				debuffUptimeSeconds = c.debuffUptimeSeconds,
				energyGranted = c.energyGranted,
				auraUptimeSeconds = c.auraUptimeSeconds,
				goldGenerated = c.goldGenerated,
				diceGenerated = c.diceGenerated,
				kills = c.kills,
				skillCasts = c.skillCasts,
			})
		end
	end

	if totalDamage > 0 then
		for i = 1, #list do
			list[i].damageSharePct = (list[i].totalDamage / totalDamage) * 100
		end
	end

	table.sort(list, function(a: TelemetryEntryView, b: TelemetryEntryView): boolean
		if math.abs(a.totalDamage - b.totalDamage) > 1e-4 then
			return a.totalDamage > b.totalDamage
		end
		return a.sourceId < b.sourceId
	end)

	return {
		window = windowId,
		scope = resolvedScope,
		elapsedSeconds = elapsed,
		totalDamage = totalDamage,
		entries = list,
	}
end

function CombatTelemetry.buildSnapshot(
	telemetry: TelemetryState,
	windowId: TelemetryWindowId,
	scope: TelemetryBoardScope?
): TelemetrySnapshotView
	local bucket = CombatTelemetry.getBucket(telemetry, windowId)
	return CombatTelemetry.buildSnapshotFromBucket(bucket, windowId, scope)
end

function CombatTelemetry.encodeSnapshot(view: TelemetrySnapshotView): TelemetrySnapshotNetPayload
	local netEntries: { TelemetryEntryNetPayload } =
		table.create(#view.entries) :: { TelemetryEntryNetPayload }
	for i = 1, #view.entries do
		local entry = view.entries[i]
		netEntries[i] = {
			SourceId = entry.sourceId,
			TotalDamage = math.max(0, entry.totalDamage),
			Dps = math.max(0, entry.dps),
			DamageSharePct = math.clamp(entry.damageSharePct, 0, 100),
			BossDamage = math.max(0, entry.bossDamage),
			ShieldDamage = math.max(0, entry.shieldDamage),
			DebuffHits = math.max(0, math.floor(entry.debuffHits + 0.5)),
			DebuffUptimeSeconds = math.max(0, entry.debuffUptimeSeconds),
			EnergyGranted = math.max(0, entry.energyGranted),
			AuraUptimeSeconds = math.max(0, entry.auraUptimeSeconds),
			GoldGenerated = math.max(0, math.floor(entry.goldGenerated + 0.5)),
			DiceGenerated = math.max(0, math.floor(entry.diceGenerated + 0.5)),
			Kills = math.max(0, math.floor(entry.kills + 0.5)),
			SkillCasts = math.max(0, math.floor(entry.skillCasts + 0.5)),
		}
	end

	return {
		Window = view.window,
		Scope = view.scope,
		ElapsedSeconds = math.max(0, view.elapsedSeconds),
		TotalDamage = math.max(0, view.totalDamage),
		Entries = netEntries,
	}
end

function CombatTelemetry.decodeSnapshot(payload: TelemetrySnapshotNetPayload): TelemetrySnapshotView
	local entries: { TelemetryEntryView } = table.create(#payload.Entries) :: { TelemetryEntryView }
	for i = 1, #payload.Entries do
		local e = payload.Entries[i]
		entries[i] = {
			sourceId = e.SourceId,
			totalDamage = e.TotalDamage,
			dps = e.Dps,
			damageSharePct = e.DamageSharePct,
			bossDamage = e.BossDamage,
			shieldDamage = e.ShieldDamage,
			debuffHits = e.DebuffHits,
			debuffUptimeSeconds = e.DebuffUptimeSeconds,
			energyGranted = e.EnergyGranted,
			auraUptimeSeconds = e.AuraUptimeSeconds,
			goldGenerated = e.GoldGenerated,
			diceGenerated = e.DiceGenerated,
			kills = e.Kills,
			skillCasts = e.SkillCasts,
		}
	end

	return {
		window = payload.Window,
		scope = payload.Scope,
		elapsedSeconds = payload.ElapsedSeconds,
		totalDamage = payload.TotalDamage,
		entries = entries,
	}
end

function CombatTelemetry.createEmptySnapshot(
	windowId: TelemetryWindowId?,
	scope: TelemetryBoardScope?
): TelemetrySnapshotView
	return {
		window = windowId or "FullMatch",
		scope = scope or "Mine",
		elapsedSeconds = 0,
		totalDamage = 0,
		entries = {},
	}
end

function CombatTelemetry.getRoleMetricValue(
	entry: TelemetryEntryView,
	roleTab: TelemetryRoleTab
): number
	if roleTab == "BossShield" then
		return entry.bossDamage + entry.shieldDamage
	elseif roleTab == "SupportControl" then
		return entry.debuffHits * 10
			+ entry.debuffUptimeSeconds * 2
			+ entry.energyGranted
			+ entry.auraUptimeSeconds * 5
	elseif roleTab == "EconomyUtility" then
		return entry.goldGenerated
			+ entry.diceGenerated * 10
			+ entry.kills * 5
			+ entry.skillCasts * 3
	end
	return entry.totalDamage
end

function CombatTelemetry.sortEntriesForRole(
	entries: { TelemetryEntryView },
	roleTab: TelemetryRoleTab
): { TelemetryEntryView }
	local sorted = table.clone(entries)
	table.sort(sorted, function(a: TelemetryEntryView, b: TelemetryEntryView): boolean
		local va = CombatTelemetry.getRoleMetricValue(a, roleTab)
		local vb = CombatTelemetry.getRoleMetricValue(b, roleTab)
		if math.abs(va - vb) > 1e-4 then
			return va > vb
		end
		if math.abs(a.totalDamage - b.totalDamage) > 1e-4 then
			return a.totalDamage > b.totalDamage
		end
		return a.sourceId < b.sourceId
	end)
	return sorted
end

function CombatTelemetry.getSourceDisplayName(sourceId: TelemetrySourceId): string
	local avatarClassId: ClassId? = AVATAR_SOURCE_TO_CLASS[sourceId]
	if avatarClassId ~= nil then
		return string.format("Avatar (%s)", GameConfig.getClassDef(avatarClassId).displayName)
	end
	local def = UnitCatalog.getAll()[sourceId :: MatchTypes.UnitId]
	if def ~= nil then
		return def.displayName
	end
	return sourceId
end

function CombatTelemetry.getSourceRarity(sourceId: TelemetrySourceId): Rarity?
	if AVATAR_SOURCE_TO_CLASS[sourceId] ~= nil then
		return nil
	end
	local def = UnitCatalog.getAll()[sourceId :: MatchTypes.UnitId]
	if def ~= nil then
		return def.rarity
	end
	return nil
end

function CombatTelemetry.createMockSnapshot(
	windowId: TelemetryWindowId?,
	scope: TelemetryBoardScope?
): TelemetrySnapshotView
	local mock = CombatTelemetry.createState()
	CombatTelemetry.stepTime(mock, 95, true)
	CombatTelemetry.recordDamage(mock, "C1_Trooper" :: TelemetrySourceId, 14800, 1200, true, true)
	CombatTelemetry.recordDamage(mock, "C1_Trooper" :: TelemetrySourceId, 6400, 800, false, true)
	CombatTelemetry.recordDamage(mock, "R6_Arc" :: TelemetrySourceId, 11200, 6800, true, false)
	CombatTelemetry.recordDebuff(mock, "R6_Arc" :: TelemetrySourceId, 18, 14.4)
	CombatTelemetry.recordSkillCast(mock, "R6_Arc" :: TelemetrySourceId)
	CombatTelemetry.recordDamage(mock, "C2_Marksman" :: TelemetrySourceId, 7600, 400, true, false)
	CombatTelemetry.recordDebuff(mock, "C2_Marksman" :: TelemetrySourceId, 26, 72)
	CombatTelemetry.recordAuraUptime(mock, "C5_Relay" :: TelemetrySourceId, 165)
	CombatTelemetry.recordSkillCast(mock, "C5_Relay" :: TelemetrySourceId)
	CombatTelemetry.recordEnergyGrant(mock, "R4_Capacitor" :: TelemetrySourceId, 280)
	CombatTelemetry.recordSkillCast(mock, "R4_Capacitor" :: TelemetrySourceId)
	CombatTelemetry.recordDamage(mock, "C3_Collector" :: TelemetrySourceId, 3200, 200, false, false)
	CombatTelemetry.recordEconomy(mock, "C3_Collector" :: TelemetrySourceId, 185, 0)
	CombatTelemetry.recordEconomy(mock, "Avatar_Broker" :: TelemetrySourceId, 60, 12)
	CombatTelemetry.recordSkillCast(mock, "Avatar_Broker" :: TelemetrySourceId)

	local resolvedWindow: TelemetryWindowId = windowId or "FullMatch"
	local resolvedScope: TelemetryBoardScope = scope or "Mine"
	local snap = CombatTelemetry.buildSnapshot(mock, resolvedWindow, resolvedScope)
	if #snap.entries == 0 then
		return CombatTelemetry.buildSnapshot(mock, "FullMatch", resolvedScope)
	end
	return snap
end

return table.freeze(CombatTelemetry)
