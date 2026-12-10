local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local LiveData = require(Package.Components.Menu.UnitPerformance.LiveData)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    UnitPerformance = require(Package.Components.Menu.UnitPerformance)
}

local scope = Fusion.scoped(Fusion, State, Components)
local isEnabled = scope:GetState("UnitPerformanceEnabled", false)
Nodes.REGISTER_MENU:InvokeSelf("UnitPerformance", isEnabled)

-- Register with the shared dropdown only while a match is active.
scope
    :Observer(scope:Computed(function(use, scope: typeof(scope))
        if not use(Shared.IsInGame) then
            return
        end

        table.insert(
            scope,
            Actions.AddTopBarDropdownAction("ToggleUnitPerformance", function()
                Actions.ToggleMenu("UnitPerformance")
            end)
        )
    end))
    :onChange(function() end)

scope:ScreenGui({
    Name = "UnitPerformance",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, menuScope: typeof(scope))
        if not use(isEnabled) or not use(Shared.IsInGame) then
            return nil
        end
        local rows, localUserID = LiveData(menuScope)
        return menuScope:UnitPerformance({
            Rows = rows,
            LocalUserID = localUserID,
            OnClose = function()
                Actions.ToggleMenu("UnitPerformance")
            end,
            OnSelect = function(id)
                if Nodes.GET_UNIT_MODEL_FROM_ID:InvokeSelf(id) then
                    Actions.ToggleMenu("UnitPerformance")
                    Actions.UnitManagerSelectUnit(id)
                end
            end
        })
    end)
})

scope:Observer(Shared.IsInGame):onChange(function()
    if not peek(Shared.IsInGame) then
        isEnabled:set(false)
    end
end)
