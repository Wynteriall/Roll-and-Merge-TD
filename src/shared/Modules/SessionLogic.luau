--!strict
-- Pure-Luau session launch pad resolution and isolated match arena slot allocation.
-- Zero Roblox runtime dependencies so offline Lune unit tests validate every contract directly.

local LobbyInteractionCatalog = require("./LobbyInteractionCatalog")
local MatchTypes = require("./MatchTypes")

export type ArenaOrigin = {
	x: number,
	y: number,
	z: number,
}

export type LaunchResolution = {
	allowed: boolean,
	padId: string,
	modeId: MatchTypes.LaunchModeId?,
	message: string,
}

export type SlotAllocator = {
	keyToSlot: { [string]: number },
	occupiedSlots: { [number]: boolean },
}

local SessionLogic = {}

SessionLogic.ARENA_BASE_ORIGIN = table.freeze({ x = 1200, y = 0, z = 0 })
SessionLogic.ARENA_SLOT_STRIDE_X = 260
SessionLogic.SOLO_LAUNCH_PAD_ID = "mothership_breach_main"

local function toLaunchModeId(moduleId: string): MatchTypes.LaunchModeId?
	if moduleId == "mothership_breach" then
		return "mothership_breach" :: MatchTypes.LaunchModeId
	elseif moduleId == "coop_2p" then
		return "coop_2p" :: MatchTypes.LaunchModeId
	elseif moduleId == "coop_4p" then
		return "coop_4p" :: MatchTypes.LaunchModeId
	elseif moduleId == "pvp_arena" then
		return "pvp_arena" :: MatchTypes.LaunchModeId
	end
	return nil
end

function SessionLogic.resolveLaunchPad(padId: string): LaunchResolution
	local pad = LobbyInteractionCatalog.getLaunchPad(padId)
	if pad == nil then
		local unknownRes: LaunchResolution = {
			allowed = false,
			padId = padId,
			modeId = nil,
			message = "Unknown launch pad.",
		}
		return table.freeze(unknownRes)
	end

	local modeId: MatchTypes.LaunchModeId? = toLaunchModeId(pad.moduleId)
	if padId == SessionLogic.SOLO_LAUNCH_PAD_ID then
		local soloRes: LaunchResolution = {
			allowed = true,
			padId = padId,
			modeId = "mothership_breach",
			message = "Launching Mothership Breach (Solo)...",
		}
		return table.freeze(soloRes)
	end

	local blockedRes: LaunchResolution = {
		allowed = false,
		padId = padId,
		modeId = modeId,
		message = "Co-op & PvP coming soon — use Mothership Breach for Solo TD!",
	}
	return table.freeze(blockedRes)
end

function SessionLogic.createSlotAllocator(): SlotAllocator
	return {
		keyToSlot = {},
		occupiedSlots = {},
	}
end

function SessionLogic.allocateSlot(allocator: SlotAllocator, key: string): number
	local existing = allocator.keyToSlot[key]
	if existing ~= nil then
		return existing
	end

	local slotIndex = 0
	while allocator.occupiedSlots[slotIndex] == true do
		slotIndex += 1
	end

	allocator.occupiedSlots[slotIndex] = true
	allocator.keyToSlot[key] = slotIndex
	return slotIndex
end

function SessionLogic.releaseSlot(allocator: SlotAllocator, key: string): number?
	local existing = allocator.keyToSlot[key]
	if existing == nil then
		return nil
	end

	allocator.keyToSlot[key] = nil
	allocator.occupiedSlots[existing] = nil
	return existing
end

function SessionLogic.getOriginForSlot(slotIndex: number): ArenaOrigin
	local safeSlot = math.max(0, math.floor(slotIndex))
	local base = SessionLogic.ARENA_BASE_ORIGIN
	return table.freeze({
		x = base.x + safeSlot * SessionLogic.ARENA_SLOT_STRIDE_X,
		y = base.y,
		z = base.z,
	})
end

return table.freeze(SessionLogic)
