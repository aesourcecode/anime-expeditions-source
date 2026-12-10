local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(Shared:WaitForChild("Utils"))

Nodes.PLAY_SOUND:Connect(function(sound: Sound, location: Vector3 | Instance)
    if typeof(location) == "Vector3" then
        Utils:PlaySoundAt(location, sound)
    else
        Utils:PlaySound(location, sound)
    end
end)
