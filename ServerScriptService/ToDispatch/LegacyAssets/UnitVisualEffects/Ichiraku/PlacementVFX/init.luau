local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

local upgradeList = {
    [1] = {
        Model = Meshes.RamenCart,
        Offset = CFrame.new(0, 0, -2) * CFrame.Angles(0, math.rad(90), 0),
        Scale = 1
    },

    [4] = {
        Model = Meshes.RamenShop,
        Offset = CFrame.new(0, 0.8, -1.7) * CFrame.Angles(0, math.rad(90), 0),
        Scale = 1.3
    }
}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local UnitRootPart = unit.PrimaryPart

    local UnitReplica = params.Replica
    local VFXMaid = params.VFXMaid

    local currentBuildingModel = nil
    local currentBuildingInfo = nil

    UnitReplica:OnChange(function(action, path, newValue)
        local pathKey = path[#path]
        if pathKey == "CFrame" and currentBuildingModel then
            currentBuildingModel:PivotTo(newValue * currentBuildingInfo.Offset)
            return
        end

        if typeof(newValue) ~= "table" then
            return
        end
        if not newValue.Upgrade then
            return
        end

        local buildingInfo = upgradeList[newValue.Upgrade]
        if not buildingInfo then
            return
        end
        VFXMaid:Destroy()

        local newModel = buildingInfo.Model:Clone()
        newModel.Parent = EffectsFolder
        newModel:PivotTo(UnitRootPart.CFrame * buildingInfo.Offset)
        newModel:ScaleTo(buildingInfo.Scale + 0.1)
        VFXMaid:AddVFX(newModel)

        local weld = Instance.new("WeldConstraint")
        weld.Parent = newModel
        weld.Part0 = UnitRootPart
        weld.Part1 = newModel.PrimaryPart

        local info = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        local value = Instance.new("NumberValue", newModel)
        VFXMaid:AddVFX(value)

        local tween = TweenService:Create(value, info, { Value = buildingInfo.Scale })
        tween:Play()
        VFXMaid:AddVFX(tween)

        VFXMaid:AddVFX(value.Changed:Connect(function(newValue)
            newModel:ScaleTo(newValue)
        end))

        VFXMaid:AddVFX(tween.Completed:Once(function()
            value:Destroy()
        end))

        currentBuildingModel = newModel
        currentBuildingInfo = buildingInfo
    end)
end

return Skill
