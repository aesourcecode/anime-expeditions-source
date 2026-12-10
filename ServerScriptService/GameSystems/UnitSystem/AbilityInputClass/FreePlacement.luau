local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local AbilityInput = require(script.Parent)

export type Parameters = AbilityInput.Parameters & {
    HitboxSize: number?,
    RestrictRange: boolean?
}

local DefaultParameters = {
    InputType = "FreePlacement",
    Description = "Select a target location!"
}

local FreePlacementInput = {}
FreePlacementInput.__index = FreePlacementInput

export type Class =
    typeof(setmetatable(
        {} :: {
            Parameters: Parameters
        },
        FreePlacementInput
    ))
    & AbilityInput.Class

function FreePlacementInput.new(params: Parameters): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params)
    local self = setmetatable(AbilityInput.new(params) :: any, FreePlacementInput) :: Class
    setmetatable(FreePlacementInput, AbilityInput)

    self.Replica:SetValues({}, {
        HitboxSize = params.HitboxSize,
        RestrictRange = params.RestrictRange
    })

    return self
end

function FreePlacementInput.IsResponseValid(self: Class, response: unknown): boolean?
    if typeof(response) ~= "CFrame" then
        return
    end
    if self.Parameters.RestrictRange and not self:IsInRange(response) then
        return
    end
    if not AbilityInput.IsResponseValid(self, response) then
        return
    end
    return true
end

function FreePlacementInput.HandleInvalidResponse(self: Class)
    self.PlayerClass:SendWarning("Invalid placement!")
end

return FreePlacementInput
