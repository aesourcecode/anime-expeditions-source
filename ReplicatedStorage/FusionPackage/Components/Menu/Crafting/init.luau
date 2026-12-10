local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PinRecipeButton = require(script.PinButton),
    EquipmentSelection = require(script.EquipmentSelection),
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Menu = require(Package.Components.Base.Menu),
    Slider = require(Package.Components.Base.Slider),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EquipmentStats = require(Package.Components.Prompts.UnitEquipment.EquipmentStats),
    QuickCraftButton = require(Package.Components.Menu.Evolve.QuickCraftButton),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    CraftingRecipeProcessor = require(Package.Components.Processors.CraftingRecipe),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    AssetFilter = require(Package.Components.Processors.Filters.Assets),
    SelectRecipePrompt = require(script.SelectRecipePrompt)
}

type Properties = {
    Recipes: Fusion.UsedAs<{}>?,
    InventoryData: Fusion.UsedAs<{}>?,
    InitialAsset: string?,
    OnCraft: ((string, number, number, string?) -> ())?,
    OnClose: (() -> ())?,
    DeviceScale: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local searchText = scope:Value("")
    local amountText = scope:Value()
    local selectedItem = scope:Value(props.InitialAsset)
    local selectedCategory = scope:Value("Material")
    local selectedRecipeIndex = scope:Value(1)
    local craftAmount = scope:Value(1)
    local filters = scope:Value({})

    local recipeStates = scope:CraftingRecipeProcessor({
        Asset = selectedItem,
        RecipeIndex = selectedRecipeIndex,
        Recipes = props.Recipes,
        InventoryData = props.InventoryData
    })
    local equipmentSelection = scope:EquipmentSelection({
        Asset = selectedItem,
        Recipe = recipeStates.Recipe,
        InventoryData = props.InventoryData
    })
    local equipmentStates = scope:EquipmentProcessor({
        Asset = selectedItem,
        PreviewRange = true
    })

    local isMaxed = scope:IsEqual(craftAmount, recipeStates.CraftableAmount)
    local selectedAssetInfo = scope:AssetInfoProcessor(selectedItem)
    local isEquipment = scope:IsEqual(selectedAssetInfo.Type, "Equipment")
    local hasDescription = scope:IsValid(selectedAssetInfo.Description)

    local recipePin = scope:Computed(function(use)
        local asset = use(selectedItem)
        if not asset or not use(recipeStates.HasRecipe) then
            return nil
        end
        return {
            Kind = "Crafting",
            Asset = asset,
            CraftingStation = "Crafting",
            RecipeIndex = use(selectedRecipeIndex),
            Amount = math.max(1, use(craftAmount))
        }
    end)

    -- Recipes
    local craftingRecipes = props.Recipes or scope:KeyOf(Dependencies.Crafting, "Recipes", "Crafting")
    local searchedRecipes = scope:AssetSearcher({
        Assets = craftingRecipes,
        Text = searchText
    })
    local filteredRecipes = scope:AssetFilter({
        Assets = searchedRecipes,
        Filters = filters
    })
    local sortedRecipes = scope:AssetSorter({
        Assets = filteredRecipes
    })
    local itemCount = scope:Length(sortedRecipes)

    scope:Observer(selectedCategory):onBind(function()
        local sortedRecipes = peek(sortedRecipes)
        if not peek(selectedItem) or not table.find(sortedRecipes, peek(selectedItem)) then
            selectedItem:set(sortedRecipes[1])
        end
    end)
    scope:Observer(recipeStates.CraftableAmount):onBind(function()
        craftAmount:set(math.clamp(peek(craftAmount), peek(recipeStates.MinAmount), peek(recipeStates.CraftableAmount)))
    end)
    scope:Observer(craftAmount):onBind(function()
        amountText:set(tostring(peek(craftAmount)))
    end)
    scope:Observer(selectedItem):onChange(function()
        selectedRecipeIndex:set(1)
    end)

    -- Styling
    local intro = scope:Intro(12)
    local absoluteScrollingSize = scope:Value()
    local gradient = Colors.Gradients.Crafting

    if not props.OnCraft then
        Actions.SetMusic("Music", "CraftingMusic")
        table.insert(scope, Actions.ResetMusic)
    end

    -- Functions
    local function promptRecipeSelection()
        scope:SelectRecipePrompt({
            Asset = selectedItem,
            RecipeIndex = selectedRecipeIndex,
            OnConfirm = function(index: number)
                selectedRecipeIndex:set(index)
            end
        })
    end

    local function craft()
        if peek(equipmentSelection.Busy) or not peek(recipeStates.HasRecipe) then
            return
        end
        if peek(equipmentSelection.Enabled) and not peek(equipmentSelection.HasSelection) then
            equipmentSelection.Choose()
            return
        end
        if not peek(recipeStates.HasSufficient) or peek(recipeStates.LimitReached) then
            return
        end
        local asset, index = peek(selectedItem), peek(selectedRecipeIndex)
        local onCraft = props.OnCraft or Actions.CraftRecipe
        if peek(equipmentSelection.Enabled) then
            equipmentSelection.Confirm(function(id)
                if not peek(recipeStates.HasSufficient) or peek(recipeStates.LimitReached) then
                    return
                end
                onCraft(asset, index, 1, id)
            end)
        else
            onCraft(asset, index, peek(craftAmount))
        end
    end

    return scope:Menu({
        Size = UDim2.fromOffset(1120, 680),
        DeviceScale = props.DeviceScale,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Crafting",
        Gradient = gradient,
        -- HeaderHeight = 72,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = props.OnClose or function()
            Actions.ToggleMenu("Crafting")
        end,

        -- HeaderChildren = { scope:Block { Size = UDim2.fromScale(1, 1), FillDirection =
        -- Enum.FillDirection.Horizontal, VerticalAlignment =
        -- Enum.VerticalAlignment.Center, HorizontalFlex = Enum.UIFlexAlignment.Fill,
        -- Padding = UDim.new(0, 8),

        --      [Children] = {
        --          scope:ForPairs({"Material", "Quest"}, function(use, scope: typeof(scope), index: number, category: string)
        --              local isSelected = scope:IsEqual(selectedCategory, category)

        --              return index, scope:PrimaryButton {
        --                  Size = UDim2.fromOffset(120, 48),
        --                  Text = category,
        --                  TextSize = 22,
        --                  Gradient = scope:Switch(isSelected) {
        --                      [false] = Colors.Gradients.Grey,
        --                      [true] = gradient,
        --                  },
        --                  LayoutOrder = index,
        --                  ZIndex = 10,

        --                  [OnEvent "Activated"] = function()
        --                      selectedCategory:set(category)
        --                  end,
        --              }
        --          end)
        --      }
        --  }, },

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Left = scope:StyledBlock({
                Size = UDim2.new(0, 380, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,

                Content = {
                    scope:StyledBlock({
                        Size = UDim2.new(1, 0, 0, 56),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 12),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:TextBox({
                                Size = UDim2.fromScale(0, 1),
                                Text = searchText
                            }),
                            scope:FilterButton({
                                Size = UDim2.fromScale(1, 1),
                                Filters = filters,
                                FilterType = "Recipe",
                                CraftingStation = recipeStates.CraftingStation,
                                Gradient = gradient,
                                HideText = true,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.None
                                    },
                                    scope:New "UIAspectRatioConstraint" {}
                                }
                            })
                        },
                        Styling = {
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.DarkerGray
                            }
                        }
                    }),
                    scope:VirtualGrid({
                        Size = UDim2.new(1, -4, 0),
                        ItemHeight = 100,
                        ItemWidth = 100,
                        ItemCount = itemCount,
                        ItemPadding = 12,
                        ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                        ScrollBarThickness = 8,
                        RecycleCacheCount = 10,
                        ClipsDescendants = true,

                        RenderItem = function(scope: Fusion.Scope, index: Fusion.Value<number>)
                            local scope = innerScope(scope, Fusion, State)

                            local resultName = scope:KeyOf(sortedRecipes, index)
                            local recipeInfo = scope:KeyOf(craftingRecipes, resultName)
                            local recipeAmount = scope:KeyOf(recipeInfo, "Amount")
                            local isSelected = scope:IsEqual(selectedItem, resultName)

                            return scope:Slot({
                                Size = UDim2.fromOffset(100, 100),
                                Asset = resultName,
                                Amount = scope:Computed(function(use, scope: typeof(scope))
                                    local recipeAmount = use(recipeAmount) or 1
                                    if recipeAmount > 1 then
                                        return recipeAmount
                                    end
                                end),
                                Selected = isSelected,
                                Outlined = isSelected,

                                [OnEvent("Activated")] = function()
                                    selectedItem:set(peek(resultName))
                                end
                            })
                        end,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 24),
                                PaddingTop = scope:Lerp(UDim.new(0, 48), UDim.new(0, 16), intro),
                                PaddingBottom = UDim.new(0, 80)
                            }
                        }
                    })
                },
                Styling = {
                    scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1)
                    }),
                    scope:New "Frame" {
                        Size = UDim2.new(0, 2, 1, 0),
                        Position = UDim2.fromScale(1, 0),
                        AnchorPoint = Vector2.xAxis,
                        BackgroundColor3 = Colors.DarkerGray,
                        ZIndex = 100
                    }
                }
            }),

            Right = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = UDim2.fromScale(0, 1),
                        AnchorPoint = Vector2.yAxis,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 16),
                        ZIndex = 50,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Preview = scope:Slot({
                                Size = UDim2.fromOffset(128, 128),
                                Asset = selectedItem,
                                Shining = true,
                                DisplayType = "Textless"
                            }),
                            Info = scope:StyledScrollingFrame({
                                Size = UDim2.fromScale(1, 1),
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                MinimumContentSize = scope:Computed(function(use)
                                    local absoluteScrollingSize = use(absoluteScrollingSize) or Vector2.one
                                    return absoluteScrollingSize.Y
                                end),
                                Padding = UDim.new(),
                                PaddingLeft = UDim.new(0, 4),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                ZIndex = 100,
                                LayoutOrder = 10,

                                [Out("AbsoluteSize")] = absoluteScrollingSize,

                                Content = {
                                    Name = scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local amount = use(recipeStates.Amount) or 1
                                            local name = use(selectedAssetInfo.Name)

                                            if amount > 1 then
                                                return `{Utils.formatNumber(amount)}x {name}`
                                            end
                                            return name
                                        end),
                                        TextSize = 28,
                                        TextXAlignment = Enum.TextXAlignment.Left
                                    }),
                                    Type = scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local rarity = use(selectedAssetInfo.Rarity)
                                            local assetType = use(selectedAssetInfo.Type)
                                            return `{rarity} {assetType}`
                                        end),
                                        TextSize = 22,
                                        TextGradient = scope:ScrollingGradient({
                                            ColorSequence = scope:Switch(isEquipment)({
                                                [true] = equipmentStates.Gradient,
                                                [false] = selectedAssetInfo.Gradient
                                            })
                                        }),
                                        LayoutOrder = 10
                                    }),
                                    Description = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(isEquipment) and use(hasDescription) then
                                            return scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = selectedAssetInfo.Description,
                                                TextSize = 18,
                                                TextTransparency = 0.5,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                TextWrapped = true,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10,

                                                [Children] = scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 8)
                                                }
                                            })
                                        end
                                    end),
                                    Stats = scope:Computed(function(use, scope: typeof(scope))
                                        if use(isEquipment) then
                                            local isStatsBlockVisible = scope:Or(
                                                equipmentStates.HasStats,
                                                equipmentStates.HasPassives,
                                                equipmentStates.HasAbilities
                                            )

                                            return scope:Computed(function(use, scope: typeof(scope))
                                                if use(isStatsBlockVisible) then
                                                    return scope:EquipmentStats({
                                                        EquipmentStates = equipmentStates,
                                                        PreviewRange = true,
                                                        LayoutOrder = 20,

                                                        [Children] = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 12)
                                                            }
                                                        }
                                                    })
                                                end
                                            end)
                                        end
                                    end)
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    RequiredItems = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            Label = scope:Block({
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Quests,

                                        [Children] = {
                                            scope:New "UIGradient" {
                                                Color = gradient,
                                                Rotation = 90
                                            }
                                        }
                                    }),
                                    scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Required Items",
                                        TextSize = 22,
                                        TextGradient = gradient,
                                        GradientRotation = 90
                                    })
                                }
                            }),
                            Content = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                [Children] = {
                                    Requirements = scope:StyledVirtualScroller({
                                        BackgroundTransparency = 0.5,
                                        Amount = craftAmount,
                                        RequirementStates = recipeStates,
                                        GetSlotProps = equipmentSelection.GetSlotProps,
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollingFrameConstructor = Components.RequirementScroller,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    ChangeRecipe = scope:Computed(function(use, scope: typeof(scope))
                                        if use(recipeStates.HasMultipleRecipes) then
                                            return scope:PrimaryButton({
                                                Size = UDim2.fromOffset(72, 0),
                                                Icon = Images.Icons_26px.Change,
                                                Gradient = gradient,
                                                LayoutOrder = 10,

                                                [Keys.Tooltip] = "Change Recipe",
                                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                [OnEvent("Activated")] = promptRecipeSelection,

                                                [Children] = scope:New "UIFlexItem" {
                                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                                }
                                            })
                                        end
                                    end)
                                }
                            })
                        }
                    }),
                    CraftAmount = scope:Block({
                        Visible = scope:Not(equipmentSelection.Enabled),
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        [Children] = {
                            Label = scope:Block({
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Settings,

                                        [Children] = {
                                            scope:New "UIGradient" {
                                                Color = gradient,
                                                Rotation = 90
                                            }
                                        }
                                    }),
                                    scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Craft Amount",
                                        TextSize = 22,
                                        TextGradient = gradient,
                                        GradientRotation = 90
                                    })
                                }
                            }),
                            Content = scope:DarkGrayBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 0.5,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    scope:TextBox({
                                        Size = UDim2.fromOffset(80, 48),
                                        Text = amountText,
                                        TextSize = 22,
                                        TextXAlignment = Enum.TextXAlignment.Center,

                                        OnFocusLost = function()
                                            local finalTextInput = peek(amountText)
                                            local newAmount = tonumber(finalTextInput)

                                            if newAmount and newAmount == newAmount then
                                                local min = peek(recipeStates.MinAmount)
                                                local max = peek(recipeStates.CraftableAmount)
                                                craftAmount:set(math.clamp(newAmount, min, max))
                                            end
                                            amountText:set(tostring(peek(craftAmount)))
                                        end
                                    }),
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(48, 48),
                                        Icon = Images.Icons_26px.Minus,
                                        Color = Colors.Gray,
                                        LayoutOrder = 5,

                                        [OnEvent("Activated")] = function()
                                            local min = peek(recipeStates.MinAmount)
                                            local max = peek(recipeStates.CraftableAmount)
                                            craftAmount:set(math.clamp(peek(craftAmount) - 1, min, max))
                                        end
                                    }),
                                    scope:Slider({
                                        Size = UDim2.fromOffset(0, 28),
                                        Gradient = gradient,
                                        Value = craftAmount,
                                        Min = recipeStates.MinAmount,
                                        Max = recipeStates.CraftableAmount,
                                        Step = 1,
                                        DragUpdates = true,
                                        OnChange = function(newAmount: number)
                                            craftAmount:set(newAmount)
                                        end,
                                        LayoutOrder = 10,
                                        ZIndex = 1000,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16)
                                            },
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        }
                                    }),
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(48, 48),
                                        Icon = Images.Icons_26px.Add,
                                        Color = Colors.Gray,
                                        LayoutOrder = 15,

                                        [OnEvent("Activated")] = function()
                                            local min = peek(recipeStates.MinAmount)
                                            local max = peek(recipeStates.CraftableAmount)
                                            craftAmount:set(math.clamp(peek(craftAmount) + 1, min, max))
                                        end
                                    }),
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(80, 48),
                                        Text = scope:Switch(isMaxed)({
                                            [false] = "Max",
                                            [true] = "Min"
                                        }),
                                        TextSize = 22,
                                        Color = Colors.Gray,
                                        LayoutOrder = 20,

                                        [OnEvent("Activated")] = function()
                                            if peek(isMaxed) then
                                                local min = peek(recipeStates.MinAmount)
                                                craftAmount:set(min)
                                            else
                                                local max = peek(recipeStates.CraftableAmount)
                                                craftAmount:set(max)
                                            end
                                        end
                                    })
                                }
                            })
                        }
                    }),
                    Footer = scope:Block({
                        Size = UDim2.new(1, 0, 0, 64),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 30,

                        [Children] = {
                            scope:PrimaryButton({
                                Size = UDim2.fromScale(0, 1),
                                Text = scope:Computed(function(use)
                                    if use(equipmentSelection.Enabled) and not use(equipmentSelection.HasSelection) then
                                        return "Choose Equipment"
                                    end
                                    if not use(recipeStates.HasSufficient) then
                                        return "Insufficient Items"
                                    end
                                    if use(recipeStates.LimitReached) then
                                        return "Inventory Limit Reached"
                                    end
                                    local amount = if use(equipmentSelection.Enabled) then 1 else use(craftAmount)
                                    return `Craft {Utils.formatNumber(amount * (use(recipeStates.Amount) or 1))}x {use(
                                        selectedAssetInfo.DisplayName
                                    )}`
                                end),
                                TextSize = 24,
                                Gradient = Colors.Gradients.Green,
                                Disabled = scope:Computed(function(use)
                                    if use(equipmentSelection.Busy) or not use(recipeStates.HasRecipe) then
                                        return true
                                    end
                                    if use(equipmentSelection.Enabled) and not use(equipmentSelection.HasSelection) then
                                        return false
                                    end
                                    return not use(recipeStates.HasSufficient) or use(recipeStates.LimitReached)
                                end),

                                [OnEvent("Activated")] = craft,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:QuickCraftButton({
                                Size = UDim2.new(0, 240, 1, 0),
                                RequirementStates = if props.OnCraft
                                    then Utils.merge(recipeStates, { HasSufficient = true })
                                    else recipeStates,
                                LayoutOrder = 10
                            }),
                            PinRecipe = scope:PinRecipeButton({
                                Size = UDim2.fromOffset(64, 64),
                                Recipe = recipePin,
                                PlayerSource = props.PlayerSource,
                                OnPin = props.OnPinRecipe,
                                LayoutOrder = 30
                            })
                        }
                    })
                }
            })
        }
    })
end
