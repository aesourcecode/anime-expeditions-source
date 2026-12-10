local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local GameMapProcessor = require(Package.Components.Processors.GameMap)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    GrayLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.GrayLabel),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ViewCardsPrompt = require(Package.Components.Game.ViewCardsPrompt)
}

type Properties = Block.Properties & {
    MapStates: GameMapProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates = Shared.GameMapStates
    local gameView = ClientData.Game:View(scope)
    local currentCards = gameView:Keys("Cards")
    local hasCards = gameView:Exists("Cards")

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(hasCards) or use(Shared.GameStates.Gamemode) == "Expedition" then
            return
        end

        -- Styling
        local _intro = scope:Intro(12)
        local gradient = props.Gradient
        local labels = {
            [currentCards] = "Upgrades"
        }

        -- Functions
        local function promptViewCards()
            scope:ViewCardsPrompt({
                MapStates = mapStates,
                Gradient = gradient
            })
        end

        return scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, 8),
            LayoutOrder = 25,

            [Children] = {
                scope:GlowTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = "Upgrades",
                    TextSize = 22,
                    TextGradient = gradient,
                    GradientRotation = 90,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                }),
                scope:BlackBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 8),
                    Wraps = true,
                    LayoutOrder = 10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 8),

                            [Children] = scope:ForPairs(
                                { currentCards },
                                function(use, scope: typeof(scope), index: number, list)
                                    local count = scope:Length(list)
                                    local label = labels[list]

                                    return index,
                                        scope:GrayLabel({
                                            Size = UDim2.new(1 / 3, -4, 0, 36),
                                            Stat = label,
                                            Value = count,
                                            LayoutOrder = index
                                        })
                                end
                            )
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.new(1, 0, 0, 64),
                            Text = "View Upgrades",
                            TextSize = 24,
                            Gradient = Colors.Gradients.Grey,
                            LayoutOrder = 1000000,

                            [OnEvent("Activated")] = promptViewCards
                        })
                    }
                })
            }
        })
    end)
end
