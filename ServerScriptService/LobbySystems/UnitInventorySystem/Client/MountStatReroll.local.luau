local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    StatReroll = require(FusionPackage.Components.Menu.StatReroll)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("StatReroll", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "StatReroll",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            Nodes.HIDE_GUI:FireSelf({ "StatReroll" })
            table.insert(scope, function()
                Nodes.SHOW_GUI:FireSelf()
            end)

            return scope:StatReroll({})
        end
    end)
})

scope:BindAction("RerollStatPotential", function(unitId: string, lockedStats: { string }, isSkipping: boolean)
    Nodes.TRY_UNIT_REROLL_POTENTIAL:FireServer(unitId, lockedStats, isSkipping)
end)
scope:BindAction("ToggleStatFilter", function(statName: string, statGrade: string, isFiltering: boolean)
    Nodes.CLIENT_TOGGLE_STAT_FILTER:Request(statName, statGrade, isFiltering)
end)
scope:BindAction("ClearStatFilters", function()
    Nodes.CLIENT_CLEAR_STAT_FILTERS:Request()
end)
