--!strict

local RunService = game:GetService("RunService")

local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	StudioBridge.markLiveVm()
end

local DataService = require("@self/Devkit/DataService")
local PerfService = require("@self/Devkit/PerfService")
local LobbyService = require("@self/Services/LobbyService")
local MatchService = require("@self/Services/MatchService")
local SceneMode = require("@game/ReplicatedStorage/Shared/Modules/SceneMode")

-- Register game-specific Services from ./Services/ here in startup order.
-- Archived MatchService stays unwired while SceneMode.ACTIVE == "Lobby".
local modules: { { name: string, mod: any } } = {
	{ name = "DataService", mod = DataService },
}

if SceneMode.isLobby() then
	table.insert(modules, { name = "LobbyService", mod = LobbyService })
else
	table.insert(modules, { name = "MatchService", mod = MatchService })
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	table.insert(modules, { name = "PerfService", mod = PerfService })
end

local registry: { [string]: any } = {}
for _, entry in ipairs(modules) do
	registry[entry.name] = entry.mod
end

for _, entry in ipairs(modules) do
	if type(entry.mod.Init) == "function" then
		entry.mod.Init(registry)
	end
end

for _, entry in ipairs(modules) do
	if type(entry.mod.Start) == "function" then
		entry.mod.Start()
	end
end
