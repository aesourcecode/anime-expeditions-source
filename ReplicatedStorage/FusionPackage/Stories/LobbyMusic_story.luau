local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    LobbyMusic = require(Package.Components.Menu.LobbyMusic),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    playerData.MusicData = {
        LobbyMusic = {
            Asset = "LobbyMusic"
        }
    }
    playerData.Settings = {
        LobbyMusic = {}
    }

    scope:LobbyMusic({
        Parent = target
    })
    scope:TooltipController({})

    scope:BindAction("LobbyMusic_Equip", function(musicName: string)
        local index = table.find(playerData.Settings.LobbyMusic, musicName)
        if index then
            table.remove(playerData.Settings.LobbyMusic, index)
        else
            table.insert(playerData.Settings.LobbyMusic, musicName)
        end
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
