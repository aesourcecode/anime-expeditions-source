local CollectionService = game:GetService("CollectionService")

return function(buildingName: string)
    local buildings = CollectionService:GetTagged("ExpeditionBuildingPreview")
    local foundBuilding: Model?

    for _, building in buildings do
        if building.Name == buildingName then
            foundBuilding = building
            break
        end
    end

    if foundBuilding then
        local previewModel = foundBuilding:Clone()
        local sign = previewModel:FindFirstChild("Sign")
        if sign then
            sign:Destroy()
        end

        for _, basePart: BasePart in previewModel:QueryDescendants("BasePart") do
            basePart.Anchored = true
            basePart.CanCollide = false
            basePart.CanTouch = false
            basePart.CanQuery = false
            basePart.AudioCanCollide = false
        end
        previewModel:PivotTo(CFrame.identity)
        previewModel:RemoveTag("ExpeditionBuildingPreview")
        return previewModel
    end
end
