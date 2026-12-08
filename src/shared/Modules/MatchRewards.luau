--!strict
-- Pure, Roblox-independent End-of-Match reward calculation and formatting helpers.
-- Implements the locked partial-loss (Wave 5+ threshold), milestone bump (10/20/30/40),
-- Wave-50 Victory bonus, and 2x Rewards multiplier rules.

local GameConfig = require("./GameConfig")
local MatchTypes = require("./MatchTypes")

type MatchStatus = MatchTypes.MatchStatus
type MatchEndReason = MatchTypes.MatchEndReason

export type MatchRewardBreakdown = {
	eligible: boolean,
	waveCleared: number,
	milestonesHit: number,
	isVictory: boolean,
	multiplier: number,
	lobbyGold: number,
	scrolls: number,
	charmDust: number,
	profileXp: number,
}

local MatchRewards = {}

MatchRewards.MIN_REWARD_WAVE = 5
MatchRewards.MILESTONE_WAVES = { 10, 20, 30, 40 }

-- Placeholder tuning constants (finalized during the Lobby Economy numeric balance pass)
MatchRewards.LOBBY_GOLD_PER_WAVE = 25
MatchRewards.LOBBY_GOLD_PER_MILESTONE = 120
MatchRewards.LOBBY_GOLD_VICTORY_BONUS = 400

MatchRewards.SCROLLS_PER_WAVE = 0.6
MatchRewards.SCROLLS_PER_MILESTONE = 3
MatchRewards.SCROLLS_VICTORY_BONUS = 10

MatchRewards.CHARM_DUST_PER_WAVE = 3
MatchRewards.CHARM_DUST_PER_MILESTONE = 20
MatchRewards.CHARM_DUST_VICTORY_BONUS = 80

MatchRewards.PROFILE_XP_PER_WAVE = 15
MatchRewards.PROFILE_XP_PER_MILESTONE = 75
MatchRewards.PROFILE_XP_VICTORY_BONUS = 250

function MatchRewards.countMilestonesReached(waveCleared: number): number
	local count = 0
	for i = 1, #MatchRewards.MILESTONE_WAVES do
		if waveCleared >= MatchRewards.MILESTONE_WAVES[i] then
			count += 1
		end
	end
	return count
end

function MatchRewards.calculateRewards(
	status: MatchStatus,
	wave: number,
	doubleRewards: boolean?
): MatchRewardBreakdown
	local isVictory = status == "Won"
	local clampedWave = if isVictory
		then GameConfig.MAX_WAVES
		else math.clamp(math.floor(wave), 0, GameConfig.MAX_WAVES)
	local multiplier = if doubleRewards == true then 2 else 1
	local eligible = isVictory or clampedWave >= MatchRewards.MIN_REWARD_WAVE

	if not eligible then
		return {
			eligible = false,
			waveCleared = clampedWave,
			milestonesHit = 0,
			isVictory = false,
			multiplier = multiplier,
			lobbyGold = 0,
			scrolls = 0,
			charmDust = 0,
			profileXp = 0,
		}
	end

	local milestonesHit = MatchRewards.countMilestonesReached(clampedWave)

	local baseGold = clampedWave * MatchRewards.LOBBY_GOLD_PER_WAVE
		+ milestonesHit * MatchRewards.LOBBY_GOLD_PER_MILESTONE
		+ (if isVictory then MatchRewards.LOBBY_GOLD_VICTORY_BONUS else 0)

	local baseScrolls = math.floor(clampedWave * MatchRewards.SCROLLS_PER_WAVE)
		+ milestonesHit * MatchRewards.SCROLLS_PER_MILESTONE
		+ (if isVictory then MatchRewards.SCROLLS_VICTORY_BONUS else 0)

	local baseDust = clampedWave * MatchRewards.CHARM_DUST_PER_WAVE
		+ milestonesHit * MatchRewards.CHARM_DUST_PER_MILESTONE
		+ (if isVictory then MatchRewards.CHARM_DUST_VICTORY_BONUS else 0)

	local baseXp = clampedWave * MatchRewards.PROFILE_XP_PER_WAVE
		+ milestonesHit * MatchRewards.PROFILE_XP_PER_MILESTONE
		+ (if isVictory then MatchRewards.PROFILE_XP_VICTORY_BONUS else 0)

	return {
		eligible = true,
		waveCleared = clampedWave,
		milestonesHit = milestonesHit,
		isVictory = isVictory,
		multiplier = multiplier,
		lobbyGold = baseGold * multiplier,
		scrolls = baseScrolls * multiplier,
		charmDust = baseDust * multiplier,
		profileXp = baseXp * multiplier,
	}
end

function MatchRewards.formatDuration(elapsedSeconds: number): string
	local clamped = math.max(0, math.floor(elapsedSeconds))
	local minutes = math.floor(clamped / 60)
	local seconds = clamped % 60
	return string.format("%02d:%02d", minutes, seconds)
end

function MatchRewards.getEndReasonHeadline(status: MatchStatus, _endReason: MatchEndReason): string
	if status == "Won" then
		return "VICTORY!"
	end
	return "DEFEAT"
end

function MatchRewards.getEndReasonSubtitle(status: MatchStatus, endReason: MatchEndReason): string
	if status == "Won" or endReason == "VictoryWave50" then
		return "Wave 50 Cleared — Sector Secured!"
	elseif endReason == "OverflowCountdown" then
		return "Mob Cap Overflow Countdown Expired"
	elseif endReason == "BossTimer" then
		return "Chapter Boss Timer Expired"
	end
	return "Match Ended"
end

table.freeze(MatchRewards)

return MatchRewards
