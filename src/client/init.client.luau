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
local ProfileController = require("@self/Controllers/ProfileController")
local SessionController = require("@self/Controllers/SessionController")
local SettingsController = require("@self/Controllers/SettingsController")

-- Register game-specific Controllers from ./Controllers/ here in startup order.
-- SessionController, MatchStateController, ProfileController, and SettingsController boot first so all visual/UI controllers subscribe safely.
local modules: { { name: string, mod: any } } = {
	{ name = "SessionController", mod = SessionController },
	{ name = "MatchStateController", mod = MatchStateController },
	{ name = "ProfileController", mod = ProfileController },
	{ name = "SettingsController", mod = SettingsController },
	{ name = "LobbyVisualController", mod = LobbyVisualController },
	{ name = "LobbyInteractionController", mod = LobbyInteractionController },
	{ name = "LobbyHudController", mod = LobbyHudController },
	{ name = "ArenaController", mod = ArenaController },
	{ name = "BoardVisualController", mod = BoardVisualController },
	{ name = "GridInputController", mod = GridInputController },
	{ name = "HudController", mod = HudController },
}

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
