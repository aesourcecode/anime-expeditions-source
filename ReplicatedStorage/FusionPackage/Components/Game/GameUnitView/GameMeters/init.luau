local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local Themes = Utils.getComponents(script.Themes)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    PassiveLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.PassiveLabel),
    MeterProcessor = require(Package.Components.Processors.Meter),
    PassiveProcessor = require(Package.Components.Processors.Passive)
}

type Properties = Block.Properties & {
    ParentID: Fusion.UsedAs<string?>,
    UnitStates: GameUnitProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates = props.UnitStates
    local meters = scope:KeyOf(Dependencies.Meters, props.ParentID)
    local hasMeters = scope:IsFilled(meters)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(hasMeters) then
            return
        end

        return scope:Block(Utils.merge(props, {
            [Children] = {
                props[Children],

                scope:ForPairs(scope:StableKeys(meters), function(use, scope: typeof(scope), meterId: string)
                    local meterStates = scope:MeterProcessor({
                        Data = scope:KeyOf(meters, meterId)
                    })

                    return meterId,
                        scope:Computed(function(use, scope: typeof(scope))
                            if use(meterStates.Hidden) then
                                return
                            end

                            local theme = scope:TKeyOf(meterStates.Data, { "Theme" }, "Default")
                            local themeConstructor = scope:Switch(theme)(Themes, Themes.Default)

                            return scope:Construct(themeConstructor, {
                                MeterStates = meterStates,
                                LayoutOrder = tonumber(meterId),

                                [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
                                    local scope = innerScope(scope, Fusion, State, Components)
                                    local hasPassive = scope:IsValid(meterStates.Passive)

                                    return scope:BaseTooltip({
                                        Title = scope:Fallback(meterStates.TooltipTitle, "Meter"),
                                        Subtitle = "Unit Meter",
                                        SubtitleGradient = scope:ScrollingGradient({
                                            ColorSequence = scope:Fallback(
                                                meterStates.FillGradient,
                                                Colors.Gradients.Grey
                                            )
                                        }),
                                        Gradient = scope:Fallback(meterStates.FillGradient, Colors.Gradients.Grey),
                                        Description = meterStates.TooltipDescription,

                                        Labels = {
                                            [1] = {
                                                Text = scope:Output(
                                                    string.format,
                                                    "%i / %i %s",
                                                    meterStates.Value,
                                                    meterStates.MaxValue,
                                                    meterStates.DisplayName
                                                )
                                            }
                                        },

                                        Content = {
                                            Passive = scope:Computed(function(use, scope: typeof(scope))
                                                if use(hasPassive) and use(unitStates.HasUnit) then
                                                    local passiveStates = scope:PassiveProcessor({
                                                        Passive = meterStates.Passive,
                                                        ParameterValues = scope:KeyOf(
                                                            unitStates.Passives,
                                                            meterStates.Passive
                                                        )
                                                    })

                                                    return scope:PassiveLabel({
                                                        PassiveStates = passiveStates,
                                                        UnitStates = unitStates,
                                                        LayoutOrder = 200
                                                    })
                                                end
                                            end)
                                        }
                                    })
                                end)
                            })
                        end)
                end)
            }
        }))
    end)
end
