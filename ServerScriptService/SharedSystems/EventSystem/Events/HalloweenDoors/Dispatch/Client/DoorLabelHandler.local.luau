-- Door overhead label subtext, local to each player: "Knock for rewards!" when ready, a
-- countdown while on cooldown. The server sets up the label in
-- HalloweenDoors.AddDoorLabel; attributes set here don't replicate.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies")) :: any
local EventInfo = require(ReplicatedStorage.Shared.Information.Events.HalloweenDoors) :: any
local Fusion = require("@packages/Fusion") :: any
local Utils = require(ReplicatedStorage.Shared.Utils) :: any
local peek = Fusion.peek

const UPDATE_INTERVAL = 0.25

-- Same math as the server's GetDoorCooldownRemaining, from this player's replicated
-- EventData
local function GetDoorCooldownRemaining(doorName: string): number
    local playerData = peek(Dependencies.PlayerData) or {}
    local eventData = playerData.EventData and playerData.EventData[EventInfo.DataKey] or {}
    local treatCooldowns = eventData.TreatCooldown
    local trickCooldowns = eventData.TrickCooldown
    local treatOpenedAt = if typeof(treatCooldowns) == "table" then treatCooldowns[doorName] or 0 else 0
    local trickOpenedAt = if typeof(trickCooldowns) == "table" then trickCooldowns[doorName] or 0 else 0
    local treatDuration = EventInfo.TreatCooldownDuration or 60
    local trickDuration = EventInfo.TrickCooldownDuration or 60 * 10
    local now = Workspace:GetServerTimeNow()
    return math.max(0, treatOpenedAt + treatDuration - now, trickOpenedAt + trickDuration - now)
end

local function UpdateDoorLabel(doorModel: Model)
    local label = EventInfo.DoorLabel
    if not label or not doorModel:HasTag("NPCOverhead") then
        return
    end

    local remaining = math.ceil(GetDoorCooldownRemaining(doorModel.Name))
    if remaining > 0 then
        doorModel:SetAttribute("SubText", string.format(label.CooldownText, Utils:ConvertSecondsToString(remaining)))
        doorModel:SetAttribute("SubIcon", label.CooldownIcon)
        doorModel:SetAttribute("SubGradient", label.CooldownGradient)
    else
        doorModel:SetAttribute("SubText", label.SubText)
        doorModel:SetAttribute("SubIcon", label.SubIcon)
        doorModel:SetAttribute("SubGradient", label.SubGradient)
    end
end

while true do
    local folder = Workspace:FindFirstChild("HalloweenDoors")
    if folder then
        for _, doorModel in folder:GetChildren() do
            if doorModel:IsA("Model") then
                UpdateDoorLabel(doorModel)
            end
        end
    end
    task.wait(UPDATE_INTERVAL)
end
