local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = {
    EventStates: EventProcessor.State,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromOffset(640, 28),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:MultiLabeledBar({
        Size = props.Size,
        Gradient = eventStates.ActiveGradient,
        Progress = eventStates.ProgressPercentage,

        Labels = {
            [1] = {
                Text = eventStates.ProgressText,
                TextSize = 22,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            },
            [2] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local progress = use(eventStates.Progress) or 0
                    local maxProgress = use(eventStates.MaxProgress) or 1
                    local progressPercentage = use(eventStates.ProgressPercentage) or 0
                    return `{Utils.formatNumber(progress)} / {Utils.formatNumber(maxProgress)} `
                        .. Utils.transparency(`({math.round(progressPercentage * 100)}%)`, 0.5)
                end),
                TextSize = 22,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }
        }
    })
end
