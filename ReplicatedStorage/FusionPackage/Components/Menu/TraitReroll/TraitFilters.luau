local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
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

    local intro = scope:Intro(12)
    local filters = scope:KeyOf(Dependencies.PlayerData, "Settings", "TraitFiltering")
    local defaultFilters = Dependencies.Information.Settings.Default.TraitFiltering
    local traitArray = scope:TraitArray()

    scope:PromptWindow({
        Size = UDim2.fromOffset(720, 0),
        Gradient = props.Gradient,
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Trait Filters"
            }),
            Filters = scope:New "ScrollingFrame" {
                Size = UDim2.new(1, -4, 0, 360),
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
                        PaddingBottom = UDim.new(0, 64),
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24)
                    },
                    scope:New "UIListLayout" {
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Top,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 8),
                        Wraps = true
                    },
                    scope:ForPairs(traitArray, function(use, scope: typeof(scope), index: number, trait: string)
                        local isSelected = scope:Fallback(scope:KeyOf(filters, trait), defaultFilters[trait])
                        local padding = if index % 2 ~= 0 then -1 else 0

                        local traitStates = scope:TraitProcessor({
                            Trait = trait
                        })

                        return index,
                            scope:PrimaryButton({
                                Size = UDim2.new(1 / 2, -16 / 2 + padding, 0, 56),
                                Text = traitStates.Name,
                                Color = scope:Computed(function(use, scope: typeof(scope))
                                    return if use(isSelected) then Colors.Green else Colors.Gray
                                end),
                                Icon = traitStates.Icon,
                                IconSize = UDim2.fromOffset(48, 48),
                                TextSize = 22,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    Actions.ToggleTraitFilter(trait, not peek(isSelected))
                                end
                            })
                    end)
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
                    }),
                    Reset = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Reset Filters",
                        Color = Colors.Red,
                        TextSize = 22,
                        LayoutOrder = 2,

                        [OnEvent("Activated")] = function()
                            Actions.ClearTraitFilters()
                        end
                    })
                }
            })
        }
    })
    return scope
end
