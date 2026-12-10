--[[

UnitModel

Creates scaled unit models without loading the broader unit utilities. Enemy utilities use
this directly for soul furnace enemies, avoiding a static dependency cycle.

--]]

const AssetLoader = require("../AssetLoader")

const UNIT_SCALE_SIZE = 0.5

return function(unitName: string, extraData: {}?): Model
    const data = extraData or {}
    const unitModel = AssetLoader:GetAssetModel(unitName, data)
    assert(unitModel, `Unit model not found for unit: {unitName}`)

    const modelToUse = unitModel:Clone()
    const targetScale = data.Scale or modelToUse:GetAttribute("Scale") or UNIT_SCALE_SIZE
    modelToUse:ScaleTo(targetScale)
    return modelToUse
end
