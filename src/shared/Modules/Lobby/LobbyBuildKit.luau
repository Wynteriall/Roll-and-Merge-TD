--!strict
-- Shared blocky Luau figure kit and hex color helpers used by Arena unit visuals and Lobby UI.

local LobbyLayoutConfig = require("../LobbyLayoutConfig")

export type PoseStyle =
	"rifle"
	| "shield"
	| "sniper"
	| "duel"
	| "hero"
	| "tactician"
	| "breaker"
	| "broker"

local LobbyBuildKit = {}

function LobbyBuildKit.hexColor3(hex: string): Color3
	local rgb = LobbyLayoutConfig.hexToRgb(hex)
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

local function applyCommonPartHygiene(part: BasePart, canCollide: boolean): ()
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = canCollide
	if not canCollide then
		part.CastShadow = false
		part.CanQuery = false
		part.CanTouch = false
	end
end

function LobbyBuildKit.makePart(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	parent: Instance?,
	transparency: number?,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	if shape ~= nil then
		part.Shape = shape
	end
	if transparency ~= nil then
		part.Transparency = transparency
	end
	applyCommonPartHygiene(part, canCollide)
	if parent ~= nil then
		part.Parent = parent
	end
	return part
end

function LobbyBuildKit.makeNeonStrip(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	parent: Instance,
	transparency: number?
): Part
	return LobbyBuildKit.makePart(
		name,
		size,
		cf,
		color,
		Enum.Material.Neon,
		false,
		parent,
		transparency
	)
end

-- Reusable 7-9 part blocky Roblox character / Defender / Fighter statue (decor-clean, 0 collisions)
function LobbyBuildKit.buildBlockyFigure(
	name: string,
	rootCf: CFrame,
	primaryColor: Color3,
	accentColor: Color3,
	scale: number,
	poseStyle: PoseStyle,
	parent: Instance
): ()
	local darkAlloy = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local s = scale

	-- Legs (standing on rootCf Y=0)
	for _, side in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			name .. (if side < 0 then "_LegL" else "_LegR"),
			Vector3.new(0.85 * s, 1.8 * s, 0.9 * s),
			rootCf * CFrame.new(side * 0.5 * s, 0.9 * s, 0),
			darkAlloy,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end

	-- Torso + chest accent strip
	LobbyBuildKit.makePart(
		name .. "_Torso",
		Vector3.new(1.9 * s, 2.0 * s, 1.05 * s),
		rootCf * CFrame.new(0, 2.8 * s, 0),
		primaryColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		name .. "_ChestCore",
		Vector3.new(0.95 * s, 0.38 * s, 1.15 * s),
		rootCf * CFrame.new(0, 3.05 * s, 0),
		accentColor,
		parent
	)

	-- Head + glowing tactical visor facing local +Z
	LobbyBuildKit.makePart(
		name .. "_Head",
		Vector3.new(1.25 * s, 1.25 * s, 1.25 * s),
		rootCf * CFrame.new(0, 4.45 * s, 0),
		primaryColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		name .. "_Visor",
		Vector3.new(1.05 * s, 0.34 * s, 0.25 * s),
		rootCf * CFrame.new(0, 4.55 * s, 0.56 * s),
		accentColor,
		parent
	)

	-- Arms + pose-specific signature silhouette prop
	if poseStyle == "rifle" or poseStyle == "sniper" then
		LobbyBuildKit.makePart(
			name .. "_ArmL",
			Vector3.new(0.75 * s, 1.75 * s, 0.8 * s),
			rootCf * CFrame.new(-1.35 * s, 2.85 * s, 0.45 * s) * CFrame.Angles(math.rad(-55), 0, 0),
			darkAlloy,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makePart(
			name .. "_ArmR",
			Vector3.new(0.75 * s, 1.75 * s, 0.8 * s),
			rootCf * CFrame.new(1.35 * s, 2.85 * s, 0.55 * s) * CFrame.Angles(math.rad(-75), 0, 0),
			darkAlloy,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		local barrelLen = if poseStyle == "sniper" then 3.4 * s else 2.2 * s
		LobbyBuildKit.makePart(
			name .. "_Weapon",
			Vector3.new(0.38 * s, 0.45 * s, barrelLen),
			rootCf * CFrame.new(0.95 * s, 2.95 * s, 1.2 * s + barrelLen * 0.35),
			darkAlloy,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			name .. "_WeaponGlow",
			Vector3.new(0.2 * s, 0.2 * s, barrelLen * 0.7),
			rootCf * CFrame.new(0.95 * s, 3.12 * s, 1.2 * s + barrelLen * 0.35),
			accentColor,
			parent
		)
	elseif poseStyle == "shield" or poseStyle == "breaker" then
		LobbyBuildKit.makePart(
			name .. "_ArmL",
			Vector3.new(0.9 * s, 1.85 * s, 0.9 * s),
			rootCf * CFrame.new(-1.45 * s, 2.85 * s, 0.35 * s) * CFrame.Angles(math.rad(-35), 0, 0),
			primaryColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makePart(
			name .. "_ArmR",
			Vector3.new(0.9 * s, 1.85 * s, 0.9 * s),
			rootCf * CFrame.new(1.45 * s, 2.9 * s, 0.25 * s) * CFrame.Angles(math.rad(-25), 0, 0),
			primaryColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makePart(
			name .. "_Shield",
			Vector3.new(2.1 * s, 3.1 * s, 0.42 * s),
			rootCf * CFrame.new(-1.4 * s, 2.65 * s, 1.15 * s),
			darkAlloy,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			name .. "_ShieldTrim",
			Vector3.new(0.35 * s, 2.6 * s, 0.5 * s),
			rootCf * CFrame.new(-1.4 * s, 2.65 * s, 1.22 * s),
			accentColor,
			parent
		)
	elseif poseStyle == "duel" then
		LobbyBuildKit.makePart(
			name .. "_ArmL",
			Vector3.new(0.75 * s, 1.75 * s, 0.8 * s),
			rootCf * CFrame.new(-1.35 * s, 2.9 * s, 0.4 * s) * CFrame.Angles(math.rad(-45), 0, 0),
			primaryColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makePart(
			name .. "_ArmR",
			Vector3.new(0.75 * s, 1.75 * s, 0.8 * s),
			rootCf * CFrame.new(1.35 * s, 3.1 * s, 0.65 * s) * CFrame.Angles(math.rad(-85), 0, 0),
			primaryColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
		LobbyBuildKit.makeNeonStrip(
			name .. "_EnergyBlade",
			Vector3.new(0.24 * s, 0.42 * s, 2.8 * s),
			rootCf * CFrame.new(1.35 * s, 3.2 * s, 2.1 * s),
			accentColor,
			parent
		)
	else
		-- Hero / Tactician / Broker balanced stance with shoulder/gear accent
		for _, side in ipairs({ -1, 1 }) do
			LobbyBuildKit.makePart(
				name .. (if side < 0 then "_ArmL" else "_ArmR"),
				Vector3.new(0.78 * s, 1.8 * s, 0.82 * s),
				rootCf
					* CFrame.new(side * 1.38 * s, 2.8 * s, 0)
					* CFrame.Angles(0, 0, side * math.rad(-8)),
				darkAlloy,
				Enum.Material.SmoothPlastic,
				false,
				parent
			)
		end
		if poseStyle == "tactician" then
			LobbyBuildKit.makeNeonStrip(
				name .. "_HoloDrone",
				Vector3.new(0.75 * s, 0.35 * s, 0.75 * s),
				rootCf * CFrame.new(1.55 * s, 4.9 * s, 0.35 * s),
				accentColor,
				parent
			)
		elseif poseStyle == "broker" then
			LobbyBuildKit.makePart(
				name .. "_SupplyPack",
				Vector3.new(1.4 * s, 1.5 * s, 0.65 * s),
				rootCf * CFrame.new(0, 2.95 * s, -0.8 * s),
				accentColor,
				Enum.Material.SmoothPlastic,
				false,
				parent
			)
		end
	end
end

return table.freeze(LobbyBuildKit)
