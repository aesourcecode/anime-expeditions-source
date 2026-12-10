local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local GameMapProcessor = require(Package.Components.Processors.GameMap)
local Components = {
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    GrayLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.GrayLabel),
    ViewCardsPrompt = require(Package.Components.Game.ViewCardsPrompt),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

export type Properties = Block.Properties & {
    MapStates: GameMapProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    UpgradeCards: Fusion.UsedAs<{}>?,
    StatAnvilCards: Fusion.UsedAs<{}>?,
    SetBonuses: Fusion.UsedAs<{}>?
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
    local mapStates: GameMapProcessor.State = props.MapStates or scope:GameMapProcessor()
    local appliedBonuses = props.SetBonuses or scope:KeyOf(Dependencies.GameState, "Bonuses")
    local currentCards = props.UpgradeCards or scope:KeyOf(Dependencies.GameState, "Cards")
    local player = Players.LocalPlayer
    local statAnvilCards = props.StatAnvilCards
        or scope:KeyOf(Dependencies.GameState, "StatAnvilCards", tostring(player and player.UserId))

    -- Styling
    local gradient = props.Gradient
    local labels = {
        [statAnvilCards] = "Stat Anvils",
        [currentCards] = "Upgrades",
        [appliedBonuses] = "Set Bonuses"
    }

    -- Functions
    local function promptViewCards()
        scope:ViewCardsPrompt({
            MapStates = mapStates,
            Gradient = gradient,
            CardType = "Upgrades",
            UpgradeCards = currentCards,
            StatAnvilCards = statAnvilCards
        })
    end

    local function promptViewStatAnvils()
        scope:ViewCardsPrompt({
            MapStates = mapStates,
            Gradient = gradient,
            CardType = "StatAnvils",
            UpgradeCards = currentCards,
            StatAnvilCards = statAnvilCards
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
                            { currentCards, appliedBonuses, statAnvilCards },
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
                    }),
                    ViewStatAnvils = scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 64),
                        Text = "View Stat Anvils",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 1000001,

                        [OnEvent("Activated")] = promptViewStatAnvils
                    })
                }
            })
        }
    })
end
