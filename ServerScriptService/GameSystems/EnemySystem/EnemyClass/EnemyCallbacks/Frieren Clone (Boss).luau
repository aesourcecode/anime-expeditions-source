local enemyTypes = require(game.ServerScriptService.GameSystems.EnemySystem.EnemyTypes)

return function(self: enemyTypes.Class)
    self:AddModifiers({ "Transformer" })
    self:SetModifierData("Transformer", { TransformationName = "SpiegelCrystal" })
end
