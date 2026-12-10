local function getCameraCFrame(
    targetCF: CFrame,
    cameraOffset: CFrame,
    fovDeg: number,
    viewport: Vector2,
    fractionX: number
): CFrame
    local camCF = targetCF * cameraOffset

    local pos = camCF.Position
    local right = camCF.RightVector
    local look = camCF.LookVector

    local aspect = viewport.X / math.max(1, viewport.Y)
    local vFov = math.rad(fovDeg)
    local hFov = 2 * math.atan(math.tan(vFov * 0.5) * aspect)
    local theta = (2 * fractionX - 1) * (hFov * 0.5)

    local toT = targetCF.Position - pos
    local Z = toT:Dot(look)
    if Z <= 1e-3 then
        return camCF
    end

    local currentD = toT:Dot(right)
    local desiredD = Z * math.tan(theta)
    local slide = currentD - desiredD

    return targetCF * cameraOffset * CFrame.new(slide, 0, 0)
end

return getCameraCFrame
