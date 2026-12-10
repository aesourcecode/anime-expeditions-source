--[[

CmdrBindings

Supplies the game's cloud-service boundary before built-in commands are registered.

--]]

const CloudServices = require("./CloudServices")
const Cmdr = require("@serverpackages/Cmdr")

Cmdr.configure({
    GetDataStore = function(name: string)
        assert(type(name) == "string")
        return CloudServices.DataStoreService:GetDataStore(name)
    end
})

return Cmdr
