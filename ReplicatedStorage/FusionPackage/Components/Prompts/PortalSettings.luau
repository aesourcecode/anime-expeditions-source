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
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Portals = Dependencies.Information.Portals

local PortalProcessor = require(Package.Components.Processors.Asset.Portal)
local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    ParameterInputs = require(Package.Components.Base.ParameterInputs),
    PortalPreview = require(Package.Components.Menu.ItemInventory.PortalPreview),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    KeywordProcessor = require(Package.Components.Processors.Keyword)
}

type Properties = PortalProcessor.Properties & {
    PortalStates: PortalProcessor.State?,
    [any]: any
}

local function getModifierDisplayNames(): { [string]: string }
    local output = {}
    for modifier, info in Dependencies.Information.GameModifiers.List do
        output[modifier] = info.DisplayName
    end
    return output
end

local function getGradients(infoDict: {}): { [string]: string }
    local output = {}
    for value, info in infoDict do
        output[value] = info.Gradient
    end
    return output
end

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    PromptWindow(promptScope, {
        Size = UDim2.fromOffset(960, 640),
        AutomaticSize = Enum.AutomaticSize.None,
        Gradient = props.Gradient,
        StackOrder = props.StackOrder,
        HideCloseButton = true,

        ContentConstructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local portalStates: PortalProcessor.State = props.PortalStates or scope:PortalProcessor(props)
            local portalSettings =
                scope:TKeyOf(Dependencies.PlayerData, { "Settings", "PortalSettings", portalStates.Asset })
            local goldStates = scope:ItemProcessor({ Asset = "Gold" })

            local elements = scope:Computed(function(use)
                local portalInfo = use(portalStates.Info) or {}
                local elementCount = portalInfo.ElementCount or 1
                local forcedElements = portalInfo.ForcedElements or {}
                if #forcedElements == elementCount then
                    return
                end

                local possibleElements = portalInfo.PossibleElements or {}
                local output = table.clone(forcedElements)

                if #output < elementCount then
                    if #possibleElements == 0 then
                        possibleElements = Utils.Table.Keys(Dependencies.Information.Elements:GetAllValid())
                    end
                    for _, element in possibleElements do
                        if table.find(output, element) then
                            continue
                        end
                        table.insert(output, element)
                    end
                end
                table.sort(output)
                return output
            end)
            local archetypes = scope:Computed(function(use)
                local portalInfo = use(portalStates.Info) or {}
                local archetypeCount = portalInfo.ArchetypeCount or 1
                local forcedArchetypes = portalInfo.ForcedArchetypes or {}
                if #forcedArchetypes == archetypeCount then
                    return
                end

                local possibleArchetypes = portalInfo.PossibleArchetypes or {}
                local output = table.clone(forcedArchetypes)

                if #output < archetypeCount then
                    if #possibleArchetypes == 0 then
                        possibleArchetypes = Utils.Table.Keys(Dependencies.Information.Archetypes:GetAllValid())
                    end
                    for _, archetype in possibleArchetypes do
                        if table.find(output, archetype) then
                            continue
                        end
                        table.insert(output, archetype)
                    end
                end
                table.sort(output)
                return output
            end)
            local modifiers = scope:Computed(function(use)
                local portalInfo = use(portalStates.Info) or {}
                local modifierCount = portalInfo.ModifierCount or 1
                local forcedModifiers = portalInfo.ForcedModifiers or {}
                if #forcedModifiers == modifierCount then
                    return
                end

                local possibleModifiers = portalInfo.PossibleModifiers or {}
                local output = table.clone(forcedModifiers)

                if #output < modifierCount then
                    if #possibleModifiers == 0 then
                        possibleModifiers = Utils.Table.Keys(Dependencies.Information.GameModifiers.List)
                    end
                    for _, modifier in possibleModifiers do
                        if table.find(output, modifier) then
                            continue
                        end
                        table.insert(output, modifier)
                    end
                end
                table.sort(output)
                return output
            end)
            local hasElements = scope:IsFilled(elements)
            local hasArchetypes = scope:IsFilled(archetypes)
            local hasModifiers = scope:IsFilled(modifiers)

            local autoSelectionParameters = scope:Computed(function(use, scope: typeof(scope))
                local output = {}

                if use(hasElements) then
                    table.insert(output, {
                        Parameter = "AutoSelectionElements",
                        DisplayName = "Preferred Elements",
                        InputType = "MultiSelection",
                        Value = scope:KeyOf(portalSettings, "PreferredElements"),
                        Icons = Images.Icons_26px,
                        Gradients = getGradients(Dependencies.Information.Elements.ElementData),
                        Values = elements,
                        Default = {}
                    })
                end
                if use(hasArchetypes) then
                    table.insert(output, {
                        Parameter = "AutoSelectionArchetypes",
                        DisplayName = "Preferred Archetypes",
                        InputType = "MultiSelection",
                        Value = scope:KeyOf(portalSettings, "PreferredArchetypes"),
                        Icons = Images.Icons_26px,
                        Gradients = getGradients(Dependencies.Information.Archetypes.ArchetypeData),
                        Values = archetypes,
                        Default = {}
                    })
                end
                if use(hasModifiers) then
                    table.insert(output, {
                        Parameter = "AutoSelectionModifiers",
                        DisplayName = "Preferred Modifiers",
                        InputType = "MultiSelection",
                        Value = scope:KeyOf(portalSettings, "PreferredModifiers"),
                        DisplayNames = getModifierDisplayNames(),
                        Gradients = Constants.ModifierGradients,
                        Icons = Images.Icons_26px,
                        Values = modifiers,
                        Default = {}
                    })
                end
                return output
            end)
            local autoAugmentParameters = scope:Computed(function(use, scope: typeof(scope))
                local isAugmentable = use(portalStates.IsAugmentable)
                if not isAugmentable then
                    return
                end

                local assetName = use(portalStates.Asset)
                local baseTier = Portals:GetPortalBaseTier(assetName)
                local output = {
                    {
                        Parameter = "AutoAugmentEnabled",
                        DisplayName = "Auto Augment Enabled",
                        InputType = "Toggle",
                        Value = scope:KeyOf(portalSettings, "AutoAugmentEnabled"),
                        Default = false
                    },
                    {
                        Parameter = "AutoAugmentTarget",
                        DisplayName = "Target Augment",
                        InputType = "Slider",
                        Value = scope:KeyOf(portalSettings, "AutoAugmentTarget"),
                        Min = 0,
                        Max = Portals.MaxAugments,
                        Step = 1,
                        Default = 1
                    },
                    {
                        Parameter = "AutoAugmentMinGold",
                        DisplayName = "Minimum Owned Gold",
                        InputType = "Slider",
                        Value = scope:KeyOf(portalSettings, "AutoAugmentMinGold"),
                        Min = 0,
                        Max = scope:Output(math.max, goldStates.OwnedAmount, 100_000),
                        Step = 1,
                        Default = 0
                    }
                }

                if baseTier == 1 then
                    Utils.Table.MutExtend(output, {
                        {
                            Parameter = "AutoAugmentMinTier",
                            DisplayName = "Min Portal Tier",
                            InputType = "Slider",
                            Value = scope:KeyOf(portalSettings, "AutoAugmentMinTier"),
                            Min = 1,
                            Max = scope:Computed(function(use)
                                local portalSettings = use(portalSettings) or {}
                                local autoAugmentMaxTier = portalSettings.AutoAugmentMaxTier or 1
                                return autoAugmentMaxTier
                            end),
                            Step = 1,
                            Default = 1
                        },
                        {
                            Parameter = "AutoAugmentMaxTier",
                            DisplayName = "Max Portal Tier",
                            InputType = "Slider",
                            Value = scope:KeyOf(portalSettings, "AutoAugmentMaxTier"),
                            Min = scope:Computed(function(use)
                                local portalSettings = use(portalSettings) or {}
                                local autoAugmentMinTier = portalSettings.AutoAugmentMinTier or 1
                                return autoAugmentMinTier
                            end),
                            Max = Portals.MaxTier,
                            Step = 1,
                            Default = 1
                        }
                    })
                end
                return output
            end)

            -- Styling
            local _intro = scope:Intro(12)
            local gradient = Colors.Gradients.Portal

            -- Functions
            local function onParameterChanged(parameter: string, newValue: any)
                Actions.FireNode("PORTAL_SET_SETTING", "FireServer", peek(portalStates.Asset), parameter, newValue)
            end

            return {
                Header = scope:PromptHeader({
                    Text = scope:Output(string.format, "%s Settings", portalStates.DisplayName),
                    Icon = Images.Icons_26px.Portal
                }),
                Content = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 12),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:ThemedBlock({
                            Theme = "DarkGray",
                            BackgroundTransparency = 1,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12),
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12)
                                },
                                scope:Slot({
                                    Size = UDim2.fromOffset(160, 160),
                                    Asset = portalStates.Asset,
                                    Header = ""
                                })
                            }
                        }),
                        scope:DarkGrayScrollingFrame({
                            Size = UDim2.fromScale(1, 1),
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Theme = "Color",
                            Padding = UDim.new(0, 12),
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12),
                            LayoutOrder = 10,

                            Content = {
                                scope:ForPairs(
                                    { autoSelectionParameters, autoAugmentParameters },
                                    function(use, scope: typeof(scope), index: number, parameters)
                                        local isFilled = scope:IsFilled(parameters)

                                        return index,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if not use(isFilled) then
                                                    return
                                                end

                                                return {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = scope:Switch(index)({
                                                            [1] = "Auto Selection Priority",
                                                            [2] = "Auto Augment"
                                                        }),
                                                        TextSize = 20,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        LayoutOrder = index * 10
                                                    }),
                                                    scope:ParameterInputs({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Parameters = parameters,
                                                        Output = portalSettings,
                                                        Gradient = gradient,
                                                        ContainerConstructor = Components.ThemedBlock,
                                                        Theme = "Black",
                                                        ItemsPerRow = 2,
                                                        Padding = UDim.new(0, 12),
                                                        LayoutOrder = index * 10 + 1,

                                                        OnParameterChanged = onParameterChanged,

                                                        Content = scope:New "UIPadding" {
                                                            PaddingTop = UDim.new(0, 12),
                                                            PaddingBottom = UDim.new(0, 12),
                                                            PaddingLeft = UDim.new(0, 12),
                                                            PaddingRight = UDim.new(0, 12)
                                                        }
                                                    })
                                                }
                                            end)
                                    end
                                )
                            },
                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }
                        })
                    }
                }),
                Footer = scope:PromptFooter({
                    Content = {
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(240, 56),
                            Text = "Close",
                            TextSize = 22,
                            Color = Colors.Gray,

                            [OnEvent("Activated")] = function()
                                promptScope:doCleanup()
                            end
                        })
                    }
                })
            }
        end
    })
    return promptScope
end
