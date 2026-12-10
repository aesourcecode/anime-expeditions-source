local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local DefaultFill = require(Package.Components.Labels.Title.Fill.Default)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DefaultFill = DefaultFill
}
type Properties = DefaultFill.Properties
local DefaultProperties: Properties = {
    CornerRadius = UDim.new(0, 4)
}

-- // Images (all exported on one shared canvas)
local IMAGES = {
    Border = "rbxassetid://89554543415484",
    Glitch = "rbxassetid://101695721696324",
    Smoke = "rbxassetid://72797246262545",
    Eyes = "rbxassetid://133980827630821"
}

-- // Layering, bottom to top. The background gradient is 10, and the title text always
-- draws above all of these
local ZINDEX = {
    Effects = 5, -- behind the background, so only the parts spilling outside the label show
    Shine = 15,
    Border = 17
}

-- // Shine colours, scrolled upward across the background
local SHINE_GRADIENT = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 12, 24)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 45, 65)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 12, 24))
})

-- // Canvas layout, measured on a 768x325 preview of the canvas. The border's solid edge
-- is drawn exactly on the label's edge, and everything is sized from the label's height
local CANVAS_SIZE = Vector2.new(768, 325)
local BORDER_EDGE = Rect.new(165, 103, 689, 220)
local BORDER_CAPS = NumberRange.new(200, 670) -- columns outside this range are the border's ends and never stretch
local EFFECT_SPLIT = 530 -- every effect layer has a gap here: the left half follows the label's left end, the right half its right end

-- // Effect animation: each returns (transparency, pixel offset) at a point in time
local MOTIONS: { [string]: (clock: number, seed: number) -> (number, Vector2) } = {
    Flicker = function(clock, seed)
        local noise = math.noise(clock * 6, seed + 0.5)
        local jitter = math.noise(clock * 6, seed + 0.5, 0.5)
        return math.clamp(noise * 0.8, 0, 0.4), Vector2.new(if math.abs(jitter) > 0.3 then math.sign(jitter) else 0, 0)
    end,
    Drift = function(clock, seed)
        return 0, Vector2.new(math.sin(clock * 0.8 + seed), math.sin(clock * 1.2 + seed) * 1.5)
    end,
    Pulse = function(clock, seed)
        return 0.35 * (0.5 + 0.5 * math.sin(clock * 2 + seed)), Vector2.zero
    end
}

-- drawn in this order (glitch at the back, eyes in front)
local EFFECTS = {
    { Image = IMAGES.Glitch, Motion = "Flicker" },
    { Image = IMAGES.Smoke, Motion = "Drift" },
    { Image = IMAGES.Eyes, Motion = "Pulse" }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- nil while the label isn't detailed, which keeps every effect still
    local osClock = scope:OsClock(1 / 25)
    local clock = scope:Computed(function(use)
        if use(props.Detailed) then
            return use(osClock) or 0
        end
        return nil
    end)

    -- Shows canvas columns fromX..toX unstretched, pinned so the border's edge on that
    -- side sits on the label's edge
    local function canvasPiece(
        image: string,
        fromX: number,
        toX: number,
        side: "Left" | "Right",
        zIndex: number,
        motion: string?
    )
        local pieceWidth = toX - fromX
        local edgeX = if side == "Right" then BORDER_EDGE.Max.X else BORDER_EDGE.Min.X
        local seed = if side == "Right" then 2.1 else 0

        local motionState = scope:Computed(function(use)
            local clock = use(clock)
            if not clock or not motion then
                return { Transparency = 0, Offset = Vector2.zero }
            end
            local transparency, offset = MOTIONS[motion](clock, seed)
            return { Transparency = transparency, Offset = offset }
        end)

        return scope:Frame({
            Size = UDim2.fromScale(pieceWidth / BORDER_EDGE.Height, CANVAS_SIZE.Y / BORDER_EDGE.Height),
            SizeConstraint = Enum.SizeConstraint.RelativeYY,
            Position = UDim2.fromScale(if side == "Right" then 1 else 0, 0),
            AnchorPoint = Vector2.new((edgeX - fromX) / pieceWidth, BORDER_EDGE.Min.Y / CANVAS_SIZE.Y),
            ClipsDescendants = true,
            ZIndex = zIndex,

            [Children] = scope:Image({
                Size = UDim2.fromScale(CANVAS_SIZE.X / pieceWidth, 1),
                Position = scope:Computed(function(use)
                    local offset = use(motionState).Offset
                    return UDim2.new(-fromX / pieceWidth, offset.X, 0, offset.Y)
                end),
                Image = image,
                ImageTransparency = scope:Computed(function(use)
                    return use(motionState).Transparency
                end),
                ScaleType = Enum.ScaleType.Stretch,
                ZIndex = zIndex
            })
        })
    end

    -- the border's middle columns, stretched across the whole label underneath the two
    -- unstretched ends
    local capsWidth = BORDER_CAPS.Max - BORDER_CAPS.Min
    local borderMiddle = scope:Frame({
        Size = UDim2.fromScale(1, CANVAS_SIZE.Y / BORDER_EDGE.Height),
        AnchorPoint = Vector2.new(0, BORDER_EDGE.Min.Y / CANVAS_SIZE.Y),
        ClipsDescendants = true,
        ZIndex = ZINDEX.Border,

        [Children] = scope:Image({
            Size = UDim2.fromScale(CANVAS_SIZE.X / capsWidth, 1),
            Position = UDim2.fromScale(-BORDER_CAPS.Min / capsWidth, 0),
            Image = IMAGES.Border,
            ScaleType = Enum.ScaleType.Stretch,
            ZIndex = ZINDEX.Border
        })
    })

    local effects = {}
    for _, effect in EFFECTS do
        table.insert(effects, canvasPiece(effect.Image, 0, EFFECT_SPLIT, "Left", ZINDEX.Effects, effect.Motion))
        table.insert(
            effects,
            canvasPiece(effect.Image, EFFECT_SPLIT, CANVAS_SIZE.X, "Right", ZINDEX.Effects, effect.Motion)
        )
    end

    return scope:DefaultFill(Utils.merge(props, {
        HideInnerStroke = true, -- the border image replaces it

        [Children] = {
            props[Children],

            Effects = effects,
            Shine = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.Detailed) then
                    return
                end

                return scope:Frame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0.75,
                    BackgroundColor3 = Colors.White,
                    ZIndex = ZINDEX.Shine,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:GradientShine({
                            Color = scope:ScrollingGradient({
                                ColorSequence = SHINE_GRADIENT
                            }),
                            Speed = 0.5,
                            Interval = 1,
                            Rotation = -90
                        })
                    }
                })
            end),
            BorderMiddle = borderMiddle,
            BorderLeft = canvasPiece(IMAGES.Border, 0, BORDER_CAPS.Min, "Left", ZINDEX.Border),
            BorderRight = canvasPiece(IMAGES.Border, BORDER_CAPS.Max, CANVAS_SIZE.X, "Right", ZINDEX.Border)
        }
    }))
end
