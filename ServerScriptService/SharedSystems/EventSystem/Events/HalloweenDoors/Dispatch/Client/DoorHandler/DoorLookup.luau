local Workspace = game:GetService("Workspace")

local DoorLookup = {}

function DoorLookup.FindDoor(doorName: string): Model?
    local folder = Workspace:FindFirstChild("HalloweenDoors")
    if not folder then
        return nil
    end

    local door = folder:FindFirstChild(doorName)
    if door and door:IsA("Model") then
        return door
    end

    return nil
end

function DoorLookup.GetDoorAnimations(doorModel: Model): Folder?
    local animations = doorModel:FindFirstChild("Animations")
    if animations and animations:IsA("Folder") then
        return animations
    end
    return nil
end

function DoorLookup.GetDoorName(doorModel: Model): string
    local doorName = doorModel:GetAttribute("DoorName")
    if typeof(doorName) == "string" then
        return doorName
    end
    return doorModel.Name
end

function DoorLookup.FindDoorPromptPart(doorModel: Model): Instance?
    return doorModel:FindFirstChild("PromptPart", true)
end

function DoorLookup.FindDoorPrompt(doorModel: Model): ProximityPrompt?
    local promptPart = DoorLookup.FindDoorPromptPart(doorModel)
    if not promptPart then
        return nil
    end

    local prompt = promptPart:FindFirstChildOfClass("ProximityPrompt")
    if prompt and prompt:IsA("ProximityPrompt") then
        return prompt
    end
    return nil
end

return DoorLookup
