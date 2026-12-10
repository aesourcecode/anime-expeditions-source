local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Loadout = require(script.Parent.Loadout)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    TeamModel = require(script.Parent.Model),
    UnitCard = require(script.Parent.UnitCard),
    EquipmentOption = require(script.Parent.EquipmentOption),
    SavePrompt = require(script.Parent.SavePrompt),
    SlotEditor = require(script.Parent.SlotEditor)
}

export type Properties = {
    TeamData: Fusion.UsedAs<{}>,
    UnitData: Fusion.UsedAs<{}>,
    EquipmentData: Fusion.UsedAs<{}>,
    HotbarData: Fusion.UsedAs<{}>,
    TeamCount: number?,
    MaxSlots: Fusion.UsedAs<number>?,
    TrainingUnits: Fusion.UsedAs<{}>?,
    OnEdit: ((index: number, edit: {}) -> (boolean, string?))?,
    Busy: Fusion.UsedAs<boolean>?,
    UIScale: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    PromptStackOrder: number?,
    OnSave: (index: number, includeEquipment: boolean) -> (),
    OnLoad: (index: number, includeEquipment: boolean) -> (),
    OnRename: (index: number, name: string) -> boolean?,
    OnUnitSelected: ((unitId: string) -> ())?
}

local LABEL_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Selection
    local selectedIndex = scope:Value(1)
    local savedEquipmentEnabled = scope:Value(true)
    local confirming = scope:Value(false)
    local editing = scope:Value(false)
    local busy = scope:Or(props.Busy, confirming, editing)
    local selectedKey = scope:Output(tostring, selectedIndex)
    local teamData = scope:KeyOf(props.TeamData, selectedKey)
    local teamName = scope:Fallback(
        scope:KeyOf(teamData, "Name"),
        scope:Computed(function(use)
            return `Team #{use(selectedIndex)}`
        end)
    )
    local teamCount = props.TeamCount or Dependencies.Information.UnitTeamLimit
    local gradient = props.Gradient or Colors.Gradients.BrightPurple
    local uiScale = props.UIScale or scope:DeviceScale()

    local hasSavedEquipment = scope:Computed(function(use)
        local data = use(teamData) or {}
        return Loadout.HasSavedEquipment(data.Units, data.Equipment, data.EmptyEquipment)
    end)
    local useSavedEquipment = scope:And(savedEquipmentEnabled, hasSavedEquipment)

    -- Detail data is allocated only for the selected team.
    local model = scope:TeamModel({
        TeamData = teamData,
        UnitData = props.UnitData,
        EquipmentData = props.EquipmentData,
        UseSavedEquipment = useSavedEquipment
    })
    local hasUnits = scope:IsGreaterThan(scope:KeyOf(model.Summary, "Units"), 0)
    local inUse = scope:Computed(function(use)
        local data = use(teamData) or {}
        return Loadout.MatchesHotbar(data.Units, use(props.HotbarData))
    end)
    local selectedSummary = scope:Computed(function(use)
        local summary = use(model.Summary)
        if summary.Missing > 0 then
            return `{summary.Units}/6 Units · {summary.Missing} Missing`
        end
        return if use(inUse) then "Units Equipped" else `{summary.Units}/6 Units`
    end)
    local statusGradient = scope:Computed(function(use)
        if use(model.Summary).Missing > 0 then
            return Colors.Gradients.Red
        end
        return if use(inUse) then Colors.Gradients.Green else Colors.Gradients.Grey
    end)
    local statusIcon = scope:Computed(function(use)
        if use(model.Summary).Missing > 0 then
            return Images.Icons_26px.Warning
        end
        return if use(inUse) then Images.Icons_26px.Check else nil
    end)

    -- Callbacks
    local function saveCurrentTeam()
        if peek(busy) then
            return
        end
        local index = peek(selectedIndex)
        confirming:set(true)
        scope:SavePrompt({
            TeamName = peek(teamName),
            StackOrder = props.PromptStackOrder or 2,
            OnSave = function(includeEquipment)
                props.OnSave(index, includeEquipment)
            end,
            OnClose = function()
                confirming:set(false)
            end
        })
    end
    local function editSlot(slotIndex: number, equipmentIndex: number?)
        if peek(busy) or not props.OnEdit or slotIndex > (peek(props.MaxSlots) or 6) then
            return
        end
        local teamIndex = peek(selectedIndex)
        local unitId = peek(model.Units[slotIndex].ID)
        if equipmentIndex and not peek(model.Units[slotIndex].HasUnit) then
            return
        end
        savedEquipmentEnabled:set(true)
        local unit = peek(model.Units[slotIndex].States)
        local currentId = if equipmentIndex then Loadout.ReadSlot(peek(unit.EquipmentIDs), equipmentIndex) else unitId
        editing:set(true)
        scope:SlotEditor({
            Slot = slotIndex,
            EquipmentSlot = equipmentIndex,
            TeamName = teamName,
            TeamData = teamData,
            UnitData = props.UnitData,
            EquipmentData = props.EquipmentData,
            TrainingUnits = props.TrainingUnits,
            CurrentID = currentId,
            StackOrder = props.PromptStackOrder or 2,

            OnChoose = function(id)
                return props.OnEdit(teamIndex, {
                    Slot = slotIndex,
                    Kind = if equipmentIndex then "Equipment" else "Unit",
                    EquipmentSlot = equipmentIndex,
                    UnitID = unitId or false,
                    ID = id
                })
            end,
            OnClose = function()
                editing:set(false)
            end
        })
    end

    local function renameTeam(newName: string)
        local previousName = peek(teamName)
        if peek(busy) or newName == previousName then
            return previousName
        end
        if #newName == 0 or #newName > 64 or not string.find(newName, "%S") then
            return previousName
        end
        local success = props.OnRename(peek(selectedIndex), newName)
        return if success then nil else previousName
    end

    return scope:Block({
        Name = "TeamsContent",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,

        [Children] = {
            Presets = scope:StyledBlock({
                Name = "SavedTeamsPanel",
                Size = UDim2.new(0, 228, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:StyledIconLabel({
                        Name = "PresetsHeading",
                        Size = UDim2.new(1, 0, 0, 36),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Theme = "FutureGray",
                        CornerRadius = UDim.new(0, 4),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        Padding = UDim.new(0, 8),
                        Icon = Images.Icons_26px.PlacementLimit,
                        IconSize = UDim2.fromOffset(24, 24),
                        IconGradient = gradient,
                        Text = "Saved Teams",
                        TextSize = 18,
                        FontFace = LABEL_FONT,
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    List = scope:StyledBlock({
                        Name = "SavedTeamsList",
                        Size = UDim2.new(1, 0, 1, -44),
                        AutomaticSize = Enum.AutomaticSize.None,
                        LayoutOrder = 1,

                        Content = scope:VirtualScroller({
                            Size = UDim2.fromScale(1, 1),
                            ScrollingDirection = Enum.ScrollingDirection.Y,
                            ScrollBarThickness = 4,
                            ScrollBarImageColor3 = Colors.White,
                            ItemCount = teamCount,
                            ItemHeight = 56,
                            ItemPadding = 8,
                            UIScale = uiScale,

                            RenderItem = function(scope: typeof(scope), index)
                                local data = scope:KeyOf(props.TeamData, tostring(index))
                                local selected = scope:IsEqual(selectedIndex, index)
                                return scope:New "Frame" {
                                    Name = `Preset{index}`,
                                    Size = UDim2.new(1, -8, 0, 56),
                                    BackgroundTransparency = 1,

                                    [Children] = scope:PrimaryButton({
                                        Size = UDim2.new(1, -8, 1, -4),
                                        Text = scope:Fallback(scope:KeyOf(data, "Name"), `Team #{index}`),
                                        TextSize = 22,
                                        TextTruncate = Enum.TextTruncate.AtEnd,
                                        TextWrapped = false,
                                        Label = scope:Computed(function(use)
                                            local data = use(data) or {}
                                            return `{Loadout.CountUnits(data.Units)}/6`
                                        end),
                                        LabelSize = 13,
                                        Gradient = scope:Switch(selected)({
                                            [true] = gradient,
                                            [false] = Colors.Gradients.Grey
                                        }),
                                        Outlined = selected,
                                        Disabled = busy,

                                        [OnEvent("Activated")] = function()
                                            if not peek(busy) then
                                                selectedIndex:set(index)
                                                savedEquipmentEnabled:set(true)
                                            end
                                        end
                                    })
                                }
                            end,

                            [Children] = scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4),
                                PaddingLeft = UDim.new(0, 4),
                                PaddingRight = UDim.new(0, 4)
                            }
                        }),
                        Styling = scope:New "Frame" {
                            Name = "SavedTeamsListBackground",
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.5,

                            [Children] = scope:New "UICorner" {
                                CornerRadius = UDim.new(0, 4)
                            }
                        }
                    })
                },
                Styling = scope:RoundFrame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkerGray,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.new(0, 1)
                })
            }),
            Details = scope:Block({
                Size = UDim2.new(1, -228, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),
                LayoutOrder = 1,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    Header = scope:Block({
                        Size = UDim2.new(1, 0, 0, 42),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),

                        [Children] = {
                            scope:TextBox({
                                Size = UDim2.new(1, -232, 1, 0),
                                Text = teamName,
                                TextSize = 20,
                                Tag = "Name",
                                PlaceholderText = "Team name",
                                Interactable = scope:Not(busy),
                                OnFocusLost = renameTeam
                            }),
                            scope:StyledIconLabel({
                                Name = "TeamStatus",
                                Size = UDim2.fromOffset(220, 32),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Theme = "Outlined",
                                Gradient = statusGradient,
                                Icon = statusIcon,
                                IconGradient = statusGradient,
                                IconSize = UDim2.fromOffset(22, 22),
                                Text = selectedSummary,
                                TextSize = 16,
                                FontFace = LABEL_FONT,
                                LayoutOrder = 1
                            })
                        }
                    }),
                    Summary = scope:Block({
                        Size = UDim2.new(1, 0, 0, 44),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 1,

                        [Children] = {
                            scope:DarkGrayLabel({
                                Name = "TeamDPS",
                                Size = UDim2.new(0.5, -6, 1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Label = "Max Upgrade DPS",
                                Text = scope:FormattedStat({
                                    Stat = "TeamDPS",
                                    Value = scope:KeyOf(model.Summary, "DPS")
                                }),
                                TextSize = 18
                            }),
                            scope:DarkGrayLabel({
                                Name = "TeamCost",
                                Size = UDim2.new(0.5, -6, 1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Label = "Total Team Cost",
                                Text = scope:FormattedStat({
                                    Stat = "TotalTeamCost",
                                    Value = scope:KeyOf(model.Summary, "Cost")
                                }),
                                TextSize = 18,
                                LayoutOrder = 1
                            })
                        }
                    }),
                    Units = scope:VirtualScroller({
                        Size = UDim2.new(1, 0, 1, -174),
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                        ScrollBarThickness = 4,
                        ScrollBarImageColor3 = Colors.White,
                        ItemCount = 2,
                        ItemHeight = 238,
                        ItemPadding = 12,
                        UIScale = uiScale,
                        LayoutOrder = 2,

                        RenderItem = function(scope: typeof(scope), row)
                            local cards = {}
                            for column = 1, 3 do
                                local index = (row - 1) * 3 + column
                                cards[column] = scope:UnitCard({
                                    Index = index,
                                    SlotStates = model.Units[index],
                                    Busy = busy,
                                    MaxSlots = props.MaxSlots,
                                    OnEditUnit = editSlot,
                                    OnEditEquipment = editSlot
                                })
                            end
                            return scope:Block({
                                Size = UDim2.new(1, -12, 0, 238),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 12),

                                [Children] = cards
                            })
                        end,

                        [Children] = scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 4),
                            PaddingBottom = UDim.new(0, 4),
                            PaddingLeft = UDim.new(0, 4),
                            PaddingRight = UDim.new(0, 4)
                        }
                    }),
                    Actions = scope:Block({
                        Size = UDim2.new(1, 0, 0, 52),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 3,

                        [Children] = {
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(240, 52),
                                Text = "Save Current Team",
                                TextSize = 22,
                                Color = Colors.Blue,
                                Disabled = busy,

                                [OnEvent("Activated")] = saveCurrentTeam
                            }),
                            scope:New "Frame" {
                                Size = UDim2.new(1, -856, 1, 0),
                                BackgroundTransparency = 1,
                                LayoutOrder = 1
                            },
                            EquipmentOption = scope:EquipmentOption({
                                Size = UDim2.fromOffset(400, 52),
                                Title = scope:Computed(function(use)
                                    if not use(hasUnits) then
                                        return if use(model.Summary).Missing > 0
                                            then "Units Unavailable"
                                            else "Empty Team"
                                    end
                                    return if use(hasSavedEquipment)
                                        then "Equip Saved Equipment"
                                        else "No Saved Equipment"
                                end),
                                Description = scope:Computed(function(use)
                                    if not use(hasUnits) then
                                        return if use(model.Summary).Missing > 0
                                            then "These units are no longer in your inventory."
                                            else "Click Add Unit to fill a slot."
                                    elseif not use(hasSavedEquipment) then
                                        return "Use Team keeps current equipment."
                                    elseif not use(useSavedEquipment) then
                                        return "Keep each unit's current equipment."
                                    elseif use(model.MissingSavedEquipment) then
                                        return "Missing equipment is skipped."
                                    end
                                    return "Use Team equips the equipment shown."
                                end),
                                Enabled = useSavedEquipment,
                                ShowCheckBox = scope:And(hasUnits, hasSavedEquipment),
                                Busy = busy,
                                LayoutOrder = 2,

                                OnChanged = function(enabled)
                                    savedEquipmentEnabled:set(enabled)
                                end
                            }),
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(180, 52),
                                Text = "Use Team",
                                TextSize = 22,
                                Color = Colors.Green,
                                Disabled = scope:Or(busy, scope:Not(hasUnits)),
                                LayoutOrder = 3,

                                [OnEvent("Activated")] = function()
                                    if not peek(busy) and peek(hasUnits) then
                                        props.OnLoad(peek(selectedIndex), peek(useSavedEquipment))
                                    end
                                end
                            })
                        }
                    })
                }
            })
        }
    })
end
