--!strict
-- Mounts the Vide 0.4.1 MatchHud inside PlayerGui and bridges Charm atoms via VideCharm.
-- Session-aware: enables screenGui only while SessionController is in "Match" mode.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local VideCharm = require("@game/ReplicatedStorage/Packages/VideCharm")
local PerfMonitor = require("@game/ReplicatedStorage/Shared/Devkit/PerfMonitor")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchViewCodec = require("@game/ReplicatedStorage/Shared/Modules/MatchViewCodec")
local PlayerSettings = require("@game/ReplicatedStorage/Shared/Modules/PlayerSettings")

local MatchHud = require("../UI/MatchHud")
local MatchStateController = require("./MatchStateController")
local SessionController = require("./SessionController")
local SettingsController = require("./SettingsController")

local HUD_GUI_NAME = "RollAndMergeMatchHud"
local TELEMETRY_SAMPLE_INTERVAL = 0.5

local MATCH_ACTIONS: MatchViewCodec.MatchActionSink = table.freeze({
	summon = MatchStateController.summon,
	mergeTile = MatchStateController.mergeTile,
	peelRerollTile = MatchStateController.peelRerollTile,
	sellTileUnit = MatchStateController.sellTileUnit,
	purchaseUpgrade = MatchStateController.purchaseUpgrade,
	selectDraftPick = MatchStateController.selectDraftPick,
	triggerBounty = MatchStateController.triggerBounty,
	castAvatarSkill = MatchStateController.castAvatarSkill,
	toggleAvatarMoveMode = MatchStateController.toggleAvatarMoveMode,
	restartMatch = MatchStateController.restartMatch,
	returnToLobby = SessionController.requestReturnToLobby,
	setTelemetrySubscription = MatchStateController.setTelemetrySubscription,
})

local SETTINGS_ACTIONS: PlayerSettings.SettingsActionSink = table.freeze({
	toggleOpen = SettingsController.toggleOpen,
	close = function()
		SettingsController.setOpen(false)
	end,
	updateSetting = SettingsController.updateSetting,
	applyPerformancePreset = SettingsController.applyPerformancePreset,
	resetTab = SettingsController.resetTab,
	resetAll = SettingsController.resetAll,
})

local HudController = {}

local controllerTrove = Trove.new()
local started = false
local mountedGui: ScreenGui? = nil

local function computeCurrentScale(): number
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return 1
	end
	local vp = camera.ViewportSize
	return Theme.computeViewportScale(vp.X, vp.Y)
end

local function readPingMs(): number
	local ok, value = pcall(function(): number
		local net = Stats:FindFirstChild("Network")
		if net == nil then
			return 0
		end
		local serverStats = net:FindFirstChild("ServerStatsItem")
		if serverStats == nil then
			return 0
		end
		local pingItem = serverStats:FindFirstChild("Data Ping")
		if pingItem ~= nil and pingItem:IsA("StatsItem") then
			return math.floor(pingItem:GetValue() + 0.5)
		end
		return 0
	end)
	return if ok and type(value) == "number" then math.max(0, value) else 0
end

function HudController.Init(_registry: { [string]: any }): ()
	debug.setmemorycategory("HudController")
end

function HudController.Start(): ()
	if started then
		return
	end
	started = true

	local localPlayer = Players.LocalPlayer
	if localPlayer == nil then
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
		or localPlayer:WaitForChild("PlayerGui", 10)
	if playerGui == nil then
		return
	end

	local existing = playerGui:FindFirstChild(HUD_GUI_NAME)
	if existing ~= nil then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = HUD_GUI_NAME
	screenGui.ScreenInsets = Theme.Layout.SafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 10
	screenGui.Enabled = SessionController.isMatchMode()
	screenGui.Parent = playerGui
	controllerTrove:Add(screenGui)
	mountedGui = screenGui

	controllerTrove:Add(Charm.subscribe(SessionController.sessionAtom, function(session)
		screenGui.Enabled = session.mode == "Match"
		if session.mode ~= "Match" then
			SettingsController.setOpen(false)
		end
	end))

	local baseScaleSource = Vide.source(computeCurrentScale())
	local fpsPingSource = Vide.source("60 FPS | 0 ms")
	local cameraTrove = controllerTrove:Extend()

	local frameCount = 0
	local frameAccum = 0
	controllerTrove:Connect(
		RunService.RenderStepped,
		PerfMonitor.wrapDt("HudController.FpsPing", function(dt: number)
			if
				not SessionController.isMatchMode()
				or not SettingsController.getSettings().showFpsPing
			then
				frameCount = 0
				frameAccum = 0
				return
			end
			frameCount += 1
			frameAccum += dt
			if frameAccum >= TELEMETRY_SAMPLE_INTERVAL then
				local fps = math.floor((frameCount / frameAccum) + 0.5)
				local ping = readPingMs()
				fpsPingSource(string.format("%d FPS | %d ms", fps, ping))
				frameCount = 0
				frameAccum = 0
			end
		end)
	)

	local function bindCameraViewport(camera: Camera?): ()
		cameraTrove:Clean()
		if camera == nil then
			return
		end
		baseScaleSource(computeCurrentScale())
		cameraTrove:Connect(camera:GetPropertyChangedSignal("ViewportSize"), function()
			baseScaleSource(computeCurrentScale())
		end)
	end

	bindCameraViewport(Workspace.CurrentCamera)
	controllerTrove:Connect(Workspace:GetPropertyChangedSignal("CurrentCamera"), function()
		bindCameraViewport(Workspace.CurrentCamera)
	end)

	local unmount = Vide.mount(function()
		local matchState = VideCharm.useAtom(MatchStateController.matchStateAtom)
		local telemetry = VideCharm.useAtom(MatchStateController.telemetryAtom)
		local selectedTile = VideCharm.useAtom(MatchStateController.selectedTileAtom)
		local avatarMoveMode = VideCharm.useAtom(MatchStateController.avatarMoveModeAtom)
		local settings = VideCharm.useAtom(SettingsController.settingsAtom)
		local settingsOpen = VideCharm.useAtom(SettingsController.settingsOpenAtom)

		local effectiveScale = Vide.derive(function(): number
			return math.clamp(
				baseScaleSource() * PlayerSettings.getHudScaleMultiplier(settings()),
				0.65,
				1.5
			)
		end)

		return MatchHud({
			matchState = matchState,
			telemetry = telemetry,
			selectedTile = selectedTile,
			avatarMoveMode = avatarMoveMode,
			settings = settings,
			settingsOpen = settingsOpen,
			viewportScale = effectiveScale,
			fpsPingText = fpsPingSource,
			matchActions = MATCH_ACTIONS,
			settingsActions = SETTINGS_ACTIONS,
		})
	end, screenGui)

	controllerTrove:Add(unmount)
end

function HudController.getScreenGui(): ScreenGui?
	return mountedGui
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("HudController", HudController)
end

return HudController
