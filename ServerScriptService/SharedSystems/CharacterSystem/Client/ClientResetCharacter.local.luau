local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage:WaitForChild("Shared"))
local peek = Fusion.peek

local localPlayer = Players.LocalPlayer
local maid = Maid.new()

local disableStack = {}
local isEnabled = true
local updateThread: thread?

local function retrySetCore(enabled: boolean)
    local success
    repeat
        success = pcall(function()
            StarterGui:SetCore("ResetButtonCallback", enabled)
        end)
        task.wait()
    until success
end

local function update()
    local shouldEnable = next(disableStack) == nil
    if shouldEnable ~= isEnabled then
        if updateThread then
            pcall(task.cancel, updateThread)
            updateThread = nil
        end

        updateThread = task.spawn(function()
            isEnabled = shouldEnable
            retrySetCore(isEnabled)
            updateThread = nil
        end)
    end
end

local function disableReset()
    local id = HttpService:GenerateGUID()
    disableStack[id] = true
    update()

    return function()
        if disableStack[id] then
            disableStack[id] = nil
            update()
        end
    end
end

local function onCharacterDied()
    Shared.IsDead:set(true)
end

local function onCharacterAdded(character)
    local humanoid: Humanoid = character:WaitForChild("Humanoid")
    maid.DiedConnection = humanoid.Died:Connect(onCharacterDied)
    Shared.IsDead:set(false)
    Nodes.CLOSE_ALL_MENUS:FireSelf()
end

Nodes.DISABLE_RESET_CHARACTER:Connect(disableReset)
Shared.Scope:BindAction("DisableResetCharacter", disableReset)

localPlayer.CharacterAdded:Connect(onCharacterAdded)

-- Disable when in-game
local gameCleanup

Shared.Scope:Observer(Shared.IsInGame):onChange(function()
    local isInGame = peek(Shared.IsInGame)

    if isInGame and not gameCleanup then
        gameCleanup = disableReset()
    elseif not isInGame and gameCleanup then
        gameCleanup()
        gameCleanup = nil
    end
end)
