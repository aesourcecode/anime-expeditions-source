local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    TraitArray = require(Package.Components.Menu.TraitReroll.TraitArray),
    TraitProcessor = require(Package.Components.Processors.Trait)
}

type Properties = {
    StackOrder: number?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local filters = scope:Merge(
        Dependencies.Information.Settings.Default.EquipmentStatFiltering,
        scope:KeyOf(Dependencies.PlayerData, "Settings", "EquipmentStatFiltering")
    )
    local orderedRarities = scope:Computed(function(use, scope: typeof(scope))
        local rarityRanges = Dependencies.Information.Equipment.StatRange
        local output = {}

        for rarity in rarityRanges do
            table.insert(output, rarity)
        end
        table.sort(output, function(a, b)
            local minA, minB = rarityRanges[a][1], rarityRanges[b][1]
            if minA ~= minB then
                return minA > minB
            end
            return a < b
        end)
        return output
    end)

    -- Functions
    local function onToggleFilter(toFilter: string, newValue: boolean)
        Actions.ToggleEquipmentStatFilter(toFilter, newValue)
    end
    local function onClearFilters()
        Actions.ClearEquipmentFilters()
    end

    return scope:PromptWindow({
        Size = UDim2.fromOffset(720, 0),
        Gradient = props.Gradient,
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Stat Filters",
                Icon = Images.Icons_26px.Settings
            }),
            Filters = scope:DarkGrayScrollingFrame({
                Size = UDim2.new(1, -4, 0, 360),
                ScrollingDirection = Enum.ScrollingDirection.Y,
                BackgroundTransparency = 1,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                Wraps = true,
                LayoutOrder = 20,

                Content = {
                    scope:ForPairs(orderedRarities, function(use, scope: typeof(scope), index: number, rarity: string)
                        local isSelected = scope:KeyOf(filters, rarity)
                        local padding = if index % 2 ~= 0 then -1 else 0

                        return index,
                            scope:PrimaryButton({
                                Size = UDim2.new(1 / 2, -8 / 2 + padding, 0, 56),
                                Text = rarity,
                                Color = scope:Switch(isSelected)({
                                    Default = Colors.Gray,
                                    [true] = Colors.Green
                                }),
                                TextSize = 22,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    onToggleFilter(rarity, not peek(isSelected))
                                end
                            })
                    end)
                },

                [Children] = scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12)
                }
            }),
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
                    }),
                    Reset = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Reset Filters",
                        Color = Colors.Red,
                        TextSize = 22,
                        LayoutOrder = 2,

                        [OnEvent("Activated")] = onClearFilters
                    })
                }
            })
        }
    })
end
