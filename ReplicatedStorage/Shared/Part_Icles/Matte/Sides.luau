--[[
    Matte/Sides  -  the other side of a Matte's shape.

    A Glass part shows the field only on the faces that look at the camera: a DoubleSided
    mesh draws its back faces as ordinary faint glass, which shows nothing (measured in
    Studio, 2026-10-12). A part whose CFrame is a mirror image (determinant -1) is drawn
    with its faces turned inside out, so a twin of the shape mirrored along one of its own
    axes shows what the shape cannot. The twin is the shape's other side only where the mesh
    is the same on both sides of that axis (a ring, a tube, a dome, a flat blade); any other
    mesh shows its mirror image from behind.

      Sides.CHOICES                    what a Matte's Back Faces may be
      Sides.axis(choice, size) -> "X" | "Y" | "Z" | nil
          Auto mirrors a flat shape along its thin axis and any other along X
      Sides.wanted(part) -> boolean    a DoubleSided MeshPart
      Sides.twin(shape, axis) -> twin, mirror
          the mirrored twin of a shape's Glass twin (a CLONE without children, not parented)
          and the frame that mirrors: the twin stands at the shape's frame times it

    Cross-file: Matte/Twins makes the mirrored twin beside a shape's own, keeps both on their
    part and destroys both.
]]

local Sides = {}

-- Repeated in TypeDataMatte.BACK_FACES (TypeRegistry has no requires) and in the panel's
-- dropdown.
Sides.CHOICES = { "Auto", "Off", "X", "Y", "Z" }

local MIRRORS = {
    X = CFrame.new(0, 0, 0, -1, 0, 0, 0, 1, 0, 0, 0, 1),
    Y = CFrame.new(0, 0, 0, 1, 0, 0, 0, -1, 0, 0, 0, 1),
    Z = CFrame.new(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, -1)
}
-- A shape is flat when its thinnest side is at most this share of its longest.
local FLAT = 0.1

function Sides.axis(choice, size)
    if MIRRORS[choice] then
        return choice
    end
    if choice ~= "Auto" then
        return nil
    end
    local longest = math.max(size.X, size.Y, size.Z)
    local thinnest, axis = size.X, "X"
    if size.Y < thinnest then
        thinnest, axis = size.Y, "Y"
    end
    if size.Z < thinnest then
        thinnest, axis = size.Z, "Z"
    end
    if thinnest <= longest * FLAT then
        return axis
    end
    return "X"
end

function Sides.wanted(part)
    return part:IsA("MeshPart") and part.DoubleSided
end

function Sides.twin(shape, axis)
    local mirror = MIRRORS[axis]
    local twin = Instance.fromExisting(shape)
    twin.Name = "OtherSide"
    twin.Archivable = false
    twin.DoubleSided = false
    twin.CFrame = shape.CFrame * mirror
    return twin, mirror
end

return Sides
