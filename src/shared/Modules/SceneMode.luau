--!strict
-- Pure-Luau runtime scene mode boundary separating the 3D Sky-Carrier Lobby from the archived Match prototype.

export type Mode = "Lobby" | "Match"

local SceneMode = {}

SceneMode.ACTIVE = "Lobby" :: Mode

function SceneMode.isLobby(): boolean
	return SceneMode.ACTIVE == "Lobby"
end

function SceneMode.isMatch(): boolean
	return SceneMode.ACTIVE == "Match"
end

return table.freeze(SceneMode)
