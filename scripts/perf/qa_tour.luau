--!strict
-- Automated Sky-Carrier Lobby Play-mode QA tour manifest covering all 8 benchmark stations.

export type TourStep = {
	id: string,
	description: string,
	stationId: string?,
	navigationTarget: Vector3?,
	waitSec: number,
}

local QaTour = {}

QaTour.STEPS = {
	{
		id = "spawn_photo",
		description = "Verify elevated South Arrival Photo Deck spawn, Mothership sightline, and Lobby HUD bar",
		stationId = "spawn_photo",
		navigationTarget = Vector3.new(0, 11.5, 76),
		waitSec = 1.0,
	},
	{
		id = "command_tablet",
		description = "Inspect Command Tablet centerpiece and walk-up ProximityPrompt",
		stationId = "command_tablet",
		navigationTarget = Vector3.new(0, 7.5, 14),
		waitSec = 1.0,
	},
	{
		id = "north_launch",
		description = "Inspect North Launch Apron: Mothership Breach, 2P/4P Co-op drop-pods, and Server Buffs",
		stationId = "north_launch",
		navigationTarget = Vector3.new(0, 7.5, -62),
		waitSec = 1.0,
	},
	{
		id = "nw_pier",
		description = "Inspect NW Sunset Pier Leaderboards holo-glass panels and Top-3 Avatar Podiums",
		stationId = "nw_pier",
		navigationTarget = Vector3.new(-62, 3.5, -36),
		waitSec = 1.0,
	},
	{
		id = "west_loadout",
		description = "Inspect West Loadout Wing: Units, Classes, and Charms walk-up stations",
		stationId = "west_loadout",
		navigationTarget = Vector3.new(-66, 3.5, 12),
		waitSec = 1.0,
	},
	{
		id = "east_patrol",
		description = "Inspect East Combat & Patrol Wing: PvP Arena duel pads and AFK Patrol Gold Vault",
		stationId = "east_patrol",
		navigationTarget = Vector3.new(66, 3.5, -18),
		waitSec = 1.0,
	},
	{
		id = "se_rewards",
		description = "Inspect SE Rewards Terrace: Syndicate Shop and Battlepass progression track",
		stationId = "se_rewards",
		navigationTarget = Vector3.new(54, 3.5, 44),
		waitSec = 1.0,
	},
	{
		id = "clan_hall",
		description = "Inspect SW Clan Hall pavilion, holographic Clan Banner, and Clan Shop",
		stationId = "clan_hall",
		navigationTarget = Vector3.new(-54, 3.5, 44),
		waitSec = 1.0,
	},
} :: { TourStep }

return QaTour
