local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Guild = require(Package.Components.Menu.Guild),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local guildData = peek(Dependencies.GuildData)

    peek(Dependencies.PlayerData).ItemData.Gold = {
        Amount = 2000
    }

    scope:Guild({
        Parent = target
    })
    scope:TooltipController({})

    local function editGuildColor(color: Color3)
        guildData.ColorPalette.Primary = color
        Dependencies.GuildData:set(guildData)
    end

    scope:BindAction("FetchGuildLeaderboard", function()
        local output = {}
        for _ = 1, 100 do
            table.insert(output, {
                image = "86971566000906",
                key = "86971566000906",
                level = 1,
                name = "Comet",
                rank = 1,
                value = 40894950915
            })
        end
        return output
    end)
    scope:BindAction("PurchaseGuildProduct", function(productId: string, ...)
        if productId == "EditGuildColor" then
            editGuildColor(...)
        end
    end)
    scope:BindAction("PinGuildAnnouncement", function(messageId: number)
        for _, data in guildData.Messages do
            if data.Id == messageId then
                if data.PinnedAt then
                    data.PinnedAt = nil
                else
                    data.PinnedAt = os.time()
                end
                break
            end
        end
        Dependencies.GuildData:set(guildData)
    end)

    return function()
        scope:doCleanup()
    end
end
