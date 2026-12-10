-- Alucard's guns (AlucardKit.GunModeOptions) in a V above the unit view, as in the
-- mockup: the first option on the left, mirrored so its muzzle points left, the second on
-- the right. Both are cut off at the panel's top edge, so their grips sit behind it. The
-- picked gun is drawn on top with a silhouette in its Gradient dropped behind it, down
-- and outwards. Each half of the V is that gun's button; hovering lifts and grows its
-- gun, pressing shrinks it
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    ButtonBase = require(Package.Components.Base.Button)
}

type Properties = Frame.Properties & {
    Selected: Fusion.UsedAs<string?>,
    Options: { {} },
    OnSelect: (optionName: string) -> (),
    GetOptionTooltip: (option: {}, isSelected: Fusion.UsedAs<boolean>) -> any
}

-- Both guns share one silhouette facing right, so one solid white image, tinted by the
-- option's Gradient, shadows either
local SHADOW_IMAGE = "rbxassetid://127093429171848"
local IMAGE_SIZE = 1080

local SLOT_HEIGHT = 96 -- space taken in the unit view's top row; about how far the guns rise above the panel
local PANEL_GAP = 24 -- GameUnitView's top row sits this far above the panel; the guns are cut off there
local CLIP_HEIGHT = 400
local GUN_SIZE = UDim2.fromOffset(270, 270)
local GUN_OFFSET = 124 -- each gun's centre from the middle of the V
local V_SHIFT = 8 -- the V's middle, right of the panel's middle (as in the mockup)
local GUN_RISE = 14 -- each gun's centre above the panel's top edge
local UNSELECTED_COLOR = Color3.fromRGB(170, 170, 170) -- tints the gun that isn't picked
local SHADOW_OFFSET = 5 -- how far the picked gun's shadow drops down and outwards
local HOVER_RISE = 8
local HOVER_SCALE = 1.06
local PRESS_SCALE = 0.95

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- A plain Frame, not a Block: the guns are placed by position, outside any layout
    return scope:Frame({
        Size = UDim2.new(1, 0, 0, SLOT_HEIGHT),

        [Children] = {
            -- Its bottom edge is the panel's top edge
            Clip = scope:Frame({
                Size = UDim2.new(1, 0, 0, CLIP_HEIGHT),
                Position = UDim2.new(0.5, 0, 1, PANEL_GAP),
                AnchorPoint = Vector2.new(0.5, 1),
                ClipsDescendants = true,

                [Children] = scope:ForPairs(props.Options, function(use, scope: typeof(scope), index: number, option)
                    -- Left gun mirrored so the muzzles point outwards
                    local isLeft = index % 2 == 1
                    local side = if isLeft then -1 else 1
                    local isSelected = scope:Computed(function(use)
                        return use(props.Selected) == option.Name
                    end)

                    -- Styling
                    local button = scope:Value()
                    local buttonStates = scope:ButtonStates(button)
                    local selectionSpring = scope:Spring(
                        scope:Computed(function(use)
                            return if use(isSelected) then 1 else 0
                        end),
                        25
                    )
                    local gunScale = scope:Spring(
                        scope:Computed(function(use)
                            if use(buttonStates.Pressing) then
                                return PRESS_SCALE
                            end
                            return if use(buttonStates.Hovering) then HOVER_SCALE else 1
                        end),
                        30,
                        0.6
                    )

                    return index,
                        scope:Frame({
                            Size = UDim2.fromScale(0.5, 1),
                            Position = UDim2.fromScale(if isLeft then 0 else 0.5, 0),
                            ZIndex = scope:Switch(isSelected)({
                                [true] = 2,
                                Default = 1
                            }),

                            [Children] = {
                                -- Only the visible part, so it doesn't cover the meters
                                -- and timers above
                                button:set(scope:ButtonBase({
                                    Size = UDim2.new(1, 0, 0, SLOT_HEIGHT + PANEL_GAP),
                                    Position = UDim2.fromScale(0, 1),
                                    AnchorPoint = Vector2.yAxis,
                                    DisableScaling = true,

                                    [Keys.Tooltip] = props.GetOptionTooltip(option, isSelected),
                                    -- To the right: the panel is on the left of the
                                    -- screen, and above it a larger UI scale pushes the
                                    -- tooltip off the top
                                    [Keys.TooltipPosition] = Vector2.new(1, 0.5),

                                    [OnEvent("Activated")] = function()
                                        props.OnSelect(option.Name)
                                    end
                                })),
                                Gun = scope:Frame({
                                    Size = GUN_SIZE,
                                    Position = scope:Lerp(
                                        UDim2.new(if isLeft then 1 else 0, V_SHIFT + side * GUN_OFFSET, 1, -GUN_RISE),
                                        UDim2.new(
                                            if isLeft then 1 else 0,
                                            V_SHIFT + side * GUN_OFFSET,
                                            1,
                                            -GUN_RISE - HOVER_RISE
                                        ),
                                        buttonStates.HoverSpring
                                    ),
                                    AnchorPoint = Vector2.new(0.5, 0.5),

                                    [Children] = {
                                        scope:New "UIScale" {
                                            Scale = gunScale
                                        },
                                        Shadow = scope:Image({
                                            Size = UDim2.fromScale(1, 1),
                                            Position = scope:Lerp(
                                                UDim2.new(),
                                                UDim2.fromOffset(side * SHADOW_OFFSET, SHADOW_OFFSET),
                                                selectionSpring
                                            ),
                                            Image = SHADOW_IMAGE,
                                            ImageWidth = IMAGE_SIZE,
                                            ImageHeight = IMAGE_SIZE,
                                            MirrorXAxis = isLeft,
                                            ImageTransparency = scope:Lerp(1, 0, selectionSpring),
                                            ImageGradient = Colors.Gradients[option.Gradient or ""]
                                                or Colors.Gradients.Grey
                                        }),
                                        Image = scope:Image({
                                            Size = UDim2.fromScale(1, 1),
                                            Image = option.Image,
                                            ImageWidth = IMAGE_SIZE,
                                            ImageHeight = IMAGE_SIZE,
                                            MirrorXAxis = isLeft,
                                            ImageColor3 = scope:Lerp(UNSELECTED_COLOR, Colors.White, selectionSpring),
                                            ZIndex = 2
                                        })
                                    }
                                })
                            }
                        })
                end)
            })
        }
    })
end
