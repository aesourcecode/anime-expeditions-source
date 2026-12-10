local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    QuickOpenLootbox = require(Package.Components.Menu.QuickOpenLootbox),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

local function randomDictValue(dict: { [any]: any }): any
    local n = 0
    for _ in pairs(dict) do
        n += 1
    end
    if n == 0 then
        return nil
    end

    local target = math.random(1, n)
    local i = 0
    for k, v in pairs(dict) do
        i += 1
        if i == target then
            return k
        end
    end

    return nil
end

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    local amount = scope:Value(100)

    playerData.ItemData.ExpeditionGeode = {
        Amount = amount
    }
    playerData.ItemData.ExpeditionGeodeT2 = {
        Amount = amount
    }
    playerData.ItemData.GreySprite = {
        Amount = 1000
    }

    scope:QuickOpenLootbox({
        Asset = "ExpeditionGeode",
        Assets = { "ExpeditionGeode", "ExpeditionGeodeT2" },
        Parent = target
    })
    scope:TooltipController({})

    scope:BindAction("QuickOpenLootbox", function()
        amount:set(peek(amount) - 1)

        local pool = Dependencies.Information:GetAsset("ExpeditionGeode").Rewards
        local reward = pool[math.random(1, #pool)]
        return { reward }
    end)

    return function()
        scope:doCleanup()
    end
end
