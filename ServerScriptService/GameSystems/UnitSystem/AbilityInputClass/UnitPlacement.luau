local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local AbilityInput = require(script.Parent)

export type Parameters = AbilityInput.Parameters & {
    RestrictRange: boolean?,
    QuickPlacementAllowed: boolean?,
    -- A different unit than the ability's own (e.g. Perona's Small Ghost): previewed and
    -- checked as that unit, still within the ability unit's range. PlacedUnitRange is the
    -- range its preview shows
    PlacedUnitName: string?,
    PlacedUnitRange: number?
}
local DefaultParameters = {
    InputType = "UnitPlacement",
    Description = "Select empty location to place!"
}

local UnitPlacementInput = {}
UnitPlacementInput.__index = UnitPlacementInput

export type Class =
    typeof(setmetatable(
        {} :: {
            Parameters: Parameters
        },
        UnitPlacementInput
    ))
    & AbilityInput.Class

function UnitPlacementInput.new(params: Parameters): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params)
    local self = setmetatable(AbilityInput.new(params) :: any, UnitPlacementInput) :: Class
    setmetatable(UnitPlacementInput, AbilityInput)

    self.Replica:SetValues({}, {
        RestrictRange = params.RestrictRange,
        QuickPlacementAllowed = params.QuickPlacementAllowed,
        PlacedUnitName = params.PlacedUnitName,
        PlacedUnitRange = params.PlacedUnitRange
    })

    return self
end

function UnitPlacementInput.IsResponseValid(self: Class, placementCFrame: unknown): boolean?
    if typeof(placementCFrame) ~= "CFrame" then
        return
    end
    if self.Parameters.RestrictRange and not self:IsInRange(placementCFrame) then
        return
    end

    local unitName = self.Parameters.PlacedUnitName or self:GetUnitName()
    local isPlacementAllowed = UnitUtils:IsPlacementAllowed(unitName, placementCFrame, {
        GameID = self.GameClass.GameID,
        MapID = self.GameClass.MapClass:GetMapID()
    })
    if not isPlacementAllowed then
        return
    end
    if not AbilityInput.IsResponseValid(self, placementCFrame) then
        return
    end

    return true
end

function UnitPlacementInput.HandleValidResponse(self: Class, placementCFrame: CFrame, isQuickPlacing: boolean?)
    for callback in self._responseCallbacks do
        task.spawn(callback, placementCFrame, isQuickPlacing)
    end
    if self.Parameters and (not self.Parameters.QuickPlacementAllowed or not isQuickPlacing) then
        self:Destroy()
    end
end

function UnitPlacementInput.HandleInvalidResponse(self: Class, ...: any)
    self.PlayerClass:SendWarning("Invalid placement!")
end

return UnitPlacementInput
