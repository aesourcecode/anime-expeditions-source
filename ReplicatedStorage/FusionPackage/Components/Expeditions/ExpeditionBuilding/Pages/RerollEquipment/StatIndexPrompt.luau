local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    ExpeditionUpgradeModifier = require(Package.Components.Processors.Expeditions.ExpeditionUpgradeModifier),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    StatIndexLabel = require(Package.Components.Expeditions.ExpeditionBuilding.Pages.RerollEquipment.IndexLabel)
}

type Properties = {
    StackOrder: number?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local equipmentLuckBonus = scope:ExpeditionUpgradeModifier({ "EquipmentRollLuckPower" })
    local statRarityChances = scope:Computed(function(use)
        return Dependencies.Information.Equipment:GetStatRarityChances(1 + (use(equipmentLuckBonus) or 0) / 100)
    end)

    -- Styling
    local intro = scope:Intro(12)

    scope:PromptWindow({
        Size = UDim2.fromOffset(560, 0),
        Gradient = props.Gradient,
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Stat Index"
            }),
            Filters = scope:New "ScrollingFrame" {
                Size = UDim2.new(1, -4, 0, 280),
                CanvasSize = UDim2.new(1, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                ScrollBarThickness = 8,
                ScrollBarImageColor3 = Colors.White,
                BackgroundTransparency = 1,
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(0, 12), intro),
                        PaddingBottom = UDim.new(0, 0),
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24)
                    },
                    scope:New "UIListLayout" {
                        VerticalAlignment = Enum.VerticalAlignment.Top,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 2)
                    },
                    scope:ForPairs(
                        scope:StableKeys(statRarityChances),
                        function(use, scope: typeof(scope), rarity: string)
                            local chance = scope:KeyOf(statRarityChances, rarity)

                            return rarity,
                                scope:StatIndexLabel({
                                    Rarity = rarity,
                                    Chance = chance,
                                    LayoutOrder = chance
                                })
                        end
                    )
                }
            },
            Footer = scope:PromptFooter({
                Content = {
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 3,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    })
                }
            })
        }
    })
    return scope
end
