local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Display = require(script.Parent.Display)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local innerScope = Fusion.innerScope

export type Properties = {
    Data: Fusion.UsedAs<any>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local data = props.Data or Dependencies.GameState
    local time = scope:KeyOf(data, "SessionTime")
    local fields = {
        KaijuTime = scope:KeyOf(data, "LaneTimes", "Kaiju"),
        HomunculiTime = scope:KeyOf(data, "LaneTimes", "Homunculi"),
        MergeTime = scope:KeyOf(data, "MergeTime"),
        KaijuRoar = scope:KeyOf(data, "KaijuHUD", "RoarTimes", "Kaiju"),
        HomunculiRoar = scope:KeyOf(data, "KaijuHUD", "RoarTimes", "Homunculi"),
        ClashStatus = scope:KeyOf(data, "KaijuHUD", "Clash", "Status"),
        ClashEnd = scope:KeyOf(data, "KaijuHUD", "Clash", "EndsAt"),
        CooldownEnd = scope:KeyOf(data, "KaijuHUD", "Clash", "CooldownEnd"),
        EnvyStatus = scope:KeyOf(data, "KaijuHUD", "Envy", "Status"),
        EnvyStart = scope:KeyOf(data, "KaijuHUD", "Envy", "StartedAt"),
        EnvyEnd = scope:KeyOf(data, "KaijuHUD", "Envy", "EndsAt"),
        EnvyChanged = scope:KeyOf(data, "KaijuHUD", "Envy", "ChangedAt"),
        EnvyFinder = scope:KeyOf(data, "KaijuHUD", "Envy", "FoundBy")
    }

    return scope:Computed(function(use)
        local snapshot = {}
        for name, value in fields do
            snapshot[name] = use(value)
        end
        return Display.Get(snapshot, use(time) or 0)
    end)
end
