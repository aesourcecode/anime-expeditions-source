local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    IconButton = require(Package.Components.Base.Button.Icon_26px)
}

type Properties = {
    QuestStates: QuestDataProcessor.State,
    OnPin: ((category: string, questId: string) -> ())?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Selected: Fusion.UsedAs<boolean>
}

local DefaultProperties: Properties = {
    Icon = Images.Icons_26px.Pin
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local questStates = props.QuestStates

    -- Styling
    local gradient = scope:Switch(questStates.Claimed)({
        Default = props.Gradient,
        [true] = Colors.Gradients.Grey
    })

    return scope:IconButton(Utils.merge(props, {
        ImageTransparency = scope:Switch(questStates.Pinned)({
            Default = 0.5,
            [true] = 0
        }),
        Gradient = scope:Switch(questStates.Pinned)({
            Default = Colors.Gradients.SolidWhite,
            [true] = gradient
        }),

        [Keys.Tooltip] = scope:Switch(questStates.Pinned)({
            Default = "Pin Quest",
            [true] = "Unpin Quest"
        }),
        [OnEvent("Activated")] = function()
            (props.OnPin or Actions.PinQuest)(peek(questStates.Category), peek(questStates.Quest))
        end
    }))
end
