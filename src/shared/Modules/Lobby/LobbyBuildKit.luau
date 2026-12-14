--!strict
-- Ticket 03: Reusable production-standard blocky Luau construction & 3D signage kit.
-- Uses Concrete floors, SmoothPlastic hardware + selective Neon, zero CSG UnionOperations, zero dynamic lights,
-- strict WorldAuditCore decor hygiene (CastShadow/CanQuery/CanTouch=false when non-collidable),
-- and bounded SurfaceGui displays (MaxDistance <= 60, PixelsPerStud <= 30).

local CollectionService = game:GetService("CollectionService")

local LobbyInteractionCatalog = require("../LobbyInteractionCatalog")
local LobbyLayoutConfig = require("../LobbyLayoutConfig")
local LobbyStationCatalog = require("../LobbyStationCatalog")

export type Vec3 = LobbyLayoutConfig.Vec3
export type ModuleSpec = LobbyLayoutConfig.ModuleSpec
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

-- With getModuleCFrame(), local +Z faces toward the approaching player / Command Dais.
-- On a Roblox Part aligned with baseCf, Enum.NormalId.Back faces local +Z.
LobbyBuildKit.FACE_TOWARD_PLAYER = Enum.NormalId.Back
LobbyBuildKit.FACE_AWAY_FROM_PLAYER = Enum.NormalId.Front

function LobbyBuildKit.hexColor3(hex: string): Color3
	local rgb = LobbyLayoutConfig.hexToRgb(hex)
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

function LobbyBuildKit.toVector3(v: Vec3): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

-- Inverts prototype rotDeg so local +Z points inward toward the Command Dais on all angled stations.
function LobbyBuildKit.getModuleCFrame(mod: ModuleSpec): CFrame
	return CFrame.new(mod.pos.x, mod.pos.y, mod.pos.z) * CFrame.Angles(0, math.rad(-mod.rotDeg), 0)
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

function LobbyBuildKit.makeWedge(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	parent: Instance?,
	transparency: number?
): WedgePart
	local wedge = Instance.new("WedgePart")
	wedge.Name = name
	wedge.Size = size
	wedge.CFrame = cf
	wedge.Color = color
	wedge.Material = material
	if transparency ~= nil then
		wedge.Transparency = transparency
	end
	applyCommonPartHygiene(wedge, canCollide)
	if parent ~= nil then
		wedge.Parent = parent
	end
	return wedge
end

function LobbyBuildKit.makeColliderBox(
	name: string,
	size: Vector3,
	cf: CFrame,
	parent: Instance
): Part
	local box = Instance.new("Part")
	box.Name = name
	box.Size = size
	box.CFrame = cf
	box.Transparency = 1
	box.Material = Enum.Material.SmoothPlastic
	box.Anchored = true
	box.CanCollide = true
	box.CastShadow = false
	box.TopSurface = Enum.SurfaceType.Smooth
	box.BottomSurface = Enum.SurfaceType.Smooth
	box.Parent = parent
	return box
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

-- Upright vertical cylinder: caller passes upright cf, vertical height, and horizontal diameter.
function LobbyBuildKit.makeCylinder(
	name: string,
	height: number,
	diameter: number,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	parent: Instance,
	transparency: number?
): Part
	return LobbyBuildKit.makePart(
		name,
		Vector3.new(height, diameter, diameter),
		cf * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material,
		canCollide,
		parent,
		transparency,
		Enum.PartType.Cylinder
	)
end

function LobbyBuildKit.makeSphere(
	name: string,
	diameter: number,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	parent: Instance,
	transparency: number?
): Part
	return LobbyBuildKit.makePart(
		name,
		Vector3.new(diameter, diameter, diameter),
		cf,
		color,
		material,
		canCollide,
		parent,
		transparency,
		Enum.PartType.Ball
	)
end

function LobbyBuildKit.buildBasePad(
	mod: ModuleSpec,
	baseCf: CFrame,
	parent: Instance,
	padHeight: number?
): (Part, number)
	local h = padHeight or 0.45
	local midColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)

	local pad = LobbyBuildKit.makePart(
		"FootprintPad",
		Vector3.new(mod.size.x, h, mod.size.z),
		baseCf * CFrame.new(0, h * 0.5, 0),
		midColor,
		Enum.Material.SmoothPlastic,
		true,
		parent
	)

	-- Dark alloy bevel rim along back & front edges
	LobbyBuildKit.makePart(
		"PadEdgeFront",
		Vector3.new(mod.size.x + 0.4, h * 0.75, 0.5),
		baseCf * CFrame.new(0, h * 0.375, mod.size.z * 0.5 + 0.1),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)

	-- Crisp glowing accent strip along the approaching front edge (+Z)
	LobbyBuildKit.makeNeonStrip(
		"AccentFrontStrip",
		Vector3.new(mod.size.x - 1.2, 0.16, 0.45),
		baseCf * CFrame.new(0, h + 0.08, mod.size.z * 0.5 - 0.35),
		accentColor,
		parent
	)

	return pad, h
end

function LobbyBuildKit.attachBoundedTextGui(
	hostPart: BasePart,
	face: Enum.NormalId,
	title: string,
	lines: { string }?,
	accentColor: Color3,
	maxDistance: number?,
	bgTransparency: number?
): SurfaceGui
	local limits = LobbyStationCatalog.SIGNAGE_LIMITS
	local clampedDist = math.clamp(maxDistance or limits.maxDistance, 10, limits.maxDistance)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoundedGui_" .. face.Name
	gui.Face = face
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = clampedDist
	gui.PixelsPerStud = limits.pixelsPerStud
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.ClipsDescendants = true

	local bg = Instance.new("Frame")
	bg.Name = "Background"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	bg.BackgroundTransparency = bgTransparency or 0
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local topBar = Instance.new("Frame")
	topBar.Name = "AccentBar"
	topBar.Size = UDim2.fromScale(1, 0.14)
	topBar.BackgroundColor3 = accentColor
	topBar.BorderSizePixel = 0
	topBar.Parent = bg

	local hasLines = lines ~= nil and #lines > 0
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Size = if hasLines then UDim2.fromScale(0.92, 0.34) else UDim2.fromScale(0.92, 0.78)
	titleLabel.Position = UDim2.fromScale(0.04, 0.17)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = title
	titleLabel.TextColor3 = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signText)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextScaled = true
	titleLabel.Parent = bg

	if lines ~= nil and #lines > 0 then
		local count = #lines
		local bodyHeight = 0.44
		local rowHeight = bodyHeight / count
		for idx, lineText in ipairs(lines) do
			local row = Instance.new("TextLabel")
			row.Name = string.format("Line_%02d", idx)
			row.Size = UDim2.fromScale(0.9, rowHeight)
			row.Position = UDim2.fromScale(0.05, 0.53 + (idx - 1) * rowHeight)
			row.BackgroundTransparency = 1
			row.Text = lineText
			row.TextColor3 = if idx == 1
				then accentColor
				else LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signText)
			row.Font = Enum.Font.GothamMedium
			row.TextScaled = true
			row.Parent = bg
		end
	end

	gui.Parent = hostPart
	return gui
end

function LobbyBuildKit.buildOverheadSign(
	mod: ModuleSpec,
	baseCf: CFrame,
	parent: Instance,
	yOffset: number?,
	customWidth: number?,
	zOffset: number?
): Part?
	local meta = LobbyStationCatalog.getStation(mod.id)
	if meta ~= nil and not meta.hasOverheadSign then
		return nil
	end

	local signWidth = customWidth
		or (
			if meta ~= nil and meta.signWidth > 0
				then meta.signWidth
				else math.clamp(mod.size.x * 0.68, 9, 17)
		)
	local signHeight = 3.2
	local signY = yOffset
		or (
			if meta ~= nil and meta.signYOffset > 0
				then meta.signYOffset
				else math.max(mod.size.y + 1.5, 10)
		)
	local signZ = zOffset or 0
	local signCf = baseCf * CFrame.new(0, signY, signZ)

	local frameColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local accentColor = LobbyBuildKit.hexColor3(mod.accentHex)

	local board = LobbyBuildKit.makePart(
		"SignBoard",
		Vector3.new(signWidth, signHeight, 0.55),
		signCf,
		frameColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)

	-- Top and bottom neon trim bars + armored side end-caps
	LobbyBuildKit.makeNeonStrip(
		"SignTrimTop",
		Vector3.new(signWidth + 0.4, 0.22, 0.72),
		signCf * CFrame.new(0, signHeight * 0.5 + 0.11, 0),
		accentColor,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		"SignTrimBot",
		Vector3.new(signWidth + 0.4, 0.18, 0.68),
		signCf * CFrame.new(0, -signHeight * 0.5 - 0.09, 0),
		accentColor,
		parent
	)
	for _, side in ipairs({ -1, 1 }) do
		LobbyBuildKit.makePart(
			if side < 0 then "SignCapL" else "SignCapR",
			Vector3.new(0.45, signHeight + 0.4, 0.8),
			signCf * CFrame.new(side * (signWidth * 0.5 + 0.22), 0, 0),
			frameColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end

	local subLines: { string }? = if meta ~= nil and #meta.subtitle > 0
		then { meta.subtitle }
		else nil
	LobbyBuildKit.attachBoundedTextGui(
		board,
		Enum.NormalId.Back,
		mod.signText,
		subLines,
		accentColor
	)
	LobbyBuildKit.attachBoundedTextGui(
		board,
		Enum.NormalId.Front,
		mod.signText,
		subLines,
		accentColor
	)

	return board
end

function LobbyBuildKit.tagLaunchPadVisual(part: BasePart, padId: string, baseHex: string): ()
	part:SetAttribute("LaunchPadId", padId)
	part:SetAttribute("BaseColorHex", baseHex)
	CollectionService:AddTag(part, LobbyInteractionCatalog.TAG_LAUNCH_PAD_VISUAL)
end

function LobbyBuildKit.buildLaunchPadTrigger(
	padId: string,
	size: Vector3,
	cf: CFrame,
	parent: Instance
): Part
	local spec = LobbyInteractionCatalog.getLaunchPad(padId)
	assert(spec ~= nil, "Unknown launch pad id: " .. padId)

	local trigger = Instance.new("Part")
	trigger.Name = "LaunchTrigger_" .. padId
	trigger.Size = size
	trigger.CFrame = cf
	trigger.Transparency = 1
	trigger.Material = Enum.Material.SmoothPlastic
	trigger.Anchored = true
	trigger.CanCollide = false
	trigger.CastShadow = false
	trigger.CanQuery = true
	trigger.CanTouch = true
	trigger.TopSurface = Enum.SurfaceType.Smooth
	trigger.BottomSurface = Enum.SurfaceType.Smooth
	trigger:SetAttribute("IsInteractable", true)
	trigger:SetAttribute("IsTrigger", true)
	trigger:SetAttribute("LobbyTriggerKind", "LaunchPad")
	trigger:SetAttribute("LaunchPadId", spec.padId)
	trigger:SetAttribute("ModuleId", spec.moduleId)
	trigger:SetAttribute("PadLabel", spec.label)
	trigger:SetAttribute("PadCapacity", spec.capacity)
	CollectionService:AddTag(trigger, LobbyInteractionCatalog.TAG_LAUNCH_PAD)
	trigger.Parent = parent
	return trigger
end

function LobbyBuildKit.buildStationPrompt(
	stationId: string,
	cf: CFrame,
	parent: Instance
): (Part, ProximityPrompt)
	local spec = LobbyInteractionCatalog.getStationPrompt(stationId)
	assert(spec ~= nil, "Unknown station prompt id: " .. stationId)

	local anchor = Instance.new("Part")
	anchor.Name = "StationInteract_" .. stationId
	anchor.Size = Vector3.new(2, 2, 2)
	anchor.CFrame = cf
	anchor.Transparency = 1
	anchor.Material = Enum.Material.SmoothPlastic
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CastShadow = false
	anchor.CanQuery = true
	anchor.CanTouch = false
	anchor.TopSurface = Enum.SurfaceType.Smooth
	anchor.BottomSurface = Enum.SurfaceType.Smooth
	anchor:SetAttribute("IsInteractable", true)
	anchor:SetAttribute("LobbyTriggerKind", "StationPrompt")
	anchor:SetAttribute("StationId", spec.stationId)
	anchor.Parent = parent

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StationPrompt"
	prompt.ActionText = spec.actionText
	prompt.ObjectText = spec.objectText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = spec.maxActivationDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Style = Enum.ProximityPromptStyle.Default
	prompt:SetAttribute("StationId", spec.stationId)
	CollectionService:AddTag(prompt, LobbyInteractionCatalog.TAG_STATION_PROMPT)
	prompt.Parent = anchor

	return anchor, prompt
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
