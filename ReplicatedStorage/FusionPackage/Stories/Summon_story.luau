local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Summon = require(Package.Components.Menu.Summon),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    Dependencies.SessionData = {
        PotionStartTime = {
            LuckPotion = os.time()
        },
        SessionBoosts = {}
    }
    -- playerData.Products = { VipGamepass = 1, ShinyHunterGamepass = 1, }
    playerData.PotionData = {
        LuckPotion = {
            RemainingTime = 27.2 * 60
        }
    }

    local events = table.clone(Dependencies.Information.Events)
    for _, eventInfo in events do
        eventInfo.Schedule = {
            {
                StartTime = os.time() - (24 * 60 * 60),
                EndTime = os.time() + (2 * 24 * 60 * 60)
            }
        }
    end

    Shared.UINavigation:set("SummonBanner")
    scope:Summon({
        SelectedBanner = "Standard",
        -- Banners = {"NewPlayerEvent"},
        Guide = true,
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
