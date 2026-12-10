local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local UnitCosmeticMounts = require(ReplicatedStorage.Shared.UnitCosmeticMounts)
local localPlayer = game:GetService("Players").LocalPlayer
local Actions = require(FusionPackage.Actions)
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    MountWheelPrompt = require(FusionPackage.Components.Prompts.MountWheel)
}

local scope = scoped(Fusion, State, Components)
local preferredInput = scope:PreferredInput()
local currentPromptScope

local function cosmeticMountSelected(): boolean
    if localPlayer:GetAttribute("CosmeticMountUnitId") then
        return true
    end
    local data = peek(Dependencies.PlayerData)
    local cosmeticData = data and data.CosmeticData
    local units = (Dependencies.UnitData and peek(Dependencies.UnitData)) or (data and data.UnitData)
    local unit = cosmeticData and units and units[cosmeticData.Model]
    unit = unit and peek(unit)
    return unit ~= nil and UnitCosmeticMounts.Get(unit.Asset) ~= nil
end

local function toggleMountWheel()
    if cosmeticMountSelected() then
        if currentPromptScope then
            currentPromptScope:doCleanup()
            currentPromptScope = nil
        end
        Actions.SendWarning("Remove your Model cosmetic to use another mount.")
        return
    end
    if Nodes.IS_RIDING_MOUNT:InvokeSelf() then
        Nodes.MOUNT_REQUEST_DISMOUNT:FireServer()
    else
        if currentPromptScope then
            currentPromptScope:doCleanup()
            currentPromptScope = nil
        else
            currentPromptScope = scope:MountWheelPrompt({
                OnSelect = function(slotIndex: number)
                    if cosmeticMountSelected() then
                        Actions.SendWarning("Remove your Model cosmetic to use another mount.")
                        return
                    end
                    Nodes.MOUNT_REQUEST_RIDE:FireServer(slotIndex)
                end
            })
            table.insert(currentPromptScope, function()
                currentPromptScope = nil
            end)
        end
    end
end
scope:BindAction("ToggleMountWheel", toggleMountWheel)
Nodes.BIND_INPUT_BEGAN:InvokeSelf("ToggleMountWheel", toggleMountWheel)

scope:BindAction("EquipMount", function(...)
    Nodes.MOUNT_EQUIP:FireServer(...)
end)
scope:BindAction("UnequipMount", function(...)
    Nodes.MOUNT_UNEQUIP:FireServer(...)
end)
scope:BindAction("UnequipMountFromSlotIndex", function(...)
    Nodes.MOUNT_UNEQUIP_FROM_SLOT_INDEX:FireServer(...)
end)

-- Add TopBar button/dropdown
scope
    :Observer(scope:Computed(function(use, scope: typeof(scope))
        if use(preferredInput) == Enum.PreferredInput.Touch then
            table.insert(scope, Actions.AddTopBarDropdownAction("ToggleMountWheel", Actions.ToggleMountWheel))
        end
    end))
    :onChange(function() end)
