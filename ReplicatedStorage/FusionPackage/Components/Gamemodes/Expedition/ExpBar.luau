local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor)
}

type Properties = {
    Level: Fusion.UsedAs<number>?,
    Exp: Fusion.UsedAs<number>?,
    HideText: boolean?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local gamemodeStates = scope:GamemodeProcessor()
    local maxExp = scope:Computed(function(use, scope: typeof(scope))
        local level = use(gamemodeStates.Level) or 1
        return Dependencies.Information.Expeditions:GetPayloadMaxExp(level)
    end)

    return scope:LabeledBar({
        Size = props.Size or UDim2.fromOffset(800, 12),
        Gradient = Colors.Gradients.Blue,
        Progress = scope:Computed(function(use, scope: typeof(scope))
            local exp = use(gamemodeStates.Exp) or 0
            local maxExp = use(maxExp) or 1
            return exp / maxExp
        end),

        Text = if props.HideText
            then nil
            else scope:Computed(function(use, scope: typeof(scope))
                local level = use(gamemodeStates.Level) or 0
                local exp = use(gamemodeStates.Exp) or 0
                local maxExp = use(maxExp) or 1
                return `Payload Lvl {level} {Utils.transparency(
                    `({Utils.formatNumber(exp)}/{Utils.formatNumber(maxExp)} XP)`,
                    0.25
                )}`
            end),
        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
        TextSize = 20,
        IdleShine = true,
        BounceOnProgress = true,
        LayoutOrder = props.LayoutOrder or 4,

        Content = {
            scope:Icon_26px({
                Icon = Images.Icons_26px.Wagon,
                LayoutOrder = -10
            })
        }
    })
end
