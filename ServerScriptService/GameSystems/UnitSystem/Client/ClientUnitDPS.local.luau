local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local scoped = Fusion.scoped
local peek = Fusion.peek

local AVERAGE_TIME = 5
local POLL_INTERVAL = 0.25

-- Share one poll loop and retain only damage sampled within the rolling window.
local dpsStates = {} -- [replica] = state

task.spawn(function()
    while true do
        task.wait(POLL_INTERVAL)
        local now = os.clock()

        for replica, state in dpsStates do
            local replicaData = replica.Data
            local totalDamage = replicaData and replicaData.TotalDamage or 0
            local newDamage = math.max(totalDamage - state.LastTotalDamage, 0)

            state.LastTotalDamage = totalDamage
            if newDamage > 0 then
                state.Tail += 1
                state.Samples[state.Tail] = { Time = now, Damage = newDamage }
                state.RecentDamage += newDamage
            end

            while state.Head <= state.Tail do
                local sample = state.Samples[state.Head]
                if now - sample.Time < AVERAGE_TIME then
                    break
                end
                state.RecentDamage -= sample.Damage
                state.Samples[state.Head] = nil
                state.Head += 1
            end

            if state.Head > state.Tail then
                state.Head, state.Tail = 1, 0
                state.RecentDamage = 0
            end

            state.Output:set(state.RecentDamage / AVERAGE_TIME)
        end
    end
end)

ReplicaClient.OnNew("GameUnit", function(replica: ReplicaClient.Replica)
    local scope = scoped(Fusion)
    local output = scope:Value(0)

    dpsStates[replica] = {
        Output = output,
        LastTotalDamage = replica.Data.TotalDamage or 0,
        RecentDamage = 0,
        Samples = {},
        Head = 1,
        Tail = 0
    }

    local values = peek(Dependencies.GameUnitDPS)
    local gameUnitId = tostring(replica.Id)
    values[gameUnitId] = output
    Dependencies.GameUnitDPS:set(values)

    replica.Maid:Add(function()
        dpsStates[replica] = nil
        values[gameUnitId] = nil
        Dependencies.GameUnitDPS:set(values)
        scope:doCleanup()
    end)
end)
