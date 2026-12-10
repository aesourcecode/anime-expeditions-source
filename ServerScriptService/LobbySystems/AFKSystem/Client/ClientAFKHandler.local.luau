local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(ReplicatedStorage.FusionPackage.Shared)
local Utils = require(ReplicatedStorage.FusionPackage.Utils)
local peek = Fusion.peek

const TELEPORT_TIMER = 16 * 60
const WARN_TIMER = 12 * 60
const CHECK_INTERVAL = 30

const WARN_GAMEMODES = {
    Infinite = true,
    Sandbox = true
}

local lastInput = os.clock()

UserInputService.InputChanged:Connect(function()
    lastInput = os.clock()
end)

UserInputService.InputBegan:Connect(function()
    lastInput = os.clock()
end)

local function isAFKChamberTimerDisabled(): boolean
    return peek(Shared.AutoPlayEnabled) == true
end

while true do
    task.wait(CHECK_INTERVAL)

    local now = os.clock()
    if isAFKChamberTimerDisabled() then
        lastInput = now
        continue
    end

    local afkTime = now - lastInput

    if afkTime > TELEPORT_TIMER then
        Nodes.REQUEST_AFK:FireServer()
        break
    elseif afkTime > WARN_TIMER then
        local currentGamemode = peek(Shared.GameStates.Gamemode)
        local shouldWarn = WARN_GAMEMODES[currentGamemode]

        if shouldWarn then
            local timeLeft = math.ceil((TELEPORT_TIMER - afkTime) / CHECK_INTERVAL) * CHECK_INTERVAL
            local formattedTime = Utils.formatTime(timeLeft, 2, "Short")
            Nodes.CLIENT_WARN:FireSelf(`Teleporting to AFK Chamber in {formattedTime} for being idle!`, 5)
        end
    end
end
