local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")
local ClientData = require(Package.ClientData)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Metrics = require(script.Parent.Metrics)
local peek = Fusion.peek

-- Constructed only while the menu is open. Reads the existing replicas and rolling DPS
-- cache; never subscribes to another remote or per-hit signal.
return function(scope: Fusion.Scope)
    local keys = ClientData.Units:Keys(scope)
    local rows = scope:Value({})
    local active = true
    local pollThread
    local localPlayer = Players.LocalPlayer

    local function refresh()
        local previous = peek(rows)
        local output = {}
        local changed = false
        local gameReplica = ClientData.Game:GetReplica()
        local gameID = gameReplica and tostring(gameReplica.Id)
        local parameters = gameReplica and gameReplica.Data.Parameters
        local isShowcase = parameters and parameters.Gamemode == "Lobby"
        if isShowcase then
            local gamePlayerReplica = ClientData.GamePlayer:GetReplica()
            gameID = gamePlayerReplica and gamePlayerReplica.Data.GameID
        end
        local assets = peek(Dependencies.Assets) or {}
        local dpsValues = peek(Dependencies.GameUnitDPS) or {}

        for model in peek(keys) do
            local replica = ClientData.Units:GetReplica(model)
            local data = replica and replica.Data
            local owner = data and data.Owner
            if
                not data
                or not owner
                or not gameID
                or data.GameID ~= gameID
                or (isShowcase and owner ~= localPlayer)
            then
                continue
            end

            local asset = data.UnitData and data.UnitData.Asset
            local info = asset and peek(assets[asset])
            local name = info and info.DisplayName or asset or "Unit"
            local id = tostring(data.ID)
            local dps = peek(dpsValues[id]) or 0
            local row = Metrics.Read(data, owner.UserId, owner.DisplayName, name, dps)
            if row then
                if Metrics.Equal(previous[id], row) then
                    output[id] = previous[id]
                else
                    output[id] = table.freeze(row)
                    changed = true
                end
            end
        end
        for id in previous do
            if output[id] == nil then
                changed = true
            end
        end
        if changed then
            rows:set(table.freeze(output))
        end
    end

    refresh()
    pollThread = task.spawn(function()
        while active do
            task.wait(1)
            if active then
                refresh()
            end
        end
    end)
    table.insert(scope, function()
        active = false
        if pollThread then
            task.cancel(pollThread)
        end
    end)

    return rows, if localPlayer then localPlayer.UserId else 0
end
