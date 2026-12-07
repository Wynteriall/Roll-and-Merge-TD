--!strict

local RunService = game:GetService("RunService")

local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	StudioBridge.markLiveVm()
end

local PerfController = require("@self/Devkit/PerfController")
local ArenaController = require("@self/Controllers/ArenaController")
local BoardVisualController = require("@self/Controllers/BoardVisualController")
local GridInputController = require("@self/Controllers/GridInputController")
local HudController = require("@self/Controllers/HudController")
local LobbyHudController = require("@self/Controllers/LobbyHudController")
local LobbyInteractionController = require("@self/Controllers/LobbyInteractionController")
local LobbyVisualController = require("@self/Controllers/LobbyVisualController")
local MatchStateController = require("@self/Controllers/MatchStateController")
local SceneMode = require("@game/ReplicatedStorage/Shared/Modules/SceneMode")

-- Register game-specific Controllers from ./Controllers/ here in startup order.
-- Archived match controllers stay unwired while SceneMode.ACTIVE == "Lobby".
local modules: { { name: string, mod: any } } = {}

if SceneMode.isLobby() then
	table.insert(modules, { name = "LobbyVisualController", mod = LobbyVisualController })
	table.insert(modules, { name = "LobbyInteractionController", mod = LobbyInteractionController })
	table.insert(modules, { name = "LobbyHudController", mod = LobbyHudController })
else
	table.insert(modules, { name = "MatchStateController", mod = MatchStateController })
	table.insert(modules, { name = "ArenaController", mod = ArenaController })
	table.insert(modules, { name = "BoardVisualController", mod = BoardVisualController })
	table.insert(modules, { name = "GridInputController", mod = GridInputController })
	table.insert(modules, { name = "HudController", mod = HudController })
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	table.insert(modules, { name = "PerfController", mod = PerfController })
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
