local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local VFXMaid = require(Shared:WaitForChild("VFXMaid"))
local TimeManager = require(Shared:WaitForChild("TimeManager"))
local Utils = require(Shared:WaitForChild("Utils"))

local AssetLoader = require(Shared:WaitForChild("AssetLoader"))

Nodes.ATTACK_PLAYER:Connect(function(character: Model, target: Model, unitName: string, skillName: string)
    if character:GetAttribute("Attacking") then
        return
    end
    local skillModule = AssetLoader:GetVFXAsset(unitName, skillName)
    if not skillModule then
        return
    end
    skillModule = require(skillModule)

    local newTimeManager = TimeManager.new()
    local newMaid = VFXMaid.new()
    local oldCFrame = character.HumanoidRootPart.CFrame
    local characterCFrame = character.HumanoidRootPart.CFrame
    local targetCFrame = target.HumanoidRootPart.CFrame

    local characterPos = characterCFrame.Position
    local targetPos = targetCFrame.Position

    if game.Players.LocalPlayer.Character == character then
        newMaid:GiveTask(Utils:DisableMovement())
    end

    character:SetAttribute("Attacking", true)
    newMaid:GiveTask(function()
        character:SetAttribute("Attacking", nil)
    end)

    newMaid:GiveTask(function()
        character.HumanoidRootPart.CFrame = oldCFrame
    end)

    character.HumanoidRootPart.CFrame = CFrame.lookAt(
        Vector3.new(characterPos.X, characterPos.Y, characterPos.Z),
        Vector3.new(targetPos.X, characterPos.Y, targetPos.Z)
    )

    skillModule:Start(character, {
        UnitCFrame = character.HumanoidRootPart.CFrame,
        TargetCFrame = targetCFrame,
        VFXMaid = newMaid,
        TimeManager = newTimeManager
    })

    task.wait(2)
    newMaid:Destroy()
    newMaid = nil
end)
