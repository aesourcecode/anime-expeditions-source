-- Baked Flower Forest vista from tools/rework-scenery.luau. Only this curated scenery and
-- its lighting preset are cloned when the editor opens.
return function(): Model
    local scenery = script:FindFirstChild("FlowerForestScenery")
    assert(scenery and scenery:IsA("Model"), "AvatarEditor requires its FlowerForestScenery model")
    return scenery:Clone()
end
