local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local module = {}

local active = {}
local parts = {}
local cframes = {}

function module.Initialize()
    CollectionService:GetInstanceAddedSignal("RotatePart"):Connect(function(instance: BasePart)
        if not instance:IsA("BasePart") then
            return
        end
        if active[instance] then
            return
        end

        active[instance] = {
            part = instance,
            startCFrame = instance.CFrame,
            startPosition = instance.Position,
            rotation = 0,
            startTime = tick(),

            axis = instance:GetAttribute("RotationAxis") or Vector3.new(0, 1, 0),
            floatHeight = instance:GetAttribute("FloatHeight") or 0,
            floatSpeed = instance:GetAttribute("FloatSpeed") or 0
        }

        instance.Destroying:Once(function()
            active[instance] = nil
        end)
    end)
    CollectionService:GetInstanceRemovedSignal("RotatePart"):Connect(function(instance: BasePart)
        active[instance] = nil
    end)

    RunService.RenderStepped:Connect(function(dt)
        table.clear(parts)
        table.clear(cframes)

        local now = tick()

        for instance, data in active do
            if not instance.Parent or not instance:HasTag("RotatePart") then
                active[instance] = nil
                continue
            end

            local part = data.part
            if not part then
                continue
            end

            -- Rotation
            local speed = instance:GetAttribute("RotationSpeed") or 20
            data.rotation += math.rad(speed * dt)

            local axis = data.axis
            local rotationCF = CFrame.Angles(data.rotation * axis.X, data.rotation * axis.Y, data.rotation * axis.Z)

            -- Floating
            local floatOffset = 0
            if data.floatHeight ~= 0 then
                local t = now - data.startTime
                floatOffset = math.sin(t * data.floatSpeed) * data.floatHeight
            end

            local position = data.startPosition + Vector3.new(0, floatOffset, 0)
            local finalCFrame = CFrame.new(position) * (data.startCFrame - data.startPosition) * rotationCF

            table.insert(parts, part)
            table.insert(cframes, finalCFrame)
        end

        if #parts > 0 then
            workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
        end
    end)
end

return module

--[[
for i,v in game.Workspace.Lobby:GetDescendants() do if v:IsA("Script") and v.Name ==
"rotating" then v.Enabled = false

        local part = v:FindFirstAncestorWhichIsA("BasePart")
        if not part then continue end

        part:AddTag("RotatePart")

        part:SetAttribute("RotationSpeed", math.random(35, 40))
        part:SetAttribute("FloatHeight", 1)
        part:SetAttribute("FloatSpeed", math.random(200, 300) / 100)
        print(part)
    end
end


for i,v in game.Workspace.Lobby:GetDescendants() do if v:IsA("Script") and v.Name ==
"Rotating simple" then v.Enabled = false

        local part = v:FindFirstAncestorWhichIsA("BasePart")
        if not part then continue end

        part:AddTag("RotatePart")

        local speed = math.random(100, 200) / 100
        speed = math.random(1, 100) <= 50 and -speed or speed
        part:SetAttribute("RotationSpeed", speed)
        print(part)
    end
end
]]
