local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    CraftingRecipeProcessor = require(Package.Components.Processors.CraftingRecipe)
}

type Properties = {
    Asset: Fusion.UsedAs<string>,
    RecipeIndex: Fusion.UsedAs<number>?,
    CraftingStation: Fusion.UsedAs<string>?,
    OnConfirm: (recipeIndex: number) -> (),
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(800, 0),
    Padding = UDim.new(0, 12),
    HideCloseButton = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local recipeStates = scope:CraftingRecipeProcessor(props)

    -- Styling
    local _intro = scope:Intro(12)

    -- Functions
    local function onConfirm(index: number)
        props.OnConfirm(index)
        promptScope:doCleanup()
    end

    scope:PromptWindow(Utils.merge(props, {
        [Children] = {
            Header = scope:PromptHeader({
                Text = "Recipe Selection",
                Icon = Images.Icons_26px.Stats
            }),
            Content = scope:DarkGrayVirtualScroller({
                Size = UDim2.new(1, 0, 0, 480),
                BackgroundTransparency = 1,
                ItemCount = recipeStates.RecipeCount,
                ItemHeight = 120,
                ItemPadding = 8,
                ScrollBarThickness = 10,
                LayoutOrder = 10,

                RenderItem = function(scope: typeof(scope), index: number)
                    local isSelected = scope:IsEqual(props.RecipeIndex, index)
                    local recipeStates = scope:CraftingRecipeProcessor({
                        Asset = props.Asset,
                        RecipeIndex = index
                    })

                    return scope:DarkGrayBlock({
                        Size = UDim2.new(1, 0, 0, 120),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        CornerRadius = UDim.new(0, 8),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:Slot({
                                Size = UDim2.fromScale(1, 1),
                                Asset = props.Asset,
                                Amount = recipeStates.Amount
                            }),
                            Arrow = scope:New "ImageLabel" {
                                Size = UDim2.fromOffset(64, 64),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://85387188452863",
                                ImageColor3 = Colors.Gray,
                                ImageRectSize = Vector2.new(-144, 144),
                                ImageRectOffset = Vector2.new(144, 0),
                                ScaleType = Enum.ScaleType.Fit,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIAspectRatioConstraint" {},
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 0),
                                            NumberSequenceKeypoint.new(0.5, 0),
                                            NumberSequenceKeypoint.new(1, 1)
                                        })
                                    }
                                }
                            },
                            scope:BlackVirtualScroller({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                RequirementStates = recipeStates,
                                ItemHeight = 80,
                                SlotSize = 88,
                                HorizontalPadding = UDim.new(0, 12),
                                ScrollingDirection = Enum.ScrollingDirection.X,
                                ScrollingFrameConstructor = Components.RequirementScroller,
                                LayoutOrder = 20,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:PrimaryButton({
                                Size = UDim2.new(0, 56, 1, 0),
                                Icon = Images.Icons_26px.Check,
                                Gradient = Colors.Gradients.Green,
                                Disabled = isSelected,
                                LayoutOrder = 30,

                                [Keys.Tooltip] = "Select Recipe",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    onConfirm(peek(index))
                                end
                            })
                        }
                    })
                end,

                [Children] = scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Cancel = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Cancel",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            promptScope:doCleanup()
                        end
                    })
                }
            })
        }
    }))
    return scope
end
