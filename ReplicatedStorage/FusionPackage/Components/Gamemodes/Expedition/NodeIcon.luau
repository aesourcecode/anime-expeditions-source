local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor)
local Icon_26px = require(Package.Components.Icons.Icon_26px)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Bar = require(Package.Components.Base.Bar),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    NodeTooltip = require(Package.Components.Gamemodes.Expedition.NodeTooltip)
}

export type Properties = Icon_26px.Properties & {
    Node: Fusion.UsedAs<{}>,
    Reached: Fusion.UsedAs<boolean>?,
    Current: Fusion.UsedAs<boolean>?,
    Next: Fusion.UsedAs<boolean>?,
    GamemodeStates: GamemodeProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(26, 26),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,

    [Keys.TooltipPosition] = Vector2.new(0.5, 1)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local gamemodeStates = props.GamemodeStates
    local nodeType = scope:KeyOf(props.Node, "Node")
    local nodeInfo = scope:Computed(function(use, scope: typeof(scope))
        local nodeType = use(nodeType)
        return Dependencies.Information.Expeditions:GetNodeInfo(nodeType)
    end)
    local nodeIcon = scope:KeyOf(nodeInfo, "Icon")
    local hasIcon = scope:IsValid(nodeIcon)

    -- Styling
    local gradient = scope:Fallback(scope:KeyOf(nodeInfo, "Gradient"), Colors.Gradients.BrightBlue)
    local brightGradient = scope:Output(Utils.overlay, gradient)
    local scale = scope:Spring(scope:Value(1), 12)
    local rotation = scope:Spring(scope:Value(0), 8, 0.5)

    local activeGradient = scope:Computed(function(use, scope: typeof(scope))
        if use(props.Current) then
            return use(brightGradient)
        end
        if use(props.Next) then
            return Colors.Gradients.LightGrey
        end
        return Colors.Gradients.Grey
    end)

    scope:Observer(props.Current):onChange(function()
        if peek(props.Current) then
            scale:addVelocity(100)
            -- rotation:addVelocity(if math.random() > 0.5 then 25 else -25)
        end
    end)

    return scope:Icon_26px(Utils.merge(props, {
        Icon = nodeIcon,
        ImageGradient = activeGradient,
        Rotation = scope:Lerp(0, 30, rotation),

        [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
            if not use(hasIcon) then
                return
            end

            return function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)

                return scope:NodeTooltip({
                    Node = props.Node
                })
            end
        end),

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = scale
            },
            scope:Computed(function(use, scope: typeof(scope))
                if use(props.Current) then
                    return scope:SparkleRing({
                        Size = UDim2.fromScale(3, 3),
                        Gradient = brightGradient
                    })
                end
            end)
        }
    }))
end
