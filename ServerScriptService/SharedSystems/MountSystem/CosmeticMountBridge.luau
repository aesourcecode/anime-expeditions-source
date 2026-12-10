-- Server-only callbacks avoid coupling the cosmetic system to a running Script.
local CosmeticMountBridge = {}
local bindings = {}

function CosmeticMountBridge.Bind(player: Player, refresh: () -> (), validate: (string, {}?) -> ())
    local binding = { Refresh = refresh, Validate = validate }
    bindings[player] = binding

    return function()
        if bindings[player] == binding then
            bindings[player] = nil
        end
    end
end

function CosmeticMountBridge.Refresh(player: Player)
    local binding = bindings[player]
    if binding then
        binding.Refresh()
    end
end

function CosmeticMountBridge.Validate(player: Player, unitName: string, unitData: {}?)
    local binding = bindings[player]
    assert(binding, "Mount system is still loading.")
    binding.Validate(unitName, unitData)
end

return CosmeticMountBridge
