local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local FreePlacementClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.FreePlacement)
local HybridPlacementClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.HybridPlacement)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local PathPlacementClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.PathPlacement)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitPlacementClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.UnitPlacement)
local UnitSelectionClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.UnitSelection)

type UtilParameters = {
    Ability: string,
    Title: string?,
    Description: string?,
    Maid: Maid.Class?
}

type OffsetParameters = {
    UnitClass: UnitClass.Class,
    Target: UnitClass.Class,
    Radius: number?,
    Spacing: number?
}

local AbilityUtils = {}

function AbilityUtils:GetTitle(params: UtilParameters): string?
    local abilityInfo = Information.Abilities:GetInfo(params.Ability) or {}
    return abilityInfo.DisplayName
end

function AbilityUtils:UnitPlacement(params: UnitPlacementClass.Parameters & UtilParameters)
    local unitClass = params.UnitClass
    local maid: Maid.Class = params.Maid or unitClass.Maid

    local placementInput = UnitPlacementClass.new(TableUtils.Merge({
        Title = AbilityUtils:GetTitle(params) or "Unit Placement",
        Player = unitClass:GetOwner(),
        GameClass = unitClass.GameClass,
        Timeout = 30
    }, params))
    maid:GiveTask(placementInput)

    return placementInput:WaitForResponse()
end

function AbilityUtils:PathPlacement(params: PathPlacementClass.Parameters & UtilParameters)
    local unitClass = params.UnitClass
    local maid: Maid.Class = params.Maid or unitClass.Maid

    local placementInput = PathPlacementClass.new(TableUtils.Merge({
        Title = AbilityUtils:GetTitle(params) or "Path Placement",
        Player = unitClass:GetOwner(),
        GameClass = unitClass.GameClass,
        Timeout = 30
    }, params))
    maid:GiveTask(placementInput)

    return placementInput:WaitForResponse()
end

function AbilityUtils:UnitSelection(params: UnitSelectionClass.Parameters & UtilParameters)
    local unitClass = params.UnitClass
    local maid: Maid.Class = params.Maid or unitClass.Maid

    local placementInput = UnitSelectionClass.new(TableUtils.Merge({
        Title = AbilityUtils:GetTitle(params) or "Unit Selection",
        Player = unitClass:GetOwner(),
        GameClass = unitClass.GameClass,
        Timeout = 30
    }, params))
    maid:GiveTask(placementInput)

    return placementInput:WaitForResponse()
end

function AbilityUtils:VerifyUnitSelection(
    params: UnitSelectionClass.Parameters & UtilParameters,
    target: UnitClass.Class
)
    return UnitSelectionClass.IsResponseValid()
end

function AbilityUtils:HybridPlacement(params: HybridPlacementClass.Parameters & UtilParameters)
    local unitClass = params.UnitClass
    local maid: Maid.Class = params.Maid or unitClass.Maid

    local placementInput = HybridPlacementClass.new(TableUtils.Merge({
        Title = AbilityUtils:GetTitle(params) or "Select Target",
        Player = unitClass:GetOwner(),
        GameClass = unitClass.GameClass,
        Timeout = 30
    }, params))
    maid:GiveTask(placementInput)

    return placementInput:WaitForResponse()
end

function AbilityUtils:GenerateOffsetCFrame(params: OffsetParameters): CFrame
    local unitClass = params.UnitClass
    local target = params.Target
    local radius = params.Radius or 2
    local spacing = params.Spacing or 2

    local targetCFrame = target:GetCFrame()
    local gameClass = unitClass.GameClass

    local occupiedPositions = {}
    if gameClass then
        for _, otherUnit in gameClass:GetGamePlayerUnits() do
            if otherUnit.ID == unitClass.ID then
                continue
            end
            table.insert(occupiedPositions, otherUnit:GetCFrame().Position)
        end
    end

    local angleSteps = 8
    for ring = 0, 2 do
        local ringRadius = radius + ring * spacing
        for step = 0, angleSteps - 1 do
            local angle = step * (2 * math.pi) / angleSteps
            local candidate = targetCFrame * CFrame.new(math.cos(angle) * ringRadius, 0, math.sin(angle) * ringRadius)

            local isFree = true
            for _, position in occupiedPositions do
                if (candidate.Position - position).Magnitude < spacing then
                    isFree = false
                    break
                end
            end

            if isFree then
                return candidate
            end
        end
    end

    return targetCFrame * CFrame.new(radius, 0, 0)
end

function AbilityUtils:FreePlacement(params: FreePlacementClass.Parameters & UtilParameters)
    local unitClass = params.UnitClass
    local maid: Maid.Class = params.Maid or unitClass.Maid

    local placementInput = FreePlacementClass.new(TableUtils.Merge({
        Title = AbilityUtils:GetTitle(params) or "Target Location",
        Player = unitClass:GetOwner(),
        GameClass = unitClass.GameClass,
        Timeout = 30
    }, params))
    maid:GiveTask(placementInput)
    return placementInput:WaitForResponse()
end

return AbilityUtils
