local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local ArchetypeProcessor = require(Package.Components.Processors.Archetype)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ArchetypeIcon = require("../../Icons/ArchetypePresentation"),
    ArchetypeProcessor = require(Package.Components.Processors.Archetype)
}

type Properties = ArchetypeProcessor.Properties & {
    ArchetypeStates: ArchetypeProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local archetypeStates: ArchetypeProcessor.State = props.ArchetypeStates or scope:ArchetypeProcessor(props)
    local _hasAdvantage = scope:IsValid(archetypeStates.Unit.Advantage)
    local _hasDisadvantage = scope:IsValid(archetypeStates.Unit.Disadvantage)

    return scope:BaseTooltip({
        Title = archetypeStates.Name,
        Subtitle = "Unit Archetype",
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = archetypeStates.Gradient
        }),
        Description = archetypeStates.Unit.Description,
        Gradient = archetypeStates.Gradient,

        PreviewContent = {
            scope:ArchetypeIcon({
                Size = UDim2.fromOffset(64, 64),
                ArchetypeStates = archetypeStates,
                Animated = true
            })
        }

        -- Content = { Advantage = scope:Computed(function(use, scope: typeof(scope)) if
        -- use(hasAdvantage) then return scope:StyledTextLabel { Size = UDim2.fromScale(1,
        -- 0), AutomaticSize = Enum.AutomaticSize.Y, Text =
        -- archetypeStates.Unit.Advantage, TextSize = 18, TextTransparency = 0.25,
        -- FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold), TextXAlignment =
        -- Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = 10, } end end),
        -- Disadvantage = scope:Computed(function(use, scope: typeof(scope)) if
        -- use(hasDisadvantage) then return scope:StyledTextLabel { Size =
        -- UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Text =
        -- archetypeStates.Unit.Disadvantage, TextSize = 18, TextTransparency = 0.25,
        -- FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold), TextXAlignment =
        -- Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = 20, } end end), },
    })
end
