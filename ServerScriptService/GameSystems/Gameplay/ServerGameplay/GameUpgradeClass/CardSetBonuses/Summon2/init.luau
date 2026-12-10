local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local _config = GameUpgradesInfo:GetBonus(script.Name)
    local gameClass = self.GameClass

    local gamePlayer = gameClass:GetHostGamePlayer()
    if not gamePlayer then
        return
    end

    local unitData = { Asset = "MegumiMahoraga" }
    local placementCFrame = gameClass:FindUnitPlacementCFrame(unitData.Asset)
    if not placementCFrame then
        warn("Could not find valid placement for Mahoraga summon")
        return
    end

    local unitId = nil
    local forcePlace = true
    local newUnit = gamePlayer:CreateUnit(unitData, unitId, placementCFrame, forcePlace, {
        SelectedOnPlacement = false,
        IsClone = true
    })
    gamePlayer:AddGameUnit(newUnit, { Init = true, IgnorePlacementCount = true })

    newUnit:SetSellable(false)
    newUnit:SetUpgradeable(false)
    newUnit:AddPassive("MahoragaPassive1", true)
    self.CardMaid:GiveTask(function()
        if newUnit and next(newUnit) then
            newUnit:Destroy()
        end
    end)
end
