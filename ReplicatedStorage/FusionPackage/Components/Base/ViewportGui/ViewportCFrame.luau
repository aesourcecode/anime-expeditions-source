local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    Position: Fusion.UsedAs<Vector2>,
    Offset: Fusion.UsedAs<CFrame>?,
    ViewportOffset: Fusion.UsedAs<CFrame>?,
    CameraOffset: Fusion.UsedAs<CFrame>?,
    CameraOffsetIsCameraCFrame: Fusion.UsedAs<boolean>?,
    CameraFOV: Fusion.UsedAs<number>?,
    Distance: Fusion.UsedAs<number>?,
    ReverseCameraFacing: Fusion.UsedAs<boolean>?
}

local camera = assert(workspace.CurrentCamera, "CurrentCamera is unavailable")
local REVERSE_CAMERA_FACING = CFrame.fromOrientation(0, math.pi, 0)

local function applyRuntimeOffsetAroundViewport(
    viewportPivot: CFrame,
    displayCFrame: CFrame,
    runtimeOffset: CFrame
): CFrame
    local displayRelativeToViewport = viewportPivot:ToObjectSpace(displayCFrame)
    local finalPosition = displayRelativeToViewport.Position + runtimeOffset.Position
    local finalRotation = runtimeOffset.Rotation * displayRelativeToViewport.Rotation

    return viewportPivot * CFrame.new(finalPosition) * finalRotation
end

local function reprojectAuthoredDisplayPosition(
    rayOrigin: Vector3,
    rayDirection: Vector3,
    cameraLook: Vector3,
    denominator: number,
    placementPosition: Vector3,
    cameraAlignedDisplayPosition: Vector3
): (Vector3, Vector3)
    local authoredTranslation = cameraAlignedDisplayPosition - placementPosition
    local authoredDepthOffset = authoredTranslation:Dot(cameraLook)
    local authoredPlanarOffset = authoredTranslation - cameraLook * authoredDepthOffset
    local displayDepth = (cameraAlignedDisplayPosition - rayOrigin):Dot(cameraLook)
    local distanceAlongRay = displayDepth / denominator
    local viewportPivotPosition = rayOrigin + rayDirection * distanceAlongRay
    local displayPosition = viewportPivotPosition + authoredPlanarOffset

    return displayPosition, viewportPivotPosition
end

local function uiToWorldCFrame(
    cameraCFrame: CFrame,
    distance: number,
    screenPosition: Vector2,
    runtimeOffset: CFrame,
    viewportOffset: CFrame,
    cameraOffset: CFrame,
    reverseCameraFacing: boolean
): CFrame
    local ray = camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
    local rayOrigin = ray.Origin
    local rayDirection = ray.Direction.Unit
    local cameraLook = cameraCFrame.LookVector
    local cameraUp = cameraCFrame.UpVector
    local denominator = rayDirection:Dot(cameraLook)

    if math.abs(denominator) < 1e-6 then
        denominator = if denominator >= 0 then 1e-6 else -1e-6
    end

    local placementPosition = rayOrigin + rayDirection * (distance / denominator)
    local cameraInverse = cameraOffset:Inverse()
    local originalFocus = CFrame.lookAt(placementPosition, placementPosition + cameraLook, cameraUp)
    local modelPosition = (originalFocus * cameraInverse).Position
    local viewportFacingRotation = CFrame.lookAt(placementPosition, rayOrigin, cameraUp).Rotation
    local cameraAlignedFacingRotation =
        CFrame.lookAt(placementPosition, placementPosition - cameraLook, cameraUp).Rotation
    local cameraAlignedDisplayCFrame = CFrame.new(modelPosition)
        * cameraAlignedFacingRotation
        * cameraInverse.Rotation
        * viewportOffset
    local reverseRotation = if reverseCameraFacing then REVERSE_CAMERA_FACING else CFrame.identity
    local displayRotation = (viewportFacingRotation * reverseRotation * cameraInverse.Rotation * viewportOffset).Rotation

    local displayPosition, viewportPivotPosition = reprojectAuthoredDisplayPosition(
        rayOrigin,
        rayDirection,
        cameraLook,
        denominator,
        placementPosition,
        cameraAlignedDisplayCFrame.Position
    )

    local displayCFrame = CFrame.new(displayPosition) * displayRotation
    local viewportPivot = CFrame.new(viewportPivotPosition) * viewportFacingRotation

    return applyRuntimeOffsetAroundViewport(viewportPivot, displayCFrame, runtimeOffset)
end

local function convertViewportCameraOffsetForFov(
    offset: CFrame,
    authoredFovDegrees: number,
    currentFovDegrees: number
): CFrame
    local authoredScale = math.tan(math.rad(authoredFovDegrees) * 0.5)
    local currentScale = math.tan(math.rad(currentFovDegrees) * 0.5)

    if math.abs(currentScale) < 1e-6 then
        return offset
    end

    local depthScale = authoredScale / currentScale
    local cameraInverse = offset:Inverse()
    local cameraLocalModelPosition = cameraInverse.Position

    -- X/Y determine the authored screen position and remain unchanged. Only camera-local
    -- depth changes to compensate for the workspace FOV.
    local convertedCameraInverse = CFrame.new(
        cameraLocalModelPosition.X,
        cameraLocalModelPosition.Y,
        cameraLocalModelPosition.Z * depthScale
    ) * cameraInverse.Rotation

    return convertedCameraInverse:Inverse()
end

local function reverseViewportOffsetDepth(offset: CFrame): CFrame
    local position = offset.Position

    return CFrame.new(position.X, position.Y, -position.Z) * offset.Rotation
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local distance = props.Distance or 1
    local cameraCFrameState = scope:PropertyOf(camera, "CFrame")
    local fieldOfViewState = scope:PropertyOf(camera, "FieldOfView")
    local viewportSizeState = scope:PropertyOf(camera, "ViewportSize")

    return scope:Computed(function(use, scope: typeof(scope))
        local currentCameraCFrame = use(cameraCFrameState)
        local currentFieldOfView = use(fieldOfViewState)
        local _currentViewportSize = use(viewportSizeState)
        local currentDistance = use(distance) or 1
        local screenPosition = use(props.Position) or Vector2.zero

        local runtimeOffset = CFrame.identity
        if props.Offset ~= nil then
            runtimeOffset = use(props.Offset) or CFrame.identity
        end

        local viewportOffset = CFrame.identity
        if props.ViewportOffset ~= nil then
            viewportOffset = reverseViewportOffsetDepth(use(props.ViewportOffset) or CFrame.identity)
        end

        local rawCameraOffset = CFrame.identity
        if props.CameraOffset ~= nil then
            rawCameraOffset = use(props.CameraOffset) or CFrame.identity
        end

        local authoredFieldOfView = 32
        if props.CameraFOV ~= nil then
            authoredFieldOfView = use(props.CameraFOV) or 32
        end

        local reverseCameraFacing = props.ReverseCameraFacing ~= nil and use(props.ReverseCameraFacing) == true
        local cameraOffset = convertViewportCameraOffsetForFov(rawCameraOffset, authoredFieldOfView, currentFieldOfView)

        return uiToWorldCFrame(
            currentCameraCFrame,
            currentDistance,
            screenPosition,
            runtimeOffset,
            viewportOffset,
            cameraOffset,
            reverseCameraFacing
        )
    end)
end
