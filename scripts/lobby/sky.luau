--!strict
-- Run from the repository root. Never overwrite the source place.
local fs = require("@lune/fs")
local args = require("@lune/process").args
local roblox = require("@lune/roblox")
local backdrop = require("./Backdrop")
local asset = "assets/exports/SkyCarrierBackdrop.rbxm"

assert(args[2], "Usage: sky export saved.rbxl | sky install fresh.rbxl preview.rbxl")
local place = roblox.deserializePlace(fs.readFile(args[2]))
if args[1] == "export" then
	fs.writeFile(asset, backdrop.export(place))
	print("Exported", asset)
else
	assert(
		args[1] == "install" and args[3] and not fs.isFile(args[3]),
		"Provide a new output path for install"
	)
	backdrop.install(place, fs.readFile(asset))
	fs.writeFile(args[3], roblox.serializePlace(place))
	print("Assembled", args[3])
end
