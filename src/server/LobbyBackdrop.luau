--!strict
-- Shared by the offline exporter and the server before it stages the Studio preview.
local LobbyBackdrop = {}

local function checkCond(condition: boolean, message: string): ()
	if not condition then
		error(message, 0)
	end
end

local function unique(parent: Instance, name: string): Instance?
	local found: Instance? = nil
	for _, child in parent:GetChildren() do
		if child.Name == name then
			if found ~= nil then
				error("Duplicate " .. name .. " under " .. parent.Name, 0)
			end
			found = child
		end
	end
	return found
end

local function required(parent: Instance, name: string, class: string): Instance
	local child = unique(parent, name)
	if not (child and child:IsA(class)) then
		error("Missing or invalid " .. parent.Name .. "." .. name, 0)
	end
	return child
end

function LobbyBackdrop.check(root: Instance, lighting: Instance): ()
	checkCond(
		root.Archivable and root:IsA("Folder") and root.Name == "SkyCarrierBackdrop",
		"Expected SkyCarrierBackdrop folder"
	)
	checkCond(lighting:IsA("Lighting"), "Expected the saved Lighting service")
	for _, class in { "Sky", "Atmosphere", "BloomEffect" } do
		local count = 0
		for _, child in lighting:GetChildren() do
			if child:IsA(class) then
				count += 1
			end
		end
		checkCond(count == 1, "Expected one " .. class .. " in Lighting")
	end
	local containers: { Instance } = { root, lighting }
	for _, container in containers do
		for _, child in container:GetDescendants() do
			checkCond(
				child.Archivable
					and not child:IsA("LuaSourceContainer")
					and child.Name ~= "SkyPreviewHelpers",
				"Unexpected content in sky export: " .. child.Name
			)
			if child:IsA("BasePart") then
				checkCond(
					child.Anchored
						and not child.CanCollide
						and not child.CanQuery
						and not child.CanTouch,
					"Unsafe backdrop part: " .. child.Name
				)
			end
		end
	end
	required(required(root, "Mothership", "Model"), "CentralKeel", "BasePart")
	for _, name in { "SunsetSun", "BrightMoon" } do
		local canvas = required(required(root, name, "BasePart"), "BillboardGui", "BillboardGui")
		checkCond(canvas:FindFirstChildOfClass("Frame") ~= nil, "Restore artwork in " .. name)
	end
	local horizon = required(root, "Horizon", "Folder")
	local groups: { [string]: number } = { Outpost = 4, Carrier = 2, Scout = 5 }
	for prefix, amount in groups do
		for i = 1, amount do
			local model = required(horizon, prefix .. i, "Model")
			checkCond(
				model:IsA("Model") and model.PrimaryPart ~= nil,
				"Missing pivot: " .. model.Name
			)
		end
	end
	local clouds = required(root, "CloudSea", "Folder")
	for i = 1, 18 do
		required(clouds, string.format("Cloud_%02d", i), "Model")
	end
	local cirrus = 0
	for _, bank in clouds:GetChildren() do
		if bank.Name == "Cirrus" then
			local canvas = required(bank, "BillboardGui", "BillboardGui")
			checkCond(canvas:FindFirstChildOfClass("ImageLabel") ~= nil, "Missing cirrus artwork")
			cirrus += 1
		elseif bank:IsA("Model") then
			checkCond(
				bank.PrimaryPart ~= nil
					and type(bank:GetAttribute("DriftPhase")) == "number"
					and type(bank:GetAttribute("DriftSpeed")) == "number",
				"Invalid cloud bank: " .. bank.Name
			)
		end
	end
	checkCond(cirrus > 0, "Restore the cirrus layer")
end

-- The client root exists only during Play. Never treat it as a source.
function LobbyBackdrop.findPreview(world: Instance, storage: Instance): Instance?
	checkCond(
		storage:FindFirstChild("SkyCarrierBackdrop") == nil,
		"Unexpected backdrop in ReplicatedStorage"
	)
	checkCond(
		world:FindFirstChild("SkyCarrierClientVisuals") == nil,
		"Remove the saved runtime sky"
	)
	checkCond(
		world:FindFirstChild("SkyPreviewHelpers") == nil,
		"Remove retired SkyPreviewHelpers from Workspace"
	)
	return unique(world, "SkyCarrierBackdrop")
end

-- Move the saved instance outside streaming and physics before clients load.
function LobbyBackdrop.stage(place: DataModel): string
	local world = place:GetService("Workspace")
	local storage = place:GetService("ReplicatedStorage")
	local preview = LobbyBackdrop.findPreview(world, storage)
	if preview == nil then
		error(
			"Missing Workspace.SkyCarrierBackdrop. Open a fresh place with scripts/build-dev.ps1 (or scripts/build-dev.sh) or restore assets/exports/SkyCarrierBackdrop.rbxm from Git.",
			0
		)
	end
	LobbyBackdrop.check(preview, place:GetService("Lighting"))
	preview.Parent = storage
	return "Authored"
end

return table.freeze(LobbyBackdrop)
