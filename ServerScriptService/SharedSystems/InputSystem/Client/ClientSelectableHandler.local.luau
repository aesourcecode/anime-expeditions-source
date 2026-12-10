local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local HighlightGroup = require(Shared:WaitForChild("HighlightGroup"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local maid = Maid.new()

local selectionHighlight = HighlightGroup.new("Selectable", {
    FillColor = Colors.White,
    FillTransparency = 0.5,
    OutlineColor = Colors.White,
    OutlineTransparency = 0
})

selectionHighlight:OnHighlightCreated(function(highlight: Highlight, maid)
    local tweenInfo = TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true)
    local tween = TweenService:Create(highlight, tweenInfo, {
        FillTransparency = 1
    })
    tween:Play()
    maid:GiveTask(tween)
end)

Nodes.SELECTED_INSTANCE:GetSignal():Connect(function(newValue: Instance?)
    if newValue and newValue:HasTag("HighlightOnSelect") then
        selectionHighlight:SetInstance(newValue)
    else
        selectionHighlight:RemoveAllInstances()
    end
end)

local function onSelectInstance()
    if Players.LocalPlayer.PlayerGui:FindFirstChild("Prompt") then
        return
    end
    local hoveringInstance = Nodes.GET_HOVERING_INSTANCE:InvokeSelf()
    local selectedInstance = Nodes.SELECTED_INSTANCE:Get()

    if hoveringInstance and hoveringInstance:HasTag("Selectable") and selectedInstance ~= hoveringInstance then
        Nodes.SELECTED_INSTANCE:Set(hoveringInstance)
        maid.Selection = hoveringInstance.Destroying:Once(function()
            if Nodes.SELECTED_INSTANCE:Get() == hoveringInstance then
                Nodes.SELECTED_INSTANCE:Set(nil)
            end
        end)
    else
        Nodes.SELECTED_INSTANCE:Set(nil)
        maid.Selection = nil
    end
end
Nodes.BIND_INPUT_BEGAN:InvokeSelf("SelectInstance", onSelectInstance)

Nodes.SELECT_INSTANCE:Connect(function(instance: Instance?)
    local selectedInstance = Nodes.SELECTED_INSTANCE:Get()

    if instance and instance ~= selectedInstance then
        Nodes.SELECTED_INSTANCE:Set(instance)
        maid.Selection = instance.Destroying:Once(function()
            Nodes.SELECTED_INSTANCE:Set(nil)
        end)
    else
        Nodes.SELECTED_INSTANCE:Set(nil)
        maid.Selection = nil
    end
end)

Nodes.HOOK_NODE_VALUE:InvokeSelf(Nodes.SELECTED_INSTANCE, Dependencies.SelectedInstance)
