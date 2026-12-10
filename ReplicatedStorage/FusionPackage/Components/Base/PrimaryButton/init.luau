local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ButtonBase = require(Package.Components.Base.Button)
local RepeatActivation = require(Package.Components.Base.Button.RepeatActivation)
local Themes = Utils.getComponents(script.Themes)

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    RepeatActivation = require(Package.Components.Base.Button.RepeatActivation),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Theme = "Default" | "Fishing"
export type Properties = {
    Active: index<ButtonBase.Properties, "Active">,
    AnchorPoint: index<ButtonBase.Properties, "AnchorPoint">,
    AutomaticSize: index<ButtonBase.Properties, "AutomaticSize">,
    BackgroundColor3: index<ButtonBase.Properties, "BackgroundColor3">,
    ButtonStates: index<RepeatActivation.Properties, "ButtonStates">?,
    ClickSound: index<ButtonBase.Properties, "ClickSound">,
    ClipsDescendants: index<ButtonBase.Properties, "ClipsDescendants">,
    DisableScaling: index<ButtonBase.Properties, "DisableScaling">,
    HoverSound: index<ButtonBase.Properties, "HoverSound">,
    Interactable: index<ButtonBase.Properties, "Interactable">,
    LayoutOrder: index<ButtonBase.Properties, "LayoutOrder">,
    LockRepeatActivation: index<RepeatActivation.Properties, "LockRepeatActivation">,
    Name: index<ButtonBase.Properties, "Name">,
    OnActivated: index<RepeatActivation.Properties, "OnActivated">,
    Position: index<ButtonBase.Properties, "Position">,
    RepeatActivationDelay: index<RepeatActivation.Properties, "RepeatActivationDelay">,
    RepeatActivationInterval: index<RepeatActivation.Properties, "RepeatActivationInterval">,
    RepeatActivationKey: index<RepeatActivation.Properties, "RepeatActivationKey">,
    Rotation: index<ButtonBase.Properties, "Rotation">,
    ScaleFactor: index<ButtonBase.Properties, "ScaleFactor">,
    Selected: index<ButtonBase.Properties, "Selected">,
    Size: index<ButtonBase.Properties, "Size">,
    SpringDamping: index<ButtonBase.Properties, "SpringDamping">,
    Visible: index<ButtonBase.Properties, "Visible">,
    ZIndex: index<ButtonBase.Properties, "ZIndex">,
    [any]: any,

    Text: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    TextGradient: Fusion.UsedAs<ColorSequence>?,
    TextStrokeThickness: Fusion.UsedAs<number>?,
    TextTransparency: Fusion.UsedAs<number>?,
    TextXAlignment: Fusion.UsedAs<Enum.TextXAlignment>?,
    TextYAlignment: Fusion.UsedAs<Enum.TextYAlignment>?,
    TextTruncate: Fusion.UsedAs<Enum.TextTruncate>?,
    TextWrapped: Fusion.UsedAs<boolean>?,
    FontFace: Fusion.UsedAs<Font>?,

    Theme: Fusion.UsedAs<Theme>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    StrokeThickness: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,

    Label: Fusion.UsedAs<string>?,
    LabelSize: Fusion.UsedAs<number>?,
    Icon: Fusion.UsedAs<string>?,
    IconSize: Fusion.UsedAs<UDim2>?,
    IconMirrorXAxis: boolean?,
    IconMirrorYAxis: boolean?,

    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?,
    Alignment: ("Center" | "Sides")?,
    InnerChildren: Fusion.Child?,
    ContentChildren: Fusion.Child?,

    Outlined: Fusion.UsedAs<boolean>?,
    Disabled: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Name = "PrimaryButton",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    DisableScaling = true,

    Text = "",
    TextWrapped = true,
    Alignment = "Sides",
    LabelSize = 16,
    RepeatActivationDelay = 0.5,

    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12),
    CornerRadius = Constants.CornerRadius.PrimaryButton
}

return function(outerScope: Fusion.Scope, inputProps: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props = Utils.merge(DefaultProperties, inputProps)

    -- States
    local themeConstructor = scope:Switch(props.Theme)(Themes, Themes.Default)
    local hasIcon = scope:IsValid(props.Icon, "string")
    local hasLabel = scope:IsValid(props.Label)
    local hasText = scope:Computed(function(use)
        local text = use(props.Text) or ""
        return text ~= ""
    end)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, nil, nil, nil, { UIScale = true })

    local size = scope:Lerp(UDim2.new(1, -48, 1, -48), UDim2.fromScale(1, 1), buttonStates.UIScale)
    local gradient = scope:Switch(props.Disabled)({
        Default = scope:Fallback(
            props.Gradient,
            scope:Computed(function(use, scope: typeof(scope))
                local color = use(props.Color) or Colors.White
                return ColorSequence.new(color)
            end)
        ),
        [true] = ColorSequence.new(Colors.DarkGray)
    })

    local repeatStates = scope:RepeatActivation(Utils.merge(props, {
        ButtonStates = buttonStates,
        OnActivated = function()
            local onActivated = peek(props[OnEvent("Activated")])
            if onActivated then
                onActivated()
            end
        end
    }))

    local themeContent = scope:Construct(
        themeConstructor,
        Utils.merge(props, {
            ButtonStates = buttonStates,
            RepeatStates = repeatStates,
            Gradient = gradient
        })
    )

    -- Repeat input callbacks
    local onInputBegan = props[OnEvent("InputBegan")]
    local onActivated = props[OnEvent("Activated")]
    local tooltip = props[Keys.Tooltip]

    if repeatStates.ShouldActivate then
        onInputBegan = function(input, ...)
            repeatStates.OnInputBegan(input)
            local callback = peek(props[OnEvent("InputBegan")])
            if callback then
                callback(input, ...)
            end
        end
        onActivated = function(...)
            if not repeatStates.ShouldActivate() then
                return
            end
            local callback = peek(props[OnEvent("Activated")])
            if callback then
                callback(...)
            end
        end
        tooltip = scope:Computed(function(use)
            if use(repeatStates.IsLocked) then
                return "Auto is running. Click again to stop."
            end
            return use(props[Keys.Tooltip])
        end)
    end

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Interactable = scope:Fallback(props.Interactable, scope:Not(props.Disabled)),

        [OnEvent("InputBegan")] = onInputBegan,
        [OnEvent("Activated")] = onActivated,
        [Keys.Tooltip] = tooltip,

        Content = {
            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),

                Content = {
                    props.Content,

                    scope:New "UIPadding" {
                        PaddingLeft = props.PaddingLeft,
                        PaddingRight = props.PaddingLeft
                    },
                    Icon = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasIcon) then
                            return
                        end

                        return scope:Icon_26px({
                            Size = props.IconSize,
                            Icon = scope:Fallback(props.Icon, ""),
                            ImageGradient = props.IconGradient,
                            MirrorXAxis = props.IconMirrorXAxis,
                            MirrorYAxis = props.IconMirrorYAxis,
                            ImageTransparency = scope:Switch(props.Disabled)({
                                Default = props.TextTransparency or 0,
                                [true] = 0.5
                            })
                        })
                    end),
                    Text = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasText) then
                            return
                        end

                        return scope:StyledTextLabel({
                            Size = scope:Switch(props.Alignment)({
                                Default = UDim2.fromScale(1, 0.35),
                                Center = UDim2.fromScale(0, 0.35)
                            }),
                            AutomaticSize = scope:Switch(props.Alignment)({
                                Default = Enum.AutomaticSize.None,
                                Center = Enum.AutomaticSize.X
                            }),
                            Text = props.Text or "",
                            FontFace = props.FontFace or Font.fromEnum(Enum.Font.FredokaOne),
                            TextScaled = props.TextSize == nil,
                            TextSize = props.TextSize,
                            TextGradient = props.TextGradient
                                or scope:TKeyOf(themeContent, { "TextGradient" }, Colors.Gradients.SolidWhite),
                            TextTransparency = scope:Switch(props.Disabled)({
                                Default = props.TextTransparency or 0,
                                [true] = 0.5
                            }),
                            TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center,
                            TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center,
                            TextTruncate = props.TextTruncate,
                            TextWrapped = props.TextWrapped,
                            LayoutOrder = 10,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = scope:Switch(props.Alignment)({
                                    Default = Enum.UIFlexMode.Fill,
                                    Center = Enum.UIFlexMode.None
                                })
                            }
                        })
                    end)
                },
                Styling = scope:New "Frame" {
                    Size = size,
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        props.Styling,
                        props.InnerChildren,

                        Theme = scope:KeyOf(themeContent, "Styling"),

                        Outlined = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Outlined) then
                                return scope:Stroke({
                                    Thickness = 2,
                                    Inset = -2,
                                    Color = Colors.White,
                                    Transparency = 0.25,
                                    CornerRadius = props.CornerRadius
                                })
                            end
                            return nil
                        end)
                    }
                },
                Overlay = scope:New "Frame" {
                    Size = size,
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        props.Overlay,

                        Label = scope:Computed(function(use, scope: typeof(scope))
                            if not use(hasLabel) then
                                return
                            end

                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0.5, 0),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Text = props.Label,
                                TextSize = props.LabelSize,
                                TextGradient = scope:Output(Utils.overlay, gradient, Colors.White),
                                TextXAlignment = Enum.TextXAlignment.Center,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                ZIndex = 10
                            })
                        end)
                    }
                }
            })
        }
    })))
end
