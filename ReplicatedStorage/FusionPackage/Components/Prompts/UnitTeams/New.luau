local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    UnitTotalCost = require(Package.Components.Processors.Asset.UnitTotalCost),
    GrayLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.GrayLabel)
}

type Properties = {
    Filters: any,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local intro = scope:Intro(12)
    local teamCount = Dependencies.Information.UnitTeamLimit

    scope:PromptMenu({
        Size = Constants.Size.Menu,
        AutomaticSize = Enum.AutomaticSize.None,
        Title = "Unit Teams",
        Gradient = props.Gradient,
        BackgroundTransparency = 0.75,
        HideUI = true,
        WhitelistUI = { "BottomHUD" },

        [Children] = {
            Teams = scope:VirtualScroller({
                Size = UDim2.new(1, -4, 1, 0),
                BackgroundTransparency = 1,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                ScrollBarThickness = 8,
                ScrollBarImageColor3 = Colors.White,
                ItemCount = teamCount,
                ItemHeight = 224,
                ItemPadding = 16,
                LayoutOrder = 20,

                RenderItem = function(scope: typeof(scope), teamIndex: number)
                    local teamData = scope:KeyOf(Dependencies.PlayerData, "TeamData", tostring(teamIndex))
                    local teamName = scope:Fallback(scope:KeyOf(teamData, "Name"), `Team #{teamIndex}`)
                    local teamUnits = scope:Fallback(scope:KeyOf(teamData, "Units"), {})
                    local teamEquipment = scope:KeyOf(teamData, "Equipment")

                    local teamUnitStates = scope:ForPairs(
                        table.create(6, true),
                        function(use, scope: typeof(scope), slotIndex: number)
                            local unitId = scope:KeyOf(teamUnits, tostring(slotIndex))
                            local unitData = scope:KeyOf(Dependencies.UnitData, unitId)
                            local savedEquipment = scope:KeyOf(teamEquipment, tostring(slotIndex))

                            local loadedData = scope:Computed(function(use, scope: typeof(scope))
                                local unitData = use(unitData)
                                if not unitData then
                                    return
                                end

                                local savedEquipment = use(savedEquipment) or {}
                                if not next(savedEquipment) then
                                    return unitData
                                end

                                local output = Utils.deepCopy(unitData)
                                output.Equipment = output.Equipment or {}

                                for slotIndex, equipmentId in savedEquipment do
                                    output.Equipment[slotIndex] = equipmentId
                                end
                                return output
                            end)
                            local unitStates = scope:UnitProcessor({
                                ID = unitId,
                                Data = loadedData
                            })
                            local unitStatStates = scope:UnitStatsProcessor({
                                Data = unitStates.Data,
                                Upgrade = unitStates.MaxUpgrade
                            })

                            return slotIndex,
                                Utils.merge(Utils.merge(unitStates, unitStatStates), {
                                    TotalCost = scope:UnitTotalCost(unitStates)
                                })
                        end
                    )

                    return scope:StyledBlock({
                        Size = UDim2.new(1, 0, 0, 224),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        Content = {
                            Actions = scope:StyledBlock({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.X,
                                FillDirection = Enum.FillDirection.Vertical,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                SortOrder = Enum.SortOrder.LayoutOrder,
                                VerticalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 2,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12),
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(180, 0),
                                        Text = "Save Team",
                                        TextSize = 22,
                                        Color = Colors.Blue,
                                        LayoutOrder = 1,

                                        [OnEvent("Activated")] = function()
                                            scope:ConfirmationPrompt({
                                                Title = "Save Team",
                                                Text = "Are you sure you would like to save your equipped team?",
                                                SubText = "Your saved team will be overwritten!",
                                                AcceptText = "Confirm",
                                                StackOrder = 2,

                                                OnAccept = function()
                                                    scope:ConfirmationPrompt({
                                                        Title = "Include Equipment",
                                                        Text = "Would you like to save your team's equipment to this preset?",
                                                        SubText = "All units will be loaded with this equipment!",
                                                        AcceptText = "Include",
                                                        DeclineText = "Exclude",
                                                        StackOrder = 2,

                                                        OnAccept = function()
                                                            Actions.SaveUnitTeam(teamIndex, true)
                                                        end,
                                                        OnDecline = function()
                                                            Actions.SaveUnitTeam(teamIndex, false)
                                                        end,
                                                        OnCancel = function() end
                                                    })
                                                end,
                                                OnCancel = function() end
                                            })
                                        end
                                    }),
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(180, 0),
                                        Text = "Load Team",
                                        TextSize = 22,
                                        Color = Colors.Green,
                                        LayoutOrder = 2,

                                        [OnEvent("Activated")] = function()
                                            scope:ConfirmationPrompt({
                                                Title = "Load Team",
                                                Text = "Are you sure you would like to load this team?",
                                                SubText = "Your equipped team will be overwritten!",
                                                AcceptText = "Confirm",
                                                StackOrder = 2,

                                                OnAccept = function()
                                                    scope:ConfirmationPrompt({
                                                        Title = "Include Equipment",
                                                        Text = "Would you like to equip your team's saved equipment?",
                                                        SubText = "If these equipment are equipped to other units, they will be unequipped!",
                                                        AcceptText = "Include",
                                                        DeclineText = "Exclude",
                                                        StackOrder = 2,

                                                        OnAccept = function()
                                                            Actions.LoadUnitTeam(teamIndex, true)
                                                        end,
                                                        OnDecline = function()
                                                            Actions.LoadUnitTeam(teamIndex, false)
                                                        end,
                                                        OnCancel = function() end
                                                    })
                                                end,
                                                OnCancel = function() end
                                            })
                                        end
                                    })
                                },
                                Styling = scope:RoundFrame({
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 0.5,
                                    BackgroundColor3 = Colors.DarkGray,
                                    CornerRadius = Constants.CornerRadius.Prompt,
                                    CornerPosition = Vector2.new(1, 0.5)
                                })
                            }),
                            Layout = scope:Block({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 1,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8),
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8)
                                    },
                                    scope:Block({
                                        Size = UDim2.new(1, 0, 0, 40),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 8),

                                        [Children] = {
                                            scope:TextBox({
                                                Size = UDim2.new(0, 240, 1, 0),
                                                Text = teamName,
                                                TextSize = 20,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                TextYAlignment = Enum.TextYAlignment.Center,
                                                LayoutOrder = -10,

                                                OnFocusLost = function(newName: string)
                                                    if newName == peek(teamName) then
                                                        return
                                                    end

                                                    local success = Actions.RenameUnitTeam(teamIndex, newName)
                                                    if not success then
                                                        return peek(teamName)
                                                    end
                                                end
                                            }),
                                            scope:GrayLabel({
                                                Size = UDim2.fromScale(1, 1),
                                                Stat = "TotalTeamCost",
                                                Value = scope:Computed(function(use, scope: typeof(scope))
                                                    local teamUnitStates = use(teamUnitStates)
                                                    local output = 0

                                                    for _, unitStates in teamUnitStates do
                                                        local totalCost = use(unitStates.TotalCost) or 0
                                                        output += totalCost
                                                    end
                                                    return output
                                                end),

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            }),
                                            scope:GrayLabel({
                                                Size = UDim2.fromScale(1, 1),
                                                Stat = "TeamCostEfficiency",
                                                Value = scope:Computed(function(use, scope: typeof(scope))
                                                    local teamUnitStates = use(teamUnitStates)
                                                    local output = 0

                                                    for _, unitStates in teamUnitStates do
                                                        local totalCost = use(unitStates.TotalCost) or 1
                                                        local dps = use(unitStates.DPS) or 0
                                                        output += dps / math.max(totalCost, 1) * 100
                                                    end
                                                    if not math.isfinite(output) then
                                                        return "error"
                                                    end
                                                    return output
                                                end),

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            }),
                                            scope:GrayLabel({
                                                Size = UDim2.fromScale(1, 1),
                                                Stat = "TeamDPS",
                                                Value = scope:Computed(function(use, scope: typeof(scope))
                                                    local teamUnitStates = use(teamUnitStates)
                                                    local output = 0

                                                    for _, unitStates in teamUnitStates do
                                                        local dps = use(unitStates.DPS) or 0
                                                        output += dps
                                                    end
                                                    return output
                                                end),

                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            })
                                        }
                                    }),
                                    Slots = scope:StyledBlock({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 10,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:ForPairs(teamUnitStates, function(
                                                use,
                                                scope: typeof(scope),
                                                unitIndex: number,
                                                unitStates: UnitProcessor.State
                                            )
                                                return unitIndex,
                                                    scope:Block({
                                                        Size = UDim2.fromScale(0, 1),
                                                        AutomaticSize = Enum.AutomaticSize.X,
                                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                        Padding = UDim.new(0, 8),
                                                        LayoutOrder = unitIndex,
                                                        ZIndex = 100 - unitIndex,

                                                        [Children] = {
                                                            scope:Slot({
                                                                Size = UDim2.fromOffset(108, 108),
                                                                UnitStates = unitStates,
                                                                Data = unitStates.Data,
                                                                AssetType = "Unit",
                                                                Label = "",
                                                                DisplayType = "Hotbar",

                                                                [OnEvent("Activated")] = function()
                                                                    if props.OnUnitSelected then
                                                                        props.OnUnitSelected(unitStates.ID)
                                                                    end
                                                                end,

                                                                [Children] = scope:New "UIScale" {
                                                                    Scale = 96 / 108
                                                                }
                                                            })
                                                            -- scope:Block { AutomaticSize =
                                                            -- Enum.AutomaticSize.None,
                                                            -- FillDirection =
                                                            -- Enum.FillDirection.Horizontal,
                                                            -- HorizontalAlignment =
                                                            -- Enum.HorizontalAlignment.Center,
                                                            -- BackgroundTransparency =
                                                            -- 0.5, Padding = UDim.new(0,
                                                            -- 4), LayoutOrder = 10,

                                                            --  [Children] = { scope:New
                                                            --  "UIFlexItem" { FlexMode =
                                                            --  Enum.UIFlexMode.Fill,
                                                            --  ItemLineAlignment =
                                                            --  Enum.ItemLineAlignment.Stretch,
                                                            --  },
                                                            --  scope:ForPairs(unitStates.EquipmentSlotStableKeys,
                                                            --  function(use, scope:
                                                            --  typeof(scope), index:
                                                            --  number) local Slot =
                                                            --  require(Package.Components.Base.Slot
                                                            --  :: any) local equipmentId =
                                                            --  scope:KeyOf(unitStates.Equipment,
                                                            --  tostring(index)) local
                                                            --  slotType =
                                                            --  scope:KeyOf(unitStates.EquipmentSlotTypes,
                                                            --  index)

                                                            --          return index, Slot(scope, {
                                                            --              Size = UDim2.fromScale(100, 100),
                                                            --              Data = scope:Fallback(
                                                            --                  scope:KeyOf(unitStates.EquipmentData, tostring(index)),
                                                            --                  scope:KeyOf(Dependencies.EquipmentData, equipmentId)
                                                            --              ),
                                                            --              EquipmentType = slotType,
                                                            --              AssetType = "Equipment",
                                                            --              DisplayType = "Slot",
                                                            --              Interactable = false,
                                                            --              LayoutOrder = index,

                                                            --              [Keys.Tooltip] = false,

                                                            --              [Children] = scope:New "UIScale" {
                                                            --                  Scale = 32/100,
                                                            --              },
                                                            --          })
                                                            --      end)
                                                            --  }, }
                                                        }
                                                    })
                                            end)
                                        },
                                        Styling = {
                                            Fill = scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.Black,
                                                BackgroundTransparency = 0.25,

                                                [Children] = {
                                                    scope:New "UICorner" {
                                                        CornerRadius = UDim.new(0, 8)
                                                    }
                                                }
                                            },
                                            scope:Stroke({
                                                Thickness = 2,
                                                Inset = 2,
                                                CornerRadius = UDim.new(0, 8)
                                            })
                                        },
                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            })
                        },
                        Styling = {
                            Fill = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.DarkerGray,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(0, 8)
                                    }
                                }
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                CornerRadius = UDim.new(0, 8),
                                ZIndex = 10
                            })
                        }
                    })
                end,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(0, 16), intro),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    }
                }
            })
        }
    })
    return scope
end
