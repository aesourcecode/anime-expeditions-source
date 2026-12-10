local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local xtypeof = require("@packages/Fusion").xtypeof
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

export type Properties = {
    Text: Fusion.StateObject<string>?,
    TextSize: Fusion.UsedAs<number>?,
    Icon: Fusion.UsedAs<string>?,
    OnChange: (newText: string) -> string,
    OnFocusLost: ((text: string) -> nil)?,
    PlaceholderText: Fusion.UsedAs<string>?,
    TextXAlignment: Fusion.UsedAs<Enum.TextXAlignment>?,

    AutoFocus: boolean?,
    Tag: Fusion.UsedAs<string>?,
    HorizontalPadding: Fusion.UsedAs<UDim>?,

    Size: Fusion.UsedAs<UDim2>,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,
    InnerChildren: Fusion.Child?,

    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

local function Tag(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local inset = 4
    local textSize = props.TextSize or 18
    local cornerRadius = scope:Computed(function(use, scope: typeof(scope))
        local cornerRadius = use(props.CornerRadius)
        return cornerRadius - UDim.new(0, inset)
    end)
    local hasTag = scope:IsValid(props.Tag, "string")

    return scope:Computed(function(use, scope: typeof(scope))
        if use(hasTag) then
            return scope:StyledBlock({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.X,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Text = props.Tag,
                        TextSize = textSize,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                },
                Styling = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 4),
                        PaddingLeft = UDim.new(0, 4),
                        PaddingRight = UDim.new(0, 4)
                    },
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = cornerRadius
                        }
                    }
                }
            })
        end
    end)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local text = props.Text or scope:Value("")
    local textBox = scope:Value()
    local isSelected = scope:Value(false)

    if xtypeof(text) == "State" and text.kind ~= "Value" then
        text = scope:Value()

        table.insert(
            scope,
            scope:Observer(props.Text):onBind(function()
                local newText = tostring(peek(props.Text))
                if type(newText) == "string" then
                    text:set(newText)
                end
            end)
        )
    end

    -- Auto Focus
    if props.AutoFocus then
        local cleanup
        cleanup = scope:Observer(textBox):onChange(function()
            local textBox: TextBox? = peek(textBox)
            if not textBox then
                return
            end

            table.insert(
                scope,
                task.delay(0, function()
                    textBox:CaptureFocus()
                    cleanup()
                end)
            )
        end)
    end

    -- Styling
    local textSize = props.TextSize or 18
    local cornerRadius = props.CornerRadius
    local hasIcon = scope:IsValid(props.Icon)

    local highlightTransparency = scope:Spring(scope:Value(1), 15)
    local innerStrokeTransparency = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            return if use(isSelected) then 0.65 else 0.85
        end),
        15
    )
    local horizontalPadding = props.HorizontalPadding
        or scope:Computed(function(use, scope: typeof(scope))
            local textSize = use(textSize)
            return UDim.new(0, textSize * 24 / 20)
        end)

    table.insert(
        scope,
        scope:Observer(text):onChange(function()
            highlightTransparency:setVelocity(-10)
            highlightTransparency:setPosition(math.clamp(peek(highlightTransparency), 0.5, 1))
        end)
    )
    table.insert(
        scope,
        scope:Observer(isSelected):onChange(function()
            if peek(isSelected) then
                task.delay(0, function()
                    innerStrokeTransparency:addVelocity(-10)
                end)
            end
        end)
    )

    return scope:New "Frame" {
        Size = props.Size or UDim2.new(1, 0, 0, 42),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = props.BackgroundTransparency or 0.15,
        BackgroundColor3 = Color3.new(),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 0),

                [Children] = {
                    props.InnerChildren,

                    Tag(scope, props),

                    Icon = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasIcon) then
                            return scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIAspectRatioConstraint" {},
                                    scope:Icon_26px({
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Icon = props.Icon,
                                        ImageTransparency = 0.5
                                    })
                                }
                            }
                        end
                    end),

                    textBox:set(scope:New "TextBox" {
                        Size = UDim2.fromScale(0, 1),
                        BackgroundTransparency = 1,
                        Text = scope:Fallback(text, ""),
                        PlaceholderText = props.PlaceholderText or "Search...",
                        PlaceholderColor3 = Color3.new(0.5, 0.5, 0.5),
                        TextColor3 = Colors.White,
                        TextSize = textSize,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left,
                        TextYAlignment = Enum.TextYAlignment.Center,
                        Interactable = props.Interactable,
                        ClipsDescendants = true,
                        LayoutOrder = 100,

                        [Fusion.Out("Text")] = text,
                        [Fusion.OnChange("Text")] = props.OnChange and function(...)
                            if peek(isSelected) then
                                props.OnChange(...)
                            end
                        end,

                        [Fusion.OnEvent("Focused")] = function()
                            isSelected:set(true)
                        end,
                        [Fusion.OnEvent("FocusLost")] = function()
                            isSelected:set(false)

                            if props.OnFocusLost then
                                local result = props.OnFocusLost(peek(text))
                                if result then
                                    text:set(result)
                                end
                            end
                        end,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIStroke" {
                                Thickness = 2,
                                Transparency = 0.15
                            },
                            scope:New "UIPadding" {
                                PaddingRight = horizontalPadding,
                                PaddingLeft = scope:Switch(hasIcon)({
                                    [false] = horizontalPadding,
                                    [true] = UDim.new()
                                })
                            }
                        }
                    })
                }
            }),

            Styling = {
                scope:New "UICorner" {
                    CornerRadius = cornerRadius
                },
                scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = highlightTransparency,
                    ZIndex = -10,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = cornerRadius
                        },
                        scope:New "UIGradient" {
                            Color = scope:Fallback(props.Gradient, ColorSequence.new(Colors.DarkerGray))
                        }
                    }
                },
                Selected = scope:Computed(function(use, scope: typeof(scope))
                    if use(isSelected) then
                        return scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = Colors.White,
                            Transparency = 0.25,
                            CornerRadius = cornerRadius,
                            ZIndex = 150
                        })
                    end
                end),
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.White,
                    Transparency = innerStrokeTransparency,
                    CornerRadius = cornerRadius,
                    ZIndex = 150,

                    [Children] = scope:New "UIGradient" {
                        Color = scope:Fallback(props.Gradient, Colors.Gradients.SolidWhite)
                    }
                }),
                scope:Stroke({
                    Thickness = 2,
                    Transparency = props.BackgroundTransparency or 0.15,
                    CornerRadius = cornerRadius,
                    ZIndex = 100
                })
            }
        }
    }
end
