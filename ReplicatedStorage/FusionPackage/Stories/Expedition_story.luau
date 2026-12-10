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
    Expedition = require(Package.Components.Menu.Expedition)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    task.spawn(function()
        local playerData = peek(Dependencies.PlayerData)
        playerData.PayloadData = {
            DefaultPayload = {},
            FuturisticPayload = {
                Equipped = true
            }
        }

        scope:ScreenGui({
            ClipToDeviceSafeArea = false,
            ScreenInsets = Enum.ScreenInsets.None,

            [Children] = {
                scope:Expedition({
                    Page = "PayloadSelection"
                })
            }
        })
    end)

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
