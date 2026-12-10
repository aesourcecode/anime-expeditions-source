local RunService = game:GetService("RunService")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local TargetBounds = require(script.Parent.Parent.Tutorial.TargetBounds)

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Background = require(Package.Components.Prompts.Styling.Background),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    DarkTag = require(Package.Components.Labels.DarkTag)
}

export type Side = "Top" | "Bottom" | "Left" | "Right"
export type Properties = {
    Target: Fusion.UsedAs<GuiObject?>,
    Title: Fusion.UsedAs<string?>,
    Icon: Fusion.UsedAs<string?>,
    Text: Fusion.UsedAs<string>,
    Side: Fusion.UsedAs<Side?>,
    ContinueText: Fusion.UsedAs<string?>,
    OnContinue: (() -> ())?,
    Step: Fusion.UsedAs<number?>,
    StepCount: Fusion.UsedAs<number?>,
    Gradient: Fusion.UsedAs<ColorSequence?>,
    Width: number?,
    ZIndex: Fusion.UsedAs<number?>
}

const GAP = 36
const MARGIN = 16
const ARROW_SIZE = 56
const OPPOSITE: { [Side]: Side } = { Top = "Bottom", Bottom = "Top", Left = "Right", Right = "Left" }
const ARROW_ROTATION = { Top = 0, Bottom = 180, Left = -90, Right = 90 }
const BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
const COUNT_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)

local function getPosition(side: Side, r: TargetBounds.Bounds, card: Vector2): (number, number)
    if side == "Top" then
        return r.X + r.W / 2 - card.X / 2, r.Y - GAP - card.Y
    elseif side == "Bottom" then
        return r.X + r.W / 2 - card.X / 2, r.Y + r.H + GAP
    elseif side == "Left" then
        return r.X - GAP - card.X, r.Y + r.H / 2 - card.Y / 2
    end
    return r.X + r.W + GAP, r.Y + r.H / 2 - card.Y / 2
end

local function fits(side: string, x: number, y: number, card: Vector2, host: Vector2): boolean
    if side == "Top" then
        return y >= MARGIN
    elseif side == "Bottom" then
        return y + card.Y <= host.Y - MARGIN
    elseif side == "Left" then
        return x >= MARGIN
    end
    return x + card.X <= host.X - MARGIN
end

-- One-idea tutorial card in the game's prompt window style, placed beside its target.
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local host = scope:Value(nil :: GuiObject?)
    local bounds, hostSize = TargetBounds(scope, host, props.Target, 8)
    local cardSize = scope:Value(Vector2.zero)
    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.Yellow)
    local hasContinue = scope:IsValid(props.ContinueText, "string")
    local hasSteps = scope:Computed(function(use)
        return (use(props.StepCount) or 0) > 1
    end)

    local intro = scope:Intro(14)
    local osClock = scope:OsClock(false)

    table.insert(
        scope,
        scope
            :Observer(scope:Computed(function(use)
                return use(props.Text)
            end))
            :onChange(function()
                intro:setPosition(0)
            end)
    )

    local placement = scope:Computed(function(use): { X: number, Y: number, Side: Side | "None", Arrow: number }
        local r = use(bounds)
        local size = use(cardSize)
        local area = use(hostSize)
        if not r.Valid then
            return { X = (area.X - size.X) / 2, Y = area.Y * 0.18, Side = "None", Arrow = 0.5 }
        end

        local side: Side = use(props.Side) or "Top"
        local x, y = getPosition(side, r, size)
        if not fits(side, x, y, size, area) then
            local flipped = OPPOSITE[side]
            local fx, fy = getPosition(flipped, r, size)
            if fits(flipped, fx, fy, size, area) then
                side, x, y = flipped, fx, fy
            end
        end
        x = math.clamp(x, MARGIN, math.max(MARGIN, area.X - size.X - MARGIN))
        y = math.clamp(y, MARGIN, math.max(MARGIN, area.Y - size.Y - MARGIN))

        local arrow = if side == "Top" or side == "Bottom"
            then (r.X + r.W / 2 - x) / math.max(size.X, 1)
            else (r.Y + r.H / 2 - y) / math.max(size.Y, 1)
        return { X = x, Y = y, Side = side, Arrow = math.clamp(arrow, 0.12, 0.88) }
    end)

    local function arrowImage(size: number, color: Color3, zIndex: number, tinted: boolean)
        return scope:New "ImageLabel" {
            Size = UDim2.fromOffset(size, size),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = Images.Icons_26px.DownArrow,
            ImageColor3 = color,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = zIndex,

            [Children] = if tinted
                then scope:New "UIGradient" {
                    Color = gradient,
                    Rotation = 90
                }
                else nil
        }
    end

    local cardFrame = scope:StyledBlock({
        Name = "Card",
        Size = UDim2.fromOffset(props.Width or 480, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = scope:Computed(function(use)
            local p = use(placement)
            local slide = (1 - use(intro)) * 16
            local offset = if p.Side == "Top"
                then Vector2.new(0, -slide)
                elseif p.Side == "Bottom" then Vector2.new(0, slide)
                elseif p.Side == "Left" then Vector2.new(-slide, 0)
                elseif p.Side == "Right" then Vector2.new(slide, 0)
                else Vector2.new(0, slide)
            return UDim2.fromOffset(p.X + offset.X, p.Y + offset.Y)
        end),

        Content = {
            Header = scope:PromptHeader({
                Text = scope:Fallback(props.Title, "Tutorial"),
                Icon = props.Icon,
                Gradient = gradient
            }),
            Body = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 20),
                        PaddingRight = UDim.new(0, 20)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = props.Text,
                        TextSize = 22,
                        FontFace = BODY_FONT,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Center
                    })
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope)): Instance?
                if not use(hasContinue) then
                    return nil
                end
                return scope:PromptFooter({
                    Content = scope:PrimaryButton({
                        Name = "Continue",
                        Size = UDim2.fromOffset(0, 56),
                        Position = UDim2.new(),
                        AnchorPoint = Vector2.zero,
                        Color = Colors.Green,
                        Text = props.ContinueText,
                        TextSize = 22,

                        [OnEvent("Activated")] = function()
                            if props.OnContinue then
                                props.OnContinue()
                            end
                        end
                    })
                })
            end)
        },
        Styling = {
            scope:Background({})
        },
        Overlay = {
            Steps = scope:Computed(function(use, scope: typeof(scope)): Instance?
                if not use(hasSteps) then
                    return nil
                end
                return scope:DarkTag({
                    Position = UDim2.new(1, -12, 0, 13),
                    AnchorPoint = Vector2.new(1, 0),
                    Text = `{use(props.Step) or 1} / {use(props.StepCount)}`,
                    TextSize = 18,
                    FontFace = COUNT_FONT
                })
            end),
            Arrow = scope:New "Frame" {
                Visible = scope:Computed(function(use)
                    return use(placement).Side ~= "None"
                end),
                Size = UDim2.fromOffset(ARROW_SIZE, ARROW_SIZE),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = scope:Computed(function(use)
                    local p = use(placement)
                    local reach = GAP / 2 + 2 + math.sin(use(osClock) * 6) * 4
                    if p.Side == "Top" then
                        return UDim2.new(p.Arrow, 0, 1, reach)
                    elseif p.Side == "Bottom" then
                        return UDim2.new(p.Arrow, 0, 0, -reach)
                    elseif p.Side == "Left" then
                        return UDim2.new(1, reach, p.Arrow, 0)
                    end
                    return UDim2.new(0, -reach, p.Arrow, 0)
                end),
                Rotation = scope:Computed(function(use)
                    return ARROW_ROTATION[use(placement).Side] or 0
                end),
                BackgroundTransparency = 1,

                [Children] = {
                    Outline = arrowImage(ARROW_SIZE + 10, Colors.Black, 1, false),
                    Fill = arrowImage(ARROW_SIZE, Colors.White, 2, true)
                }
            }
        },
        [Children] = scope:New "UIScale" {
            Scale = scope:DeviceScale()
        }
    })

    table.insert(
        scope,
        RunService.RenderStepped:Connect(function()
            local hostFrame = peek(host)
            local area = peek(hostSize)
            if not hostFrame or area.X <= 0 then
                return
            end
            local size = cardFrame.AbsoluteSize / (hostFrame.AbsoluteSize.X / area.X)
            if (size - peek(cardSize)).Magnitude > 0.5 then
                cardSize:set(size)
            end
        end)
    )

    return host:set(scope:New "Frame" {
        Name = "TutorialPrompt",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = cardFrame
    })
end
