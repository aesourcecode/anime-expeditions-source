local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseTooltip = require(Package.Components.Tooltips.Base)
local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EventIcon = require("../Icons/EventPresentation"),
    EventProcessor = require(Package.Components.Processors.Event)
}

type Properties = BaseTooltip.Properties & EventProcessor.Properties & {
    EventStates: EventProcessor.State?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates = props.EventStates or scope:EventProcessor(props)

    -- Styling
    local intro = scope:Intro(12)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = eventStates.DisplayName,
        Subtitle = eventStates.Label,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = eventStates.Gradient
        }),
        Description = scope:Computed(function(use, scope: typeof(scope))
            local effects = use(eventStates.Effects)
            if effects then
                local output = {}

                for _, descriptionInfo in effects do
                    local text = descriptionInfo.Text
                    if not text then
                        continue
                    end

                    table.insert(output, text)
                end
                return table.concat(output, "\n")
            end
        end),
        Gradient = eventStates.Gradient,

        PreviewContent = scope:EventIcon({
            Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
            EventStates = eventStates,
            ImageTransparency = scope:Lerp(1, 0, intro),
            Shining = true,

            OnContentConstructed = function(scope: Fusion.Scope, content: Fusion.Child)
                local scope = innerScope(scope, Fusion, State, Components)

                scope:Hydrate(content) {
                    [Children] = scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.4, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Rotation = 90
                    }
                }
            end
        })
    }))
end
