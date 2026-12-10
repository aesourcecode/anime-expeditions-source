-- Studio-only client probe for Scenarios.AlucardGunModes. Inert in
-- ServerStorage.DevTools; the scenario clones it into Ricky's PlayerGui during a
-- playtest. It selects a game unit and picks its modes through the game's own
-- Nodes/FusionPackage (the calls a click and the GameModes buttons make), which an
-- execute_luau probe can't reach.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TESTING_PLACE_ID = 130969270913495
local OWNER_USER_ID = 1148018991

if not RunService:IsStudio() or game.PlaceId ~= TESTING_PLACE_ID or Players.LocalPlayer.UserId ~= OWNER_USER_ID then
    return
end

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes")) :: any
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions")) :: any
local Dependencies = require(FusionPackage:WaitForChild("Dependencies")) :: any
local Fusion = require("@packages/Fusion") :: any
local peek = Fusion.peek

local function findUnitModel(gameUnitId: string): Instance?
    for model, data in peek(Dependencies.GameUnits) or {} do
        local data = peek(data)
        if typeof(model) == "Instance" and type(data) == "table" and data.ID == gameUnitId then
            return model
        end
    end
    return nil
end

-- Gun images on screen, by asset id, and whether any are visible
local function countImages(ids: { string }): { [string]: number }
    local counts = {}
    for _, id in ids do
        counts[id] = 0
    end
    for _, descendant in Players.LocalPlayer.PlayerGui:GetDescendants() do
        if descendant:IsA("ImageLabel") and counts[descendant.Image] and descendant.Visible then
            counts[descendant.Image] += 1
        end
    end
    return counts
end

local invoke = Instance.new("BindableFunction")
invoke.Name = "Invoke"
invoke.OnInvoke = function(action: string, ...: any): any
    if action == "Select" then
        local gameUnitId = ...
        local model = findUnitModel(gameUnitId)
        assert(model, `no unit model for {gameUnitId}`)
        Nodes.SELECTED_INSTANCE:Set(model)
        return model:GetFullName()
    elseif action == "SetUnitMode" then
        local modeName, optionName = ...
        task.spawn(Actions.SetUnitMode, modeName, optionName)
        return true
    elseif action == "State" then
        local ids = ...
        local selected = peek(Dependencies.SelectedInstance)
        local data = selected and peek((peek(Dependencies.GameUnits) or {})[selected])
        return {
            Selected = if selected then selected:GetFullName() else nil,
            Modes = if type(data) == "table" then data.Modes else nil,
            Images = countImages(ids or {})
        }
    end
    error(`unknown action {action}`)
end
invoke.Parent = script
