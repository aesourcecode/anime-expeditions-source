-- 5.0 Creator Spotlight (Duckiez): rubber ducks hidden in a "RubberDuckies" folder (parts
-- or models named 1-5) inside each eligible map model. MapClass:LoadRubberDuckies swaps
-- the markers for the RubberDucky mesh before MapLoaded fires. Pickup is the Interactable
-- "Pick Up" prompt (no line of sight needed), so invisible map geometry can't block it.
-- Found ducks are saved per map in EventData.CreatorSpotlight.Duckiez[MapName] and stay
-- found. The client hides ducks the player already found; the server re-checks everything
-- on pickup.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information) :: any
local Maid = require("@packages/Maid") :: any
local Nodes = require(ReplicatedStorage.Nodes) :: any
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses) :: any

const EVENT_NAME = "CreatorSpotlight"
const FOLDER_NAME = "RubberDuckies"
const RANGE_LEEWAY = 6

local function getConfig(): any
    return Information.Events[EVENT_NAME].Duckiez
end

local function isEventActive(): boolean
    return Nodes.EVENT_IS_ACTIVE:InvokeSelf(EVENT_NAME) == true
end

local function isEligibleGame(gameClass: any): boolean
    local config = getConfig()
    return config ~= nil and table.find(config.Gamemodes, gameClass:GetGamemode()) ~= nil
end

local function getFound(playerClass: any, mapName: string): { string }
    return playerClass:Get({ "EventData", EVENT_NAME, "Duckiez", mapName }) or {}
end

local function getTotal(playerClass: any): number
    local total = 0
    for _, found in playerClass:Get({ "EventData", EVENT_NAME, "Duckiez" }) or {} do
        total += #found
    end
    return total
end

local function getPosition(duck: Instance): Vector3?
    if duck:IsA("BasePart") then
        return duck.Position
    elseif duck:IsA("Model") then
        return duck:GetPivot().Position
    end
    return nil
end

-- Records a pickup. Returns the new total and how many are found on this map, or nil if
-- the pickup isn't valid.
local function collectDuck(gameClass: any, player: Player, duck: Instance, folder: Instance): (number?, number?)
    local config = getConfig()
    local gamePlayer = gameClass:GetGamePlayer(player)
    local playerClass = gamePlayer and gamePlayer.PlayerClass or PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("Duckiez", 0.5) then
        return nil
    end
    if duck.Parent ~= folder or not isEventActive() then
        return nil
    end
    local duckId = duck.Name
    local index = tonumber(duckId)
    if not index or index < 1 or index > config.PerMap or index % 1 ~= 0 then
        return nil
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
    local position = getPosition(duck)
    if not root or not position or (root.Position - position).Magnitude > config.PickupRange + RANGE_LEEWAY then
        return nil
    end

    local mapName = gameClass:GetParameters().MapName
    local found = table.clone(getFound(playerClass, mapName))
    if table.find(found, duckId) then
        return nil
    end
    table.insert(found, duckId)
    playerClass:ReconcileSet({ "EventData", EVENT_NAME, "Duckiez", mapName }, found)

    local total = getTotal(playerClass)
    playerClass:IncrementQuestObjective("CollectDuckiez", 1, { Total = total })
    return total, #found
end

local function setupMap(gameClass: any)
    gameClass.Maid.Duckiez = nil
    if not isEligibleGame(gameClass) or not isEventActive() then
        return
    end
    local map = gameClass.MapClass:GetMap()
    local folder = map and map:FindFirstChild(FOLDER_NAME)
    if not folder then
        return
    end

    local config = getConfig()
    local mapName = gameClass:GetParameters().MapName
    local maid = Maid.new()
    gameClass.Maid.Duckiez = maid

    -- Ducks actually placed on this map, so the map progress toast can reach its end
    local mapTotal = 0
    for _, duck in folder:GetChildren() do
        if getPosition(duck) == nil then
            continue
        end
        mapTotal += 1
        duck:SetAttribute("MaxActivationDistance", config.PickupRange)
        duck:SetAttribute("ActionText", "Pick Up")
        duck:SetAttribute("DuckiezMap", mapName)
        duck:AddTag("Interactable")
        duck:AddTag("Duckiez")

        maid:GiveTask(function()
            if duck.Parent then
                duck:RemoveTag("Interactable")
                duck:RemoveTag("Duckiez")
            end
        end)
    end

    maid:GiveTask(Nodes.INTERACTABLE_TRIGGERED:Connect(function(player: Player, duck: unknown)
        if typeof(duck) ~= "Instance" or duck.Parent ~= folder then
            return
        end
        local total, mapFound = collectDuck(gameClass, player, duck, folder)
        if total then
            Nodes.DUCKIEZ_FOUND:FireClient(player, duck, total, mapFound, math.min(mapTotal, config.PerMap))
        end
    end))
end

local function hookGame(gameClass: any)
    setupMap(gameClass)
    gameClass.Maid:GiveTask(gameClass.MapClass.MapLoaded:Connect(function()
        setupMap(gameClass)
    end))
end

Nodes.GAME_STARTED:Connect(hookGame)

for _, gameClass in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
    task.spawn(hookGame, gameClass)
end

-- Test access for ServerStorage.DevTools.Scenarios.Duckiez (Studio only).
Nodes.DUCKIEZ_SETUP_MAP:IgnoreClient()
Nodes.DUCKIEZ_SETUP_MAP:Connect(setupMap)
