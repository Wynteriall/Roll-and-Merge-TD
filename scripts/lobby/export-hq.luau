--!strict
-- Extract only the saved ship from the local Edit-mode place.
local fs = require("@lune/fs")
local args = require("@lune/process").args
local roblox = require("@lune/roblox")
local HQ = require("./HQAssembly")

local output = args[2]
assert(args[1] and output and output:match("%.rbxm$"), "Usage: export-hq saved.rbxl new.rbxm")
assert(not fs.isFile(output), "Choose a new export path. Keep the reviewed model intact.")
assert(fs.isFile(args[1]), "Saved place not found: " .. args[1])

local place = roblox.deserializePlace(fs.readFile(args[1]))
local bytes = HQ.export(place)
fs.writeFile(output, bytes)
HQ.validateModelBytes(fs.readFile(output))
print("Exported", output)
