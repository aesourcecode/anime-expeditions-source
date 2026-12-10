local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local module = {}
local connected = {}

function module.Initialize()
    local connection = CollectionService:GetInstanceAddedSignal("RotateWeld"):Connect(function(instance: Weld)
        if not instance:IsA("Weld") and not instance:IsA("Motor6D") then
            warn(`Unable to apply {script.Name} to {instance}!`)
            return
        end

        if connected[instance] then
            return
        end
        connected[instance] = true

        local rotationAngle = instance:GetAttribute("RotationAngle") or Vector3.new(0, 1, 0)
        local startCFrame = instance.C0
        local rotation = 0

        local basePart = instance.Part0
        local previousSize = basePart and basePart.Size

        local connection
        connection = RunService.RenderStepped:Connect(function(dt)
            if not instance or not instance.Parent or not instance:HasTag("RotateWeld") then
                connection:Disconnect()
                connection = nil
                return
            end

            local newSize = basePart and basePart.Size
            if previousSize and newSize and newSize ~= previousSize then
                previousSize = newSize
                startCFrame = CFrame.new(instance.C0.Position)
            end

            local rotationSpeed = instance:GetAttribute("RotationSpeed") or 20
            rotation += math.rad(rotationSpeed * dt)
            instance.C0 = startCFrame
                * CFrame.Angles(rotation * rotationAngle.X, rotation * rotationAngle.Y, rotation * rotationAngle.Z)
        end)

        instance.Destroying:Once(function()
            if connection then
                connection:Disconnect()
                connection = nil
            end

            connected[instance] = nil
        end)
    end)

    return connection
end

return module
