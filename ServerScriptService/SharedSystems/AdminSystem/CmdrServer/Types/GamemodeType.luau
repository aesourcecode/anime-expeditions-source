local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Information = require(ReplicatedStorage.Shared.Information)

return function(registry)
    local values = { "All" }

    for gamemode in Information.Maps.GamemodeTypes do
        if RunService:IsClient() and not Information:HasFutureAccess() then
            local gamemodeInfo = Information.Gamemodes[gamemode] or {}
            local gamemodeUpdate = gamemodeInfo.Update or Information.Update
            if gamemodeUpdate > Information.Update then
                continue
            end
        end
        table.insert(values, gamemode)
    end

    registry:RegisterType("gamemode", registry.Cmdr.Util.MakeEnumType("gamemode", values))
end
