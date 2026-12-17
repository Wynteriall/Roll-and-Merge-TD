--!strict
-- CLI for exporting, installing, and validating the reviewed SkyCarrierLobby.rbxm snapshot.
-- Usage:
--   lune run scripts/lobby/hq export <saved.rbxl> <out.rbxm> [--overwrite]
--   lune run scripts/lobby/hq install <fresh.rbxl> <out.rbxl> [model.rbxm]
--   lune run scripts/lobby/hq validate <target.rbxl|target.rbxm>

local fs = require("@lune/fs")
local args = require("@lune/process").args
local roblox = require("@lune/roblox")
local HQ = require("./HQAssembly")

local DEFAULT_MODEL = "assets/exports/SkyCarrierLobby.rbxm"

local subcommand = args[1]
if subcommand == "export" then
	local savedPath = args[2]
	local outPath = args[3]
	local overwrite = args[4] == "--overwrite"
	assert(
		savedPath and outPath and outPath:match("%.rbxm$"),
		"Usage: lune run scripts/lobby/hq export <saved.rbxl> <out.rbxm> [--overwrite]"
	)
	assert(fs.isFile(savedPath), "Saved place not found: " .. savedPath)
	assert(
		overwrite or not fs.isFile(outPath),
		"Output export already exists: " .. outPath .. " (pass --overwrite to replace deliberately)"
	)
	local place = roblox.deserializePlace(fs.readFile(savedPath))
	local bytes = HQ.export(place)
	fs.writeFile(outPath, bytes)
	HQ.validateModelBytes(fs.readFile(outPath))
	print("Exported and validated " .. outPath)
elseif subcommand == "install" then
	local freshPath = args[2]
	local outPath = args[3]
	local modelPath = args[4] or DEFAULT_MODEL
	assert(
		freshPath and outPath and outPath:match("%.rbxl$"),
		"Usage: lune run scripts/lobby/hq install <fresh.rbxl> <out.rbxl> [model.rbxm]"
	)
	assert(fs.isFile(freshPath), "Input place not found: " .. freshPath)
	assert(fs.isFile(modelPath), "HQ model export not found: " .. modelPath)
	assert(not fs.isFile(outPath), "Refusing to overwrite existing output place: " .. outPath)

	local place = roblox.deserializePlace(fs.readFile(freshPath))
	HQ.install(place, fs.readFile(modelPath))
	fs.writeFile(outPath, roblox.serializePlace(place))

	local reopened = roblox.deserializePlace(fs.readFile(outPath))
	HQ.validatePlace(reopened)
	print("Installed and validated " .. outPath)
elseif subcommand == "validate" then
	local targetPath = args[2]
	assert(targetPath, "Usage: lune run scripts/lobby/hq validate <target.rbxl|target.rbxm>")
	assert(fs.isFile(targetPath), "Validation target not found: " .. targetPath)
	local raw = fs.readFile(targetPath)
	if targetPath:match("%.rbxm$") then
		HQ.validateModelBytes(raw)
	elseif targetPath:match("%.rbxl$") then
		local place = roblox.deserializePlace(raw)
		HQ.validatePlace(place)
	else
		error("Unsupported file extension (expected .rbxl or .rbxm): " .. targetPath)
	end
	print("[PASS] " .. targetPath)
else
	error("Usage: lune run scripts/lobby/hq <export|install|validate> ...")
end
