local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)

local activeDrops = {}
local updateThread

local function startUpdateThread()
    if updateThread then
        return
    end

    updateThread = task.spawn(function()
        while next(activeDrops) do
            for _, drop in activeDrops do
                drop:Update()
            end
            task.wait(1 / 20)
        end
        updateThread = nil
    end)
end

local function dropReward(dropId: string, pickupData: Types.GameRewardPickup, timeManager: TimeManager.Class)
    if activeDrops[dropId] then
        return
    end

    local dropModule = script:FindFirstChild(pickupData.DropType or "BaseDrop")
    local dropClass = require(dropModule)

    local drop = dropClass.new(dropId, pickupData, timeManager)
    activeDrops[dropId] = drop

    drop.Destroyed:Connect(function()
        activeDrops[dropId] = nil
    end)

    drop:Spawn()
    startUpdateThread()
end

local function clearReward(dropId: string)
    if activeDrops[dropId] then
        activeDrops[dropId]:Destroy()
    end
end

Nodes.GAME_REPLICA_LOADED:Connect(function(replica: ReplicaClient.Replica)
    local timeManager = TimeManager.new(replica.Data.Speed or 1)
    replica.Maid:Add(timeManager)

    replica:OnSet({ "Speed" }, function(newSpeed: number)
        timeManager:SetSpeed(newSpeed)
    end)
    replica:OnChange(function(action: string, path: { any }, parameter)
        if action ~= "Set" or not path or path[1] ~= "RewardPickups" then
            return
        end

        if #path == 1 then
            for dropId in activeDrops do
                clearReward(dropId)
            end
        elseif #path == 2 then
            local dropId = path[2]
            local pickupData: Types.GameRewardPickup? = parameter

            if pickupData then
                dropReward(dropId, pickupData, timeManager)
            else
                clearReward(dropId)
            end
        elseif #path == 3 then
            -- Property change
            local dropId = path[2]
            local key = path[3]
            local value = parameter

            local drop = activeDrops[dropId]
            if drop then
                drop[key] = value
            end
        end
    end)
end)
