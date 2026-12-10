local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    Container = require(Package.Components.Base.Container),
    Block = require(Package.Components.Base.Block),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    AssetSelectionPrompt = require(Package.Components.Prompts.AssetSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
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

    local _filters = scope:Value({})
    local selectedIds = scope:Value({})
    local selectionCount = scope:Length(selectedIds)

    local _searchText = scope:Value("")
    local hasSelection = scope:IsFilled(selectedIds)
    local scrapReward = "SpriteGrey"

    local rewardPreview = scope:Computed(function(use, scope: typeof(scope))
        local selectionCount = use(selectionCount)
        return { { Asset = scrapReward, Amount = selectionCount } }
    end)

    local equipmentData = scope:KeyOf(Dependencies.PlayerData, "EquipmentData")
    local gridEquipment = scope:Computed(function(use, scope: typeof(scope))
        local equipmentData = use(equipmentData) or {}
        local selectedIds = use(selectedIds) or {}
        local output = {}

        for equipmentId in selectedIds do
            output[equipmentId] = equipmentData[equipmentId]
        end
        return output
    end)

    -- Styling
    local gradient = buildingStates.Gradient

    -- Functions
    local function constructSlotContent(scope: Fusion.Scope, assetStates: AssetDataProcessor.State)
        local scope = innerScope(scope, Fusion, State, Components)

        local rewardEntry = { Asset = scrapReward, Amount = 1 }
        local hasReward = scope:IsValid(rewardEntry)
        local isSelected = scope:KeyOf(selectedIds, assetStates.ID)

        return {
            Content = scope:Computed(function(use, scope: typeof(scope))
                if use(hasReward) and use(isSelected) then
                    local amount = scope:KeyOf(rewardEntry, "Amount")

                    return scope:Block({
                        Name = "TestTest",
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.5,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        ZIndex = 1000,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Constants.CornerRadius.Slot
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local amount = use(amount) or 0
                                    return `+{Utils.formatNumber(amount)}`
                                end),
                                TextSize = 28
                            }),
                            scope:AssetIcon({
                                Size = UDim2.fromOffset(36, 36),
                                Asset = scope:KeyOf(rewardEntry, "Asset"),
                                LayoutOrder = 10
                            })
                        }
                    })
                end
            end)
        }
    end

    local function onSelectEquipment(selectingState: Fusion.Value<string>)
        scope:AssetSelectionPrompt({
            Title = "Scrap Equipment",
            AssetType = "Equipment",
            Gradient = gradient,
            SelectedIDs = selectedIds,
            SelectionCount = math.huge,
            DisableUnselected = false,
            ClearSelectionsOnClose = false,

            Filters = {
                Extra = {
                    Locked = false,
                    Equipped = false
                }
            },

            SlotContentConstructor = constructSlotContent
        })
    end
    local function onUnselectEquipment(assetStates: AssetDataProcessor.State)
        local assetId = peek(assetStates.ID)
        local selections = peek(selectedIds)
        selections[assetId] = nil
        selectedIds:set(selections)
    end
    local function onConfirm()
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Scrap Confirmation",
            Text = `Are you sure you would like to scrap these equipment?`,
            SubText = Utils.transparency(Utils.color("These equipment will PERMANENTLY deleted!", Colors.Red), 0),
            AcceptText = "Confirm",
            Assets = peek(rewardPreview),
            Icon = Images.Icons_26px.Change,
            DelayTime = 1,
            StackOrder = 2,

            OnAccept = function()
                coroutine.resume(thread, true)
            end,
            OnCancel = function()
                coroutine.resume(thread, false)
            end
        })
        return coroutine.yield()
    end

    local function onScrap()
        if not onConfirm() then
            return
        end

        local success = Actions.ExpeditionBuilding_ScrapEquipment(peek(selectedIds))
        if success then
            selectedIds:set({})
        end
    end

    return {

        Content = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 12),
            LayoutOrder = 10,

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                Equipment = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 12),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Custom,
                            GrowRatio = 6
                        },
                        Header = scope:StyledBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 24),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 8),
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16)
                                },
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "Selected Equipment",
                                    TextSize = 22,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                })
                            },
                            Styling = {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.DarkerGray,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 8)
                                        }
                                    }
                                }
                            }
                        }),
                        Content = scope:DarkGrayVirtualGrid({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            Assets = gridEquipment,
                            AssetType = "Equipment",
                            DisableSelection = true,
                            ScrollingFrameConstructor = Components.AssetGrid,
                            SlotContentConstructor = constructSlotContent,
                            LayoutOrder = 10,

                            OnSlotActivated = onUnselectEquipment,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.new(1, 0, 0, 64),
                            Text = "Select Equipment",
                            TextSize = 24,
                            Color = Colors.Gray,
                            LayoutOrder = 100,

                            [OnEvent("Activated")] = onSelectEquipment
                        })
                    }
                }),
                scope:New "ImageLabel" {
                    Size = UDim2.fromOffset(72, 72),
                    BackgroundTransparency = 1,
                    Image = "rbxassetid://85387188452863",
                    ImageColor3 = Colors.Gray,
                    LayoutOrder = 5
                },
                Rewards = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Custom,
                            GrowRatio = 4
                        },
                        Header = scope:StyledBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 24),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 8),
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16)
                                },
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "Scrap Rewards",
                                    TextSize = 22,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                })
                            },
                            Styling = {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.DarkerGray,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 8)
                                        }
                                    }
                                }
                            }
                        }),
                        Content = scope:StyledBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 24),
                            LayoutOrder = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 32),
                                    PaddingBottom = UDim.new(0, 32),
                                    PaddingLeft = UDim.new(0, 24),
                                    PaddingRight = UDim.new(0, 24)
                                },
                                scope:New "Frame" {
                                    Size = UDim2.fromOffset(180, 180),
                                    BackgroundTransparency = 1,

                                    [Children] = {
                                        scope:RewardSlot({
                                            Size = UDim2.fromOffset(140, 140),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            RewardEntry = scope:KeyOf(rewardPreview, 1),
                                            DisplayType = "Inventory",
                                            Disabled = scope:Not(hasSelection),
                                            Shining = hasSelection,
                                            LayoutOrder = 10,

                                            [Children] = scope:New "UIScale" {
                                                Scale = 180 / 140
                                            }
                                        })
                                    }
                                },
                                scope:Container({
                                    Constructor = function(scope: Fusion.Scope, content: Fusion.Child)
                                        return scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = 10,

                                            [Children] = content
                                        })
                                    end,
                                    Content = scope:ForPairs(
                                        scope:StableKeys(rewardPreview),
                                        function(use, scope: typeof(scope), index: number)
                                            if index == 1 then
                                                return index
                                            end

                                            return index,
                                                scope:RewardSlot({
                                                    Size = UDim2.fromOffset(96, 96),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    RewardEntry = scope:KeyOf(rewardPreview, index),
                                                    DisplayType = "Inventory",
                                                    Disabled = scope:Not(hasSelection),
                                                    Shining = hasSelection,
                                                    LayoutOrder = 10,

                                                    [Children] = scope:New "UIScale" {
                                                        Scale = 96 / 96
                                                    }
                                                })
                                        end
                                    )
                                })
                            },
                            Styling = {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 8)
                                        }
                                    }
                                },
                                scope:Stroke({
                                    Thickness = 2,
                                    Inset = 2,
                                    Color = Colors.White,
                                    Transparency = 0.9,
                                    CornerRadius = UDim.new(0, 8)
                                })
                            },

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.new(1, 0, 0, 64),
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local selectionCount = use(selectionCount)
                                return `Scrap {selectionCount} Equipment`
                            end),
                            TextSize = 24,
                            Gradient = gradient,
                            Disabled = scope:Not(hasSelection),
                            LayoutOrder = 100,

                            [OnEvent("Activated")] = onScrap
                        })
                    }
                })
            }
        })
    }
end
