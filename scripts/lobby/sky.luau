--!strict
-- CLI for exporting, installing, and validating the reviewed SkyCarrierBackdrop.rbxm snapshot.
-- Usage:
--   lune run scripts/lobby/sky export <saved.rbxl> [out.rbxm] [--overwrite]
--   lune run scripts/lobby/sky install <fresh.rbxl> <out.rbxl> [backdrop.rbxm]
--   lune run scripts/lobby/sky validate <target.rbxl|target.rbxm>

local fs = require("@lune/fs")
local args = require("@lune/process").args
local roblox = require("@lune/roblox")
local Backdrop = require("./Backdrop")

local DEFAULT_ASSET = "assets/exports/SkyCarrierBackdrop.rbxm"

local subcommand = args[1]
if subcommand == "export" then
	local savedPath = args[2]
	local outPath = DEFAULT_ASSET
	local overwrite = false
	for i = 3, #args do
		if args[i] == "--overwrite" then
			overwrite = true
		elseif args[i]:match("%.rbxm$") then
			outPath = args[i]
		else
			error("Unexpected argument: " .. args[i], 0)
		end
	end
	assert(
		savedPath and outPath:match("%.rbxm$"),
		"Usage: lune run scripts/lobby/sky export <saved.rbxl> [out.rbxm] [--overwrite]"
	)
	assert(fs.isFile(savedPath), "Saved place not found: " .. savedPath)
	assert(
		overwrite or not fs.isFile(outPath),
		"Output export already exists: " .. outPath .. " (pass --overwrite to replace deliberately)"
	)
	local place = roblox.deserializePlace(fs.readFile(savedPath))
	local bytes = Backdrop.export(place)
	fs.writeFile(outPath, bytes)
	Backdrop.validateModelBytes(fs.readFile(outPath))
	print("Exported and validated " .. outPath)
elseif subcommand == "install" then
	local freshPath = args[2]
	local outPath = args[3]
	local assetPath = args[4] or DEFAULT_ASSET
	assert(
		freshPath and outPath and outPath:match("%.rbxl$"),
		"Usage: lune run scripts/lobby/sky install <fresh.rbxl> <out.rbxl> [backdrop.rbxm]"
	)
	assert(fs.isFile(freshPath), "Input place not found: " .. freshPath)
	assert(fs.isFile(assetPath), "Backdrop export not found: " .. assetPath)
	assert(not fs.isFile(outPath), "Refusing to overwrite existing output place: " .. outPath)

	local place = roblox.deserializePlace(fs.readFile(freshPath))
	Backdrop.install(place, fs.readFile(assetPath))
	fs.writeFile(outPath, roblox.serializePlace(place))

	local reopened = roblox.deserializePlace(fs.readFile(outPath))
	Backdrop.validatePlace(reopened)
	print("Installed and validated " .. outPath)
elseif subcommand == "validate" then
	local targetPath = args[2]
	assert(targetPath, "Usage: lune run scripts/lobby/sky validate <target.rbxl|target.rbxm>")
	assert(fs.isFile(targetPath), "Validation target not found: " .. targetPath)
	local raw = fs.readFile(targetPath)
	if targetPath:match("%.rbxm$") then
		Backdrop.validateModelBytes(raw)
	elseif targetPath:match("%.rbxl$") then
		local place = roblox.deserializePlace(raw)
		Backdrop.validatePlace(place)
	else
		error("Unsupported file extension (expected .rbxl or .rbxm): " .. targetPath, 0)
	end
	print("[PASS] " .. targetPath)
else
	error("Usage: lune run scripts/lobby/sky <export|install|validate> ...", 0)
end
