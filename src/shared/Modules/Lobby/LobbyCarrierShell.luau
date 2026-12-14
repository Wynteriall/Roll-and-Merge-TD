--!strict
-- Ticket 08 (Server): Production Sky-Carrier exterior hull polish:
-- Twilight Lighting preset, sloped armored undersides, 4 corner hover-thruster pods,
-- illuminated Tier 1/2/3 staircases, glass/cable safety railings, twin Arrival Photo Deck pylons,
-- and HQSpawnLocation facing North (-Z).

local LobbyLayoutConfig = require("../LobbyLayoutConfig")
local LobbyBuildKit = require("./LobbyBuildKit")

type StairSpec = LobbyLayoutConfig.StairSpec
type RailingSpec = LobbyLayoutConfig.RailingSpec
type ThrusterSpec = LobbyLayoutConfig.ThrusterSpec

local LobbyCarrierShell = {}

function LobbyCarrierShell.applyTwilightLighting(lighting: Lighting, lobby: boolean?): ()
	local cfg = if lobby then LobbyLayoutConfig.DUSK else LobbyLayoutConfig.LIGHTING
	pcall(function()
		lighting.PrioritizeLightingQuality = cfg.prioritizeLightingQuality
	end)
	lighting.ClockTime = cfg.clockTime
	lighting.GeographicLatitude = cfg.geographicLatitude
	lighting.Brightness = cfg.brightness
	lighting.ExposureCompensation = cfg.exposureCompensation
	lighting.OutdoorAmbient = LobbyBuildKit.hexColor3(cfg.outdoorAmbientHex)
	lighting.Ambient = LobbyBuildKit.hexColor3(cfg.ambientHex)
	lighting.ColorShift_Top = LobbyBuildKit.hexColor3(cfg.colorShiftTopHex)
	lighting.GlobalShadows = true

	local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere == nil then
		local created = Instance.new("Atmosphere")
		created.Parent = lighting
		atmosphere = created
	end
	if atmosphere ~= nil then
		atmosphere.Density = cfg.atmosphereDensity
		atmosphere.Offset = cfg.atmosphereOffset
		atmosphere.Color = if lobby
			then Color3.fromRGB(255, 181, 157)
			else Color3.fromRGB(249, 150, 96)
		atmosphere.Decay = if lobby
			then Color3.fromRGB(100, 76, 159)
			else Color3.fromRGB(28, 30, 62)
		atmosphere.Glare = cfg.atmosphereGlare
		atmosphere.Haze = cfg.atmosphereHaze
	end

	local bloom = lighting:FindFirstChildOfClass("BloomEffect")
	if bloom == nil then
		local created = Instance.new("BloomEffect")
		created.Parent = lighting
		bloom = created
	end
	if bloom ~= nil then
		bloom.Enabled = true
		bloom.Intensity = cfg.bloomIntensity
		bloom.Size = cfg.bloomSize
		bloom.Threshold = cfg.bloomThreshold
	end

	-- Disable DepthOfField so the forced-perspective Mothership stays razor-sharp
	for _, child in ipairs(lighting:GetChildren()) do
		if child:IsA("DepthOfFieldEffect") then
			child.Enabled = false
		end
	end
end

local function buildStaircase(stair: StairSpec, parent: Folder): ()
	local stairFolder = Instance.new("Folder")
	stairFolder.Name = stair.id
	stairFolder.Parent = parent

	local fromY = LobbyLayoutConfig.TIERS[stair.fromTier]
	local toY = LobbyLayoutConfig.TIERS[stair.toTier]
	local totalRise = fromY - toY
	local stepRise = totalRise / stair.steps
	local stepDepth = stair.run / stair.steps

	local treadColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.FLOOR.tread)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local accentColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.primaryAccent)
	local dirVec = LobbyBuildKit.toVector3(stair.dir)
	local centerPos = LobbyBuildKit.toVector3(stair.pos)
	local isZRun = math.abs(stair.dir.z) > 0.5

	for i = 1, stair.steps do
		local frac = (i - 0.5) / stair.steps
		local offsetAlong = (frac - 0.5) * stair.run
		local topY = fromY - (i - 1) * stepRise
		local stepHeight = math.max(0.25, topY - toY)
		local stepCenter = Vector3.new(
			centerPos.X + dirVec.X * offsetAlong,
			toY + stepHeight * 0.5,
			centerPos.Z + dirVec.Z * offsetAlong
		)
		local size = if isZRun
			then Vector3.new(stair.width, stepHeight, stepDepth + 0.1)
			else Vector3.new(stepDepth + 0.1, stepHeight, stair.width)

		LobbyBuildKit.makePart(
			string.format("Step_%02d", i),
			size,
			CFrame.new(stepCenter),
			treadColor,
			Enum.Material.Concrete,
			true,
			stairFolder
		)

		-- Paired amber end markers leave the middle of the tread clear.
		if i == 1 or i == stair.steps then
			local edge = CFrame.lookAt(stepCenter, stepCenter + dirVec)
			for _, side in ipairs({ -1, 1 }) do
				LobbyBuildKit.makeNeonStrip(
					string.format("StepMarker_%02d_%d", i, side),
					Vector3.new(1.8, 0.08, 0.32),
					edge * CFrame.new(side * (stair.width * 0.5 - 1.5), stepHeight * 0.5 + 0.04, 0),
					LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.stepMarker),
					stairFolder
				)
			end
		end
	end

	-- Armored sloped outer stringer beams + cyan neon edge rails
	local halfW = stair.width * 0.5 + 0.45
	local slopeLen = math.sqrt(stair.run * stair.run + totalRise * totalRise)
	local pitchRad = math.atan2(totalRise, stair.run)

	for _, side in ipairs({ -1, 1 }) do
		local tag = if side < 0 then "Left" else "Right"
		local stringerSize = if isZRun
			then Vector3.new(0.7, 1.0, slopeLen)
			else Vector3.new(slopeLen, 1.0, 0.7)
		local trimSize = if isZRun
			then Vector3.new(0.32, 0.24, slopeLen)
			else Vector3.new(slopeLen, 0.24, 0.32)

		local basePos = if isZRun
			then Vector3.new(centerPos.X + side * halfW, (fromY + toY) * 0.5 + 0.25, centerPos.Z)
			else Vector3.new(
				centerPos.X,
				(fromY + toY) * 0.5 + 0.25,
				centerPos.Z + side * halfW
			)

		local cf = CFrame.new(basePos)
		if isZRun then
			cf *= CFrame.Angles(stair.dir.z * pitchRad, 0, 0)
		else
			cf *= CFrame.Angles(0, 0, -stair.dir.x * pitchRad)
		end

		LobbyBuildKit.makePart(
			"Stringer_" .. tag,
			stringerSize,
			cf,
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			stairFolder
		)
		LobbyBuildKit.makeNeonStrip(
			"Trim_" .. tag,
			trimSize,
			cf * CFrame.new(0, 0.58, 0),
			accentColor,
			stairFolder
		)
	end
end

local function buildRailing(rail: RailingSpec, parent: Folder): ()
	local p0 = LobbyBuildKit.toVector3(rail.startPos)
	local p1 = LobbyBuildKit.toVector3(rail.endPos)
	local delta = p1 - p0
	local length = delta.Magnitude
	if length < 0.5 then
		return
	end

	local mid = (p0 + p1) * 0.5
	local lookCf = CFrame.lookAt(mid, p1)
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local cableColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.deckMid)
	local accentColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.primaryAccent)

	-- Full-height invisible solid safety collider (Transparency = 1 -> zero transparent overdraw)
	LobbyBuildKit.makeColliderBox(
		rail.id .. "_Collider",
		Vector3.new(0.55, rail.height + 0.4, length),
		lookCf * CFrame.new(0, rail.height * 0.5 + 0.2, 0),
		parent
	)

	-- Sleek dark-alloy top handrail + cyan neon cap
	LobbyBuildKit.makePart(
		rail.id .. "_TopRail",
		Vector3.new(0.42, 0.28, length),
		lookCf * CFrame.new(0, rail.height - 0.14, 0),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	LobbyBuildKit.makeNeonStrip(
		rail.id .. "_Accent",
		Vector3.new(0.2, 0.14, length),
		lookCf * CFrame.new(0, rail.height + 0.07, 0),
		accentColor,
		parent
	)

	-- Two crisp horizontal tension cables (opaque, open sightlines over the clouds)
	for idx, cableFrac in ipairs({ 0.35, 0.65 }) do
		LobbyBuildKit.makePart(
			string.format("%s_Cable_%d", rail.id, idx),
			Vector3.new(0.14, 0.14, length),
			lookCf * CFrame.new(0, rail.height * cableFrac, 0),
			cableColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end

	-- Stanchion posts at ends and every ~18 studs
	local postCount = math.max(2, math.floor(length / 18) + 1)
	for i = 0, postCount - 1 do
		local frac = i / (postCount - 1)
		local zOff = (frac - 0.5) * length
		LobbyBuildKit.makePart(
			string.format("%s_Post_%02d", rail.id, i + 1),
			Vector3.new(0.48, rail.height, 0.48),
			lookCf * CFrame.new(0, rail.height * 0.5, zOff),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end

	-- Subtle architectural glass panel ONLY on Tier 3 Arrival Deck & Tier 2 North Breach Pier (<= 10 total)
	if rail.tier == "top" or rail.tier == "mid" then
		LobbyBuildKit.makePart(
			rail.id .. "_Glass",
			Vector3.new(0.12, rail.height * 0.72, length - 0.6),
			lookCf * CFrame.new(0, rail.height * 0.48, 0),
			accentColor,
			Enum.Material.SmoothPlastic,
			false,
			parent,
			0.82
		)
	end
end

local function buildHoverThruster(thruster: ThrusterSpec, parent: Folder): ()
	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	local glowColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.thrusterGlow)
	local center = LobbyBuildKit.toVector3(thruster.pos)
	local r = thruster.radius
	local h = thruster.height

	-- Upper armored mounting collar bolted into carrier hull underside
	LobbyBuildKit.makeCylinder(
		thruster.id .. "_Collar",
		3.0,
		r * 2.25,
		CFrame.new(center.X, center.Y + h * 0.5 + 1.2, center.Z),
		darkSlate,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)

	-- Main turbine nacelle housing
	LobbyBuildKit.makeCylinder(
		thruster.id .. "_Pod",
		h,
		r * 2.0,
		CFrame.new(center),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		parent
	)

	-- 4 symmetrical armored stabilizer fins around the thruster pod
	for finIdx = 0, 3 do
		local ang = math.rad(finIdx * 90 + 45)
		local finPos = CFrame.new(center.X, center.Y, center.Z)
			* CFrame.Angles(0, ang, 0)
			* CFrame.new(0, 0.5, r + 1.1)
		LobbyBuildKit.makePart(
			string.format("%s_Fin_%d", thruster.id, finIdx + 1),
			Vector3.new(1.5, h * 0.85, 2.8),
			finPos,
			darkSlate,
			Enum.Material.SmoothPlastic,
			false,
			parent
		)
	end

	-- Recessed bright #38BDF8 downward neon thruster ring + hot inner core
	LobbyBuildKit.makeCylinder(
		thruster.id .. "_GlowRing",
		1.4,
		r * 1.75,
		CFrame.new(center.X, center.Y - h * 0.5 - 0.4, center.Z),
		glowColor,
		Enum.Material.Neon,
		false,
		parent
	)
	LobbyBuildKit.makeCylinder(
		thruster.id .. "_InnerNozzle",
		1.8,
		r * 1.05,
		CFrame.new(center.X, center.Y - h * 0.5 - 0.8, center.Z),
		LobbyBuildKit.hexColor3("#E0F2FE"),
		Enum.Material.Neon,
		false,
		parent
	)

	-- Subtle layered downward thruster plume accent (2 tapered rings, decor-clean)
	LobbyBuildKit.makeCylinder(
		thruster.id .. "_PlumeUpper",
		5.0,
		r * 1.35,
		CFrame.new(center.X, center.Y - h * 0.5 - 3.8, center.Z),
		glowColor,
		Enum.Material.Neon,
		false,
		parent,
		0.62
	)
	LobbyBuildKit.makeCylinder(
		thruster.id .. "_PlumeLower",
		6.5,
		r * 0.85,
		CFrame.new(center.X, center.Y - h * 0.5 - 8.5, center.Z),
		glowColor,
		Enum.Material.Neon,
		false,
		parent,
		0.8
	)
end

-- A static, soft-edged mask bundled with Roblox. Concrete supplies the fine grain.
local WEAR_MASK = "rbxasset://textures/particles/smoke_main.dds"

-- Stretch each mask once. Tiling it across a slab produces visible rows at high camera angles.
local function addWearMark(
	parent: Folder,
	name: string,
	cf: CFrame,
	width: number,
	depth: number,
	transparency: number
): ()
	local tint = LobbyBuildKit.hexColor3(LobbyLayoutConfig.FLOOR.scuff)
	local mark = LobbyBuildKit.makePart(
		name,
		Vector3.new(width, 0.05, depth),
		cf * CFrame.new(0, -0.005, 0),
		tint,
		Enum.Material.SmoothPlastic,
		false,
		parent,
		1
	)
	local wear = Instance.new("Decal")
	wear.Name = "TrafficWear"
	wear.Face = Enum.NormalId.Top
	wear.Texture = WEAR_MASK
	wear.Color3 = tint
	wear.Transparency = transparency
	wear.Parent = mark
end

local function addDeckWear(parent: Folder): ()
	local rng = Random.new(LobbyLayoutConfig.FLOOR.wearSeed)
	for _, slab in ipairs(LobbyLayoutConfig.DECK_SLABS) do
		local y = LobbyLayoutConfig.TIERS[slab.tier]
		local count = math.floor(slab.size.x * slab.size.z / 720)
		for i = 1, count do
			-- A bounding circle keeps rotated marks inside the slab at every angle.
			local radius =
				math.min(rng:NextNumber(6, 13), math.min(slab.size.x, slab.size.z) * 0.45)
			local halfX = slab.size.x * 0.5 - radius
			local halfZ = slab.size.z * 0.5 - radius
			local x = slab.pos.x + rng:NextNumber(-halfX, halfX)
			local z = slab.pos.z + rng:NextNumber(-halfZ, halfZ)
			local covered = false
			for _, other in ipairs(LobbyLayoutConfig.DECK_SLABS) do
				if
					LobbyLayoutConfig.TIERS[other.tier] > y
					and math.abs(x - other.pos.x) <= other.size.x * 0.5
					and math.abs(z - other.pos.z) <= other.size.z * 0.5
				then
					covered = true
					break
				end
			end
			if not covered then
				addWearMark(
					parent,
					slab.id .. "_Wear_" .. i,
					CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
					radius * 1.65,
					radius * rng:NextNumber(0.45, 1.1),
					rng:NextNumber(0.52, 0.8)
				)
			end
		end
	end

	for _, stair in ipairs(LobbyLayoutConfig.STAIRS) do
		local down = LobbyBuildKit.toVector3(stair.dir)
		local foot = LobbyBuildKit.toVector3(stair.pos) + down * (stair.run * 0.5)
		local origin = Vector3.new(foot.X, LobbyLayoutConfig.TIERS[stair.toTier], foot.Z)
		local cf = CFrame.lookAt(origin, origin + down)
		addWearMark(
			parent,
			stair.id .. "_LandingWear",
			cf * CFrame.new(rng:NextNumber(-1, 1), 0.01, -5),
			stair.width * rng:NextNumber(0.55, 0.75),
			rng:NextNumber(7, 10),
			rng:NextNumber(0.36, 0.54)
		)
	end
end

-- The point of each chevron faces north (-Z), toward the command tablet and breach pier.
local function buildRunway(
	parent: Folder,
	name: string,
	tier: LobbyLayoutConfig.TierId,
	z: number,
	length: number
): ()
	local hq = LobbyLayoutConfig.PALETTE.hq
	local center = CFrame.new(0, LobbyLayoutConfig.TIERS[tier] + 0.05, z)
	LobbyBuildKit.makePart(
		name,
		Vector3.new(3.2, 0.08, length),
		center,
		LobbyBuildKit.hexColor3(hq.hullTrim),
		Enum.Material.SmoothPlastic,
		false,
		parent
	)
	local count = math.floor(length / 4)
	local accent = LobbyBuildKit.hexColor3(hq.primaryAccent)
	for i = 1, count do
		local offset = ((i - 0.5) / count - 0.5) * length
		for _, side in ipairs({ -1, 1 }) do
			LobbyBuildKit.makeNeonStrip(
				string.format("%s_Guide_%d_%d", name, i, side),
				Vector3.new(1.34, 0.06, 0.32),
				center
					* CFrame.new(side * 0.58, 0.07, offset)
					* CFrame.Angles(0, -side * math.rad(30), 0),
				accent,
				parent
			)
		end
	end
end

function LobbyCarrierShell.buildCarrierShell(root: Folder): ()
	local deckFolder = Instance.new("Folder")
	deckFolder.Name = "DeckTiers"
	deckFolder.Parent = root

	local trimColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.hullTrim)
	local darkSlate = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.signBackground)
	local accentColor = LobbyBuildKit.hexColor3(LobbyLayoutConfig.PALETTE.hq.primaryAccent)

	-- 1. All 11 symmetrical deck slabs + multi-stepped sloped armored hull undersides
	for _, slab in ipairs(LobbyLayoutConfig.DECK_SLABS) do
		LobbyBuildKit.makePart(
			slab.id,
			LobbyBuildKit.toVector3(slab.size),
			CFrame.new(LobbyBuildKit.toVector3(slab.pos)),
			LobbyBuildKit.hexColor3(slab.colorHex),
			Enum.Material.Concrete,
			true,
			deckFolder
		)

		-- Upper armored hull fascia band
		LobbyBuildKit.makePart(
			slab.id .. "_HullUpper",
			Vector3.new(slab.size.x - 1.2, 2.4, slab.size.z - 1.2),
			CFrame.new(slab.pos.x, slab.pos.y - slab.size.y * 0.5 - 1.2, slab.pos.z),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			deckFolder
		)

		-- Tapered deeper armored keel plate on Tier 1 outer slabs for dreadnought-carrier depth
		if slab.tier == "base" and slab.size.x >= 34 then
			LobbyBuildKit.makePart(
				slab.id .. "_HullKeel",
				Vector3.new(slab.size.x - 10, 3.2, slab.size.z - 10),
				CFrame.new(slab.pos.x, slab.pos.y - slab.size.y * 0.5 - 4.0, slab.pos.z),
				darkSlate,
				Enum.Material.SmoothPlastic,
				false,
				deckFolder
			)
		end
	end

	-- Sloped armored WedgePart hull skirts along outer West/East flanks & North prow
	for _, side in ipairs({ -1, 1 }) do
		LobbyBuildKit.makeWedge(
			if side < 0 then "HullSkirt_West" else "HullSkirt_East",
			Vector3.new(90, 5.2, 6.0),
			CFrame.new(side * 91.0, -6.2, 1) * CFrame.Angles(0, side * math.rad(90), math.rad(180)),
			trimColor,
			Enum.Material.SmoothPlastic,
			false,
			deckFolder
		)
	end
	LobbyBuildKit.makeWedge(
		"HullSkirt_NorthProw",
		Vector3.new(28, 5.0, 7.0),
		CFrame.new(0, -6.0, -88) * CFrame.Angles(0, 0, math.rad(180)),
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		deckFolder
	)

	addDeckWear(deckFolder)
	buildRunway(deckFolder, "Runway_T3", "top", 62, 14)
	buildRunway(deckFolder, "Runway_T2_South", "mid", 31, 22)
	buildRunway(deckFolder, "Runway_T1_North", "base", -37.5, 17)

	-- 2. Illuminated walkable staircases
	local stairsFolder = Instance.new("Folder")
	stairsFolder.Name = "Stairs"
	stairsFolder.Parent = root
	for _, stair in ipairs(LobbyLayoutConfig.STAIRS) do
		buildStaircase(stair, stairsFolder)
	end

	-- 3. Glass/cable perimeter safety railings
	local railingsFolder = Instance.new("Folder")
	railingsFolder.Name = "Railings"
	railingsFolder.Parent = root
	for _, rail in ipairs(LobbyLayoutConfig.RAILINGS) do
		buildRailing(rail, railingsFolder)
	end

	-- 4. Four symmetrical corner underside hover-thruster pods
	local thrustersFolder = Instance.new("Folder")
	thrustersFolder.Name = "HoverThrusters"
	thrustersFolder.Parent = root
	for _, thruster in ipairs(LobbyLayoutConfig.HOVER_THRUSTERS) do
		buildHoverThruster(thruster, thrustersFolder)
	end

	-- 5. Upgraded Twin Arrival Photo Deck framing pylons + HQSpawnLocation facing North (-Z)
	local arrivalFolder = Instance.new("Folder")
	arrivalFolder.Name = "ArrivalFraming"
	arrivalFolder.Parent = root

	for _, side in ipairs({ -1, 1 }) do
		local tag = if side < 0 then "West" else "East"
		local px = side * 24

		-- Stepped base plinth + armored pylon tower + angled upper shoulder + dual cyan channels
		LobbyBuildKit.makePart(
			"PhotoPylonBase_" .. tag,
			Vector3.new(4.6, 2.0, 4.6),
			CFrame.new(px, 9.0, 76),
			darkSlate,
			Enum.Material.SmoothPlastic,
			true,
			arrivalFolder
		)
		LobbyBuildKit.makePart(
			"PhotoPylon_" .. tag,
			Vector3.new(3.2, 13.5, 3.2),
			CFrame.new(px, 16.5, 76),
			trimColor,
			Enum.Material.SmoothPlastic,
			true,
			arrivalFolder
		)
		LobbyBuildKit.makeWedge(
			"PhotoPylonShoulder_" .. tag,
			Vector3.new(3.0, 3.0, 2.2),
			CFrame.new(px - side * 1.4, 21.8, 76) * CFrame.Angles(0, side * math.rad(90), 0),
			darkSlate,
			Enum.Material.SmoothPlastic,
			false,
			arrivalFolder
		)
		LobbyBuildKit.makeNeonStrip(
			"PhotoPylonGlowInner_" .. tag,
			Vector3.new(0.45, 11.8, 0.55),
			CFrame.new(px - side * 1.68, 16.2, 76),
			accentColor,
			arrivalFolder
		)
		LobbyBuildKit.makeNeonStrip(
			"PhotoPylonBeacon_" .. tag,
			Vector3.new(2.2, 0.65, 2.2),
			CFrame.new(px, 23.55, 76),
			accentColor,
			arrivalFolder
		)
	end

	local spawnMod = LobbyLayoutConfig.getModuleById("hq_spawn")
	local spawnPos = if spawnMod ~= nil
		then LobbyBuildKit.toVector3(spawnMod.pos)
		else Vector3.new(0, 8, 76)
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "HQSpawnLocation"
	spawnLoc.Anchored = true
	spawnLoc.CanCollide = true
	spawnLoc.Neutral = true
	spawnLoc.Enabled = true
	spawnLoc.Duration = 0
	spawnLoc.Transparency = 1
	spawnLoc.Size = Vector3.new(12, 0.5, 10)
	spawnLoc.CFrame = CFrame.lookAt(
		Vector3.new(spawnPos.X, spawnPos.Y + 0.65, spawnPos.Z),
		Vector3.new(spawnPos.X, spawnPos.Y + 0.65, 0)
	)
	for _, child in ipairs(spawnLoc:GetChildren()) do
		if child:IsA("Decal") then
			child:Destroy()
		end
	end
	spawnLoc.Parent = arrivalFolder
end

return table.freeze(LobbyCarrierShell)
