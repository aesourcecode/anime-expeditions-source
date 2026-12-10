local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type Properties = {
    QuestStates: QuestDataProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local questStates = props.QuestStates
    local isServerControlled = scope:TKeyOf(
        questStates.Info,
        { "ServerControlled" },
        scope:TKeyOf(questStates.CategoryInfo, { "ServerControlled" }, false)
    )
    local isDisabled = scope:Computed(function(use, scope: typeof(scope))
        return not use(questStates.Completed)
            or use(questStates.Claimed)
            or use(questStates.ClaimAllowed) == false
            or use(isServerControlled)
    end)

    return scope:PrimaryButton({
        Size = props.Size or UDim2.fromOffset(160, 40),
        Gradient = Colors.Gradients.Green,
        Text = scope:Computed(function(use, scope: typeof(scope))
            if use(questStates.ClaimAllowed) == false then
                return "Unclaimable"
            end
            if use(questStates.Claimed) then
                return "Claimed"
            end
            if use(questStates.Completed) then
                return "Claim"
            end
            return "Incomplete"
        end),
        TextSize = props.TextSize or 24,
        TextTransparency = scope:Switch(isDisabled)({
            [false] = 0,
            [true] = 0.5
        }),
        Disabled = isDisabled,
        Visible = scope:Not(isServerControlled),
        LayoutOrder = props.LayoutOrder,

        [OnEvent("Activated")] = function()
            if peek(isDisabled) then
                return
            end
            props[OnEvent("Activated")]()
        end,

        [Children] = props[Children]
    })
end
