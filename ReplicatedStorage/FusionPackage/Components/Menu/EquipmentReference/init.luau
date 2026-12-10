local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(script.Catalog)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    Slot = require(Package.Components.Base.Slot),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview)
}

export type ViewModel = {
    -- Catalog keys, never player inventory IDs or rolled equipment records.
    Assets: { string }
}

export type Properties = {
    Data: Fusion.UsedAs<ViewModel>,
    Selection: Fusion.Value<string?>?,
    Visible: Fusion.UsedAs<boolean>?,
    DeviceScale: Fusion.UsedAs<number>?,
    OnClose: () -> (),
    OnSelectionChanged: ((asset: string?) -> ())?,
    Parent: Instance?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local requestedAsset = props.Selection or scope:Value(nil)
    local assets = scope:Computed(function(use)
        local data = use(props.Data)
        return Catalog.available(data.Assets, use(Dependencies.Assets))
    end)
    local selectedAsset = scope:Computed(function(use)
        return Catalog.resolve(use(assets), use(requestedAsset))
    end)
    local hasAssets = scope:Computed(function(use)
        return #use(assets) > 0
    end)

    if props.OnSelectionChanged then
        scope:Observer(selectedAsset):onChange(function()
            props.OnSelectionChanged(peek(selectedAsset))
        end)
    end

    -- The native preview owns identity, artwork, required-unit context, stats, passives,
    -- and scrolling. No rolled values or ownership are supplied.
    local equipmentStates = scope:EquipmentProcessor({
        Asset = selectedAsset,
        Data = scope:Computed(function(use)
            return { Asset = use(selectedAsset) }
        end),
        PreviewRange = true,
        DisplayQuality = false
    })

    return scope:Menu({
        Name = "EquipmentReference",
        Size = UDim2.fromOffset(760, 600),
        Title = "Equipment Reference",
        HeaderIcon = Images.Icons_26px.Sword,
        Gradient = Colors.Gradients.ItemInventory,
        DeviceScale = props.DeviceScale,
        Visible = props.Visible,
        Parent = props.Parent,
        OnClose = props.OnClose,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 20),
                PaddingBottom = UDim.new(0, 16),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16)
            },
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 16)
            },
            Collection = scope:Block({
                Name = "Collection",
                Size = UDim2.new(0, 352, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.new(1, 0, 0, 28),
                        Text = "Equipment",
                        TextSize = 20,
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.new(1, 0, 0, 44),
                        Text = "Select a piece to inspect its stat ranges and passives.",
                        TextSize = 16,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 10
                    }),
                    Slots = scope:New "Frame" {
                        Name = "EquipmentSlots",
                        Size = UDim2.new(1, 0, 0, 312),
                        BackgroundTransparency = 1,
                        LayoutOrder = 20,
                        Visible = hasAssets,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:New "UIGridLayout" {
                                CellSize = UDim2.fromOffset(130, 130),
                                CellPadding = UDim2.fromOffset(16, 16),
                                FillDirectionMaxCells = 2,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                SortOrder = Enum.SortOrder.LayoutOrder
                            },
                            scope:ForPairs(assets, function(use, scope: typeof(scope), index: number, asset: string)
                                local states = scope:EquipmentProcessor({
                                    Asset = asset,
                                    Data = { Asset = asset },
                                    PreviewRange = true,
                                    DisplayQuality = false
                                })
                                local selected = scope:Computed(function(use)
                                    return use(selectedAsset) == asset
                                end)

                                return index,
                                    scope:Slot({
                                        Size = UDim2.fromOffset(130, 130),
                                        AssetStates = states,
                                        EquipmentStates = states,
                                        DisplayType = "Slot",
                                        Selected = selected,
                                        Outlined = selected,
                                        ShowObtainments = false,
                                        LayoutOrder = index,

                                        [OnEvent("Activated")] = function()
                                            requestedAsset:set(asset)
                                        end
                                    })
                            end)
                        }
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.new(1, 0, 0, 60),
                        Text = "Reference values only. Equipment rolls can vary.",
                        TextSize = 16,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                        TextTransparency = 0.2,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        Visible = hasAssets,
                        LayoutOrder = 30
                    })
                }
            }),
            Detail = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasAssets) then
                    return scope:Block({
                        Name = "EmptyReference",
                        Size = UDim2.new(0, 360, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        [Children] = {
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "No Equipment to Browse",
                                TextSize = 22,
                                TextWrapped = true
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "This reference has no available equipment.",
                                TextSize = 16,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                                TextWrapped = true,
                                LayoutOrder = 10
                            })
                        }
                    })
                end

                return scope:EquipmentPreview({
                    Size = UDim2.new(0, 360, 1, 0),
                    EquipmentStates = equipmentStates,
                    HideActions = true,
                    HideDescription = false,
                    Gradient = Colors.Gradients.ItemInventory,
                    LayoutOrder = 20
                })
            end)
        }
    })
end
