-- Blind recreation test (Claude, 2026-10-28). Built from the data side only, without
-- reading Menu.UnitInventory's layout.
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

const TEAM_SLOTS = 6
const STATS = { "Damage", "Range", "SPA" }

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Stroke = require(Package.Components.Base.Stroke),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    Slot = require(Package.Components.Base.Slot),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    SellActions = require(Package.Components.Base.AssetGrid.SellActions),
    SecondaryActions = require(Package.Components.Base.AssetGrid.SecondaryActions),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit)
}

type Properties = {
    Selection: Fusion.UsedAs<string>?,
    OnClose: (() -> ())?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local searchText = scope:Value("")
    local filters = scope:Value()
    local selectedId = scope:Value(peek(props.Selection))
    local unitStates = scope:UnitProcessor({
        ID = selectedId
    })
    local limitStates = scope:InventoryLimitProcessor("Unit")
    local hotbarData = scope:KeyOf(Dependencies.PlayerData, "HotbarData")
    local equippedCount = scope:Length(hotbarData)

    local sellingIDs = scope:Value({})
    local isSellModeEnabled = scope:GetState("SellModeEnabled", false)

    -- Styling
    local gradient = Colors.Gradients.UnitInventory

    -- Functions
    local function onSlotActivated(assetStates: any)
        if not peek(isSellModeEnabled) then
            return
        end
        if peek(assetStates.Equipped) or peek(assetStates.Locked) then
            return
        end

        local currentIDs = peek(sellingIDs)
        local unitId = peek(assetStates.ID)
        currentIDs[unitId] = not currentIDs[unitId] or nil
        sellingIDs:set(currentIDs)
    end
    scope:Observer(isSellModeEnabled):onChange(function()
        sellingIDs:set({})
    end)
    scope:BindAction("ToggleSellMode", function()
        isSellModeEnabled:set(not peek(isSellModeEnabled))
    end)

    local function sectionLabel(text: any, layoutOrder: number, tag: any?)
        return scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
            LayoutOrder = layoutOrder,

            [Children] = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 4),
                    PaddingRight = UDim.new(0, 4)
                },
                scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = text,
                    TextSize = 22,
                    TextXAlignment = Enum.TextXAlignment.Left,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }),
                tag
            }
        })
    end

    return scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(160, 40),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Units",
        HeaderIcon = Images.MenuIcons.UnitInventory,
        Gradient = gradient,
        Parent = props.Parent,

        OnClose = props.OnClose or function()
            Actions.ToggleMenu("UnitInventory")
        end,

        HeaderChildren = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:TextBox({
                        Size = UDim2.fromOffset(0, 44),
                        Text = searchText,
                        TextSize = 20,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:FilterButton({
                        Size = UDim2.fromOffset(160, 44),
                        Filters = filters,
                        FilterType = "Unit",
                        Gradient = gradient,
                        LayoutOrder = 10
                    })
                }
            })
        },

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Team = scope:StyledBlock({
                Size = UDim2.new(0, 240, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),
                ZIndex = 50,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    Header = sectionLabel(
                        "Team",
                        1,
                        scope:DarkTag({
                            Text = scope:Output(string.format, "%i/%i", equippedCount, TEAM_SLOTS),
                            Gradient = gradient,
                            LayoutOrder = 10
                        })
                    ),
                    Slots = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Wraps = true,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:ForPairs(
                                table.create(TEAM_SLOTS, true),
                                function(use, scope: typeof(scope), index: number)
                                    local unitId = scope:Computed(function(use)
                                        local hotbarData = use(hotbarData) or {}
                                        return hotbarData[index] or hotbarData[tostring(index)]
                                    end)

                                    return index,
                                        scope:Slot({
                                            Size = UDim2.fromOffset(108, 108),
                                            ID = unitId,
                                            AssetType = "Unit",
                                            Selected = scope:And(
                                                scope:IsValid(unitId),
                                                scope:IsEqual(selectedId, unitId)
                                            ),
                                            LayoutOrder = index,

                                            [OnEvent("Activated")] = function()
                                                local id = peek(unitId)
                                                if id then
                                                    selectedId:set(id)
                                                end
                                            end
                                        })
                                end
                            )
                        }
                    }),
                    Spacer = scope:New "Frame" {
                        BackgroundTransparency = 1,
                        LayoutOrder = 20,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    },
                    Teams = scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 52),
                        Text = "Teams",
                        TextSize = 22,
                        Icon = Images.Icons_26px.Person,
                        Gradient = Colors.Gradients.DarkGrey,
                        LayoutOrder = 30,

                        [OnEvent("Activated")] = function()
                            Actions.UnitTeams()
                        end
                    }),
                    UnequipAll = scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 52),
                        Text = "Unequip All",
                        TextSize = 22,
                        Icon = Images.Icons_26px.Exit,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 40,

                        [OnEvent("Activated")] = function()
                            Actions.UnequipAll(false)
                        end
                    })
                },
                Styling = {
                    scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1)
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Grid = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),

                        Content = {
                            scope:DarkGrayVirtualGrid({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                AssetType = "Unit",
                                SlotSize = 130,
                                SearchText = searchText,
                                Selection = selectedId,
                                SellMode = isSellModeEnabled,
                                SelectedIDs = sellingIDs,
                                SellingIDs = sellingIDs,
                                Filters = filters,
                                ScrollingFrameConstructor = Components.AssetGrid,
                                PaddingBottom = UDim.new(0, 64),

                                OnSlotActivated = onSlotActivated,

                                Overlay = scope:Block({
                                    Position = UDim2.new(0, 8, 1, -8),
                                    AnchorPoint = Vector2.yAxis,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    Padding = UDim.new(0, 8),

                                    [Children] = scope:Computed(function(use, scope: typeof(scope)): Instance?
                                        if not use(limitStates.HasLimit) then
                                            return nil
                                        end

                                        return scope:DarkTag({
                                            Text = scope:Computed(function(use)
                                                return `{Utils.formatNumber(use(limitStates.UsedLimit) or 0)}/{Utils.formatNumber(
                                                    use(limitStates.Limit) or 0
                                                )} Units`
                                            end),
                                            TextSize = 18,
                                            VerticalPadding = UDim.new(0, 6),
                                            HorizontalPadding = UDim.new(0, 12)
                                        })
                                    end)
                                }),

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:SellActions({
                                Size = UDim2.new(1, 0, 0, 56),
                                AssetType = "Unit",
                                SellingIDs = sellingIDs,
                                IsSelling = isSellModeEnabled
                            })
                        },

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Preview = scope:Block({
                        Size = UDim2.new(0, 360, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        [Children] = {
                            Window = scope:PreviewWindow({
                                SubHeaderText = scope:Switch(unitStates.HasAsset)({
                                    [true] = scope:Output(string.format, "%s Unit", unitStates.Rarity)
                                }),
                                HeaderText = unitStates.Name,
                                Gradient = scope:Switch(unitStates.HasAsset)({
                                    [false] = gradient,
                                    [true] = unitStates.Gradient
                                }),
                                HeaderContent = scope:Computed(function(use, scope: typeof(scope)): Instance?
                                    if not use(unitStates.Shiny) then
                                        return nil
                                    end

                                    return scope:Icon_26px({
                                        Size = UDim2.fromOffset(32, 32),
                                        Icon = Images.Icons_26px.Shiny,
                                        ImageGradient = Colors.Gradients.Exclusive,
                                        LayoutOrder = 20
                                    })
                                end),

                                Styling = {
                                    Model = scope:ModelDisplay({
                                        Size = UDim2.new(1, 0, 1, -64),
                                        Position = UDim2.fromScale(0.5, 1),
                                        AnchorPoint = Vector2.new(0.5, 1),
                                        Model = unitStates.Model,
                                        ModelOffset = unitStates.ViewportOffset,
                                        FitModel = true,
                                        ZIndex = 10
                                    })
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Level = scope:DarkGrayBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 6),
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 10),
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,

                                        [Children] = {
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Output(
                                                    string.format,
                                                    "Level %i",
                                                    scope:Fallback(unitStates.Level, 1)
                                                ),
                                                TextSize = 20,

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            }),
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Computed(function(use)
                                                    return `{Utils.formatNumber(use(unitStates.Exp) or 0)}/{Utils.formatNumber(
                                                        use(unitStates.MaxExp) or 0
                                                    )} EXP`
                                                end),
                                                TextSize = 18,
                                                TextTransparency = 0.25,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10
                                            })
                                        }
                                    }),
                                    scope:LabeledBar({
                                        Size = UDim2.new(1, 0, 0, 10),
                                        Progress = scope:Computed(function(use)
                                            local maxExp = use(unitStates.MaxExp) or 1
                                            return math.clamp((use(unitStates.Exp) or 0) / math.max(maxExp, 1), 0, 1)
                                        end),
                                        Gradient = gradient,
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            Stats = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 20,

                                [Children] = scope:ForPairs(STATS, function(
                                    use,
                                    scope: typeof(scope),
                                    index: number,
                                    stat: string
                                )
                                    local potentialStates = unitStates.StatPotential[stat]

                                    return index,
                                        scope:DarkGrayLabel({
                                            Size = UDim2.fromOffset(0, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Label = Constants.StatDisplayNames[stat] or stat,
                                            Text = scope:Fallback(potentialStates.Potential, "-"),
                                            TextSize = 20,
                                            TextGradient = potentialStates.Gradient,
                                            FontFace = Font.fromName("FredokaOne"),
                                            PaddingLeft = UDim.new(0, 10),
                                            PaddingRight = UDim.new(0, 10),
                                            LayoutOrder = index,

                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        })
                                end)
                            }),
                            Trait = scope:DarkGrayLabel({
                                Label = "Trait",
                                Icon = Images.Icons_26px.Dice,
                                Text = scope:Fallback(unitStates.Trait, "None"),
                                TextSize = 20,
                                FontFace = Font.fromName("FredokaOne"),
                                LayoutOrder = 30
                            }),
                            Actions = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 40,

                                Content = {
                                    Equip = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Text = scope:Switch(unitStates.Equipped)({
                                            [true] = "Unequip",
                                            Default = "Equip"
                                        }),
                                        TextSize = 22,
                                        Gradient = scope:Switch(unitStates.Equipped)({
                                            [true] = Colors.Gradients.Red,
                                            Default = Colors.Gradients.Green
                                        }),
                                        Disabled = scope:Not(unitStates.HasUnit),
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = function()
                                            local unitId = peek(selectedId)
                                            if not unitId then
                                                return
                                            end
                                            if peek(unitStates.Equipped) then
                                                Actions.UnequipUnit(unitId)
                                            else
                                                Actions.EquipUnit(unitId)
                                            end
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    Feed = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Text = "Feed",
                                        TextSize = 22,
                                        Gradient = Colors.Gradients.Grey,
                                        Disabled = scope:Or(scope:Not(unitStates.HasUnit), unitStates.IsMaxLevel),
                                        LayoutOrder = 20,

                                        [OnEvent("Activated")] = function()
                                            local unitId = peek(selectedId)
                                            if unitId then
                                                Actions.FeedUnit(unitId)
                                            end
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            })
                        }
                    }),
                    SecondaryActions = scope:SecondaryActions({
                        AssetType = "Unit",
                        AssetStates = unitStates,
                        SellModeAllowed = true,
                        LayoutOrder = 30,
                        ZIndex = 100
                    })
                }
            })
        }
    })
end
