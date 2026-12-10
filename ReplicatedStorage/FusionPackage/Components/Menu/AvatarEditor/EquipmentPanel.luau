local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    Button = require(Package.Components.Base.Button),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Slot = require(Package.Components.Base.Slot),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

export type Properties = {
    Position: UDim2,
    Size: UDim2,
    Slots: Fusion.UsedAs<{ any }>,
    Inventory: Fusion.UsedAs<{ [string]: any }>,
    Equipped: Fusion.UsedAs<{ [string]: string }>,
    SelectedSlotId: Fusion.UsedAs<string?>,
    Gradient: ColorSequence,
    OnSelectSlot: (string) -> ()
}

local Parameters = {
    Columns = 3,
    SlotSize = 88,
    CellSize = Vector2.new(92, 132),
    CellGap = 8,
    BodyFont = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
    LabelFont = Font.fromName("Montserrat", Enum.FontWeight.Bold)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Categories retain their independent EventView dropdown state.
    local categories = scope:Computed(function(use)
        local output = {}
        local lookup = {}
        for _, definition in use(props.Slots) do
            local name = definition.Category or "Other"
            local category = lookup[name]
            if not category then
                category = { Name = name, Slots = {} }
                lookup[name] = category
                table.insert(output, category)
            end
            table.insert(category.Slots, definition)
        end
        return output
    end)

    -- Native slots own the asset name, model, rarity, tooltip, and selection effects.
    local function renderSlot(rowScope, index, definition)
        local rowScope = innerScope(rowScope, Fusion, State, Components)
        local itemId = rowScope:KeyOf(props.Equipped, definition.Id)
        local item = rowScope:KeyOf(props.Inventory, itemId)
        local selected = rowScope:IsEqual(props.SelectedSlotId, definition.Id)

        return rowScope:Block({
            Name = definition.Id,
            Size = UDim2.fromOffset(Parameters.CellSize.X, Parameters.CellSize.Y),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, 10),
            LayoutOrder = index,

            [Children] = {
                rowScope:StyledTextLabel({
                    Name = "SlotLabel",
                    Size = UDim2.new(1, 0, 0, 26),
                    Text = definition.Label,
                    TextSize = 18,
                    FontFace = Parameters.LabelFont,
                    TextGradient = rowScope:Computed(function(use)
                        return if use(selected) then props.Gradient else Colors.Gradients.White
                    end),
                    StrokeThickness = 2,
                    LayoutOrder = 1
                }),
                rowScope:Slot({
                    Size = UDim2.fromOffset(Parameters.SlotSize, Parameters.SlotSize),
                    ID = rowScope:KeyOf(item, "NativeId"),
                    Asset = rowScope:KeyOf(item, "Asset"),
                    AssetType = definition.AssetType,
                    Data = item,
                    DisplayType = "Labeled",
                    Selected = selected,
                    Outlined = selected,
                    Header = "",
                    LayoutOrder = 2,

                    [OnEvent("Activated")] = function()
                        props.OnSelectSlot(definition.Id)
                    end
                })
            }
        })
    end

    local function renderCategory(use, rowScope, index, category)
        local expanded = rowScope:Value(true)
        local collapsed = rowScope:Not(expanded)
        local columns = if #category.Slots == 4 then 2 else Parameters.Columns
        local rows = math.ceil(#category.Slots / columns)

        return index,
            rowScope:Block({
                Name = category.Name,
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 10),
                LayoutOrder = index,

                [Children] = {
                    rowScope:ThemedBlock({
                        Name = "CategoryHeader",
                        Size = UDim2.new(1, 0, 0, 44),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Theme = "FutureGray",
                        LayoutOrder = 1,

                        Content = {
                            rowScope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            rowScope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 1),
                                Text = string.format("%s (%i)", category.Name, #category.Slots),
                                TextSize = 20,
                                TextTransparency = 0.25,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Parameters.LabelFont,

                                [Children] = rowScope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            rowScope:Icon_26px({
                                Icon = Images.Icons_26px.DownArrow,
                                ImageTransparency = 0.25,
                                MirrorYAxis = collapsed,
                                LayoutOrder = 10
                            })
                        },
                        Styling = rowScope:Button({
                            [OnEvent("Activated")] = function()
                                expanded:set(not peek(expanded))
                            end
                        })
                    }),
                    rowScope:ThemedBlock({
                        Name = "CategorySlots",
                        Size = UDim2.new(1, 0, 0, rows * (Parameters.CellSize.Y + Parameters.CellGap) + 16),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Theme = "Black",
                        BackgroundTransparency = 0.35,
                        StrokeTransparency = 1,
                        Visible = expanded,
                        LayoutOrder = 2,

                        Content = {
                            rowScope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            rowScope:New "Frame" {
                                Name = "SlotGrid",
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,

                                [Children] = {
                                    rowScope:New "UIGridLayout" {
                                        CellSize = UDim2.fromOffset(Parameters.CellSize.X, Parameters.CellSize.Y),
                                        CellPadding = UDim2.fromOffset(Parameters.CellGap, Parameters.CellGap),
                                        FillDirectionMaxCells = columns,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        SortOrder = Enum.SortOrder.LayoutOrder
                                    },
                                    rowScope:ForPairs(category.Slots, function(use, slotScope, slotIndex, definition)
                                        return slotIndex, renderSlot(slotScope, slotIndex, definition)
                                    end)
                                }
                            }
                        }
                    })
                }
            })
    end

    return scope:ThemedBlock({
        Name = "Equipment",
        Position = props.Position,
        Size = props.Size,
        AutomaticSize = Enum.AutomaticSize.None,
        Theme = "Black",
        BackgroundTransparency = 0.25,
        StrokeTransparency = 1,
        Padding = UDim.new(0, 14),

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 16),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16)
            },
            scope:Block({
                Name = "EquipmentHeading",
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 2),
                LayoutOrder = 1,

                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Equipped",
                        TextSize = 24,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 1
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Choose a slot to customize.",
                        TextSize = 20,
                        FontFace = Parameters.BodyFont,
                        TextColor3 = Color3.fromRGB(196, 208, 220),
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 2
                    })
                }
            }),
            scope:New "Frame" {
                Name = "EquipmentGridRegion",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                LayoutOrder = 2,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "ScrollingFrame" {
                        Name = "CategoryList",
                        Size = UDim2.fromScale(1, 1),
                        AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        CanvasSize = UDim2.new(),
                        ScrollBarThickness = 4,
                        ScrollBarImageColor3 = props.Gradient.Keypoints[1].Value,
                        BorderSizePixel = 0,
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,

                        [Children] = {
                            scope:New "UIListLayout" {
                                SortOrder = Enum.SortOrder.LayoutOrder,
                                Padding = UDim.new(0, 12)
                            },
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 6),
                                PaddingRight = UDim.new(0, 10)
                            },
                            scope:ForPairs(categories, renderCategory)
                        }
                    }
                }
            }
        }
    })
end
