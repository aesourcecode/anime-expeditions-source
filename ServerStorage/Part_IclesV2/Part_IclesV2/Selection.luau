--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Selection: sorts a selection into transformed items, raw emitters and their parents, and writes
    a property to one bucket's items.
    (ctx) -> { classifySelection(selected), writeFor<X>(propName, value) per bucket,
      copySettings(item), pasteSettings(item), redirectInternals(rawSelection) }
]]

local Log = require(script.Parent.Modules.Part.Log)

return function(ctx)
    local TypeRegistry = ctx.TypeRegistry
    local util = ctx.util

    local readProp = function(item, propName)
        return util.readProp(TypeRegistry, item, propName)
    end
    local writeProp = function(item, propName, value)
        util.writeProp(TypeRegistry, item, propName, value)
    end

    local Selection = {}

    -- The plugin's own children under a transformed item; INTERNAL_CONTAINERS match
    -- anywhere up the ancestor chain too.
    local INTERNAL_NAMES = {
        [TypeRegistry.CONFIG_NAME] = true,
        RenderTemplate = true,
        EmitParent = true,
        Link = true,
        AccelTarget = true,
        Target = true,
        GraphBlender = true,
        Factors = true,
        BakedFactors = true,
        MeshFlipbooks = true,
        BeamFlipbooks = true,
        ImageFlipbooks = true,
        MatteField = true,
        MatteFlipbooks = true,
        MatteMaskFlipbooks = true
    }
    local INTERNAL_CONTAINERS = {
        [TypeRegistry.CONFIG_NAME] = true,
        Factors = true,
        BakedFactors = true,
        GraphBlender = true,
        MeshFlipbooks = true,
        BeamFlipbooks = true,
        ImageFlipbooks = true,
        MeshFrames = true,
        MatteField = true,
        MatteFlipbooks = true,
        MatteMaskFlipbooks = true
    }

    function Selection.writeForParts(propName, value)
        for _, v in ipairs(ctx.selectedParts) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForBeams(propName, value)
        for _, v in ipairs(ctx.selectedBeams) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForBeamNatives(propName, value)
        for _, v in ipairs(ctx.selectedBeamNatives) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForTrails(propName, value)
        for _, v in ipairs(ctx.selectedTrails) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForPointLights(propName, value)
        for _, v in ipairs(ctx.selectedPointLights) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForHighlights(propName, value)
        for _, v in ipairs(ctx.selectedHighlights) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForTrailEmitters(propName, value)
        for _, v in ipairs(ctx.selectedTrailEmitters) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForAttachments(propName, value)
        for _, v in ipairs(ctx.selectedAttachments) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForModels(propName, value)
        for _, v in ipairs(ctx.selectedModels) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForBlurs(propName, value)
        for _, v in ipairs(ctx.selectedBlurs) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForBlooms(propName, value)
        for _, v in ipairs(ctx.selectedBlooms) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForColorCorrections(propName, value)
        for _, v in ipairs(ctx.selectedColorCorrections) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForAtmospheres(propName, value)
        for _, v in ipairs(ctx.selectedAtmospheres) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForImageLabels(propName, value)
        for _, v in ipairs(ctx.selectedImageLabels) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForLightnings(propName, value)
        for _, v in ipairs(ctx.selectedLightnings) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForSounds(propName, value)
        for _, v in ipairs(ctx.selectedSounds) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForCameraShakes(propName, value)
        for _, v in ipairs(ctx.selectedCameraShakes) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForRocks(propName, value)
        for _, v in ipairs(ctx.selectedRocks) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForContainers(propName, value)
        for _, v in ipairs(ctx.selectedContainers) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForMattes(propName, value)
        for _, v in ipairs(ctx.selectedMattes) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForForces(propName, value)
        for _, v in ipairs(ctx.selectedForces) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForReactors(propName, value)
        for _, v in ipairs(ctx.selectedReactors) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForDistortions(propName, value)
        for _, v in ipairs(ctx.selectedDistortions) do
            writeProp(v, propName, value)
        end
    end
    function Selection.writeForRopes(propName, value)
        for _, v in ipairs(ctx.selectedRopes) do
            writeProp(v, propName, value)
        end
    end

    -- Transformed means the marker attribute AND the PartIcleProperties child, as
    -- TypeData's classChecks test: a half-stamped item is Migrate's to repair, not routed
    -- as another type.
    local CONFIG_NAME = TypeRegistry.CONFIG_NAME
    local function _isFullyTransformed(v)
        return v:GetAttribute("Transformed") and v:FindFirstChild(CONFIG_NAME) ~= nil
    end

    -- The classes a transformed item other than a Model can be.
    local TRANSFORMABLE_CLASSES = {
        "BasePart",
        "Beam",
        "Trail",
        "Light",
        "Sound",
        "Highlight",
        "Attachment",
        "BlurEffect",
        "BloomEffect",
        "ColorCorrectionEffect",
        "Atmosphere",
        "ImageLabel"
    }
    local function isTransformableClass(instance)
        for _, className in ipairs(TRANSFORMABLE_CLASSES) do
            if instance:IsA(className) then
                return true
            end
        end
        return false
    end

    -- What a selected container can hold that the panels show. The engine filters the
    -- tree by it (QueryDescendants), so a map of thousands of plain parts costs no Luau
    -- loop on every click. A class matches as IsA.
    local HELD_SELECTOR = "[$Transformed], ParticleEmitter, Trail, Beam, Highlight"

    function Selection.classifySelection(selected)
        local parts, transformed, validParents = {}, {}, {}
        local showEmit, showTransform = false, false
        local collectedPEs = {}
        local collectedTrails = {}
        local collectedBeams = {}
        local collectedHighlights = {}
        local selectedModels = {}
        local transformedSet = {}
        local peSet = {}
        local trailSet = {}
        local beamSet = {}
        local highlightSet = {}
        local modelSet = {}

        local function findTransformedAncestor(inst)
            local cur = inst.Parent
            while cur and cur ~= game do
                if cur:GetAttribute("Transformed") then
                    return cur
                end
                cur = cur.Parent
            end
            return nil
        end

        -- True only when a transformed item sits strictly between inst and root: a
        -- container selected inside another emitter's RenderTemplate still collects its
        -- own PEs, Trails and Beams.
        local function isInsideTransformedBelow(inst, root)
            local cur = inst.Parent
            while cur and cur ~= root and cur ~= game do
                if cur:GetAttribute("Transformed") then
                    return true
                end
                cur = cur.Parent
            end
            return false
        end

        local function isPluginInternal(inst)
            if inst.Name == "RenderTemplate" then
                return true
            end
            if INTERNAL_NAMES[inst.Name] then
                local p = inst.Parent
                if p and p:GetAttribute("Transformed") then
                    return true
                end
            end
            local cur = inst.Parent
            while cur and cur ~= game do
                if INTERNAL_CONTAINERS[cur.Name] then
                    return true
                end
                if cur:GetAttribute("Transformed") then
                    return false
                end
                cur = cur.Parent
            end
            return false
        end

        local function addTransformed(v)
            if not transformedSet[v] then
                transformedSet[v] = true
                table.insert(transformed, v)
            end
        end

        local function addPE(pe)
            if not peSet[pe] then
                peSet[pe] = true
                table.insert(collectedPEs, pe)
            end
        end

        local function addTrail(trail)
            if not trailSet[trail] then
                trailSet[trail] = true
                table.insert(collectedTrails, trail)
            end
        end

        -- A plain Beam: the BeamNative (directAccess) bucket.
        local function addBeam(beam)
            if not beamSet[beam] then
                beamSet[beam] = true
                table.insert(collectedBeams, beam)
            end
        end

        -- A plain Highlight: only the Hue tool edits it (HueShift tints).
        local function addHighlight(highlight)
            if not highlightSet[highlight] then
                highlightSet[highlight] = true
                table.insert(collectedHighlights, highlight)
            end
        end

        local function addModel(m)
            if not modelSet[m] then
                modelSet[m] = true
                table.insert(selectedModels, m)
            end
        end

        -- What `v` holds outside any transformed item below it (the sets keep each once),
        -- and whether a transformed item was among it.
        local function collectBelow(v)
            local found = false
            for _, c in ipairs(v:QueryDescendants(HELD_SELECTOR)) do
                if isInsideTransformedBelow(c, v) then
                    continue
                end
                if c:IsA("Model") and _isFullyTransformed(c) then
                    addModel(c)
                    addTransformed(c)
                    found = true
                elseif isTransformableClass(c) and _isFullyTransformed(c) then
                    addTransformed(c)
                    found = true
                elseif c:IsA("ParticleEmitter") then
                    addPE(c)
                elseif c:IsA("Trail") then
                    addTrail(c)
                elseif c:IsA("Beam") then
                    addBeam(c)
                elseif c:IsA("Highlight") then
                    addHighlight(c)
                end
            end
            return found
        end

        for _, v in pairs(selected) do
            if v:IsA("Model") and _isFullyTransformed(v) then
                addModel(v)
                addTransformed(v)
                validParents[v] = v
                showEmit = true
            elseif isTransformableClass(v) and _isFullyTransformed(v) then
                addTransformed(v)
                validParents[v] = v
                showEmit = true
            elseif isPluginInternal(v) then
                local ancestor = findTransformedAncestor(v)
                if ancestor then
                    addTransformed(ancestor)
                    validParents[ancestor] = ancestor
                    showEmit = true
                end
            elseif v:IsA("ParticleEmitter") then
                addPE(v)
            elseif v:IsA("Trail") then
                -- A plain Trail: the directAccess bucket, and it can be transformed into
                -- a TrailEmitter.
                addTrail(v)
                table.insert(parts, v)
                showTransform = true
            elseif v:IsA("Beam") then
                -- A plain Beam: the BeamNative bucket, and it can be transformed into a
                -- Beam emitter.
                addBeam(v)
                table.insert(parts, v)
                showTransform = true
            elseif v:IsA("Attachment") then
                -- An Attachment holding transformed items is an emit parent, as a Model
                -- or Folder is.
                if collectBelow(v) then
                    validParents[v] = v
                    showEmit = true
                end
                if v.Name ~= "RenderTemplate" then
                    table.insert(parts, v)
                    showTransform = true
                end
            elseif v:IsA("Model") or v:IsA("Folder") then
                if collectBelow(v) then
                    validParents[v] = v
                    showEmit = true
                elseif v:IsA("Model") and not _isFullyTransformed(v) then
                    table.insert(parts, v)
                    showTransform = true
                end
            else
                if collectBelow(v) then
                    showEmit = true
                    validParents[v] = v
                end
                if v:IsA("Highlight") and not _isFullyTransformed(v) then
                    addHighlight(v)
                end
                if
                    (
                        v:IsA("BasePart")
                        or v:IsA("Beam")
                        or v:IsA("Light")
                        or v:IsA("Sound")
                        or v:IsA("Highlight")
                        or v:IsA("Attachment")
                        or v:IsA("Model")
                        or v:IsA("BlurEffect")
                        or v:IsA("BloomEffect")
                        or v:IsA("ColorCorrectionEffect")
                        or v:IsA("Atmosphere")
                        or v:IsA("ImageLabel")
                    )
                    and not _isFullyTransformed(v)
                    and v.Name ~= "RenderTemplate"
                then
                    table.insert(parts, v)
                    showTransform = true
                end
            end
        end

        if showEmit then
            showTransform = false
        end
        return parts,
            transformed,
            validParents,
            showEmit,
            showTransform,
            collectedPEs,
            collectedTrails,
            selectedModels,
            collectedBeams,
            collectedHighlights
    end

    function Selection.copySettings(item)
        local typeDef = TypeRegistry.getTypeFor(item)
        if not typeDef then
            return
        end
        ctx.copiedData = { typeName = TypeRegistry.getTypeName(item), attrs = {} }
        if typeDef.directAccess then
            for propName, _ in pairs(typeDef.properties) do
                ctx.copiedData.attrs[propName] = TypeRegistry.read(item, propName)
            end
        else
            local config = TypeRegistry.getConfig(item)
            if not config then
                ctx.copiedData = nil
                return
            end
            for k, v in pairs(config:GetAttributes()) do
                ctx.copiedData.attrs[k] = v
            end
        end
        Log.print("Part-Icles: Copied")
    end

    function Selection.pasteSettings(item)
        if not ctx.copiedData then
            return
        end
        local targetType = TypeRegistry.getTypeName(item)
        if targetType ~= ctx.copiedData.typeName then
            Log.print("Part-Icles: Can only paste between same types")
            return
        end
        local typeDef = TypeRegistry.getTypeFor(item)
        if typeDef and typeDef.directAccess then
            for k, v in pairs(ctx.copiedData.attrs) do
                if k ~= "Enabled" then
                    TypeRegistry.write(item, k, v)
                end
            end
        else
            local config = TypeRegistry.getConfig(item)
            if not config then
                return
            end
            for k, v in pairs(ctx.copiedData.attrs) do
                if k ~= "Enabled" then
                    config:SetAttribute(k, v)
                end
            end
        end
    end

    -- A selected internal child (PartIcleProperties, RenderTemplate, GraphBlender ...)
    -- becomes its transformed item: an undo would otherwise leave the Configuration
    -- selected. Returns the same table when nothing changes.
    function Selection.redirectInternals(rawSelection)
        local needsRedirect = false
        local result = {}
        local seen = {}
        for _, v in ipairs(rawSelection) do
            local cur, ancestor, internal = v, nil, false
            while cur and cur ~= game do
                if cur:GetAttribute("Transformed") then
                    ancestor = cur
                    break
                end
                if INTERNAL_NAMES[cur.Name] then
                    internal = true
                end
                cur = cur.Parent
            end
            local target = (ancestor and internal) and ancestor or v
            if target ~= v then
                needsRedirect = true
            end
            if not seen[target] then
                seen[target] = true
                result[#result + 1] = target
            end
        end
        return needsRedirect and result or rawSelection
    end

    return Selection
end
