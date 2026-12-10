local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
const UnitDialogueChildren = require("./UnitDialogueChildren")
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Background = require(Package.Components.Prompts.Styling.Background),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    TweenedGraphemes = require(Package.Components.Processors.String.TweenedGraphemes)
}

export type Mode = "Timed" | "Action" | "Continue"
export type Side = "Right" | "Left"
export type Properties = {
    Unit: Fusion.UsedAs<string?>,
    Name: Fusion.UsedAs<string?>?,
    Text: Fusion.UsedAs<string>,
    Mode: Fusion.UsedAs<Mode>?,
    Progress: Fusion.UsedAs<number>?,
    ContinueText: Fusion.UsedAs<string>?,
    OnContinue: (() -> ())?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    -- The bottom corner the unit stands in.
    Side: Fusion.UsedAs<Side>?,
    -- Drops the card to the screen edge, under an open menu's buttons.
    Lowered: Fusion.UsedAs<boolean>?,
    -- Puts a narrower card above the unit instead of beside it, so the pair fits in the
    -- gap beside a menu.
    Stacked: Fusion.UsedAs<boolean>?,
    Scale: Fusion.UsedAs<number>?,
    Margin: Vector2?,
    ZIndex: Fusion.UsedAs<number>?
}

const CARD_WIDTH = 400
const CARD_BOTTOM = 72
const CARD_BOTTOM_LOWERED = 12
const STACKED_WIDTH = 260
const STACKED_BOTTOM = 300
const MODEL_SIZE = Vector2.new(260, 340)
const MODEL_BLEED = 24
const MODEL_OVERLAP = 12
const TAIL = 30
const BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)

-- A unit that pops up in a bottom corner and speaks through a tutorial prompt card. Only
-- the Continue button takes clicks; everything else lets them through.
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local margin = props.Margin or Vector2.new(24, 0)
    local scale = props.Scale or scope:DeviceScale()
    local mode = scope:Fallback(props.Mode, "Timed")
    local side = scope:Fallback(props.Side, "Right")
    local isLeft = scope:Computed(function(use)
        return use(side) == "Left"
    end)
    local isStacked = scope:Computed(function(use)
        return use(props.Stacked) == true
    end)
    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.Yellow)
    local unitStates = scope:UnitProcessor({
        Asset = props.Unit
    })
    local name = scope:Fallback(props.Name, unitStates.Name, "???")

    local intro = scope:Intro(10)
    scope:Observer(props.Unit):onChange(function()
        intro:setPosition(0)
    end)
    local textIntro = scope:Intro(14)
    scope:Observer(props.Text):onChange(function()
        textIntro:setPosition(0)
    end)
    local visibleGraphemes = scope:TweenedGraphemes({
        Text = props.Text
    })

    local card = scope:StyledBlock({
        Name = "Card",
        Size = scope:Computed(function(use)
            return UDim2.fromOffset(if use(isStacked) then STACKED_WIDTH else CARD_WIDTH, 0)
        end),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = scope:Computed(function(use)
            local slide = (1 - use(intro)) * 24
            if use(isStacked) then
                return UDim2.new(if use(isLeft) then 0 else 1, 0, 1, -STACKED_BOTTOM + slide)
            end
            local inset = MODEL_SIZE.X - MODEL_BLEED - MODEL_OVERLAP
            local bottom = if use(props.Lowered) then CARD_BOTTOM_LOWERED else CARD_BOTTOM
            if use(isLeft) then
                return UDim2.new(0, inset - slide, 1, -bottom)
            end
            return UDim2.new(1, -inset + slide, 1, -bottom)
        end),
        AnchorPoint = scope:Computed(function(use)
            return if use(isLeft) then Vector2.new(0, 1) else Vector2.new(1, 1)
        end),
        Interactable = scope:Computed(function(use)
            return use(mode) == "Continue"
        end),

        Content = {
            Header = scope:PromptHeader({
                Text = name,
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
                        RichText = true,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        TextTransparency = scope:Lerp(1, 0, textIntro),
                        MaxVisibleGraphemes = visibleGraphemes,

                        -- Only the half outside the card is drawn; it is black like the
                        -- card's outer stroke, so it joins without a seam.
                        [Children] = scope:New "CanvasGroup" {
                            Name = "Tail",
                            Visible = scope:Not(isStacked),
                            Size = UDim2.fromOffset(TAIL, TAIL * 1.5),
                            Position = scope:Computed(function(use)
                                return if use(isLeft) then UDim2.new(0, -20, 0.5, 0) else UDim2.new(1, 20, 0.5, 0)
                            end),
                            AnchorPoint = scope:Computed(function(use)
                                return if use(isLeft) then Vector2.new(1, 0.5) else Vector2.new(0, 0.5)
                            end),
                            BackgroundTransparency = 1,

                            [Children] = scope:New "Frame" {
                                Size = UDim2.fromOffset(TAIL, TAIL),
                                Position = scope:Computed(function(use)
                                    return if use(isLeft) then UDim2.fromScale(1, 0.5) else UDim2.fromScale(0, 0.5)
                                end),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Rotation = 45,
                                BackgroundColor3 = Colors.Black,
                                BorderSizePixel = 0
                            }
                        }
                    })
                }
            }),
            Timer = scope:Computed(UnitDialogueChildren.timer(mode, props, gradient)),
            Footer = scope:Computed(UnitDialogueChildren.footer(mode, props))
        },
        Styling = {
            scope:Background({})
        },
        [Children] = scope:New "UIScale" {
            Scale = scope:Lerp(0.92, 1, intro)
        }
    })

    -- Points down at the unit's head from the bottom of a stacked card. Only the lower
    -- half is drawn.
    local stackedTail = scope:New "CanvasGroup" {
        Name = "StackedTail",
        Visible = isStacked,
        Size = UDim2.fromOffset(TAIL * 1.5, TAIL),
        Position = scope:Computed(function(use)
            local offset = MODEL_SIZE.X / 2 - MODEL_BLEED
            return if use(isLeft)
                then UDim2.new(0, offset, 1, -STACKED_BOTTOM)
                else UDim2.new(1, -offset, 1, -STACKED_BOTTOM)
        end),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        GroupTransparency = scope:Lerp(1, 0, intro),

        [Children] = scope:New "Frame" {
            Size = UDim2.fromOffset(TAIL, TAIL),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = 45,
            BackgroundColor3 = Colors.Black,
            BorderSizePixel = 0
        }
    }

    local model = scope:ModelDisplay({
        Name = "Unit",
        Size = UDim2.fromOffset(MODEL_SIZE.X, MODEL_SIZE.Y),
        Position = scope:Computed(function(use)
            local rise = (1 - use(intro)) * 80
            return if use(isLeft) then UDim2.new(0, -MODEL_BLEED, 1, rise) else UDim2.new(1, MODEL_BLEED, 1, rise)
        end),
        AnchorPoint = scope:Computed(function(use)
            return if use(isLeft) then Vector2.new(0, 1) else Vector2.new(1, 1)
        end),
        Model = unitStates.Model,
        ModelOffset = unitStates.ViewportOffset,
        CameraOffset = Vector3.new(0, 1, 0),
        CameraRotation = scope:Computed(function(use)
            return if use(isLeft) then -0.3 else 0.3
        end),
        CameraDistance = 10,
        ImageTransparency = scope:Lerp(1, 0, intro),
        ShadowTransparency = scope:Lerp(1, 0, intro),
        Interactable = false
    })

    return scope:New "Frame" {
        Name = "UnitDialogue",
        Size = UDim2.fromOffset(CARD_WIDTH + MODEL_SIZE.X - MODEL_OVERLAP, MODEL_SIZE.Y),
        Position = scope:Computed(function(use)
            local scale = use(scale)
            if use(isLeft) then
                return UDim2.new(0, margin.X * scale, 1, -margin.Y * scale)
            end
            return UDim2.new(1, -margin.X * scale, 1, -margin.Y * scale)
        end),
        AnchorPoint = scope:Computed(function(use)
            return if use(isLeft) then Vector2.new(0, 1) else Vector2.new(1, 1)
        end),
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            scope:New "UIScale" {
                Scale = scale
            },
            model,
            card,
            stackedTail
        }
    }
end
