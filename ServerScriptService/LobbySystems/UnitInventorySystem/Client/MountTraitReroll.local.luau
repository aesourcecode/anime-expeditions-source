local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    TraitReroll = require(FusionPackage.Components.Menu.TraitReroll)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("TraitReroll", isEnabled)
Actions.PreloadMusic("TraitReroll")

local screenGui = scope:ScreenGui({
    Name = "TraitReroll",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            Nodes.HIDE_GUI:FireSelf({ "TraitReroll" })
            table.insert(scope, function()
                Nodes.SHOW_GUI:FireSelf()
            end)

            return scope:TraitReroll({})
        end
    end)
})

scope:BindAction("RerollTrait", function(unitId: string, isSkipping: boolean?)
    Nodes.ROLL_UNIT_TRAIT:FireServer(unitId, isSkipping)
end)

scope:BindAction("ToggleTraitFilter", function(trait: string, isFiltering: boolean)
    Nodes.CLIENT_TOGGLE_TRAIT_FILTER:Request(trait, isFiltering)
end)

scope:BindAction("ClearTraitFilters", function()
    Nodes.CLIENT_CLEAR_TRAIT_FILTERS:Request()
end)
