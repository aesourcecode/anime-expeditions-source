local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    EventCalendar = require(Package.Components.Menu.EventCalendar),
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
    playerData.QuestData = {
        ForgeFever = {
            Quests = {
                Quest1 = {
                    Claimed = true
                }
            }
        }
    }

    Dependencies.EventData = {
        ElementalWeather = {
            Element = "Terra",
            Gradient = Dependencies.Information.Elements.ElementData.Terra.Gradient
        }
    }

    scope:New "ScreenGui" {
        ClipToDeviceSafeArea = false,
        ScreenInsets = Enum.ScreenInsets.None,
        Parent = target,

        [Children] = scope:EventCalendar({})
    }
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
