local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke)
}

export type Properties = {
    Position: Vector3
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)

    -- Reuse the native range-ring artwork on a non-physical surface. Drawing the tutorial
    -- hint on top prevents terrain and sloped ground from clipping it.
    return scope:New "Part" {
        Name = "FirstMatchGuidePlacementMarker",
        Anchored = true,
        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        CastShadow = false,
        Size = Vector3.new(3.5, 0.05, 3.5),
        Transparency = 1,
        CFrame = CFrame.new(props.Position + Vector3.new(0, 0.25, 0)),
        Parent = workspace.CurrentCamera,

        [Children] = scope:New "SurfaceGui" {
            Name = "PlacementRing",
            Face = Enum.NormalId.Top,
            AlwaysOnTop = true,
            LightInfluence = 0,
            SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
            CanvasSize = Vector2.new(256, 256),
            ResetOnSpawn = false,
            Active = false,

            [Children] = {
                Outline = scope:Stroke({
                    Color = Colors.LightYellow,
                    Thickness = 10,
                    Inset = 10,
                    CornerRadius = UDim.new(1, 0),
                    ZIndex = 3
                }),
                Fill = scope:New "Frame" {
                    Size = UDim2.fromScale(0.88, 0.88),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Colors.LightYellow,
                    BackgroundTransparency = 0.82,
                    BorderSizePixel = 0,

                    [Children] = scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    }
                },
                Ring = scope:New "ImageLabel" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Image = "rbxassetid://110452170014092",
                    ImageColor3 = Colors.LightYellow,
                    ImageTransparency = 0.05,
                    ZIndex = 2
                }
            }
        }
    }
end
