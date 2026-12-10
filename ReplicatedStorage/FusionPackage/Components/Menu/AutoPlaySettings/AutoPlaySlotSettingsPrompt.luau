local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ParameterInputs = require(Package.Components.Base.ParameterInputs),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    NumberField = require(script.Parent.NumberField)
}

type Properties = PromptWindow.Properties & {
    SlotIndex: Fusion.UsedAs<number>,
    PresetData: Fusion.UsedAs<{}>?,
    HotbarData: Fusion.UsedAs<{}>?,
    MapKey: Fusion.UsedAs<string?>?,
    OnAction: ((string, ...any) -> any)?
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope
    promptScope = PromptWindow(
        scope,
        Utils.merge(props, {
            Size = UDim2.fromOffset(940, 680),
            AutomaticSize = Enum.AutomaticSize.None,
            Padding = UDim.new(0, 0),
            HideCloseButton = true,
            ClearOnInput = false,

            ContentConstructor = function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)

                -- Slot and map state
                local autoPlayInfo = AutoPlayUtils
                local stringIndex = scope:ToString(props.SlotIndex)
                local preset = props.PresetData or Shared.AutoPlayPresetData
                local hotbar = props.HotbarData or Dependencies.HotbarState
                local slotData = scope:TKeyOf(hotbar, { "Slots", stringIndex })
                local presetSlotData = scope:TKeyOf(preset, { "Slots", stringIndex }, {})
                local globalAutoAbilities =
                    scope:TKeyOf(Dependencies.PlayerData, { "Settings", "AutoAbilitiesOnPlacement" }, false)
                local effectiveSlotData = scope:Computed(function(use)
                    local data = table.clone(use(presetSlotData))
                    if data.AutoAbilities == nil then
                        data.AutoAbilities = use(globalAutoAbilities) == true
                    end
                    return data
                end)
                local unitStates = scope:UnitProcessor({
                    ID = scope:KeyOf(slotData, "ID"),
                    Asset = scope:KeyOf(slotData, "Asset"),
                    Data = scope:KeyOf(slotData, "Data"),
                    AssetType = "Unit"
                })
                local selectedTab = scope:Value("Placement")
                local selectedZone = scope:Value(1)
                local zones = scope:Computed(function(use)
                    return autoPlayInfo:GetSlotZones(use(presetSlotData), use(props.MapKey))
                end)
                local zoneCount = scope:Length(zones)
                local activeZone = scope:Computed(function(use)
                    return math.clamp(use(selectedZone), 1, math.max(use(zoneCount), 1))
                end)
                local zoneRadius = scope:Computed(function(use)
                    local zone = use(zones)[use(activeZone)]
                    return if zone then zone.Radius else autoPlayInfo.DefaultZoneRadius
                end)

                -- Callbacks
                local function dispatch(action: string, ...: any)
                    if props.OnAction then
                        return props.OnAction(action, ...)
                    end
                    return Actions[action](...)
                end

                local function onParameterChanged(parameter: string, value: any)
                    local patch = { [parameter] = value }
                    local current = peek(presetSlotData)
                    if
                        parameter == "MinWave"
                        and value > 0
                        and (current.MaxWave or -1) > 0
                        and value > current.MaxWave
                    then
                        patch.MaxWave = value
                    elseif parameter == "MaxWave" and value > 0 and (current.MinWave or -1) > value then
                        patch.MinWave = value
                    end
                    return dispatch("AutoPlay_SetSlot", peek(props.SlotIndex), patch)
                end

                local function saveZones(updated: {})
                    return dispatch("AutoPlay_SetSlotZones", peek(props.SlotIndex), peek(props.MapKey), updated)
                end

                local function selectPosition(index: number, radius: number)
                    local slotIndex = peek(props.SlotIndex)
                    promptScope:doCleanup()
                    dispatch("AutoPlay_SelectSlotZone", slotIndex, index, radius)
                end

                local function removeZone()
                    local updated = table.clone(peek(zones))
                    table.remove(updated, peek(activeZone))
                    return saveZones(updated)
                end

                local function setRadius(radius: number)
                    local updated = table.clone(peek(zones))
                    local index = peek(activeZone)
                    if not updated[index] then
                        return false
                    end
                    updated[index] = table.clone(updated[index])
                    updated[index].Radius = radius
                    return saveZones(updated)
                end

                local function numberField(
                    scope: Fusion.Scope,
                    parameter: string,
                    label: string,
                    maximum: any,
                    order: number,
                    anyText: string?
                )
                    return scope:NumberField({
                        Size = if order == 3 then UDim2.fromScale(1, 0) else UDim2.new(0.5, -6, 0, 0),
                        Label = label,
                        Value = scope:TKeyOf(presetSlotData, { parameter }, -1),
                        Min = if parameter == "MinWave" then 0 else 1,
                        Max = maximum,
                        AnyText = anyText,
                        AllowAny = parameter ~= "AutoUpgradePriority",
                        LayoutOrder = order,

                        OnChanged = function(value: number)
                            return onParameterChanged(parameter, value)
                        end
                    })
                end

                -- Placement and ability controls
                local targetingOptions = scope:Computed(function(use)
                    local upgrades = use(unitStates.UpgradeInfo) or {}
                    return Actions.GetAllowedUnitTargeting(upgrades[0] or {})
                end)
                local function getParameters(tab: string)
                    if tab == "Placement" then
                        return {
                            {
                                Parameter = "Enabled",
                                DisplayName = "Slot Enabled",
                                InputType = "Toggle",
                                Default = true
                            },
                            {
                                Parameter = "Targeting",
                                InputType = "Dropdown",
                                Options = targetingOptions
                            }
                        }
                    end
                    return {
                        {
                            Parameter = "AutoUpgrade",
                            DisplayName = "Auto Upgrade",
                            InputType = "Toggle",
                            Default = false
                        },
                        {
                            Parameter = "AutoAbilities",
                            DisplayName = "Auto Abilities",
                            InputType = "Toggle",
                            Default = false
                        }
                    }
                end

                -- Placement zones share the scroller's frame and edge clearance.
                local function placementZones(scope: Fusion.Scope)
                    return scope:Block({
                        Name = "PlacementZones",
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = 20,

                        [Children] = {
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 6),

                                [Children] = {
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Placement Zones · Current Map",
                                        TextSize = 20,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextXAlignment = Enum.TextXAlignment.Left
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use)
                                            return if use(zoneCount) == 0
                                                then "Uses the shared area. Add zones to place this slot elsewhere."
                                                else "Units spread across these zones. Radius 0 uses an exact spot."
                                        end),
                                        TextWrapped = true,
                                        TextSize = 16,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            Selectors = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 12),
                                Wraps = true,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:ForPairs(scope:StableKeys(zones), function(use, scope: typeof(scope), index)
                                        return index,
                                            scope:PrimaryButton({
                                                Size = UDim2.fromOffset(52, 44),
                                                Text = tostring(index),
                                                TextSize = 18,
                                                Outlined = scope:IsEqual(activeZone, index),
                                                Gradient = scope:Computed(function(use)
                                                    return if use(activeZone) == index
                                                        then Colors.Gradients.BrightGreen
                                                        else Colors.Gradients.Grey
                                                end),
                                                LayoutOrder = index,

                                                [OnEvent("Activated")] = function()
                                                    selectedZone:set(index)
                                                end
                                            })
                                    end),
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(124, 44),
                                        Text = "Add Zone",
                                        TextSize = 18,
                                        Gradient = Colors.Gradients.BrightGreen,
                                        Disabled = scope:Computed(function(use)
                                            return not use(props.MapKey)
                                                or use(zoneCount) >= autoPlayInfo.MaxPlacementZones
                                        end),
                                        LayoutOrder = 100,

                                        [OnEvent("Activated")] = function()
                                            selectPosition(peek(zoneCount) + 1, autoPlayInfo.DefaultZoneRadius)
                                        end
                                    })
                                }
                            }),
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(zoneCount) == 0 then
                                    return
                                end
                                return scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Padding = UDim.new(0, 16),
                                    LayoutOrder = 20,

                                    [Children] = {
                                        scope:NumberField({
                                            Size = UDim2.fromScale(1, 0),
                                            Label = "Zone Radius",
                                            Value = zoneRadius,
                                            Min = 0,
                                            Max = autoPlayInfo.MaxRange,
                                            AllowAny = false,
                                            OnChanged = setRadius
                                        }),
                                        Actions = scope:Block({
                                            Size = UDim2.new(1, 0, 0, 44),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 12),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:PrimaryButton({
                                                    Size = UDim2.new(0.5, -6, 1, 0),
                                                    Text = "Move Selected Zone",
                                                    TextSize = 18,
                                                    Gradient = Colors.Gradients.BrightBlue,

                                                    [OnEvent("Activated")] = function()
                                                        selectPosition(peek(activeZone), peek(zoneRadius))
                                                    end
                                                }),
                                                scope:PrimaryButton({
                                                    Size = UDim2.new(0.5, -6, 1, 0),
                                                    Text = "Remove Selected Zone",
                                                    TextSize = 18,
                                                    Gradient = Colors.Gradients.Grey,
                                                    LayoutOrder = 10,

                                                    [OnEvent("Activated")] = removeZone
                                                })
                                            }
                                        })
                                    }
                                })
                            end)
                        }
                    })
                end

                -- Body owns the perimeter inset; list padding only separates siblings.
                local controls = scope:DarkGrayScrollingFrame({
                    Name = "SlotControls",
                    Size = UDim2.fromScale(1, 1),
                    Padding = UDim.new(0, 16),
                    PaddingTop = UDim.new(0, 16),
                    PaddingBottom = UDim.new(0, 16),
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16),
                    LayoutOrder = 10,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },

                    Content = scope:Computed(function(use, scope: typeof(scope))
                        local tab = use(selectedTab)
                        local fields
                        if tab == "Placement" then
                            fields = {
                                numberField(scope, "MinWave", "Place From Wave", autoPlayInfo.MaxWave, 1, "Any Wave"),
                                numberField(scope, "MaxWave", "Place Through Wave", autoPlayInfo.MaxWave, 2),
                                numberField(scope, "PlacementLimit", "Placement Limit", unitStates.PlacementLimit, 3)
                            }
                        else
                            fields = {
                                numberField(scope, "AutoUpgradePriority", "Upgrade Priority", autoPlayInfo.MaxSlots, 1),
                                numberField(scope, "MaxUpgrade", "Maximum Upgrade", unitStates.MaxUpgrade, 2),
                                numberField(
                                    scope,
                                    "AutoAbilityStartWave",
                                    "Abilities From Wave",
                                    autoPlayInfo.MaxWave,
                                    3,
                                    "Any Wave"
                                )
                            }
                        end

                        return {
                            scope:ParameterInputs({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Parameters = getParameters(tab),
                                Output = effectiveSlotData,
                                ContainerConstructor = Components.StyledBlock,
                                ItemsPerRow = 2,
                                Padding = UDim.new(0, 12),
                                FitLabelHeight = true,
                                LabelProps = {
                                    TextSize = 18,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                },
                                OnParameterChanged = onParameterChanged
                            }),
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Wraps = true,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 10,

                                [Children] = fields
                            }),
                            if tab == "Placement"
                                then placementZones(scope)
                                else scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Starts on this wave, or later when ready. Repeats automatically.",
                                    TextWrapped = true,
                                    TextSize = 16,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    LayoutOrder = 20
                                })
                        }
                    end)
                })

                return {
                    Header = scope:PromptHeader({
                        Text = scope:Computed(function(use)
                            return `Slot #{use(props.SlotIndex)} Settings`
                        end)
                    }),
                    Body = scope:Block({
                        Name = "SlotBody",
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 20),
                        LayoutOrder = 20,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 20),
                                PaddingBottom = UDim.new(0, 20),
                                PaddingLeft = UDim.new(0, 20),
                                PaddingRight = UDim.new(0, 20)
                            },
                            Portrait = scope:Block({
                                Name = "SlotPortrait",
                                Size = UDim2.fromOffset(160, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 16),

                                [Children] = {
                                    scope:Slot({
                                        Size = UDim2.fromOffset(160, 160),
                                        AssetStates = unitStates,
                                        UnitStates = unitStates,
                                        DisplayType = "Hotbar",
                                        HideIcons = true,
                                        HidePreview = true
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Applies to new units in this slot.",
                                        TextWrapped = true,
                                        TextSize = 16,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            Settings = scope:Block({
                                Name = "SlotSettings",
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Padding = UDim.new(0, 16),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    Tabs = scope:Block({
                                        Name = "SlotTabs",
                                        Size = UDim2.new(1, 0, 0, 48),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 12),

                                        [Children] = scope:ForPairs(
                                            { "Placement", "Upgrades & Abilities" },
                                            function(use, scope: typeof(scope), index, label)
                                                return index,
                                                    scope:PrimaryButton({
                                                        Size = UDim2.new(0.5, -6, 1, 0),
                                                        Text = label,
                                                        TextSize = 18,
                                                        Outlined = scope:IsEqual(selectedTab, label),
                                                        Gradient = scope:Computed(function(use)
                                                            return if use(selectedTab) == label
                                                                then Colors.Gradients.BrightGreen
                                                                else Colors.Gradients.Grey
                                                        end),
                                                        LayoutOrder = index,

                                                        [OnEvent("Activated")] = function()
                                                            selectedTab:set(label)
                                                        end
                                                    })
                                            end
                                        )
                                    }),
                                    controls
                                }
                            })
                        }
                    }),
                    Footer = scope:PromptFooter({
                        ContentPadding = UDim.new(0, 20),

                        Content = scope:PrimaryButton({
                            Size = UDim2.fromOffset(0, 52),
                            Text = "Close",
                            TextSize = 20,
                            Gradient = Colors.Gradients.Grey,

                            [OnEvent("Activated")] = function()
                                promptScope:doCleanup()
                            end
                        })
                    })
                }
            end
        })
    )
    return promptScope
end
