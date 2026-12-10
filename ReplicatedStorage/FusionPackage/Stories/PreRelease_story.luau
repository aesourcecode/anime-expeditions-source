local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    PreRelease = require(Package.Components.Menu.PreRelease)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _playerData = peek(Dependencies.PlayerData)
    local sessionData = {
        AFKChamber = {
            Rewards = {
                { Asset = "Gem", Amount = 100 },
                { Asset = "Gold", Amount = 100 }
            },
            LastRewardTime = os.time()
        },
        SessionBoosts = {
            AFKChamberBoost = {
                Total = 0.5,
                Sources = {}
            }
        }
    }
    Dependencies.SessionData = scope:Value(sessionData)

    scope:ScreenGui({
        ClipToDeviceSafeArea = false,
        ScreenInsets = Enum.ScreenInsets.None,
        Parent = target,

        [Children] = {
            scope:PreRelease({})
        }
    })

    scope:TooltipController({})

    scope:BindAction("PreRelease_ClaimMilestone", function(index: number)
        print(index)
    end)

    return function()
        scope:doCleanup()
    end
end
