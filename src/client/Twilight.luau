--!strict
-- Authored HQ uses Lighting as saved. Temporary presets borrow its effects
-- and restore the exact instances when the owning Trove cleans up.
local Lighting = game:GetService("Lighting")
local LobbyLayoutConfig = require("@game/ReplicatedStorage/Shared/Modules/LobbyLayoutConfig")

local Twilight = {}

local function apply(lobby: boolean): () -> ()
	local timeOfDay = Lighting.TimeOfDay
	local latitude = Lighting.GeographicLatitude
	local brightness = Lighting.Brightness
	local exposure = Lighting.ExposureCompensation
	local outdoor = Lighting.OutdoorAmbient
	local ambient = Lighting.Ambient
	local shift = Lighting.ColorShift_Top
	local shadows = Lighting.GlobalShadows
	local borrowed: { Instance } = {}
	for _, child in Lighting:GetChildren() do
		if child:IsA("Sky") or child:IsA("Atmosphere") or child:IsA("PostEffect") then
			table.insert(borrowed, child)
			child.Parent = nil
		end
	end

	local cfg = if lobby then LobbyLayoutConfig.DUSK else LobbyLayoutConfig.LIGHTING
	Lighting.ClockTime = cfg.clockTime
	Lighting.GeographicLatitude = cfg.geographicLatitude
	Lighting.Brightness = cfg.brightness
	Lighting.ExposureCompensation = cfg.exposureCompensation
	Lighting.OutdoorAmbient = Color3.fromHex(cfg.outdoorAmbientHex)
	Lighting.Ambient = Color3.fromHex(cfg.ambientHex)
	Lighting.ColorShift_Top = Color3.fromHex(cfg.colorShiftTopHex)
	Lighting.GlobalShadows = true

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = cfg.atmosphereDensity
	atmosphere.Offset = cfg.atmosphereOffset
	atmosphere.Color = if lobby then Color3.fromRGB(255, 181, 157) else Color3.fromRGB(249, 150, 96)
	atmosphere.Decay = if lobby then Color3.fromRGB(100, 76, 159) else Color3.fromRGB(28, 30, 62)
	atmosphere.Glare = cfg.atmosphereGlare
	atmosphere.Haze = cfg.atmosphereHaze
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = if lobby then cfg.bloomIntensity else 0.52
	bloom.Size = if lobby then cfg.bloomSize else 22
	bloom.Threshold = if lobby then cfg.bloomThreshold else 1.12
	bloom.Parent = Lighting

	local effect: Instance
	if lobby then
		local sky = Instance.new("Sky")
		sky.SunAngularSize = 0
		sky.MoonAngularSize = 0
		sky.CelestialBodiesShown = true
		sky.StarCount = LobbyLayoutConfig.SKYBOX.starCount
		effect = sky
	else
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "MatchArenaColorCorrection"
		cc.Brightness = 0.02
		cc.Contrast = 0.08
		cc.Saturation = 0.1
		cc.TintColor = Color3.fromRGB(244, 248, 255)
		effect = cc
	end
	effect.Parent = Lighting

	return function()
		effect:Destroy()
		bloom:Destroy()
		atmosphere:Destroy()
		Lighting.TimeOfDay = timeOfDay
		Lighting.GeographicLatitude = latitude
		Lighting.Brightness = brightness
		Lighting.ExposureCompensation = exposure
		Lighting.OutdoorAmbient = outdoor
		Lighting.Ambient = ambient
		Lighting.ColorShift_Top = shift
		Lighting.GlobalShadows = shadows
		for _, child in borrowed do
			child.Parent = Lighting
		end
	end
end

function Twilight.applyMatch(): () -> ()
	return apply(false)
end

function Twilight.applyGeneratedLobby(): () -> ()
	return apply(true)
end

return table.freeze(Twilight)
