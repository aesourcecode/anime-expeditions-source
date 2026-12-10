local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventInfo = require(ReplicatedStorage.Shared.Information.Events.HalloweenDoors)

local DoorStand = {}

function DoorStand.PlaceCharacterAtDoor(character: Model, doorModel: Model): (BasePart?, boolean)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        return nil, false
    end

    local wasAnchored = root.Anchored
    root.Anchored = true
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.CFrame = EventInfo:GetDoorStandCFrame(doorModel)
    return root, wasAnchored
end

function DoorStand.HoldCharacterAtDoor(character: Model, doorModel: Model): (BasePart?, { Instance })
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        return nil, {}
    end

    local standCFrame = EventInfo:GetDoorStandCFrame(doorModel)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.CFrame = standCFrame

    local attachment = Instance.new("Attachment")
    attachment.Name = "HalloweenDoorStandAttachment"
    attachment.Parent = root

    local alignPosition = Instance.new("AlignPosition")
    alignPosition.Name = "HalloweenDoorAlignPosition"
    alignPosition.Mode = Enum.PositionAlignmentMode.OneAttachment
    alignPosition.Attachment0 = attachment
    alignPosition.Position = standCFrame.Position
    alignPosition.ApplyAtCenterOfMass = true
    alignPosition.RigidityEnabled = true
    alignPosition.Parent = root

    local alignOrientation = Instance.new("AlignOrientation")
    alignOrientation.Name = "HalloweenDoorAlignOrientation"
    alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    alignOrientation.Attachment0 = attachment
    alignOrientation.CFrame = standCFrame
    alignOrientation.RigidityEnabled = true
    alignOrientation.Parent = root

    return root, { attachment, alignPosition, alignOrientation }
end

function DoorStand.ClearStandHold(standHold: { Instance }?)
    if not standHold then
        return
    end
    for _, instance in standHold do
        if instance.Parent then
            instance:Destroy()
        end
    end
end

return DoorStand
