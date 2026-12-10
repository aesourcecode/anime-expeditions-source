local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Guildless = require(Package.Components.Menu.Guildless),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.Information.GuildInfo = require(ReplicatedStorage.Shared.Information.GuildInfo)
    peek(Dependencies.PlayerData).ItemData.Gold = {
        Amount = 2000
    }

    Dependencies.SessionData = {
        PendingGuildInvites = {}
    }

    for index = 1, 1 do
        table.insert(Dependencies.SessionData.PendingGuildInvites, {
            GuildId = index,
            Name = `Awesome Guild {index}`,
            Image = Images.MenuIcons.Guild,
            Motto = "This is the best guild ever!",
            Level = 15,
            From = math.random(1000000000)
        })
    end

    scope:Guildless({
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
