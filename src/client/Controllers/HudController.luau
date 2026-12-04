--!strict
-- Mounts the Vide 0.4.1 MatchHud inside PlayerGui and bridges Charm atoms via VideCharm.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local VideCharm = require("@game/ReplicatedStorage/Packages/VideCharm")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local Theme = require("@game/ReplicatedStorage/Shared/Devkit/Theme")
local MatchTypes = require("@game/ReplicatedStorage/Shared/Modules/MatchTypes")

local MatchHud = require("../UI/MatchHud")
local MatchStateController = require("./MatchStateController")

type UpgradeTrack = MatchTypes.UpgradeTrack

local HUD_GUI_NAME = "RollAndMergeMatchHud"

local HudController = {}

local controllerTrove = Trove.new()
local started = false

local function computeCurrentScale(): number
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return 1
	end
	local vp = camera.ViewportSize
	return Theme.computeViewportScale(vp.X, vp.Y)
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
	screenGui.Parent = playerGui
	controllerTrove:Add(screenGui)

	local scaleSource = Vide.source(computeCurrentScale())

	local function bindCameraViewport(camera: Camera?): ()
		if camera == nil then
			return
		end
		scaleSource(computeCurrentScale())
		controllerTrove:Connect(camera:GetPropertyChangedSignal("ViewportSize"), function()
			scaleSource(computeCurrentScale())
		end)
	end

	bindCameraViewport(Workspace.CurrentCamera)
	controllerTrove:Connect(Workspace:GetPropertyChangedSignal("CurrentCamera"), function()
		bindCameraViewport(Workspace.CurrentCamera)
	end)

	local unmount = Vide.mount(function()
		local matchState = VideCharm.useAtom(MatchStateController.matchStateAtom)
		local selectedTile = VideCharm.useAtom(MatchStateController.selectedTileAtom)

		return MatchHud({
			matchState = matchState,
			selectedTile = selectedTile,
			viewportScale = scaleSource,
			onSummon = MatchStateController.summon,
			onCraftMythic = MatchStateController.craftMythic,
			onMerge = MatchStateController.mergeTile,
			onPeelReroll = MatchStateController.peelRerollTile,
			onSell = MatchStateController.sellTileUnit,
			onPurchaseUpgrade = function(track: UpgradeTrack)
				MatchStateController.purchaseUpgrade(track)
			end,
			onRestart = MatchStateController.restartMatch,
		})
	end, screenGui)

	controllerTrove:Add(unmount)
end

if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
	return StudioBridge.expose("HudController", HudController)
end

return HudController
