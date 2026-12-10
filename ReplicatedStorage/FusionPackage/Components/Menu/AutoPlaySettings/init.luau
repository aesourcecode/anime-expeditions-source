local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    Stroke = require(Package.Components.Base.Stroke),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    SliderControls = require(Package.Components.Base.Slider.Controls),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ParameterInputs = require(Package.Components.Base.ParameterInputs),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GrayLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.GrayLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    PresetButton = require(Package.Components.Menu.AutoPlaySettings.PresetButton),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    PresetSharingPrompt = require(Package.Components.Menu.AutoPlaySettings.PresetSharingPrompt),
    AutoPlaySlotSettingsPrompt = require(Package.Components.Menu.AutoPlaySettings.AutoPlaySlotSettingsPrompt)
}

type Properties = {
    Data: Fusion.UsedAs<{}>?,
    HotbarData: Fusion.UsedAs<{}>?,
    Enabled: Fusion.UsedAs<boolean>?,
    MapKey: Fusion.UsedAs<string?>?,
    OnAction: ((string, ...any) -> any)?,
    Scale: Fusion.UsedAs<number>?,
    Menu: string?,
    Placement: Fusion.UsedAs<"Left" | "Right">,
    OnClose: ((menuName: string, newState: boolean) -> ())?,
    [any]: any
}

local DefaultProperties: Properties = {
    Menu = "AutoPlaySettings",
    OnClose = Actions.ToggleMenu
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local autoPlayInfo = AutoPlayUtils
    local data = props.Data or Shared.AutoPlayData
    local presets = scope:TKeyOf(data, { "Presets" }, {})
    local selectedPreset = scope:TKeyOf(data, { "SelectedPresetIndex" }, 1)
    local presetData = scope:TKeyOf(presets, { selectedPreset }, {})
    local hotbarData = props.HotbarData or Dependencies.HotbarState
    local enabled = if props.Enabled ~= nil then props.Enabled else Shared.AutoPlayEnabled
    local presetCount = scope:Length(presets)
    local gameMapStates = scope:GameMapProcessor({})
    local mapKey = props.MapKey
        or scope:Computed(function(use)
            local mapState = use(Dependencies.MapState) or {}
            return autoPlayInfo:GetMapKey(use(gameMapStates.Parameters), mapState.SpawnPartName)
        end)

    -- Styling
    local deviceScale = props.Scale or scope:DeviceScale()
    local _guiInset = scope:GuiInset()
    local intro = scope:Intro(20)
    local gradient = Colors.Gradients.BrightGreen

    local initialAnchorPoint = scope:Switch(props.Placement)({
        Right = Vector2.new(0.1, 0.5),
        Default = Vector2.new(0.9, 0.5)
    })
    local anchorPoint = scope:Switch(props.Placement)({
        Right = Vector2.new(0, 0.5),
        Default = Vector2.new(1, 0.5)
    })

    -- Functions
    local function dispatch(action: string, ...: any)
        if props.OnAction then
            return props.OnAction(action, ...)
        end
        return Actions[action](...)
    end
    local function onShare()
        local presetIndex = peek(selectedPreset)
        scope:PresetSharingPrompt({
            Preset = peek(presetData),
            OnShare = function()
                return dispatch("AutoPlay_SharePreset", presetIndex)
            end
        })
    end
    local function onImport()
        scope:PresetSharingPrompt({
            OnImport = function(code: string)
                return dispatch("AutoPlay_ImportPreset", code)
            end
        })
    end
    local function onClose()
        props.OnClose(props.Menu, false)
    end
    local function setRange(dataKey: string, newValue: number)
        local presetData = peek(presetData)
        local normalRange = presetData.NonFarmUnitRange
        local farmRange = presetData.FarmUnitRange

        if dataKey == "NonFarmUnitRange" then
            normalRange = newValue
        else
            farmRange = newValue
        end
        return dispatch("AutoPlay_SetRanges", normalRange, farmRange)
    end
    -- local function setYenReserve(parameter: string, newValue: any)
    -- Actions.AutoPlay_SetYenReserve(newValue) end local function
    -- setUpgradeMode(parameter: string, newValue: any)
    -- Actions.AutoPlay_SetUpgradeMode(newValue) end
    local function onNewPreset()
        dispatch("AutoPlay_CreatePreset")
    end

    local function onManageSlot(slotIndex: number)
        scope:AutoPlaySlotSettingsPrompt({
            SlotIndex = slotIndex,
            PresetData = presetData,
            HotbarData = hotbarData,
            MapKey = mapKey,
            OnAction = dispatch
        })
    end
    local function toggleAutoPlay(_, newValue: boolean)
        dispatch("SetAutoPlayEnabled", newValue)
    end

    -- Settings
    local minFarmUnitRange = scope:KeyOf(presetData, "NonFarmUnitRange")
    local parameters = {
        {
            Parameter = "AutoPlayEnabled",
            DisplayName = "Auto Play Enabled",
            InputType = "Toggle",
            Value = enabled,
            OnChanged = toggleAutoPlay
        },
        {
            Parameter = "NonFarmUnitRange",
            DisplayName = "Shared Unit Radius",
            InputType = "Slider",
            Min = 0,
            Max = autoPlayInfo.MaxRange,
            Step = 1,
            Default = autoPlayInfo.DefaultNonFarmUnitRange,
            OnChanged = setRange
        },
        {
            Parameter = "FarmUnitRange",
            DisplayName = "Shared Farm Radius",
            InputType = "Slider",
            Min = minFarmUnitRange,
            Max = autoPlayInfo.MaxRange,
            Step = 1,
            Default = autoPlayInfo.DefaultFarmUnitRange,
            OnChanged = setRange
        }
        -- { Parameter = "YenReserve", DisplayName = "Yen Reserve", InputType = "Slider",
        -- Min = 0, Max = autoPlayInfo.MaxYenReserve or 1000000, Step = 1, Default =
        -- autoPlayInfo.DefaultMaxYenReserve or 0, OnChanged = setYenReserve, }, {
        -- Parameter = "UpgradeMode", DisplayName = "Upgrade Mode", InputType =
        -- "Dropdown", Options = Utils.Table.Keys(autoPlayInfo.UpgradeModes), Default =
        -- autoPlayInfo.DefaultUpgradeMode, OnChanged = setUpgradeMode, },
    }

    local function parameterGroup(items: {}, columns: number, order: number)
        return scope:ParameterInputs({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parameters = items,
            Output = presetData,
            Gradient = gradient,
            ContainerConstructor = Components.StyledBlock,
            ItemsPerRow = columns,
            Padding = UDim.new(0, 12),
            FitLabelHeight = true,
            LabelProps = {
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
            },
            LayoutOrder = order
        })
    end

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = props.Parent,

        [Children] = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = scope:Switch(props.Placement)({
                    Default = Enum.HorizontalAlignment.Right,
                    ["Left"] = Enum.HorizontalAlignment.Left
                }),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundTransparency = scope:Lerp(1, 0.1, intro),
                        BackgroundColor3 = Colors.Black,
                        Active = true,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0.25),
                                    NumberSequenceKeypoint.new(0.75, 0),
                                    NumberSequenceKeypoint.new(1, 0)
                                })
                            },
                            scope:New "UIPadding" {
                                PaddingRight = scope:InsetPadding("Right", nil, true)
                            },
                            Header = scope:StyledBlock({
                                Size = UDim2.fromOffset(640, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 16),
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true),
                                        PaddingBottom = UDim.new(0, 16),
                                        PaddingLeft = UDim.new(0.05, 0),
                                        PaddingRight = UDim.new(0.05, 0)
                                    },
                                    scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Auto Play Settings",
                                        TextSize = 36,
                                        TextGradient = gradient,
                                        GradientRotation = 90,
                                        StrokeThickness = 3
                                    })
                                },
                                Styling = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = scope:Lerp(1, 0, intro),
                                    BackgroundColor3 = Colors.DarkerGray,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new({
                                                NumberSequenceKeypoint.new(0, 1),
                                                NumberSequenceKeypoint.new(0.5, 0),
                                                NumberSequenceKeypoint.new(1, 1)
                                            })
                                        }
                                    }
                                }
                            }),
                            Content = scope:StyledScrollingFrame({
                                Name = "AutoPlayDrawerContent",
                                Size = UDim2.fromOffset(640, 0),
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                SortOrder = Enum.SortOrder.LayoutOrder,
                                Padding = UDim.new(0, 24),
                                PaddingTop = UDim.new(0, 20),
                                PaddingBottom = UDim.new(0, 20),
                                PaddingLeft = UDim.new(0, 20),
                                PaddingRight = UDim.new(0, 20),
                                LayoutOrder = 20,

                                Content = {
                                    General = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 16),

                                        [Children] = {
                                            Heading = scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Padding = UDim.new(0, 6),

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "General",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                                    }),
                                                    scope:StyledTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = "Choose a shared area, or customize each slot.",
                                                        TextWrapped = true,
                                                        TextSize = 16,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.SemiBold
                                                        ),
                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                        LayoutOrder = 10
                                                    })
                                                }
                                            }),
                                            scope:PrimaryButton({
                                                Size = UDim2.new(1, 0, 0, 48),
                                                Text = "Set Shared Area Position",
                                                TextSize = 20,
                                                Icon = Images.Icons_26px.Target,
                                                Gradient = gradient,
                                                LayoutOrder = 15,

                                                [OnEvent("Activated")] = function()
                                                    dispatch("AutoPlay_SelectPosition")
                                                end
                                            }),

                                            scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Padding = UDim.new(0, 12),
                                                Theme = "Black",
                                                LayoutOrder = 20,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 16),
                                                        PaddingBottom = UDim.new(0, 16),
                                                        PaddingLeft = UDim.new(0, 16),
                                                        PaddingRight = UDim.new(0, 16)
                                                    },
                                                    parameterGroup({ parameters[1] }, 1, 0),
                                                    parameterGroup({ parameters[2], parameters[3] }, 2, 10)
                                                }
                                            })
                                        }
                                    }),
                                    Hotbar = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 16),
                                        LayoutOrder = 20,

                                        [Children] = {
                                            scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = "Slots",
                                                TextSize = 22,
                                                TextGradient = gradient,
                                                GradientRotation = 90,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                            }),
                                            scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Padding = UDim.new(0, 12),
                                                Wraps = true,
                                                Theme = "Black",
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 16),
                                                        PaddingBottom = UDim.new(0, 16),
                                                        PaddingLeft = UDim.new(0, 16),
                                                        PaddingRight = UDim.new(0, 16)
                                                    },
                                                    scope:ForPairs(
                                                        table.create(Dependencies.Information.MaxHotbarSlots, true),
                                                        function(use, scope: typeof(scope), index: number)
                                                            local slotData =
                                                                scope:TKeyOf(hotbarData, { "Slots", tostring(index) })
                                                            local assetType =
                                                                scope:TKeyOf(slotData, { "AssetType" }, "Unit")
                                                            local isEnabled = scope:TKeyOf(presetData, {
                                                                "Slots",
                                                                tostring(index),
                                                                "Enabled"
                                                            }, true)

                                                            -- Hide non-unit slots
                                                            local visibleData = scope:Switch(assetType)({
                                                                Unit = slotData
                                                            })
                                                            local unitStates = scope:UnitProcessor({
                                                                ID = scope:KeyOf(visibleData, "ID"),
                                                                Asset = scope:KeyOf(visibleData, "Asset"),
                                                                Data = scope:KeyOf(visibleData, "Data"),
                                                                AssetType = "Unit"
                                                            })

                                                            return index,
                                                                scope:Block({
                                                                    Size = UDim2.new(1 / 3, -12 * 2 / 3, 0, 0),
                                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                    Padding = UDim.new(0, 12),
                                                                    -- Theme = "DarkGray",

                                                                    [Children] = {
                                                                        -- scope:New
                                                                        -- "UIPadding" {
                                                                        -- PaddingTop =
                                                                        -- UDim.new(0,
                                                                        -- 16),
                                                                        -- PaddingBottom =
                                                                        -- UDim.new(0,
                                                                        -- 16),
                                                                        -- PaddingLeft =
                                                                        -- UDim.new(0,
                                                                        -- 16),
                                                                        -- PaddingRight =
                                                                        -- UDim.new(0,
                                                                        -- 16), },
                                                                        scope:Slot({
                                                                            Size = UDim2.fromOffset(100, 100),
                                                                            AssetStates = unitStates,
                                                                            UnitStates = unitStates,
                                                                            Disabled = scope:Not(isEnabled),
                                                                            Interactable = true,
                                                                            HidePreview = true,
                                                                            HideIcons = true,

                                                                            [Keys.TooltipPosition] = Vector2.new(
                                                                                0,
                                                                                0.5
                                                                            ),

                                                                            [OnEvent("Activated")] = function()
                                                                                onManageSlot(index)
                                                                            end
                                                                        }),
                                                                        scope:PrimaryButton({
                                                                            Size = UDim2.new(0, 56, 1, 0),
                                                                            Icon = Images.Icons_26px.Settings,
                                                                            Gradient = Colors.Gradients.Grey,
                                                                            Disabled = false,
                                                                            DisplayType = "Hotbar",
                                                                            LayoutOrder = 10,

                                                                            [OnEvent("Activated")] = function()
                                                                                onManageSlot(index)
                                                                            end
                                                                        })
                                                                    }
                                                                })
                                                        end
                                                    )
                                                }
                                            })
                                        }
                                    }),
                                    Presets = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 16),
                                        LayoutOrder = 50,

                                        [Children] = {
                                            scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = "Presets",
                                                TextSize = 22,
                                                TextGradient = gradient,
                                                GradientRotation = 90,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                            }),
                                            scope:Block({
                                                Size = UDim2.new(1, 0, 0, 48),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Padding = UDim.new(0, 12),
                                                LayoutOrder = 5,

                                                [Children] = {
                                                    scope:PrimaryButton({
                                                        Size = UDim2.new(0.5, -6, 1, 0),
                                                        Text = "Share Selected",
                                                        TextSize = 18,
                                                        Gradient = Colors.Gradients.BrightBlue,

                                                        [OnEvent("Activated")] = onShare
                                                    }),
                                                    scope:PrimaryButton({
                                                        Size = UDim2.new(0.5, -6, 1, 0),
                                                        Text = "Import Code",
                                                        TextSize = 18,
                                                        Gradient = gradient,
                                                        LayoutOrder = 10,
                                                        Disabled = scope:Computed(function(use)
                                                            return use(presetCount) >= autoPlayInfo.MaxPresets
                                                        end),

                                                        [OnEvent("Activated")] = onImport
                                                    })
                                                }
                                            }),
                                            scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Padding = UDim.new(0, 12),
                                                Wraps = true,
                                                Theme = "Black",
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 16),
                                                        PaddingBottom = UDim.new(0, 16),
                                                        PaddingLeft = UDim.new(0, 16),
                                                        PaddingRight = UDim.new(0, 16)
                                                    },
                                                    scope:ForPairs(
                                                        scope:StableKeys(presets),
                                                        function(use, scope: typeof(scope), index: number)
                                                            local name = scope:TKeyOf(
                                                                presets,
                                                                { index, "Name" },
                                                                autoPlayInfo:GetDefaultPresetName(index)
                                                            )
                                                            local isSelected = scope:IsEqual(selectedPreset, index)

                                                            return index,
                                                                scope:PresetButton({
                                                                    Size = UDim2.new(0.5, -6, 0, 56),
                                                                    PresetIndex = index,
                                                                    PresetData = scope:KeyOf(presets, index),
                                                                    OnAction = dispatch,
                                                                    Gradient = gradient,
                                                                    Selected = isSelected,
                                                                    LayoutOrder = index
                                                                })
                                                        end
                                                    ),
                                                    Create = scope:Computed(function(use, scope: typeof(scope))
                                                        if use(presetCount) >= autoPlayInfo.MaxPresets then
                                                            return
                                                        end

                                                        return scope:PrimaryButton({
                                                            Size = UDim2.new(0.5, -6, 0, 56),
                                                            Icon = Images.Icons_26px.Add,
                                                            Gradient = Colors.Gradients.Grey,
                                                            LayoutOrder = 1000,

                                                            [Keys.Tooltip] = "New Preset",
                                                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                            [OnEvent("Activated")] = onNewPreset
                                                        })
                                                    end)
                                                }
                                            })
                                        }
                                    })
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Footer = scope:Block({
                                Name = "AutoPlayFooter",
                                Size = UDim2.fromOffset(640, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                BackgroundTransparency = scope:Lerp(1, 0, intro),
                                BackgroundColor3 = Colors.DarkerGray,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 20),
                                ClipsDescendants = true,
                                LayoutOrder = 30,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 20),
                                        PaddingRight = UDim.new(0, 20),
                                        PaddingTop = UDim.new(0, 20),
                                        PaddingBottom = UDim.new(0, 20)
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 0),
                                            NumberSequenceKeypoint.new(1, 1)
                                        })
                                    },
                                    Close = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 64),
                                        Color = Colors.Gray,
                                        Text = "Close",
                                        TextSize = 24,
                                        LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                            local placement = use(props.Placement) or "Right"
                                            return if placement == "Right" then 1 else 3
                                        end),

                                        [OnEvent("Activated")] = onClose,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            })
                        }
                    })
                }
            })
        }
    })
end
