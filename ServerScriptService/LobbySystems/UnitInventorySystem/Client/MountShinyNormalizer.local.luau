local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ShinyNormalizer = require(FusionPackage.Components.Menu.ShinyNormalizer)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("ShinyNormalizer", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "ShinyNormalizer",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:ShinyNormalizer({})
        end
    end)
})

scope:BindAction("NormalizeShinyUnits", function(unitDict: { [string]: any })
    local unitArray = {}
    for unitId in unitDict do
        table.insert(unitArray, unitId)
    end

    local requestSignal = Nodes.UNIT_NORMALIZE_TABLE:Request(unitArray)
    requestSignal:Timeout(2)
    return requestSignal:Wait()
end)
