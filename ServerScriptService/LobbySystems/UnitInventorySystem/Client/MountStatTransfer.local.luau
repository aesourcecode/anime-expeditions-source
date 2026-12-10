local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    StatTransfer = require(FusionPackage.Components.Menu.StatTransfer)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("StatTransfer", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "StatTransfer",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:StatTransfer({})
        end
    end)
})

scope:BindAction(
    "TransferStatPotential",
    function(sacrificeUnitId: string, keepUnitId: string, selectedStats: { [string]: true })
        local requestSignal = Nodes.UNIT_STAT_TRANSFER:Request(sacrificeUnitId, keepUnitId, selectedStats)
        requestSignal:Timeout(2)
        return requestSignal:Wait()
    end
)
