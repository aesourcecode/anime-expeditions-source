local CollectionService = game:GetService("CollectionService")

CollectionService:GetInstanceAddedSignal("SCRIPTABLE_VFX"):Connect(function(vfxModule: ModuleScript)
    if vfxModule:FindFirstAncestorWhichIsA("PlayerGui") then
        return
    end

    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
    local character = vfxModule.Parent
    if character == nil then
        return
    end
    local Maid = require("@packages/Maid")
    local newMaid = Maid.new()

    local s, result = pcall(require, vfxModule)
    if not s then
        warn(result)
        return
    end

    result(character, newMaid)
    vfxModule.Destroying:Once(function()
        newMaid:Destroy()
    end)
end)
