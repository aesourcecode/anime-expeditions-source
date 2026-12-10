local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local RecipePins = require(ReplicatedStorage.Shared.RecipePins)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    EquipmentTransferSelection = require(Package.Components.Prompts.EquipmentTransferSelection),
    PinRecipeButton = require(Package.Components.Menu.Crafting.PinButton),
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    Block = require(Package.Components.Base.Block),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    QuickCraftButton = require(Package.Components.Menu.Evolve.QuickCraftButton),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    AssetFilter = require(Package.Components.Processors.Filters.Assets),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    CraftingRecipeProcessor = require(Package.Components.Processors.CraftingRecipe),
    RequirementProcessor = require(Package.Components.Processors.Requirements),
    ExpeditionUpgradeModifier = require(Package.Components.Processors.Expeditions.ExpeditionUpgradeModifier),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local buildingStates = props.BuildingStates
    local filters = scope:Value({})
    local searchText = scope:Value("")
    local selectedEquipment = scope:Value()
    local _hasSelection = scope:IsValid(selectedEquipment)

    local selectedEquipmentStates = scope:EquipmentProcessor({
        Asset = selectedEquipment,
        PreviewRange = true
    })
    local baseRecipeStates = scope:CraftingRecipeProcessor({
        Asset = selectedEquipment,
        CraftingStation = "Armory Forge"
    })
    local recipePin = scope:Computed(function(use)
        local asset = use(selectedEquipment)
        if not asset or not use(baseRecipeStates.HasRecipe) then
            return nil
        end
        return {
            Kind = "Crafting",
            Asset = asset,
            CraftingStation = "Armory Forge",
            RecipeIndex = 1,
            Amount = 1
        }
    end)
    local forgeSpriteReduction = scope:ExpeditionUpgradeModifier({ "ForgeSpriteReduction" })
    local forgeRequirements = scope:Computed(function(use)
        local recipe = RecipePins.Resolve(use(recipePin), Dependencies.Information, use(forgeSpriteReduction))
        return recipe and recipe.Requirements or {}
    end)
    local forgeRequirementStates = scope:RequirementProcessor({
        Requirements = forgeRequirements
    })
    local recipeStates = Utils.merge(baseRecipeStates, forgeRequirementStates)

    local recipes = scope:KeyOf(Dependencies.Information.Crafting.Recipes, "Armory Forge")
    local searchedRecipes = scope:AssetSearcher({
        Assets = recipes,
        Text = searchText
    })
    local filteredRecipes = scope:AssetFilter({
        Assets = searchedRecipes,
        Filters = filters
    })
    local sortedArray = scope:AssetSorter({ Assets = filteredRecipes })
    local itemCount = scope:Length(sortedArray)
    selectedEquipment:set(peek(sortedArray)[1])

    local hasTransferRecipe = scope:Computed(function(use)
        local recipe = Dependencies.Information.Crafting:GetRecipe(use(selectedEquipment), 1, "Armory Forge")
        return recipe and recipe.EquipmentTransfer ~= nil
    end)
    -- local craftLimitReached = scope:And(recipeStates.LimitReached,
    -- scope:Not(hasTransferRecipe))
    local inventoryLimitStates = scope:InventoryLimitProcessor("Equipment")
    local craftLimitReached = scope:And(inventoryLimitStates.LimitReached, scope:Not(hasTransferRecipe))
    local contentPending = scope:Computed(function(use)
        local info = Dependencies.Information.Equipment:GetInfo(use(selectedEquipment)) or {}
        return info.PendingBalancing == true or info.Unobtainable == true
    end)

    -- Styling
    local gradient = buildingStates.Gradient

    -- Functions
    local transferPrompt
    table.insert(scope, function()
        if transferPrompt then
            transferPrompt:doCleanup()
            transferPrompt = nil
        end
    end)

    local function onForgeEquipment()
        local equipmentName = peek(selectedEquipment)
        local recipe = Dependencies.Information.Crafting:GetRecipe(equipmentName, 1, "Armory Forge")
        local transfer = recipe and recipe.EquipmentTransfer
        if transfer then
            if transferPrompt then
                return
            end
            transferPrompt = scope:EquipmentTransferSelection({
                SourceAsset = transfer.SourceAsset,
                ResultAsset = equipmentName,

                OnSelect = function(sourceEquipmentId)
                    Actions.ExpeditionBuilding_ForgeEquipment(equipmentName, sourceEquipmentId)
                end,
                OnClose = function()
                    transferPrompt = nil
                end
            })
            return
        end
        Actions.ExpeditionBuilding_ForgeEquipment(equipmentName)
    end

    return {
        scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:Block({
                            Size = UDim2.new(1, 0, 0, 44),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                scope:TextBox({
                                    Size = UDim2.fromOffset(0, 44),
                                    Text = searchText,
                                    TextSize = 20,
                                    Icon = Images.Icons_26px.Search
                                }),
                                scope:FilterButton({
                                    Size = UDim2.fromScale(1, 1),
                                    Filters = filters,
                                    FilterType = "Equipment",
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
                            }
                        }),
                        scope:DarkGrayVirtualGrid({
                            BackgroundTransparency = 1,
                            LayoutOrder = 10,

                            ItemHeight = 114,
                            ItemWidth = 114,
                            ItemPadding = 10,
                            ItemCount = itemCount,
                            RecycleCacheCount = 10,

                            RenderItem = function(scope: Fusion.Scope, index: Fusion.Value<number>)
                                local scope = innerScope(scope, Fusion, State, Components)

                                local equipment = scope:KeyOf(sortedArray, index)
                                local isSelected = scope:IsEqual(selectedEquipment, equipment)

                                return scope:Slot({
                                    Size = UDim2.fromOffset(116, 116),
                                    Asset = equipment,
                                    PreviewRange = true,
                                    Selected = isSelected,
                                    Outlined = isSelected,

                                    [OnEvent("Activated")] = function()
                                        selectedEquipment:set(peek(equipment))
                                    end
                                })
                            end,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    }
                }),
                scope:Block({
                    Size = UDim2.new(0, 400, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:EquipmentPreview({
                            Size = UDim2.fromScale(1, 1),
                            Asset = selectedEquipment,
                            EquipmentStates = selectedEquipmentStates,
                            Gradient = gradient,
                            HideDescription = true,
                            HideActions = true,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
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
                                    Padding = UDim.new(0, 8),
                                    LayoutOrder = 10,

                                    [Children] = {
                                        Requirements = scope:DarkGrayVirtualScroller({
                                            Size = UDim2.fromScale(1, 0),
                                            BackgroundTransparency = 0.5,
                                            RequirementStates = recipeStates,
                                            ItemHeight = 80,
                                            SlotSize = 90,
                                            ScrollingDirection = Enum.ScrollingDirection.X,
                                            ScrollingFrameConstructor = Components.RequirementScroller
                                        })
                                    }
                                })
                            }
                        }),
                        Footer = scope:Block({
                            Size = UDim2.new(1, 0, 0, 64),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 30,

                            [Children] = {
                                scope:PrimaryButton({
                                    Size = UDim2.fromScale(0, 1),
                                    Text = scope:Switch(recipeStates.HasSufficient)({
                                        [false] = "Insufficient Items",
                                        [true] = scope:Switch(craftLimitReached)({
                                            Default = scope:Computed(function(use, scope: typeof(scope))
                                                local displayName = use(selectedEquipmentStates.DisplayName)
                                                local craftAmount = 1
                                                return `Craft {craftAmount}x {displayName}`
                                            end),
                                            [true] = "Inventory Limit Reached"
                                        })
                                    }),
                                    TextSize = 24,
                                    Gradient = Colors.Gradients.Green,
                                    Disabled = scope:Or(
                                        scope:Not(recipeStates.HasSufficient),
                                        craftLimitReached,
                                        contentPending
                                    ),

                                    [OnEvent("Activated")] = onForgeEquipment
                                }),
                                PinRecipe = scope:PinRecipeButton({
                                    Size = UDim2.fromOffset(64, 64),
                                    Recipe = recipePin,
                                    LayoutOrder = 30
                                }),
                                QuickCraft = scope:QuickCraftButton({
                                    Size = UDim2.fromScale(1, 1),
                                    Text = "",
                                    Icon = Images.Icons_26px.Anvil,
                                    RequirementStates = recipeStates,
                                    LayoutOrder = 20,

                                    [Keys.Tooltip] = "Quick Craft",
                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                    [Children] = {
                                        scope:New "UIAspectRatioConstraint" {},
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.None
                                        }
                                    }
                                })
                            }
                        })
                    }
                })
            }
        })
    }
end
