--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ForgeConverter: converts a Forge VFX bundle (Start / End mesh pairs, Beams, ParticleEmitters,
    Shockwave, BezierParticle and LightningBolt Attachments, sounds, camera shakes ...) into its
    Part-Icles equivalent. The original is untouched: the bundle is cloned next to it as
    `<Name>_PartIcles` and each Forge node in the clone is rewritten in place, deepest first, so nested
    effects convert before their containers. The output carries _convertedByPartIcles
    (RESERVED_ATTRS.md), so it is not converted again.

    EmitOnFinish / EmitOnImpact folders become hidden _OnDeath_EmitTargets / _OnHit_EmitTargets Folders
    on the emitter, wired as EmitTarget on the matching event.

    Known limit: nested emitters inside a spin Model emit from where they stand and do not follow the
    spin; set each one's Link to the spin emitter by hand.

    API: require(script)(ctx) -> { convert = (sourceModel) -> (out or nil, report) }
      ctx supplies Part and TypeRegistry.
      report = { successCount, skippedCount, approxCount, warnings = { string },
                 mappedTypes = { [kind] = count, skipped = { [kind] = count } } }

    Sub-modules: Helpers, CurveSampling, EffectConverters, ShockwaveConverter (+ ShockwaveModules),
    BezierConverter, LightningConverter (+ LightningTimeline), MeshAppearance, SoundConverter,
    CameraShakeConverter.
]]

local Helpers = require(script.Helpers)
local EffectConverters = require(script.EffectConverters)

local _classify = Helpers.classify

-- Folders of effects fired on the source's death or impact. The main walk skips them;
-- each converter converts its own through fctx.walkForgeSubtree.
local _NESTED_EFFECT_FOLDERS = {
    EmitOnFinish = true,
    EmitOnImpact = true,
    EmitOnHit = true
}

-- Every Forge node under root, deepest first, so nested effects convert before their
-- containers.
local function _collectForgeNodes(root)
    local entries = {}
    local function _visit(node, depth)
        if _NESTED_EFFECT_FOLDERS[node.Name] and (node:IsA("Folder") or node:IsA("Model")) then
            return
        end
        local kind = _classify(node)
        if kind then
            entries[#entries + 1] = { node = node, kind = kind, depth = depth }
        end
        for _, child in ipairs(node:GetChildren()) do
            _visit(child, depth + 1)
        end
    end
    _visit(root, 0)
    table.sort(entries, function(a, b)
        return a.depth > b.depth
    end)
    return entries
end

return function(ctx)
    local converter = {}

    function converter.convert(sourceModel)
        local report = {
            successCount = 0,
            skippedCount = 0,
            approxCount = 0,
            warnings = {},
            mappedTypes = { skipped = {} }
        }

        if not sourceModel then
            report.warnings[#report.warnings + 1] = "Selection is nil; nothing to convert."
            return nil, report
        end

        -- The source is a previous run's output.
        if sourceModel:GetAttribute("_convertedByPartIcles") then
            report.warnings[#report.warnings + 1] = string.format(
                "[warn] '%s' carries _convertedByPartIcles  -  appears to be a previous Convert run's output, not an original Forge bundle. Convert skipped. Remove the attribute manually if intentional.",
                sourceModel:GetFullName()
            )
            return nil, report
        end

        -- `_2`, `_3` ... when the name is taken, so two sources (or a re-convert) never
        -- overwrite each other.
        local outName = sourceModel.Name .. "_PartIcles"
        local outParent = sourceModel.Parent or workspace
        if outParent:FindFirstChild(outName) then
            local suffix = 2
            while outParent:FindFirstChild(outName .. "_" .. suffix) do
                suffix = suffix + 1
            end
            outName = outName .. "_" .. suffix
        end

        -- Converters destroy an attachment source (an Attachment cannot host the emitter
        -- Part), so it is wrapped in a Model that survives as the output.
        local sourceKind = _classify(sourceModel)
        local needsWrapper = sourceKind == "bezier"
            or sourceKind == "shockwave_attachment"
            or sourceKind == "lightning"
            or sourceKind == "camera_shake"
        local out
        if needsWrapper then
            out = Instance.new("Model")
            out.Name = outName
            out:SetAttribute("_convertedByPartIcles", true)
            out.Parent = outParent
            local inner = sourceModel:Clone()
            -- The wrapped clone's parent is the Model, so the authored parent is kept in
            -- _OrigForgeParent for the shape and radius lookups (Bezier, Lightning and
            -- CameraShake converters).
            local origParent = sourceModel.Parent
            if origParent and (origParent:IsA("BasePart") or origParent:IsA("Attachment")) then
                local pv = Instance.new("ObjectValue")
                pv.Name = "_OrigForgeParent"
                pv.Value = origParent
                pv.Parent = inner
            end
            inner.Parent = out
        else
            out = sourceModel:Clone()
            out.Name = outName
            out:SetAttribute("_convertedByPartIcles", true)
            out.Parent = outParent
        end

        local fctx = setmetatable({}, { __index = ctx })
        -- What is being converted: a beam's end inside it needs no copy of its part
        -- (convertBeam).
        fctx.convertRoot = out

        -- Converts a nested-effect folder into outFolder the same way: clone, then
        -- rewrite deepest first. Helpers.wireEmitTarget calls it.
        fctx.walkForgeSubtree = function(forgeFolder, outFolder)
            for _, child in ipairs(forgeFolder:GetChildren()) do
                local childClone = child:Clone()
                childClone.Parent = outFolder
            end
            for _, entry in ipairs(_collectForgeNodes(outFolder)) do
                if entry.node.Parent then
                    EffectConverters.rewriteInPlace(fctx, entry.node, entry.kind, report)
                end
            end
        end

        for _, entry in ipairs(_collectForgeNodes(out)) do
            if entry.node.Parent then
                EffectConverters.rewriteInPlace(fctx, entry.node, entry.kind, report)
            end
        end

        -- No final stripAllForge: particle and trail leaves carry emit attributes without
        -- Transformed, which a sweep would remove. Decorations may keep inert Forge
        -- attributes.

        if report.successCount == 0 and report.approxCount == 0 and #out:GetChildren() == 0 then
            out:Destroy()
            return nil, report
        end

        return out, report
    end

    return converter
end
