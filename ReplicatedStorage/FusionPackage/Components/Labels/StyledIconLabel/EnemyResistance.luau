local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ArchetypeProcessor = require(Package.Components.Processors.Archetype)
local ElementProcessor = require(Package.Components.Processors.Element)
local StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ElementProcessor = require(Package.Components.Processors.Element),
    ArchetypeProcessor = require(Package.Components.Processors.Archetype)
}

export type Properties = StyledIconLabel.Properties & {
    ResistanceType: Fusion.UsedAs<string>,
    ResistanceAmount: Fusion.UsedAs<number>,
    TypeStates: Fusion.UsedAs<ElementProcessor.State | ArchetypeProcessor.State>?
}

local DefaultProperties: Properties = {
    Theme = "FutureGray",
    StyledBlockConstructor = Components.ThemedBlock
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local typeStates = props.TypeStates
    if not typeStates then
        local elementStates = scope:ElementProcessor({ Element = props.ResistanceType })
        local archetypeStates = scope:ArchetypeProcessor({ Archetype = props.ResistanceType })

        typeStates = scope:Switch(elementStates.HasElement)({
            [true] = elementStates,
            [false] = archetypeStates
        })
    end
    local icon = scope:KeyOf(typeStates, "Icon")
    local _hasIcon = scope:IsValid(icon, "string")

    -- Styling
    local gradient = scope:ScrollingGradient({
        ColorSequence = scope:KeyOf(typeStates, "Gradient"),
        Disabled = scope:Not(props.Animated)
    })
    local gradientRotation = scope:Switch(props.Animated)({
        Default = 90,
        [true] = 45
    })
    local isBuff = scope:IsLessThan(props.ResistanceAmount, 0)
    local buffGradient = scope:Switch(isBuff)({
        Default = Colors.Gradients.SolidWhite,
        [true] = Colors.Gradients.Green,
        [false] = Colors.Gradients.BrightRed
    })

    return scope:StyledIconLabel(Utils.merge(props, {
        Text = scope:Computed(function(use, scope: typeof(scope))
            local resistanceAmount = use(props.ResistanceAmount) or 0
            local rounded = Utils.roundNumber(1 - resistanceAmount / 100, 2)
            return `{rounded}x`
        end),
        TextGradient = buffGradient,
        Icon = scope:Switch(props.ResistanceType)(Images.Icons_26px),
        Gradient = gradient
    }))
end
