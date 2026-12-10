local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local CraftingRecipeProcessor = require(Package.Components.Processors.CraftingRecipe)
local RequirementProcessor = require(Package.Components.Processors.Requirements)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    ButtonBase = require(Package.Components.Base.Button),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    RequirementProcessor = require(Package.Components.Processors.Requirements),
    CraftingRecipeProcessor = require(Package.Components.Processors.CraftingRecipe),
    SelectRecipePrompt = require(Package.Components.Menu.Crafting.SelectRecipePrompt)
}

type Properties = {
    RequirementStates: RequirementProcessor.State,
    RecipeIndex: Fusion.UsedAs<number>?,
    OnConfirm: (recipeIndex: number) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local promptScope = scope

    -- States
    local requirementStates = props.RequirementStates
    local craftingRecipes = scope:ForPairs(
        scope:StableKeys(requirementStates.Requirements),
        function(use, scope: typeof(scope), index: number)
            local requirementInfo = scope:KeyOf(requirementStates.Requirements, index)

            return index,
                scope:CraftingRecipeProcessor({
                    Asset = scope:KeyOf(requirementInfo, "Asset"),
                    CraftingStation = "Crafting"
                })
        end
    )
    local requiredAmounts = scope:ForPairs(
        scope:StableKeys(requirementStates.Requirements),
        function(use, scope: typeof(scope), index: number)
            local requiredAmount = scope:KeyOf(requirementStates.Requirements, index, "Amount")
            local ownedAmount = scope:KeyOf(requirementStates.OwnedAmounts, index)

            return index,
                scope:Computed(function(use, scope: typeof(scope))
                    local ownedAmount = use(use(ownedAmount)) or 0
                    local requiredAmount = use(requiredAmount) or 1
                    return requiredAmount - math.min(ownedAmount, requiredAmount)
                end)
        end
    )
    local assetArray = scope:Computed(function(use, scope: typeof(scope))
        local craftingRecipes = use(craftingRecipes) or {}
        local requiredAmounts = use(requiredAmounts) or {}
        local output = {}

        for index, recipeStates: CraftingRecipeProcessor.State in craftingRecipes do
            if not use(recipeStates.HasRecipe) then
                continue
            end

            local requiredAmount = use(requiredAmounts[index]) or 0
            if requiredAmount <= 0 then
                continue
            end

            table.insert(output, index)
        end
        return output
    end)

    -- Styling
    local _intro = scope:Intro(12)

    scope:PromptWindow({
        Size = UDim2.fromOffset(800, 0),
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Quick Craft",
                Icon = Images.Icons_26px.Settings
            }),
            Content = scope:DarkGrayVirtualScroller({
                Size = UDim2.new(1, 0, 0, 480),
                BackgroundTransparency = 1,
                ItemCount = scope:Length(assetArray),
                ItemHeight = 120,
                ItemPadding = 8,
                ScrollBarThickness = 10,
                LayoutOrder = 10,

                RenderItem = function(scope: typeof(scope), index: number)
                    -- States
                    local recipeIndex = scope:Value(1)
                    local requirementIndex = scope:KeyOf(assetArray, index)
                    local asset = scope:KeyOf(requirementStates.Requirements, requirementIndex, "Asset")
                    local requiredAmount = scope:KeyOf(requiredAmounts, requirementIndex)

                    local recipeStates = scope:CraftingRecipeProcessor({
                        Asset = asset,
                        RecipeIndex = recipeIndex
                    })
                    local craftAmount = scope:Computed(function(use, scope: typeof(scope))
                        local recipeAmount = use(recipeStates.Amount) or 1
                        local requiredAmount = use(requiredAmount) or 1
                        return math.ceil(requiredAmount / recipeAmount)
                    end)
                    local hasInsufficient = scope:IsLessThan(recipeStates.CraftableAmount, craftAmount)

                    -- Functions
                    local function promptRecipeSelection()
                        scope:SelectRecipePrompt({
                            Asset = asset,
                            RecipeIndex = recipeIndex,
                            StackOrder = 10,

                            OnConfirm = function(index: number)
                                recipeIndex:set(index)
                            end
                        })
                    end
                    local function onCraft()
                        Actions.CraftRecipe(peek(asset), peek(recipeIndex), peek(craftAmount))
                    end

                    return scope:DarkGrayBlock({
                        Size = UDim2.new(1, 0, 0, 120),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 16),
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
                                Asset = recipeStates.Asset,
                                Amount = scope:Computed(function(use, scope: typeof(scope))
                                    local recipeAmount = use(recipeStates.Amount) or 1
                                    local craftAmount = use(craftAmount) or 1
                                    return recipeAmount * craftAmount
                                end)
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
                                Amount = craftAmount,
                                Requirements = recipeStates.Requirements,
                                ItemHeight = 64,
                                SlotSize = 72,
                                HorizontalPadding = UDim.new(0, 12),
                                ScrollingDirection = Enum.ScrollingDirection.X,
                                ScrollingFrameConstructor = Components.RequirementScroller,
                                LayoutOrder = 20,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Actions = scope:Block({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.X,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 30,

                                [Children] = {
                                    ChangeRecipe = scope:Computed(function(use, scope: typeof(scope))
                                        if use(recipeStates.HasMultipleRecipes) then
                                            return scope:PrimaryButton({
                                                Size = UDim2.new(0, 56, 1, 0),
                                                Icon = Images.Icons_26px.Settings,
                                                Gradient = Colors.Gradients.Grey,

                                                [Keys.Tooltip] = "Change Recipe",
                                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                [OnEvent("Activated")] = promptRecipeSelection
                                            })
                                        end
                                    end),
                                    Craft = scope:PrimaryButton({
                                        Size = UDim2.new(0, 56, 1, 0),
                                        Icon = scope:Switch(hasInsufficient)({
                                            [false] = Images.Icons_26px.Check,
                                            [true] = Images.Icons_26px.Close
                                        }),
                                        Gradient = Colors.Gradients.Green,
                                        Disabled = hasInsufficient,
                                        Interactable = true,
                                        LayoutOrder = 10,

                                        [Keys.Tooltip] = scope:Switch(hasInsufficient)({
                                            [false] = scope:Output(string.format, "Craft %ix", craftAmount),
                                            [true] = "Insufficient Materials"
                                        }),
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                        [OnEvent("Activated")] = function()
                                            if peek(hasInsufficient) then
                                                return
                                            end
                                            onCraft()
                                        end
                                    })
                                }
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
                        Size = UDim2.fromOffset(0, 64),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 24,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            promptScope:doCleanup()
                        end
                    })
                }
            })
        }
    })
    return scope
end
