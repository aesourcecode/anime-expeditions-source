local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local localPlayer = game.Players.LocalPlayer

local function verifyInstance(obj)
    if obj and obj.Parent then
        return true
    end
    warn(`Unable to find object {obj}`)
end

local function teleportAsync(goalCFrame: CFrame, maxTime)
    local startTime = tick()
    local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
    character:PivotTo(goalCFrame)

    local thread = task.spawn(function()
        while tick() - startTime < (maxTime or 5) do
            local characterPosition = character:GetPivot().Position
            local goalPosition = goalCFrame.Position
            local magnitude = (characterPosition - goalPosition).Magnitude
            -- warn(magnitude, characterPosition, goalPosition)
            if magnitude <= 1 then
                break
            end

            character:PivotTo(goalCFrame)
            task.wait()
        end
    end)

    return thread
end

local function waitForGround(map: Model, maxTime: number?)
    local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()

    local rootPart = character.PrimaryPart
    rootPart.Anchored = true

    local _groundModel = map:WaitForChild("Ground", maxTime or 5)
    rootPart.Anchored = false
end

local function onEvent(map: Model, goalCFrame: CFrame, mapId: string)
    if not verifyInstance(map) then
        return
    end
    -- print(map, goalCFrame, mapId)

    local maxTime = 20
    teleportAsync(goalCFrame, maxTime)
    waitForGround(map, maxTime)
    Nodes.MAP_TELEPORT_PLAYER_CLIENT:FireServer(mapId)
end

Nodes.MAP_TELEPORT_PLAYER_CLIENT:Connect(onEvent)
