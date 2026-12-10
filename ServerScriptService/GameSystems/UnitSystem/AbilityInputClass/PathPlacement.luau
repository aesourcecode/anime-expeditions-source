local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local AbilityInput = require(script.Parent)

export type Parameters = AbilityInput.Parameters & {
    RestrictRange: boolean?,
    QuickPlacementAllowed: boolean?
}
local DefaultParameters = {
    InputType = "PathPlacement",
    Description = "Select path location to place!"
}

local PathPlacementInput = {}
PathPlacementInput.__index = PathPlacementInput

export type Class =
    typeof(setmetatable(
        {} :: {
            Parameters: Parameters
        },
        PathPlacementInput
    ))
    & AbilityInput.Class

function PathPlacementInput.new(params: Parameters): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params)
    local self = setmetatable(AbilityInput.new(params) :: any, PathPlacementInput) :: Class
    setmetatable(PathPlacementInput, AbilityInput)

    self.Replica:SetValues({}, {
        RestrictRange = params.RestrictRange,
        QuickPlacementAllowed = params.QuickPlacementAllowed
    })

    return self
end

function PathPlacementInput.IsResponseValid(self: Class, response: unknown): boolean?
    if typeof(response) ~= "CFrame" then
        return
    end
    if self.Parameters.RestrictRange and not self:IsInRange(response) then
        return
    end
    if self:IsOnPath(response) then
        return
    end
    if not AbilityInput.IsResponseValid(self, response) then
        return
    end
    return true
end

function PathPlacementInput.HandleValidResponse(self: Class, ...)
    for callback in self._responseCallbacks do
        task.spawn(callback, ...)
    end
    if self.Parameters and not self.Parameters.QuickPlacementAllowed then
        self:Destroy()
    end
end

function PathPlacementInput.HandleInvalidResponse(self: Class, ...: any)
    self.PlayerClass:SendWarning("Invalid placement!")
end

return PathPlacementInput
