local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    Slot = require(Package.Components.Base.Slot),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    StatLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.StatLabel)
}

export type Properties = {
    Index: number,
    SlotStates: {},
    Busy: Fusion.UsedAs<boolean>?,
    MaxSlots: Fusion.UsedAs<number>?,
    OnEditUnit: (index: number) -> (),
    OnEditEquipment: (index: number, equipmentIndex: number) -> ()
}

local LABEL_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)
local BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local locked = scope:Computed(function(use)
        return props.Index > (use(props.MaxSlots) or 6)
    end)
    local disabled = scope:Or(props.Busy, locked)

    return scope:Computed(function(use, scope: typeof(scope))
        local unit = use(props.SlotStates.States)
        if not unit then
            return scope:ThemedBlock({
                Name = `UnitCard{props.Index}`,
                Size = UDim2.new(1 / 3, -8, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Theme = "DarkGray",
                LayoutOrder = props.Index,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),

                Content = scope:ThemedBlock({
                    Name = "EmptySlotStatus",
                    Size = UDim2.new(1, -32, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Theme = "Outlined",
                    Gradient = scope:Computed(function(use)
                        return if use(props.SlotStates.ID) then Colors.Gradients.Red else Colors.Gradients.Grey
                    end),
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 4),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = `Slot {props.Index}`,
                            TextSize = 20,
                            FontFace = LABEL_FONT
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function(use)
                                return if use(locked)
                                    then `Unlocks at Level {Dependencies.Information.PlayerLevelInfo:GetSlotLevel(
                                        props.Index
                                    )}`
                                    elseif use(props.SlotStates.ID) then "Unit no longer owned"
                                    else "No unit saved"
                            end),
                            TextSize = 14,
                            FontFace = BODY_FONT,
                            TextTransparency = 0.2,
                            TextWrapped = true,
                            LayoutOrder = 1
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(180, 52),
                            Text = scope:Computed(function(use)
                                return if use(props.SlotStates.ID) then "Replace Unit" else "Add Unit"
                            end),
                            TextSize = 22,
                            Gradient = Colors.Gradients.BrightPurple,
                            Disabled = disabled,
                            LayoutOrder = 2,

                            [OnEvent("Activated")] = function()
                                if not peek(disabled) then
                                    props.OnEditUnit(props.Index)
                                end
                            end
                        })
                    }
                })
            })
        end

        -- Slot processors and models are shared with the team summary.
        return scope:ThemedBlock({
            Name = `UnitCard{props.Index}`,
            Size = UDim2.new(1 / 3, -8, 1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            Theme = "DarkGray",
            Padding = UDim.new(0, 8),
            LayoutOrder = props.Index,

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                Identity = scope:Block({
                    Size = UDim2.new(1, 0, 0, 124),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 1,

                    [Children] = {
                        scope:Slot({
                            Size = UDim2.fromOffset(104, 104),
                            AssetStates = unit,
                            UnitStates = unit.PortraitStates,
                            Data = unit.Data,
                            DisplayType = "Inventory",
                            -- Animated = false,
                            ShowObtainments = false,
                            ZIndex = 5,
                            Interactable = scope:Not(disabled),

                            [Keys.Tooltip] = "Click to change or remove this unit from the saved team.",

                            [OnEvent("Activated")] = function()
                                if not peek(disabled) then
                                    props.OnEditUnit(props.Index)
                                end
                            end
                        }),
                        Stats = scope:Block({
                            Size = UDim2.new(1, -116, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 2,

                            [Children] = {
                                scope:StatLabel({
                                    Name = "DPS",
                                    Stat = "DPS",
                                    Value = unit.DPS,
                                    LayoutOrder = 1
                                }),
                                scope:StatLabel({
                                    Name = "SPA",
                                    Stat = "SPA",
                                    Value = unit.SPA,
                                    LayoutOrder = 2
                                }),
                                scope:StatLabel({
                                    Name = "Range",
                                    Stat = "Range",
                                    Value = unit.Range,
                                    LayoutOrder = 3
                                })
                            }
                        })
                    }
                }),
                Equipment = scope:ThemedBlock({
                    Size = UDim2.new(1, 0, 0, 82),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Theme = "Black",
                    BackgroundTransparency = 0.5,
                    Padding = UDim.new(0, 10),
                    LayoutOrder = 2,

                    Content = scope:ForPairs(unit.EquipmentSlotStableKeys, function(use, scope: typeof(scope), index)
                        local id = scope:KeyOf(unit.EquipmentIDs, tostring(index))
                        local data = scope:KeyOf(unit.EquipmentRecords, tostring(index))
                        local slotType = scope:KeyOf(unit.EquipmentSlotTypes, index)
                        local equipment = scope:EquipmentProcessor({
                            Data = data,
                            Asset = scope:KeyOf(data, "Asset")
                        })
                        local missing = scope:And(scope:IsValid(id), scope:IsInvalid(data))

                        return index,
                            scope:Slot({
                                Size = UDim2.fromOffset(72, 72),
                                AssetType = "Equipment",
                                AssetStates = equipment,
                                EquipmentStates = equipment,
                                EquipmentType = slotType,
                                Data = data,
                                DisplayType = "Slot",
                                Header = "",
                                ShowObtainments = false,
                                LayoutOrder = index,
                                ZIndex = 4 - index,
                                Interactable = scope:Not(disabled),

                                [OnEvent("Activated")] = function()
                                    if not peek(disabled) then
                                        props.OnEditEquipment(props.Index, index)
                                    end
                                end,

                                [Keys.Tooltip] = scope:Computed(function(use)
                                    if use(missing) then
                                        return "This equipment is no longer owned and is excluded from the stat preview."
                                    elseif not use(id) then
                                        return `Empty {string.lower(use(slotType) or "equipment")} slot · Click to add equipment`
                                    end
                                end),
                                InnerChildren = scope:Computed(function(use, scope: typeof(scope))
                                    if use(missing) then
                                        return scope:StyledIconLabel({
                                            Name = "UnavailableStatus",
                                            Size = UDim2.new(1, 0, 0, 22),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            Theme = "Outlined",
                                            Gradient = Colors.Gradients.Red,
                                            PaddingRight = UDim.new(0, 4),
                                            Text = "Unavailable",
                                            TextSize = 10,
                                            FontFace = LABEL_FONT,
                                            TextColor3 = Colors.Red,
                                            ZIndex = 10
                                        })
                                    end
                                end)
                            })
                    end)
                })
            }
        })
    end)
end
