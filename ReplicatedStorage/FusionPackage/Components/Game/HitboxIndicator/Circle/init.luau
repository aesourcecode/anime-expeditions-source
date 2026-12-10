local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local _DURATION = 1.5

local Components = {
    CircleHitbox = require(script.Hitbox)
}

type Properties = {
    Size: Fusion.UsedAs<number>?,
    Range: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Parent: Fusion.UsedAs<Model>,
    Target: Fusion.UsedAs<Model?>,
    TargetPosition: Fusion.UsedAs<Vector3>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Color = Colors.IndicatorBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local intro = scope:Intro(15, 0.65)
    local isActive = true

    local gradient = scope:Fallback(
        props.Gradient,
        scope:Output(ColorSequence.new, scope:Fallback(props.Color, Colors.IndicatorBlue))
    )
    local color = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    local attachmentA = scope:New "Attachment" {
        Parent = workspace
    }
    local attachmentB = scope:New "Attachment" {
        Parent = workspace
    }

    local beam = scope:New "Beam" {
        Brightness = 5,
        Color = scope:Output(ColorSequence.new, color),
        LightEmission = scope:Computed(function(use)
            return if use(color) == Color3.new() then 0 else 1
        end),
        LightInfluence = 0,
        Texture = "rbxassetid://105725722715441",
        TextureLength = 2.5,
        TextureMode = Enum.TextureMode.Stretch,
        TextureSpeed = -0.8,
        Parent = workspace,

        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.1, 1),
            NumberSequenceKeypoint.new(0.2, 0),
            NumberSequenceKeypoint.new(0.7, 0),
            NumberSequenceKeypoint.new(0.9, 1),
            NumberSequenceKeypoint.new(1, 1)
        }),
        ZOffset = 1,

        Attachment0 = attachmentB,
        Attachment1 = attachmentA,
        CurveSize0 = scope:Lerp(12, 6, intro),
        CurveSize1 = 6,
        FaceCamera = false,
        Segments = 32,
        Width0 = scope:Lerp(0.25, 0.5, intro),
        Width1 = scope:Lerp(1, 2, intro)
    }
    local circle = scope:CircleHitbox(Utils.merge(props, {
        Parent = workspace
    }))

    table.insert(scope, function()
        isActive = false
    end)
    table.insert(
        scope,
        RunService.RenderStepped:Connect(function(dt: number)
            if not isActive then
                return
            end
            local parent = peek(props.Parent)
            local targetPosition = peek(props.TargetPosition)
            if typeof(parent) ~= "Instance" or not parent:IsA("Model") then
                return
            end
            if not targetPosition then
                return
            end

            local parentCFrame = parent:GetPivot()
            local parentPosition = parentCFrame.Position
            local parentRotation = CFrame.lookAt(parentPosition, targetPosition)
            local targetRotation = CFrame.lookAt(targetPosition, parentPosition)
            attachmentA.CFrame = parentRotation * CFrame.Angles(0, 0, -math.pi / 2) + Vector3.new(0, -0.5, 0)
            attachmentB.CFrame = targetRotation * CFrame.Angles(0, 0, math.pi / 2)
            circle.Position = targetPosition
        end)
    )

    return beam
end
