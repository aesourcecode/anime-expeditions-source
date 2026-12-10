local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

export type Properties = Prompt.Properties & {
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    MouseOffset: Fusion.UsedAs<Vector2>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    MaxSize: Fusion.UsedAs<Vector2>?,

    Constructor: Fusion.UsedAs<(scope: Fusion.Scope) -> {
        Content: Fusion.Child,
        Styling: Fusion.Child,
        Overlay: Fusion.Child
    }>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(240, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 6),
    CornerRadius = UDim.new(0, 8),
    MouseOffset = Vector2.new(12, 12),
    BackgroundTransparency = 1,
    ClearOnInput = true,
    NextStackOrder = true
}

local function getMousePosition()
    local guiInset = GuiService:GetGuiInset()
    local mouseLocation = UserInputService:GetMouseLocation()
    return mouseLocation - guiInset
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    return scope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            -- States
            local _actions = scope:Fallback(props.Actions, {})
            local content = scope:Computed(function(use, scope: typeof(scope))
                local constructor = use(props.Constructor)
                if not constructor then
                    return
                end

                local success, result = pcall(constructor, scope)
                if success then
                    return result
                else
                    warn(result)
                end
            end)

            -- Styling
            local intro = scope:Intro(25)
            local component = scope:Value()
            local guiInset = scope:GuiInset()
            local viewportSize = scope:ViewportSize()
            local absoluteSize = scope:PropertyOf(component, "AbsoluteSize")
            local position = getMousePosition()
            local deviceScale = scope:DeviceScale()
            local hasMaxSize = scope:IsValid(props.MaxSize)

            local clampedPosition = scope:Computed(function(use, scope: typeof(scope))
                local position = use(position) or Vector2.zero
                local absoluteSize = use(absoluteSize) or Vector2.zero
                local viewportSize = use(viewportSize) or Vector2.one
                local mouseOffset = use(props.MouseOffset) or Vector2.zero
                local anchorPoint = use(props.AnchorPoint) or Vector2.zero
                local guiInset = use(guiInset) or Vector2.zero
                local intro = use(intro)

                local xOffset = (anchorPoint.X - 0.5) * 2 * mouseOffset.X * intro
                local yOffset = (anchorPoint.Y - 0.5) * 2 * mouseOffset.Y * intro
                local x = position.X - absoluteSize.X * anchorPoint.X - xOffset
                local y = position.Y - absoluteSize.Y * anchorPoint.Y - yOffset

                return UDim2.fromOffset(
                    math.min(x + guiInset.X, viewportSize.X - absoluteSize.X),
                    math.min(y + guiInset.Y, viewportSize.Y - absoluteSize.Y)
                )
            end)

            return component:set(scope:StyledBlock(Utils.merge(props, {
                Position = clampedPosition,
                AnchorPoint = Vector2.zero,

                Content = {
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(hasMaxSize) then
                            local maxSize = use(props.MaxSize) or Vector2.zero

                            return scope:StyledScrollingFrame({
                                Size = UDim2.new(1, 0, 0, maxSize.Y),
                                Content = scope:KeyOf(content, "Content"),
                                Padding = UDim.new(0, 6),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            })
                        end
                        return scope:KeyOf(content, "Content")
                    end)
                },
                Styling = {
                    scope:KeyOf(content, "Styling"),

                    scope:New "Frame" {
                        Size = scope:Lerp(UDim2.new(1, 24, 1, 24), UDim2.fromScale(1, 1), intro),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = scope:Lerp(1, 0.1, intro),
                        BackgroundColor3 = Colors.DarkerGray,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.Black,
                                Transparency = scope:Lerp(1, 0.5, intro),
                                CornerRadius = props.CornerRadius
                            }),
                            scope:Stroke({
                                Thickness = 4,
                                Color = Colors.Black,
                                Transparency = scope:Lerp(1, 0.75, intro),
                                CornerRadius = props.CornerRadius
                            })
                        }
                    }
                },
                Overlay = scope:KeyOf(content, "Overlay"),

                [Children] = scope:New "UIScale" {
                    Scale = deviceScale
                }
            })))
        end
    }))
end
