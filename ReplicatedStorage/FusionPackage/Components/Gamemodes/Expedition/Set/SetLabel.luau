local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BlackBlock = require(Package.Components.Base.StyledBlock.Black)
local SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor),
    SetTooltip = require(Package.Components.Gamemodes.Expedition.Set.SetTooltip)
}

type Properties = BlackBlock.Properties & SetProcessor.Properties & {
    SetStates: SetProcessor.State?,
    IsPreviewing: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(1, 0),
    Padding = UDim.new(0, 18),
    IsPreviewing = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local setStates: SetProcessor.State = props.SetStates or scope:SetProcessor(props)
    local showNextBonus = scope:And(props.IsPreviewing, setStates.HasBonusNextUpgrade)
    local displayedCount = scope:Computed(function(use, scope: typeof(scope))
        local upgradeCount = use(setStates.UpgradeCount) or 0
        if use(props.IsPreviewing) then
            return upgradeCount + 1
        end
        return upgradeCount
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local osClock = scope:OsClock()
    local pulseAlpha = scope:Computed(function(use, scope: typeof(scope))
        if use(showNextBonus) then
            local osClock = use(osClock)
            return math.abs(1 - osClock % 1 * 2)
        end
        return 0
    end)

    return scope:BlackBlock(Utils.merge(props, {
        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:SetTooltip({
                SetStates = setStates
            })
        end,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 6),
                PaddingRight = UDim.new(0, 18)
            },
            Icon = scope:Frame({
                Size = UDim2.fromOffset(24, 24),
                ZIndex = -10,

                [Children] = scope:Sizeless({
                    [Children] = {
                        scope:Image({
                            Size = UDim2.fromOffset(48, 48),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Image = setStates.Icon,
                            ImageColor3 = scope:Switch(showNextBonus)({
                                Default = Colors.Gray,
                                [true] = Colors.NeonGreen
                            }),
                            GradientRotation = 45,
                            ZIndex = 10
                        })
                    }
                })
            }),
            SetProgress = scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Output(
                    string.format,
                    `%i {Utils.color(Utils.transparency("/ %i", 0.5), Colors.White)}`,
                    displayedCount,
                    setStates.NextThreshold
                ),
                TextSize = 18,
                TextColor3 = scope:Switch(showNextBonus)({
                    Default = Colors.White,
                    [true] = Colors.NeonGreen
                }),
                TextTransparency = scope:Lerp(0, 0.5, pulseAlpha),
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            })
        },
        Styling = {
            NextBonus = scope:Computed(function(use, scope: typeof(scope))
                if use(setStates.HasBonusNextUpgrade) then
                    return scope:Stroke({
                        Thickness = 3,
                        Inset = 5,
                        Transparency = scope:Switch(props.IsPreviewing)({
                            Default = 0.75,
                            [true] = 0.25
                        }),
                        Color = scope:Switch(props.IsPreviewing)({
                            Default = Colors.White,
                            [true] = Colors.DeepGreen
                        }),
                        CornerRadius = props.CornerRadius
                    })
                end
            end)
        }
    }))
end
