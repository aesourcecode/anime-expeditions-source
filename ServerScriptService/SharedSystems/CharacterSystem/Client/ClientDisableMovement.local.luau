local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local PlayerModule = require(Players.LocalPlayer.PlayerScripts:WaitForChild("PlayerModule"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(FusionPackage:WaitForChild("Shared"))

local disableStack = {}
local isEnabled = true
local restoreShiftLock

local function toggleControls(enabled: boolean, inputBindings: { string }?)
    local controls = PlayerModule:GetControls()
    if enabled then
        controls:Enable()
    else
        controls:Disable()
    end

    Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(
        enabled,
        inputBindings or { "Sprint", "Dash", "ToggleShiftLock", "InteractPrompt" }
    )

    if enabled and restoreShiftLock ~= nil then
        Nodes.TOGGLE_SHIFTLOCK:InvokeSelf(restoreShiftLock)
        restoreShiftLock = nil
    elseif not enabled and restoreShiftLock == nil then
        restoreShiftLock = Nodes.GET_SHIFTLOCK_STATE:InvokeSelf()
        Nodes.TOGGLE_SHIFTLOCK:InvokeSelf(false)
    end
end

local function update(inputBindings: { string }?)
    local shouldEnable = next(disableStack) == nil
    if shouldEnable ~= isEnabled then
        isEnabled = shouldEnable
        toggleControls(shouldEnable, inputBindings)
    end
end

local function disableMovement(inputBindings: { string }?)
    local id = HttpService:GenerateGUID()
    disableStack[id] = true
    update(inputBindings)

    return function()
        if disableStack[id] then
            disableStack[id] = nil
            update(inputBindings)
        end
    end
end

Nodes.DISABLE_CHARACTER_MOVEMENT:Connect(disableMovement)
Shared.Scope:BindAction("DisableCharacterMovement", disableMovement)
