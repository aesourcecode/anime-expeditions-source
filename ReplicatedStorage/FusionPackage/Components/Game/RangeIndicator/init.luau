local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    Range: Fusion.UsedAs<number>,
    GroundCFrame: Fusion.UsedAs<CFrame>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Parent: Fusion.UsedAs<Model>,
    [any]: any
}

local function getGroundPosition(parent): CFrame?
    if not parent then
        return
    end

    local cframe = parent:GetPivot()
    local position = cframe.Position
    return Vector3.new(position.X, position.Y, position.Z)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local parent = props.Parent
    local extentsSize = scope:Fallback(
        scope:AttributeOf(parent, "BoundingBoxSize"),
        scope:Computed(function(use, scope: typeof(scope))
            local parent = use(parent)
            if parent then
                return parent:GetExtentsSize()
            end
        end)
    )
    -- Direct size, no spring: animating a welded part's Size resizes physics + render
    -- geometry every frame while the spring settles (profiled as updateGeometry churn on
    -- hover). The intro tween on the inner frame already provides the grow-in animation.
    local size = scope:Computed(function(use, scope: typeof(scope))
        local range = use(props.Range) or 1
        return Vector3.new(range * 2, 1, range * 2)
    end)

    -- Styling
    local intro = scope:Intro(15, 0.65)
    local osClock = scope:OsClock(false)
    local gradient = scope:Fallback(
        props.Gradient,
        scope:Output(ColorSequence.new, scope:Fallback(props.Color, Colors.IndicatorBlue))
    )

    local part = scope:Computed(function(use, scope: typeof(scope))
        local parent = use(parent)
        local groundPosition = scope:Output(getGroundPosition, parent)

        local part = scope:New "Part" {
            Size = size,
            CFrame = scope:Fallback(props.GroundCFrame, scope:Output(CFrame.new, groundPosition), CFrame.identity),
            Transparency = 1,
            CanCollide = false,
            CanTouch = false,
            CanQuery = false,
            Anchored = props.GroundCFrame ~= nil,
            Parent = workspace,

            [Children] = scope:New "SurfaceGui" {
                -- 100 px/stud gave a range-20 unit a ~4000px canvas that the rotating
                -- stroke forced to redraw every frame (GPU::GuiScene dominated hover
                -- captures). The soft ring reads fine at 25.
                PixelsPerStud = 25,
                AlwaysOnTop = false,
                LightInfluence = 0,
                Brightness = 10,
                ResetOnSpawn = false,
                ZOffset = 1,
                Face = Enum.NormalId.Top,

                [Children] = scope:New "Frame" {
                    Size = scope:Lerp(UDim2.fromScale(0.75, 0.75), UDim2.fromScale(1, 1), intro),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        Fill = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = scope:Lerp(1, 0.95, intro),

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = UDim.new(1, 0)
                                },
                                scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 45
                                }
                            }
                        },
                        Stroke = scope:New "ImageLabel" {
                            Size = UDim2.fromScale(1, 1),
                            -- Quantized to 20 Hz: every distinct Rotation value forces
                            -- the whole SurfaceGui canvas to re-render. Rotation =
                            -- scope:Computed(function(use, scope: typeof(scope)) local
                            -- osClock = use(osClock) return math.floor(osClock * 20) / 20 *
                            -- -20 end),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://110452170014092",
                            ImageTransparency = scope:Lerp(1, 0.25, intro),

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = UDim.new(1, 0)
                                },
                                scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 45
                                }
                            }
                        }
                    }
                }
            }
        }
        if props.GroundCFrame == nil then
            local weld = scope:New "Weld" {
                Part0 = part,
                Part1 = scope:PropertyOf(parent, "PrimaryPart"),
                C0 = scope:Computed(function(use, scope: typeof(scope))
                    local extentsSize = use(extentsSize) or Vector3.zero
                    local osClock = use(osClock) or 0
                    return CFrame.new(0, extentsSize.Y / 2, 0) * CFrame.fromOrientation(0, math.pi * osClock / 20, 0)
                end),
                Parent = part
            }
        end
        return part
    end)

    -- Force Load
    scope:Observer(part):onChange(function() end)

    return part
end
