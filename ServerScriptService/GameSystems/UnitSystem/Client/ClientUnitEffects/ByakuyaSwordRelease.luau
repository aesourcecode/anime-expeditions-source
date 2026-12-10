local CollectionService = game:GetService("CollectionService")

local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

-- Tag the held sword (a part, or a model/accessory holding it) with this in Studio
local SWORD_TAG = "ByakuyaSword"

local TRANSPARENCY_CLASSES = {
    Part = true,
    MeshPart = true,
    UnionOperation = true,
    Decal = true,
    Texture = true
}

local ENABLED_CLASSES = {
    ParticleEmitter = true,
    Beam = true,
    Trail = true
}

-- Hides everything tagged SWORD_TAG under the unit, restoring it when the maid is cleaned
local function hideSword(unitModel: Model, maid: Maid.Class)
    local toRestore = {}

    local function hideObject(object: Instance)
        local className = object.ClassName

        if TRANSPARENCY_CLASSES[className] and object.Transparency < 1 then
            table.insert(toRestore, { Object = object, Property = "Transparency", Value = object.Transparency })
            object.Transparency = 1
        end

        if ENABLED_CLASSES[className] and object.Enabled then
            table.insert(toRestore, { Object = object, Property = "Enabled", Value = object.Enabled })
            object.Enabled = false
        end
    end

    for _, tagged in unitModel:GetDescendants() do
        if not CollectionService:HasTag(tagged, SWORD_TAG) then
            continue
        end

        hideObject(tagged)
        for _, descendant in tagged:GetDescendants() do
            hideObject(descendant)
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

-- Byakuya's Full Release lets go of his sword. Model state rather than VFX, so it isn't
-- gated on the VFX settings, and units loaded after the release start without it
return function(unitModel: Model, replica: ReplicaClient.Replica)
    local maid = Maid.new()
    replica.Maid:Add(maid)

    local attributes = replica.Data.Attributes
    if attributes and attributes.ByakuyaSwordReleased then
        hideSword(unitModel, maid)
    end

    replica:OnSet({ "Attributes", "ByakuyaSwordReleased" }, function(isReleased)
        maid:Destroy()
        if isReleased then
            hideSword(unitModel, maid)
        end
    end)
end
