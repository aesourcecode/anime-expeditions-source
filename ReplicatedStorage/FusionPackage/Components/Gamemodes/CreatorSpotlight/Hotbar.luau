local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar)
local Slot = require(Package.Components.Base.Slot)
local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar),
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}

type Properties = Hotbar.Properties & {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventInfo = scope:TKeyOf(Shared.Events, { "CreatorSpotlight" }, {})
    local purchaseCount = scope:TKeyOf(Dependencies.GamePlayerState, { "UnitPurchaseCount" }, 0)

    local unitCost = scope:Computed(function(use)
        local eventInfo = use(eventInfo)
        if eventInfo.GetRandomUnitCost then
            local purchaseCount = use(purchaseCount)
            return eventInfo:GetRandomUnitCost(purchaseCount)
        end
        return 5_000
    end)

    local playerYen = scope:KeyOf(Dependencies.GamePlayerState, "Yen")
    local _hasInsufficientYen = scope:IsLessThan(playerYen, unitCost)

    -- Functions
    local function onRollUnit()
        Actions.SendGameRequest("BuyRandomUnit")
    end
    local function onTrashUnit(slotProps: Slot.Properties)
        Actions.SendGameRequest("TrashUnit", peek(slotProps.SlotNumber))
    end

    return {
        scope:Hotbar(Utils.merge(props, {
            Styling = {
                Left = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Position = UDim2.new(0, -12, 0.5, 0),
                    AnchorPoint = Vector2.new(1, 0.5),
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,

                    [Children] = {
                        BuyRandomUnit = scope:Computed(function(use, scope: typeof(scope))
                            if not use(Shared.IsGameActive) then
                                return
                            end

                            local buyButton = scope:Value()

                            return {
                                scope:HighlightInput({
                                    GuiObjects = { buyButton }
                                }),
                                scope:ThemedBlock({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    Padding = UDim.new(0, 12),
                                    Theme = "Black",

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 12),
                                            PaddingRight = UDim.new(0, 12),
                                            PaddingTop = UDim.new(0, 12),
                                            PaddingBottom = UDim.new(0, 12)
                                        },
                                        buyButton:set(scope:BuyButton({
                                            Size = UDim2.fromOffset(64, 64),
                                            Icon = Images.Icons_26px.Person,
                                            IconSize = UDim2.fromOffset(32, 32),
                                            -- Price = unitCost,
                                            Currency = "Yen",
                                            HideText = true,
                                            HidePrice = true,
                                            ButtonComponent = Components.DarkGrayButton,

                                            [OnEvent("Activated")] = onRollUnit,

                                            Overlay = {
                                                scope:DarkTag({
                                                    Position = UDim2.new(0.5, 0, 1, 0),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Text = scope:Computed(function(use)
                                                        local unitCost = use(unitCost) or 0
                                                        local formattedCost = Utils.formatNumber(unitCost)
                                                        return formattedCost .. Constants.Yen
                                                    end),
                                                    TextGradient = Colors.Gradients.Yen,
                                                    ZIndex = 100
                                                })
                                            },

                                            [Children] = scope:New "UIAspectRatioConstraint" {}
                                        }))
                                    }
                                })
                            }
                        end)
                    }
                }),
                Right = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Position = UDim2.new(1, 12, 0.5, 0),
                    AnchorPoint = Vector2.new(0, 0.5),
                    VerticalAlignment = Enum.VerticalAlignment.Center,

                    [Children] = {
                        Trash = scope:Computed(function(use, scope: typeof(scope))
                            if not use(Shared.IsGameActive) then
                                return
                            end

                            local button = scope:Value()
                            local dragInput = scope:DragInput({
                                GuiObject = button,
                                Data = props,
                                DragEnabled = false,
                                DragOverEnabled = true
                            })
                            local isDraggingSlot = scope:IsEqual(dragInput.DraggingID, "HotbarUnit")

                            dragInput.DragEndedOn:Connect(function(dragState)
                                if use(dragInput.DraggingID) ~= "HotbarUnit" then
                                    return
                                end
                                onTrashUnit(peek(dragState.Data))
                            end)

                            return scope:ThemedBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 12),
                                Theme = "Black",

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    button:set(scope:DarkGrayButton({
                                        Size = UDim2.fromOffset(64, 64),
                                        Icon = Images.Icons_26px.Trash,
                                        IconSize = UDim2.fromOffset(32, 32),
                                        Gradient = Colors.Gradients.BrightRed,
                                        Selected = isDraggingSlot,

                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                        [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
                                            if use(isDraggingSlot) then
                                                local draggingData = use(dragInput.DraggingData) or {}
                                                local assetStates: AssetDataProcessor.State = draggingData.AssetStates
                                                local assetType = use(assetStates.Type)
                                                return `Delete {assetType}`
                                            end
                                            return `Drag Slot to Delete`
                                        end),

                                        [Children] = scope:New "UIAspectRatioConstraint" {}
                                    }))
                                }
                            })
                        end)
                    }
                })
            }
        }))
    }
end
