local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SmallMenuButton = require(Package.Components.Base.Button.MenuButton.Small),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
}

type Properties = Block.Properties & {
    FishingStates: FishingProcessor.State?
}

local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    Padding = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local fishingStates: FishingProcessor.State = props.FishingStates or scope:FishingProcessor()

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = Colors.Gradients.Fishing

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UISizeConstraint" {
                MaxSize = Vector2.new(480, math.huge)
            },

            Badge = scope:Block({
                AutomaticSize = Enum.AutomaticSize.X,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:AssetIcon({
                        Size = UDim2.fromOffset(80, 80),
                        Asset = fishingStates.Title
                    })
                }
            }),
            RankInfo = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Name = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = fishingStates.RankDisplayName,
                        TextSize = 28,
                        TextGradient = Colors.Gradients.SummerWhite,
                        GradientRotation = 90
                    }),
                    Progress = scope:Computed(function(use, scope: typeof(scope))
                        local maxExp = use(fishingStates.MaxExp)
                        if not maxExp or maxExp <= 0 then
                            return
                        end

                        return scope:LabeledBar({
                            Size = UDim2.new(1, 0, 0, 12),
                            Progress = scope:Computed(function(use)
                                local exp = use(fishingStates.Exp)
                                return exp / maxExp
                            end),
                            Gradient = gradient,
                            Text = scope:Computed(function(use)
                                local exp = use(fishingStates.Exp)
                                local formattedExp = Utils.formatNumber(exp)
                                local formattedMaxExp = Utils.formatNumber(maxExp)
                                return `{formattedExp}/{formattedMaxExp} Fishing EXP`
                            end),
                            TextSize = 18,
                            TextGradient = Colors.Gradients.White,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            LayoutOrder = 20
                        })
                    end)
                }
            })
        }
    }))
end
