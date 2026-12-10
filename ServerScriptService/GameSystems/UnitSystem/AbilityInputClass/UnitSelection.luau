local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local AbilityInput = require(script.Parent)

export type Parameters = AbilityInput.Parameters & {
    RestrictRange: boolean?,
    SelfSelectionAllowed: boolean?,
    SelectionBlacklist: { [number]: string }?
}
local DefaultParameters = {
    InputType = "UnitSelection",
    Description = "Select a target unit!"
}

local UnitSelectionInput = {}
UnitSelectionInput.__index = UnitSelectionInput

export type Class =
    typeof(setmetatable(
        {} :: {
            Parameters: Parameters
        },
        UnitSelectionInput
    ))
    & AbilityInput.Class

function UnitSelectionInput.new(params: Parameters): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params)
    local self = setmetatable(AbilityInput.new(params) :: any, UnitSelectionInput) :: Class
    setmetatable(UnitSelectionInput, AbilityInput)

    self.Replica:SetValues({}, {
        RestrictRange = params.RestrictRange,
        SelfSelectionAllowed = params.SelfSelectionAllowed,
        SelectionBlacklist = params.SelectionBlacklist
    })

    return self
end

-- Transform player response from game unit ID to game unit
function UnitSelectionInput.TransformResponse(self: Class, response: unknown): UnitClass.Class?
    return self.GameClass:GetGameUnitFromID(response)
end

function UnitSelectionInput.IsResponseValid(self: Class, response: unknown): boolean?
    if typeof(response) ~= "table" then
        return
    end

    local gameUnit: UnitClass.Class? = response
    if not gameUnit then
        return
    end

    -- Self-selection check
    local inputUnit = self.Parameters.UnitClass
    if inputUnit and not self.Parameters.SelfSelectionAllowed then
        if inputUnit.ID == gameUnit.ID then
            print("same unit")
            return
        end
    end

    -- Blacklist Check
    local selectionBlacklist = self.Parameters.SelectionBlacklist
    if selectionBlacklist and table.find(selectionBlacklist, gameUnit.ID) then
        print("blacklist")
        return
    end

    -- Range check
    if self.Parameters.RestrictRange then
        local unitCFrame = gameUnit:GetCFrame()
        if not self:IsInRange(unitCFrame) then
            print("out of range")
            return
        end
    end

    if not AbilityInput.IsResponseValid(self, gameUnit) then
        return
    end
    return true
end

function UnitSelectionInput.HandleInvalidResponse(self: Class, ...: any)
    self.PlayerClass:SendWarning("Invalid unit!")
end

return UnitSelectionInput
