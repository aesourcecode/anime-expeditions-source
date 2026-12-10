--!nonstrict
-- Suggested location: ReplicatedStorage.FusionPackage.ClientData Utils.ReplicaStore and
-- Utils.ReplicaFusion must be installed first. Requiring this module only declares
-- endpoints; it does not acquire Replicas. Register them from the existing client
-- controllers. See ReplicaFusion-API.md.

local ReplicaStore = require(script.Parent.Utils.ReplicaStore)
local lifetime = {}
local store = ReplicaStore.new(lifetime)

local ClientData = {
    Player = store:Singleton("Player"),
    Game = store:Singleton("Game"),
    GamePlayer = store:Singleton("GamePlayer"),
    GameModifiers = store:Singleton("GameModifiers"),
    Hotbar = store:Singleton("Hotbar"),

    Units = store:Collection("Units"),
    Enemies = store:Collection("Enemies"),
    Summons = store:Collection("Summons"),
    Events = store:Collection("Events")
}

-- Application shutdown / an explicitly isolated test session, not menu close.
function ClientData.Destroy()
    store:Destroy()
    table.clear(lifetime)
end

return table.freeze(ClientData)
