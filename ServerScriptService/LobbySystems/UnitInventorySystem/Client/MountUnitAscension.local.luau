local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    UnitAscension = require(FusionPackage.Components.Menu.UnitAscension)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("UnitAscension", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "UnitAscension",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:UnitAscension({})
        end
    end)
})

scope:BindAction("AscendUnit", function(unitId: string, dupeUnitIds: { [string]: true })
    local requestSignal = Nodes.UNIT_ASCENSION:Request(unitId, dupeUnitIds)
    requestSignal:Timeout(2)
    return requestSignal:Wait()
end)
