local RunService = game:GetService("RunService")

local BodyFollow = require(script.BodyFollow)
local Settings = require(script.Settings)

-- Use the riding rig's procedural idle; its legacy Idle clip targets an older rig.
return function(scope, mount: Model, info)
    local follower = BodyFollow.new(mount, Settings)
    if not follower then
        return
    end

    local previousFrame = follower.Root.CFrame
    local connection = RunService.PreRender:Connect(function(deltaTime)
        if not mount:IsDescendantOf(workspace) then
            return
        end
        local frame = follower.Root.CFrame
        if frame ~= previousFrame then
            follower:TransformHistory(frame * previousFrame:Inverse())
            previousFrame = frame
        end
        follower:Step(math.min(deltaTime, 0.1), info.MountSpeed or 1)
    end)
    table.insert(scope, function()
        connection:Disconnect()
        follower:Destroy()
    end)
end
