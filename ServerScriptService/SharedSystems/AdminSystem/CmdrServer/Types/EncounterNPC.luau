local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Encounters = require(ReplicatedStorage.Shared.Information.Expeditions.Encounters)

return function(registry)
    local list = TableUtils.Keys(Encounters)
    registry:RegisterType("encounternpc", registry.Cmdr.Util.MakeEnumType("encounternpc", list))
end
