local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
local PromptMenu = require(Package.Components.Base.Prompt.Menu)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EquipmentStatLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.StatLabel),
    EquipmentPassiveLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.PassiveLabel),
    EquipmentAbilityLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AbilityLabel),
    SettingSlider = require(Package.Components.Menu.Settings.Setting.Slider),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
}

type Properties = PromptMenu.Properties & {
    Value: Fusion.UsedAs<{}>,
    UnitStates: UnitProcessor.State,
    SlotIndex: Fusion.UsedAs<number>,
    OnChange: (newValue: {}) -> (),
    [any]: any
}
local DefaultProperties: Properties = {
    Size = Constants.Size.Menu,
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 12),
    Title = "Edit Equipment",
    Gradient = Colors.Gradients.BrightBlue
}
type ParameterBlockProperties = Properties & {
    ParameterType: string,
    Index: Fusion.UsedAs<number>,
    Values: Fusion.UsedAs<{
        [number]: number
    }>?,
    Parameters: Fusion.UsedAs<{
        [number]: {
            Min: number,
            Max: number
        }
    }>?,
    EquipmentStates: EquipmentProcessor.State,
    StatIndex: Fusion.UsedAs<number>?,
    Options: Fusion.UsedAs<{ string }>?,
    Rarity: Fusion.UsedAs<string>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    LayoutOrder: number,
    States: any,

    OnParameterChange: (parameterIndex: number, newValue: number) -> (),
    OnOptionChange: (newIndex: number) -> ()
}

local function getDefaultData(equipmentName: string)
    local randomData = Dependencies.Information.Equipment:RollAll(equipmentName)

    for parameterType, parameters in randomData do
        for index, parameterData in parameters do
            parameterData.Type = 1

            if parameterData.Value then
                parameterData.Value = 0
            elseif parameterData.Values then
                for parameterIndex in parameterData.Values do
                    parameterData.Values[parameterIndex] = 0
                end
            end
        end
    end
    randomData.Asset = equipmentName
    return randomData
end

local function ParameterBlock(scope: Fusion.Scope, props: ParameterBlockProperties)
    local scope = innerScope(scope, Fusion, State, Components)

    local equipmentStates = props.EquipmentStates
    local parameterType = props.ParameterType
    local states = props.States
    local index = props.Index

    local parameters = props.Parameters
    local values = props.Values
    local options = props.Options
    local hasOptions = scope:IsGreaterThan(scope:Length(options), 1)

    local controllableParameters = scope:ForPairs(
        parameters,
        function(use, scope: typeof(scope), index: number, parameterInfo)
            local parameterInfo = use(parameterInfo) or {}
            local min = parameterInfo.Min or 0
            local max = parameterInfo.Max or 0

            if min ~= max then
                return index, parameterInfo
            end
        end
    )
    local hasParameters = scope:IsFilled(controllableParameters)

    return scope:BlackBlock({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 0,
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8),
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8)
            },
            OptionArrows = scope:Computed(function(use, scope: typeof(scope))
                if use(hasOptions) then
                    return {
                        Left = scope:PrimaryButton({
                            Size = UDim2.fromOffset(48, 0),
                            Icon = Images.Icons_26px.RightArrow,
                            IconMirrorXAxis = true,
                            Gradient = Colors.Gradients.Grey,

                            [OnEvent("Activated")] = function()
                                local options = peek(options) or {}
                                local index = peek(index) or 1

                                if index <= 1 then
                                    props.OnOptionChange(#options)
                                else
                                    props.OnOptionChange(index - 1)
                                end
                            end,

                            [Children] = scope:New "UIFlexItem" {
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            }
                        }),
                        Right = scope:PrimaryButton({
                            Size = UDim2.fromOffset(48, 0),
                            Icon = Images.Icons_26px.RightArrow,
                            Gradient = Colors.Gradients.Grey,
                            LayoutOrder = 100,

                            [OnEvent("Activated")] = function()
                                local options = peek(options) or {}
                                local index = peek(index) or 1

                                if index >= #options then
                                    props.OnOptionChange(1)
                                else
                                    props.OnOptionChange(index + 1)
                                end
                            end,

                            [Children] = scope:New "UIFlexItem" {
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            }
                        })
                    }
                end
            end),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 50,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UISizeConstraint" {
                        MinSize = Vector2.new(0, 48)
                    },
                    scope:Computed(function(use, scope: typeof(scope))
                        if parameterType == "Stats" then
                            return scope:EquipmentStatLabel({
                                EquipmentStates = equipmentStates,
                                StatIndex = props.StatIndex
                            })
                        elseif parameterType == "Passives" then
                            return scope:EquipmentPassiveLabel({
                                PassiveStates = states
                            })
                        elseif parameterType == "Abilities" then
                            return scope:EquipmentAbilityLabel({
                                AbilityStates = states
                            })
                        end
                    end),
                    Parameters = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasParameters) then
                            return scope:DarkGrayBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 0.5,
                                StrokeTransparency = 1,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8),
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:ForPairs(
                                        scope:StableKeys(controllableParameters),
                                        function(use, scope: typeof(scope), index: number)
                                            local parameterInfo = scope:KeyOf(controllableParameters, index)
                                            local min, max =
                                                scope:KeyOf(parameterInfo, "Min"), scope:KeyOf(parameterInfo, "Max")
                                            local value = scope:Fallback(scope:KeyOf(values, index), 0)
                                            local layoutOrder = index * 10

                                            return index,
                                                {
                                                    scope:StyledTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = `Parameter #{index}`,
                                                        TextSize = 18,
                                                        TextTransparency = 0.25,
                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                        LayoutOrder = layoutOrder
                                                    }),
                                                    scope:SettingSlider({
                                                        Size = UDim2.new(1, 0, 0, 48),
                                                        Min = min,
                                                        Max = max,
                                                        Value = scope:Computed(function(use, scope: typeof(scope))
                                                            local min = use(min) or 0
                                                            local max = use(max) or 1
                                                            local value = use(value)
                                                            local range = max - min
                                                            return Utils.roundNumber(min + range * value, 2)
                                                        end),
                                                        Gradient = props.Gradient,
                                                        LayoutOrder = layoutOrder + 1,

                                                        OnChange = function(newValue: number)
                                                            local min = peek(min) or 0
                                                            local max = peek(max) or 1
                                                            local range = max - min
                                                            local value = math.clamp((newValue - min) / range, 0, 1)
                                                            props.OnParameterChange(index, value)
                                                        end
                                                    })
                                                }
                                        end
                                    )
                                }
                            })
                        end
                    end)
                }
            })
        }
    })
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components, { ParameterBlock = ParameterBlock })
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local data = scope:Value()
    local selectedEquipment = scope:Value()
    local equipmentStates: EquipmentProcessor.State = scope:EquipmentProcessor({
        Data = data
    })
    local unitStates: UnitProcessor.State = props.UnitStates
    local hasEquipment = scope:IsValid(equipmentStates.Info)

    scope:Observer(props.Value):onBind(function()
        local equipmentData = peek(props.Value) or {}
        data:set(Utils.merge(getDefaultData(equipmentData.Asset), Utils.deepCopy(equipmentData)))
    end)

    -- Functions
    local function onParameterChanged(parameterType: string, index: number, parameterIndex: number, newValue: number)
        local rawData = peek(data)

        if parameterType == "Stats" then
            rawData.Stats[index] = rawData.Stats[index] or {}
            rawData.Stats[index].Value = newValue
        elseif parameterType == "Passives" then
            rawData.Passives[index] = rawData.Passives[index] or { Values = {} }
            rawData.Passives[index].Values[parameterIndex] = newValue
        elseif parameterType == "Abilities" then
            rawData.Abilities[index] = rawData.Abilities[index] or { Values = {} }
            rawData.Abilities[index].Values[parameterIndex] = newValue
        end
        props.OnChange(rawData)
    end
    local function onOptionChanged(parameterType: string, index: number, newValue: number)
        local rawData = peek(data)

        if parameterType == "Stats" then
            rawData.Stats[index] = rawData.Stats[index] or {}
            rawData.Stats[index].Type = newValue
        elseif parameterType == "Passives" then
            rawData.Passives[index] = rawData.Passives[index] or { Values = {} }
            rawData.Passives[index].Type = newValue
        elseif parameterType == "Abilities" then
            rawData.Abilities[index] = rawData.Abilities[index] or { Values = {} }
            rawData.Abilities[index].Type = newValue
        end
        props.OnChange(rawData)
    end
    local function onSelectEquipment()
        local selectedEquipment = peek(selectedEquipment)
        local rawData = peek(data)
        rawData.Asset = selectedEquipment
        props.OnChange(rawData)
    end
    local function onRemoveEquipment()
        props.OnChange()
    end
    local function onResetProperties()
        local rawData = peek(data)
        props.OnChange(getDefaultData(rawData.Asset))
    end

    scope:PromptMenu(Utils.merge(props, {
        Title = scope:Switch(hasEquipment)({
            [false] = "Select Equipment",
            [true] = "Edit Equipment"
        }),

        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Right = scope:Block({
                Size = UDim2.new(0, 400, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:EquipmentPreview({
                        Size = UDim2.fromScale(1, 1),
                        Asset = selectedEquipment,
                        Data = scope:Switch(scope:IsValid(selectedEquipment))({
                            [false] = data
                        }),
                        Gradient = props.Gradient,
                        HideActions = true,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Confirm = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasEquipment) then
                            return scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 64),
                                Text = "Select Equipment",
                                Gradient = Colors.Gradients.Green,
                                TextSize = 24,
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = onSelectEquipment
                            })
                        end
                    end),
                    Remove = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasEquipment) then
                            return scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 64),
                                Text = "Remove Equipment",
                                Gradient = Colors.Gradients.Red,
                                TextSize = 24,
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = onRemoveEquipment
                            })
                        end
                    end)
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Editing = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasEquipment) then
                            return {
                                scope:DarkGrayBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 12),
                                            PaddingRight = UDim.new(0, 12),
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8)
                                        },
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = "Equipment Properties",
                                            TextSize = 20,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        })
                                    }
                                }),
                                scope:DarkGrayScrollingFrame({
                                    Size = UDim2.new(1, 0, 0, 240),
                                    Padding = UDim.new(0, 12),

                                    Content = {
                                        Empty = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(hasEquipment) then
                                                return scope:BlackBlock({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingLeft = UDim.new(0, 16),
                                                            PaddingRight = UDim.new(0, 16),
                                                            PaddingTop = UDim.new(0, 12),
                                                            PaddingBottom = UDim.new(0, 16)
                                                        },
                                                        scope:Icon_26px({
                                                            Icon = Images.Icons_26px.Close
                                                        }),
                                                        scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = "No Properties",
                                                            TextSize = 24,
                                                            LayoutOrder = 10
                                                        }),
                                                        scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = "Select an Equipment to begin editing!",
                                                            TextSize = 20,
                                                            TextTransparency = 0.25,
                                                            TextWrapped = true,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.Bold
                                                            ),
                                                            LayoutOrder = 20
                                                        })
                                                    }
                                                })
                                            end
                                        end),
                                        Stats = scope:Computed(function(use, scope: typeof(scope))
                                            if use(equipmentStates.HasStats) then
                                                local parameterType = "Stats"

                                                return scope:ForPairs(
                                                    scope:StableKeys(equipmentStates.Stats),
                                                    function(use, scope: typeof(scope), index: number)
                                                        local statInfo = scope:KeyOf(equipmentStates.Stats, index)
                                                        local statIndex =
                                                            scope:Fallback(scope:KeyOf(data, "Stats", index, "Type"), 1)

                                                        return index,
                                                            scope:ParameterBlock(
                                                                Utils.merge(props, {
                                                                    States = statInfo,
                                                                    Index = statIndex,
                                                                    ParameterType = parameterType,
                                                                    EquipmentStates = equipmentStates,
                                                                    StatIndex = index,
                                                                    Parameters = {
                                                                        scope:KeyOf(
                                                                            equipmentStates.Info,
                                                                            "Stats",
                                                                            index,
                                                                            "Values",
                                                                            statIndex
                                                                        )
                                                                    },
                                                                    Values = {
                                                                        scope:KeyOf(
                                                                            equipmentStates.RawStats,
                                                                            index,
                                                                            "Value"
                                                                        )
                                                                    },
                                                                    Options = scope:KeyOf(
                                                                        equipmentStates.Info,
                                                                        "Stats",
                                                                        index,
                                                                        "Types"
                                                                    ),
                                                                    LayoutOrder = index * 10,

                                                                    OnParameterChange = function(...)
                                                                        onParameterChanged(parameterType, index, ...)
                                                                    end,
                                                                    OnOptionChange = function(...)
                                                                        onOptionChanged(parameterType, index, ...)
                                                                    end
                                                                })
                                                            )
                                                    end
                                                )
                                            end
                                        end),
                                        Passives = scope:Computed(function(use, scope: typeof(scope))
                                            if use(equipmentStates.HasPassives) then
                                                local parameterType = "Passives"

                                                return scope:ForPairs(equipmentStates.Passives, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    index: number,
                                                    passiveStates
                                                )
                                                    return index,
                                                        scope:ParameterBlock(Utils.merge(props, {
                                                            States = passiveStates,
                                                            Index = scope:KeyOf(data, "Passives", index, "Type"),
                                                            ParameterType = parameterType,
                                                            EquipmentStates = equipmentStates,
                                                            Values = passiveStates.Values,
                                                            Parameters = scope:KeyOf(passiveStates.Info, "Parameters"),
                                                            Options = scope:KeyOf(
                                                                equipmentStates.Info,
                                                                "Passives",
                                                                index
                                                            ),
                                                            LayoutOrder = index * 10 + 1000,

                                                            OnParameterChange = function(...)
                                                                onParameterChanged(parameterType, index, ...)
                                                            end,
                                                            OnOptionChange = function(...)
                                                                onOptionChanged(parameterType, index, ...)
                                                            end
                                                        }))
                                                end)
                                            end
                                        end),
                                        Abilities = scope:Computed(function(use, scope: typeof(scope))
                                            if use(equipmentStates.HasAbilities) then
                                                local parameterType = "Abilities"

                                                return scope:ForPairs(equipmentStates.Abilities, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    index: number,
                                                    abilityStates
                                                )
                                                    return index,
                                                        scope:ParameterBlock(Utils.merge(props, {
                                                            States = abilityStates,
                                                            Index = scope:KeyOf(data, "Abilities", index, "Type"),
                                                            ParameterType = parameterType,
                                                            EquipmentStates = equipmentStates,
                                                            Values = abilityStates.Values,
                                                            Parameters = scope:KeyOf(abilityStates.Info, "Parameters"),
                                                            Options = scope:KeyOf(
                                                                equipmentStates.Info,
                                                                "Abilities",
                                                                index
                                                            ),
                                                            LayoutOrder = index * 10 + 2000,

                                                            OnParameterChange = function(...)
                                                                onParameterChanged(parameterType, index, ...)
                                                            end,
                                                            OnOptionChange = function(...)
                                                                onOptionChanged(parameterType, index, ...)
                                                            end
                                                        }))
                                                end)
                                            end
                                        end)
                                    },

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                Reset = scope:Computed(function(use, scope: typeof(scope))
                                    if use(hasEquipment) then
                                        return scope:PrimaryButton({
                                            Size = UDim2.new(1, 0, 0, 64),
                                            Text = "Reset Properties",
                                            Gradient = Colors.Gradients.Grey,
                                            TextSize = 24,
                                            LayoutOrder = 100,

                                            [OnEvent("Activated")] = onResetProperties
                                        })
                                    end
                                end)
                            }
                        end
                    end),
                    Selection = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasEquipment) then
                            local searchText = scope:Value()

                            local sandboxEquipment = scope:Computed(function(use, scope: typeof(scope))
                                local assets = Dependencies.Information.Equipment.Info
                                local output = {}

                                for assetName, assetInfo in assets do
                                    if assetInfo.Hidden then
                                        continue
                                    end

                                    output[assetName] = {
                                        Asset = assetName
                                    }
                                end
                                return output
                            end)

                            table.insert(scope, function()
                                selectedEquipment:set(nil)
                            end)

                            return {
                                scope:TextBox({
                                    Size = UDim2.new(1, 0, 0, 44),
                                    Text = searchText,
                                    TextSize = 20,
                                    LayoutOrder = 10
                                }),
                                scope:DarkGrayVirtualGrid({
                                    Size = UDim2.fromScale(1, 0),
                                    BackgroundTransparency = 1,
                                    AssetType = "Equipment",
                                    SlotSize = 122,
                                    SearchText = searchText,
                                    Selection = selectedEquipment,
                                    Assets = sandboxEquipment,
                                    EquippingUnit = unitStates.Asset,
                                    EquippingSlotIndex = props.SlotIndex,
                                    ScrollingFrameConstructor = Components.AssetGrid,
                                    LayoutOrder = 20,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        end
                    end)
                }
            })
        }
    }))
    return scope
end
