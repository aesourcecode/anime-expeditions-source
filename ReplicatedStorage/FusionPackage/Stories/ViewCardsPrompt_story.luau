local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ViewCardsPrompt = require(Package.Components.Game.ViewCardsPrompt)
}

local function createCards()
    return {
        DOT1 = { Stack = 3 },
        Economy1 = { Stack = 1 },
        ElementLight2 = { Stack = 2 },
        FollowUp3 = { Stack = 1 },
        Redemption1 = { Stack = 4 }
    }
end

return function(target, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else scoped(Fusion, State, Components)

    -- Fixture States
    local cards = scope:Value(createCards())
    local gradient = Colors.Gradients.BrightYellow

    -- Functions
    local function openCards()
        scope:ViewCardsPrompt({
            MapStates = { GamemodeGradient = gradient },
            CardType = "Upgrades",
            UpgradeCards = cards,
            StatAnvilCards = {},
            NextStackOrder = true,
            UniqueID = "ViewCardsPromptStory"
        })
    end

    local function addCopy()
        local updated = table.clone(peek(cards))
        local current = updated.DOT1
        updated.DOT1 = { Stack = (current and current.Stack or 0) + 1 }
        cards:set(updated)
        openCards()
    end

    local function clearCards()
        cards:set({})
        openCards()
    end

    local function resetCards()
        cards:set(createCards())
        openCards()
    end

    -- Preview
    scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 16),
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = "Collected Upgrade Stacks",
                TextSize = 30,
                TextGradient = gradient
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromOffset(700, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Preview data only. Compare single cards, repeated upgrades, and Eclipse cards.",
                TextSize = 18,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                LayoutOrder = 10
            }),
            scope:Block({
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = "Open",
                        TextSize = 20,
                        Gradient = gradient,

                        [OnEvent("Activated")] = openCards
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = "Add Copy",
                        TextSize = 20,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = addCopy
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = "Empty",
                        TextSize = 20,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = clearCards
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = "Reset",
                        TextSize = 20,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 30,

                        [OnEvent("Activated")] = resetCards
                    })
                }
            })
        }
    })

    openCards()

    return function()
        scope:doCleanup()
    end
end
