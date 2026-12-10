local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local QuestBoardProcessor = require(Package.Components.Processors.Expeditions.QuestBoard)
local Components = {
    Bar = require(Package.Components.Base.Bar),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = DarkGrayLabel.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    QuestBoardStates: QuestBoardProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    TextXAlignment = Enum.TextXAlignment.Left,
    Padding = UDim.new(0, 4),

    PaddingTop = UDim.new(0, 4),
    PaddingBottom = UDim.new(0, 4),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates: ExpeditionBuildingProcessor.State = props.BuildingStates
    local questBoardStates: QuestBoardProcessor.State = props.QuestBoardStates

    local osTime = scope:ServerTime()

    -- Functions
    local function onClaimMilestoneReward(milestone: number)
        Actions.ExpeditionBuilding_ClaimMilestoneReward(milestone)
    end

    props.Gradient = nil
    return scope:DarkGrayLabel(Utils.merge(
        props,
        {
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Icon = Images.Icons_26px.Clock,
            Label = scope:Computed(function(use)
                local resetInterval = questBoardStates.MilestoneInfo.ResetInterval
                local osTime = use(osTime) or 0
                local timeLeft = resetInterval - osTime % resetInterval
                local formattedTime = Utils.transparency(Utils.formatTime(timeLeft, 2), 0)
                return `Weekly Quests and Milestones reset in {formattedTime}`
            end)
        } :: Properties
    ))
end
