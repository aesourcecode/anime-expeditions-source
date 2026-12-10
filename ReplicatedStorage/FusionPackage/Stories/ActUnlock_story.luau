local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Components = {
    ActUnlockProcessor = require(Package.Components.Processors.ActUnlock),
    ActUnlockHint = require(Package.Components.Menu.MapSelection.ActUnlockHint),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local playerData = scope:Value({ ItemData = {}, UnlockedActs = {} })
    local states = scope:ActUnlockProcessor({
        Item = "CrumblingFragment",
        PlayerData = playerData
    })
    local function fixture(amount, unlocked)
        playerData:set({
            ItemData = { CrumblingFragment = { Amount = amount } },
            UnlockedActs = if unlocked then { Raid = { SpiritCity = { ["Act 4"] = true } } } else {}
        })
    end
    scope:Block({
        Size = UDim2.fromOffset(560, 0),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 16),
        Parent = target,
        [Fusion.Children] = {
            scope:StyledTextLabel({
                Text = "Spirit City - Act 4",
                TextSize = 28,
                AutomaticSize = Enum.AutomaticSize.XY
            }),
            scope:ActUnlockHint({ UnlockStates = states, Gradient = Colors.Gradients.Purple, LayoutOrder = 10 }),
            scope:Block({
                Size = UDim2.new(1, 0, 0, 44),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 8),
                LayoutOrder = 20,
                [Fusion.Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 44),
                        Text = "Missing Item",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Gray,
                        [Fusion.OnEvent("Activated")] = function()
                            fixture(0, false)
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 44),
                        Text = "Item Owned",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Purple,
                        LayoutOrder = 10,
                        [Fusion.OnEvent("Activated")] = function()
                            fixture(1, false)
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 44),
                        Text = "Unlocked",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 20,
                        [Fusion.OnEvent("Activated")] = function()
                            fixture(0, true)
                        end
                    })
                }
            }),
            scope:StyledTextLabel({
                Text = "Preview controls only. No items are used.",
                TextSize = 16,
                AutomaticSize = Enum.AutomaticSize.XY,
                LayoutOrder = 30,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium)
            })
        }
    })
    return function()
        scope:doCleanup()
    end
end
