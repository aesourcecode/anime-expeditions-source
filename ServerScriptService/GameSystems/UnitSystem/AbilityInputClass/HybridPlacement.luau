local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local AbilityInput = require(script.Parent)

export type Parameters = AbilityInput.Parameters & {
    RestrictSelectionRange: boolean?,
    RestrictPlacementRange: boolean?,
    SelfSelectionAllowed: boolean?,
    SelectionBlacklist: { [number]: string }?
}
local DefaultParameters = {
    InputType = "HybridPlacement",
    Description = "Select a unit or location!"
}

local HybridPlacementInput = {}
HybridPlacementInput.__index = HybridPlacementInput

export type Class =
    typeof(setmetatable(
        {} :: {
            Parameters: Parameters
        },
        HybridPlacementInput
    ))
    & AbilityInput.Class

function HybridPlacementInput.new(params: Parameters): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params)
    local self = setmetatable(AbilityInput.new(params) :: any, HybridPlacementInput) :: Class
    setmetatable(HybridPlacementInput, AbilityInput)

    self.Replica:SetValues({}, {
        RestrictSelectionRange = params.RestrictSelectionRange,
        RestrictPlacementRange = params.RestrictPlacementRange,
        SelfSelectionAllowed = params.SelfSelectionAllowed,
        SelectionBlacklist = params.SelectionBlacklist
    })

    return self
end

function HybridPlacementInput.TransformResponse(self: Class, response: unknown): (CFrame | UnitClass.Class)?
    if typeof(response) == "CFrame" then
        return response
    end
    return self.GameClass:GetGameUnitFromID(response)
end

function HybridPlacementInput.IsPlacementResponseValid(self: Class, placementCFrame: unknown): boolean?
    if typeof(placementCFrame) ~= "CFrame" then
        return
    end
    if self.Parameters.RestrictPlacementRange and not self:IsInRange(placementCFrame) then
        return
    end

    local unitName = self:GetUnitName()
    local isPlacementAllowed = UnitUtils:IsPlacementAllowed(unitName, placementCFrame, {
        GameID = self.GameClass.GameID,
        MapID = self.GameClass.MapClass:GetMapID()
    })
    if not isPlacementAllowed then
        return
    end

    return true
end

function HybridPlacementInput.IsSelectionResponseValid(self: Class, response: unknown): boolean?
    if typeof(response) ~= "table" then
        return
    end

    local gameUnit: UnitClass.Class = response :: any
    if self.GameClass:GetGameUnitFromID(gameUnit.ID) ~= gameUnit then
        return
    end

    local inputUnit = self.Parameters.UnitClass
    if inputUnit and not self.Parameters.SelfSelectionAllowed then
        if inputUnit.ID == gameUnit.ID then
            return
        end
    end

    local selectionBlacklist = self.Parameters.SelectionBlacklist
    if selectionBlacklist and table.find(selectionBlacklist, gameUnit.ID) then
        return
    end

    if self.Parameters.RestrictSelectionRange then
        local unitCFrame = gameUnit:GetCFrame()
        if not self:IsInRange(unitCFrame) then
            return
        end
    end

    return true
end

function HybridPlacementInput.IsResponseValid(self: Class, response: unknown): boolean?
    if typeof(response) == "CFrame" then
        if not self:IsPlacementResponseValid(response) then
            return
        end
    else
        if not self:IsSelectionResponseValid(response) then
            return
        end
    end

    if not AbilityInput.IsResponseValid(self, response) then
        return
    end
    return true
end

function HybridPlacementInput.HandleInvalidResponse(self: Class, response: unknown)
    if typeof(response) == "CFrame" then
        self.PlayerClass:SendWarning("Invalid placement!")
    else
        self.PlayerClass:SendWarning("Invalid unit!")
    end
end

return HybridPlacementInput
