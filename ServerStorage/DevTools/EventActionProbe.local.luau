-- Studio-only client probe for Scenarios.HalloweenEvent. Inert in ServerStorage.DevTools;
-- the scenario clones it into Ricky's PlayerGui during a playtest. It calls the game's
-- own FusionPackage Actions (the ones the event page buttons call), which an execute_luau
-- probe can't reach because it has its own module cache.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TESTING_PLACE_ID = 130969270913495
local OWNER_USER_ID = 1148018991
local ALLOWED_ACTIONS = {
    PromptEventStages = true,
    PromptEventShop = true,
    CancelMatchmaking = true,
    PartySetQueueData = true,
    ToggleMenu = true,
    SelectPage = true,
    PromptEventQuests = true,
    -- Bound by MountSoulForge: the same callback the forge cards call.
    SoulFurnace_Forge = true,
    ViewShop = true,
    -- Bound by ClientGameRequests: the same callback gamemode buttons call, e.g. the
    -- Trick team toggle.
    SendGameRequest = true,
    -- Unit view buttons (GameUnitView and its button components), for the tutorial match
    -- lessons.
    ViewUnitPassives = true,
    PromptTargetingDropdown = true,
    UnitManagerChangeTargetType = true,
    UnitManagerToggleAutoUpgrade = true,
    -- Bound by ClientGuiController: what a cutscene calls around its playback.
    HideGui = true,
    ShowGui = true,
    -- Bound by ClientTutorialLobby: the glowing menu button's action.
    ReopenTutorialMenu = true
}

if not RunService:IsStudio() or game.PlaceId ~= TESTING_PLACE_ID or Players.LocalPlayer.UserId ~= OWNER_USER_ID then
    return
end

local Actions = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Actions")) :: any
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes")) :: any

local invoke = Instance.new("BindableFunction")
invoke.Name = "Invoke"
invoke.OnInvoke = function(actionName: string, ...: any): boolean
    -- Selects a placed unit the way clicking it does, which opens its unit view.
    if actionName == "SelectUnit" then
        local model = Nodes.GET_UNIT_MODEL_FROM_ID:InvokeSelf(...)
        assert(model, "unit model not found")
        Nodes.SELECT_INSTANCE:FireSelf(model)
        return true
    end
    assert(ALLOWED_ACTIONS[actionName], `action {actionName} isn't allowed`)
    task.spawn(Actions[actionName], ...)
    return true
end
invoke.Parent = script
