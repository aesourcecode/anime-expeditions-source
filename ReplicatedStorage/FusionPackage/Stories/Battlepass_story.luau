local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    Battlepass = require(Package.Components.Menu.Battlepass)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    playerData.BattlepassData = {
        Season1 = {
            Level = 1,
            EXP = 821,
            Premium = false,

            Claimed = {
                Free = {},
                Premium = {}
            }
        }
    }

    scope:Battlepass({
        Parent = target
    })

    scope:TooltipController({})

    scope:BindAction("ClaimBattlepassReward", function(dataKey: string, rewardIndex: number, rewardTier: string)
        playerData.BattlepassData.Season1.Claimed[rewardTier][tostring(rewardIndex)] = true
        Dependencies.PlayerData:set(playerData)
    end)
    scope:BindAction("ClaimAllBattlepassRewards", function(dataKey: string)
        for rewardTier in playerData.BattlepassData.Season1.Claimed do
            for rewardIndex = 1, playerData.BattlepassData.Season1.Level do
                playerData.BattlepassData.Season1.Claimed[rewardTier][tostring(rewardIndex)] = true
            end
        end
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
