local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local TRANSPARENCY_CLASSES = {
    Part = true,
    Mesh = true,
    MeshPart = true,

    BasePart = true,
    Decal = true,
    Texture = true
}

local ENABLED_CLASSES = {
    ParticleEmitter = true,
    Beam = true,
    Trail = true,
    Smoke = true,
    Fire = true,
    Sparkles = true,
    PointLight = true,
    SpotLight = true,
    SurfaceLight = true,
    Highlight = true,
    BillboardGui = true,
    SurfaceGui = true
}

local function hide(unitModel: Model, maid: Maid.Class)
    local toRestore = {}

    for _, descendant in unitModel:GetDescendants() do
        local className = descendant.ClassName

        if TRANSPARENCY_CLASSES[className] then
            if descendant.Transparency < 1 then
                table.insert(toRestore, {
                    Object = descendant,
                    Property = "Transparency",
                    Value = descendant.Transparency
                })
                descendant.Transparency = 1
            end
        end

        if ENABLED_CLASSES[className] then
            if descendant.Enabled then
                table.insert(toRestore, {
                    Object = descendant,
                    Property = "Enabled",
                    Value = descendant.Enabled
                })
                descendant.Enabled = false
            end
        end

        -- Particles already out go at once (TimeScale isn't touched: the VFX's clock owns
        -- it)
        if descendant:IsA("ParticleEmitter") then
            descendant:Clear()
        end
    end

    maid:Add(function()
        for _, data in toRestore do
            if not data.Object or not data.Object.Parent then
                continue
            end
            data.Object[data.Property] = data.Value
        end
        table.clear(toRestore)
    end)
end

local function changeScale(unitModel: Model, maid: Maid.Class)
    local originalScale = unitModel:GetScale()
    unitModel:ScaleTo(0.00001)

    maid:Add(function()
        if not unitModel or not unitModel.Parent then
            return
        end
        unitModel:ScaleTo(originalScale)
    end)
end

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local maid = Maid.new()
    replica.Maid:Add(maid)

    if replica.Data.Hidden then
        hide(unitModel, maid)
        -- changeScale(unitModel, maid)
    end

    replica:OnSet({ "Hidden" }, function(newValue)
        if newValue then
            hide(unitModel, maid)
            -- changeScale(unitModel, maid)
            return
        end
        maid:Destroy()
    end)
end
