local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    CameraOffset: CFrame?,

    FillColor: Color3?,
    FillTransparency: number?,

    OutlineColor: Color3?,
    OutlineTransparency: number?
}

local camera = workspace.CurrentCamera

return function(scope: Fusion.Scope, props: Properties): Model
    local scope = innerScope(scope, Fusion, State, Components)

    local cameraOffset = props.CameraOffset or CFrame.new(0, 0, -5)
    local fillColor = props.HighlightColor or Color3.new()
    local fillTransparency = props.FillTransparency or 0.6
    local outlineColor = props.OutlineColor or Color3.new()
    local outlineTransparency = props.OutlineTransparency or 1
    local cameraCFrame = scope:PropertyOf(camera, "CFrame")

    local backgroundModel = scope:New "Model" {
        Parent = camera,

        [Children] = {
            BackgroundPart = scope:New "Part" {
                CFrame = scope:Computed(function(use, scope: typeof(scope))
                    local cameraCFrame = use(cameraCFrame) or CFrame.identity
                    return CFrame.lookAt((cameraCFrame * cameraOffset).Position, cameraCFrame.Position)
                end),
                Transparency = 0.99,
                CanCollide = false,
                CastShadow = false,
                Size = Vector3.new(1000, 1000, 1)
            },
            Humanoid = scope:New "Humanoid" {}
        }
    }
    local highlight = scope:New "Highlight" {
        DepthMode = Enum.HighlightDepthMode.Occluded,
        Adornee = backgroundModel,
        FillColor = fillColor,
        FillTransparency = fillTransparency,
        OutlineColor = outlineColor,
        OutlineTransparency = outlineTransparency,
        Parent = backgroundModel
    }

    local DoF = scope:New "DepthOfFieldEffect" {
        InFocusRadius = 3,
        Parent = camera
    }

    return backgroundModel
end
