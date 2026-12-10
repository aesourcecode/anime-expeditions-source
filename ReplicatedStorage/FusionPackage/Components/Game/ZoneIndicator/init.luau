local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke)
}

type Properties = {
    Name: Fusion.UsedAs<string>?,
    CFrame: Fusion.UsedAs<CFrame>?,
    Size: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<Color3>?,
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
    local size = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            local range = use(props.Size) or 1
            return Vector3.new(range * 2, 1, range * 2)
        end),
        25,
        0.75
    )

    -- Styling
    local intro = scope:Intro(15, 0.65)
    local color = scope:Fallback(props.Color, Colors.IndicatorBlue)

    local part = scope:Computed(function(use, scope: typeof(scope))
        return scope:New "Part" {
            Size = size,
            CFrame = props.CFrame,
            Transparency = 1,
            Massless = true,
            CanCollide = false,
            CanTouch = false,
            CanQuery = false,
            Anchored = true,
            Parent = workspace,

            [Children] = scope:New "SurfaceGui" {
                PixelsPerStud = 100,
                AlwaysOnTop = false,
                LightInfluence = 0,
                Brightness = 10,
                ResetOnSpawn = false,
                ZOffset = scope:Computed(function(use, scope: typeof(scope))
                    local size = use(props.Size) or 1
                    return 0.9 - (size / 100)
                end),
                Face = Enum.NormalId.Top,

                [Children] = scope:New "ImageLabel" {
                    Size = scope:Lerp(UDim2.fromScale(0.75, 0.75), UDim2.fromScale(1, 1), intro),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Image = "rbxassetid://111660178640893",
                    ImageTransparency = scope:Lerp(1, 0.9, intro),
                    ImageColor3 = Colors.Black,
                    ScaleType = Enum.ScaleType.Tile,
                    TileSize = UDim2.fromOffset(80, 80),

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = UDim.new(1, 0)
                        },
                        Fill = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = scope:Lerp(1, 0.9, intro),
                            BackgroundColor3 = color,

                            [Children] = scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            }
                        },
                        Stroke = scope:Stroke({
                            Thickness = 24,
                            Inset = 24,
                            Color = color,
                            Transparency = 0.9,
                            CornerRadius = UDim.new(1, 0)
                        })
                    }
                }
            }
        }
    end)

    -- Force Load
    scope:Observer(part):onChange(function() end)

    return part
end
