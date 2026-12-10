local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    SingleEventMenu = require(Package.Components.Menu.EventView.SingleMenu),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _events = table.clone(Dependencies.Information.Events)
    local playerData = peek(Dependencies.PlayerData)
    playerData.EventData = {
        TestEvent = {
            Progress = 2
        }
    }

    Dependencies.EventData = {
        ElementalWeather = {
            Element = "Terra",
            Gradient = Dependencies.Information.Elements.ElementData.Terra.Gradient
        }
    }

    -- for _, eventInfo in events do eventInfo.Schedule = { { StartTime = os.time() - (24 *
    -- 60 * 60), EndTime = os.time() + (2 * 24 * 60 * 60), } } end

    scope:New "ScreenGui" {
        ClipToDeviceSafeArea = false,
        ScreenInsets = Enum.ScreenInsets.None,
        Parent = target,

        [Children] = scope:SingleEventMenu({
            EventId = "ExpeditionGuideEvent"
        })
    }
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
