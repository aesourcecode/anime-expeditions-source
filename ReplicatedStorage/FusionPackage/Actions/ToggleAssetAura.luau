local ToggleVFX = require(script.Parent.ToggleVFX)

return function(ancestor: Instance, isEnabled: boolean, toggled: { [ParticleEmitter | Beam]: any }?)
    local traitAura = ancestor:FindFirstChild("TraitAura")
    local rarityAura = ancestor:FindFirstChild("RarityAura")
    return ToggleVFX(ancestor, isEnabled, toggled, nil, { traitAura, rarityAura })
end
