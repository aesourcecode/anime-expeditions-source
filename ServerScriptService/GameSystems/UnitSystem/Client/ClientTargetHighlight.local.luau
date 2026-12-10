local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local HighlightGroup = require(Shared:WaitForChild("HighlightGroup"))
local Colors = require(FusionPackage.Colors)

local targetHighlight = HighlightGroup.new("TargetHighlight", {
    FillTransparency = 0.5,
    FillColor = Colors.Red,
    OutlineTransparency = 0,
    OutlineColor = Colors.Red
})

targetHighlight:OnHighlightCreated(function(highlight: Highlight, maid)
    local tweenInfo = TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true)
    local tween = TweenService:Create(highlight, tweenInfo, {
        FillTransparency = 1
    })
    tween:Play()
    maid:GiveTask(tween)
end)

Nodes.SELECTED_INSTANCE.Signal:Connect(function(newSelection: Model)
    if newSelection and newSelection:HasTag("Unit") then
        local target = Nodes.GET_UNIT_TARGET:InvokeSelf(newSelection)
        if target then
            targetHighlight:SetInstance(target)
            return
        end
    end
    targetHighlight:RemoveAllInstances()
end)

Nodes.UNIT_TARGET_ID_CHANGED_CLIENT:Connect(function(unitModel: Model, newTargetId: number?)
    if unitModel ~= Nodes.SELECTED_INSTANCE:Get() then
        return
    end

    local newTarget = Nodes.GET_ENEMY_MODEL:InvokeSelf(newTargetId)
    if newTarget then
        targetHighlight:SetInstance(newTarget)
    else
        targetHighlight:RemoveAllInstances()
    end
end)
