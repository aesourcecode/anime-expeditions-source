-- A skill tree node in the research lab tree's style: state gradient, selection art and
-- level, with the lab's unlock burst and ring
const Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
const Fusion = require("@packages/Fusion")
const Images = require("@game/ReplicatedStorage/FusionPackage/Images")
const Keys = require("@game/ReplicatedStorage/FusionPackage/Keys")
const State = require("@game/ReplicatedStorage/FusionPackage/State")
const TreeLayout = require("./TreeLayout")
const Children = Fusion.Children
const OnEvent = Fusion.OnEvent
const peek = Fusion.peek
const innerScope = Fusion.innerScope

const Components = {
    ButtonBase = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Button"),
    StyledTextLabel = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledTextLabel"),
    Icon_26px = require("@game/ReplicatedStorage/FusionPackage/Components/Icons/Icon_26px"),
    SoftGlow = require("@game/ReplicatedStorage/FusionPackage/Components/Decals/SoftGlow"),
    Burst = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/Burst"),
    Ring = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/Flipbook/Ring"),
    ShineSwipe = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/ShineSwipe")
}

export type Shape = "Hex" | "Diamond"

export type Properties = {
    Scale: number,
    Position: UDim2,
    Icon: string,
    Shape: Shape,
    Gradient: ColorSequence,
    State: Fusion.UsedAs<TreeLayout.NodeState>,
    Level: Fusion.UsedAs<number>,
    MaxLevel: number,
    Selected: Fusion.UsedAs<boolean>,
    Pulse: Fusion.UsedAs<number>,
    OnActivated: () -> (),
    Tooltip: Fusion.UsedAs<((scope: Fusion.Scope) -> GuiObject)?>?,
    Delay: number?,
    ZIndex: number?
}

-- Pick-one nodes are an even diamond, larger than the hexagon so the icon and level still
-- fit between its points
const SHAPES = table.freeze({
    Hex = table.freeze({
        Size = Vector2.new(100, 86),
        Base = "rbxassetid://94806870923321",
        Selected = "rbxassetid://126295546334321",
        SelectedSize = UDim2.new(1, 4, 1, 4),
        Shine = "rbxassetid://99743946494417",
        IconY = 0.44,
        FooterInset = 6
    }),
    Diamond = table.freeze({
        Size = Vector2.new(100, 100),
        Base = "rbxassetid://75500641387226",
        Selected = "rbxassetid://107824727080790",
        SelectedSize = UDim2.fromScale(1.05, 1.05),
        Shine = "rbxassetid://103520460825188",
        IconY = 0.42,
        FooterInset = 14
    })
})

const LEVEL_FONT = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)

const function dimGradient(gradient: ColorSequence): ColorSequence
    const keypoints = {}
    for i, keypoint in gradient.Keypoints do
        const h, s, v = keypoint.Value:ToHSV()
        keypoints[i] = ColorSequenceKeypoint.new(keypoint.Time, Color3.fromHSV(h, s, v * 0.4))
    end
    return ColorSequence.new(keypoints)
end

return function(outerScope: Fusion.Scope, props: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const shape = SHAPES[props.Shape]
    const size = shape.Size * props.Scale
    const button = scope:Value(nil :: GuiButton?)
    const shineParent = scope:Value(nil :: ImageLabel?)
    const buttonStates = scope:ButtonStates(button)
    const popSpring = scope:Intro(12, 0.5, props.Delay)
    const dimmed = dimGradient(props.Gradient)
    const statusGradient = scope:Computed(function(use)
        const state = use(props.State)
        if state == "Owned" then
            return props.Gradient
        elseif state == "Available" or state == "Unaffordable" then
            return dimmed
        end
        return Colors.Gradients.DarkGrey
    end)

    local lastLevel = peek(props.Level)
    scope:Observer(props.Level):onChange(function()
        const level = peek(props.Level)
        if level > lastLevel then
            scope:Burst({
                Size = UDim2.fromScale(4, 4),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Gradient = props.Gradient,
                Count = 12,
                Lifetime = 2,
                Parent = peek(button)
            })
            scope:Ring({
                Size = UDim2.fromScale(1.5, 1.5),
                Gradient = props.Gradient,
                Cleanup = true,
                Parent = peek(shineParent)
            })
            popSpring:addVelocity(10)
            scope:PlaySound("ResearchUpgradeUnlock", 0.1)
        end
        lastLevel = level
    end)
    scope:Observer(buttonStates.Pressing):onChange(function()
        if not peek(buttonStates.Pressing) then
            return
        end
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = shape.Shine,
            ScaleType = Enum.ScaleType.Fit,
            Gradient = statusGradient,
            Lifetime = 1,
            Rotation = 45,
            Parent = peek(shineParent)
        })
    end)

    return button:set(scope:ButtonBase({
        Size = UDim2.fromOffset(size.X, size.Y),
        Position = props.Position,
        AnchorPoint = Vector2.new(0.5, 0.5),
        DisableScaling = true,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props.OnActivated,
        [Keys.Tooltip] = props.Tooltip,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:Lerp(0, scope:Lerp(1, 1.12, buttonStates.Spring), popSpring)
            },
            Glow = scope:SoftGlow({
                Size = UDim2.fromScale(2.2, 2.2),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageGradient = props.Gradient,
                ImageTransparency = scope:Computed(function(use)
                    return if use(props.State) == "Available" then 0.62 - use(props.Pulse) * 0.18 else 1
                end),
                ZIndex = -3
            }),
            Selected = scope:Computed(function(use, scope: typeof(scope))
                if not (use(props.Selected) or use(buttonStates.Hovering)) then
                    return nil
                end
                return scope:New "ImageLabel" {
                    Size = shape.SelectedSize,
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Image = shape.Selected,
                    ZIndex = -1
                }
            end),
            Art = shineParent:set(scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = shape.Base,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIGradient" {
                    Color = statusGradient,
                    Rotation = 45
                }
            }),
            Icon = scope:Icon_26px({
                Size = UDim2.fromOffset(40 * props.Scale, 40 * props.Scale),
                Position = UDim2.fromScale(0.5, shape.IconY),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Icon = scope:Computed(function(use)
                    return if use(props.State) == "Locked" then Images.Icons_26px.Locked else props.Icon
                end),
                ImageColor3 = scope:Computed(function(use)
                    const state = use(props.State)
                    return if state == "Owned" or state == "Available" then Colors.White else Colors.Gray
                end),
                ImageTransparency = scope:Computed(function(use)
                    const state = use(props.State)
                    return if state == "Disabled" then 0.45 elseif state == "Locked" then 0.2 else 0
                end),
                ZIndex = 10
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(props.State) == "Disabled" then
                    return scope:Icon_26px({
                        Size = UDim2.fromOffset(20, 20),
                        Position = UDim2.new(0.5, 0, 1, -shape.FooterInset),
                        AnchorPoint = Vector2.new(0.5, 1),
                        Icon = Images.Icons_26px.Blocked,
                        ImageGradient = Colors.Gradients.Red,
                        ZIndex = 20
                    })
                end
                return scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Position = UDim2.new(0.5, 0, 1, -shape.FooterInset),
                    AnchorPoint = Vector2.new(0.5, 1),
                    Text = `{use(props.Level)}/{props.MaxLevel}`,
                    TextColor3 = Colors.White,
                    TextSize = 14,
                    StrokeThickness = 1.5,
                    FontFace = LEVEL_FONT,
                    ZIndex = 20
                })
            end)
        }
    }))
end
