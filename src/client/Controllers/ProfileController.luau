--!strict
-- Client-side Player Profile summary store (Charm atom) backed by Blink ProfileSummary sync.

local RunService = game:GetService("RunService")

local Charm = require("@game/ReplicatedStorage/Packages/Charm")
local Trove = require("@game/ReplicatedStorage/Packages/Trove")
local StudioBridge = require("@game/ReplicatedStorage/Shared/Devkit/StudioBridge")
local NetClient = require("@game/ReplicatedStorage/Shared/Generated/Net/Client")
local NetTypes = require("@game/ReplicatedStorage/Shared/Generated/Net/Types")
local PlayerProfile = require("@game/ReplicatedStorage/Shared/Modules/PlayerProfile")

type ProfileSummaryView = PlayerProfile.ProfileSummaryView

local ProfileController = {}

local controllerTrove = Trove.new()
local initialized = false
local started = false

ProfileController.profileSummaryAtom = Charm.atom(nil :: ProfileSummaryView?)

function ProfileController.getProfileSummary(): ProfileSummaryView?
	return ProfileController.profileSummaryAtom()
end

function ProfileController.Init(_registry: { [string]: any }): ()
	if initialized then
		return
	end
	initialized = true
	debug.setmemorycategory("ProfileController")

	if __STUDIO_DEV__ ~= false and RunService:IsStudio() then
		StudioBridge.expose("ProfileController", {
			getProfileSummary = ProfileController.getProfileSummary,
		})
	end
end

function ProfileController.Start(): ()
	if started then
		return
	end
	started = true

	controllerTrove:Add(
		NetClient.ProfileSummary.On(function(payload: NetTypes.ProfileSummaryPayload)
			ProfileController.profileSummaryAtom(PlayerProfile.fromNetSummaryPayload(payload))
		end)
	)
end

function ProfileController.Destroy(): ()
	controllerTrove:Clean()
	ProfileController.profileSummaryAtom(nil)
	started = false
end

return ProfileController
