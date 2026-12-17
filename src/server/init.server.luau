--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local LobbyBackdrop = require("@self/LobbyBackdrop")

local ok, source = pcall(LobbyBackdrop.stage, game)
if not ok then
	ReplicatedStorage:SetAttribute("BackdropSource", "Invalid")
	error(
		"Invalid or missing lobby sky backdrop. Rebuild with scripts/build-dev.ps1 (or scripts/build-dev.sh) or restore assets/exports/SkyCarrierBackdrop.rbxm from Git: "
			.. tostring(source),
		0
	)
end
ReplicatedStorage:SetAttribute("BackdropSource", source)

local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	StudioBridge.markLiveVm()
end

local DataService = require("@self/Devkit/DataService")
local PerfService = require("@self/Devkit/PerfService")
local LobbyService = require("@self/Services/LobbyService")
local MatchService = require("@self/Services/MatchService")
local ProfileService = require("@self/Services/ProfileService")
local SessionService = require("@self/Services/SessionService")

-- Register game-specific Services from ./Services/ here in startup order.
-- ProfileService must initialize before DataService so it configures the store schema first.
local modules: { { name: string, mod: any } } = {
	{ name = "ProfileService", mod = ProfileService },
	{ name = "DataService", mod = DataService },
	{ name = "LobbyService", mod = LobbyService },
	{ name = "MatchService", mod = MatchService },
	{ name = "SessionService", mod = SessionService },
}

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
