-- Place this Script inside the Model you want to rotate
local model = script.Parent
local rotationSpeed = -0.03 -- degrees per frame (positive = clockwise, negative = counterclockwise)

-- Get the primary part of the model
if not model.PrimaryPart then
    -- Set a PrimaryPart if not already set
    model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart")
end

-- Rotate loop
while task.wait() do
    model:SetPrimaryPartCFrame(model.PrimaryPart.CFrame * CFrame.Angles(0, math.rad(rotationSpeed), 0))
end
