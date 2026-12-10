--[[

RotateModel

Rotates tagged models on Heartbeat while they remain parented and have a primary part.
Ignores missing or nonnumeric rotation-speed attributes and disconnects destroyed models.

--]]

const CollectionService = game:GetService("CollectionService")
const RunService = game:GetService("RunService")
const connected: { [Model]: boolean } = {}
const module = {}

function module.Initialize()
    return CollectionService:GetInstanceAddedSignal("RotateModel"):Connect(function(instance: Instance)
        if not instance:IsA("Model") then
            return
        end
        if type(instance:GetAttribute("RotationSpeed")) ~= "number" then
            return
        end
        if connected[instance] then
            return
        end
        connected[instance] = true

        if not instance.PrimaryPart then
            instance.PrimaryPart = instance:FindFirstChildOfClass("Part")
        end

        const connection = RunService.Heartbeat:Connect(function(dt)
            const primaryPart = instance.PrimaryPart
            if not instance.Parent or not primaryPart or not instance:HasTag("RotateModel") then
                return
            end

            const rotationSpeed = instance:GetAttribute("RotationSpeed")
            if type(rotationSpeed) ~= "number" then
                return
            end
            const rotation = math.rad(rotationSpeed * dt)
            instance:PivotTo(primaryPart.CFrame * CFrame.Angles(0, rotation, 0))
        end)

        instance.Destroying:Once(function()
            connection:Disconnect()
            connected[instance] = nil
        end)
    end)
end

return module
