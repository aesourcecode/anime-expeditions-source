--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Which properties belong in which categories per type, for the Clipboard, the Shifter, their
    paste (ClipShiftFix) and the Randomizer.
      TYPE_NAMES, TYPE_ITEM_KEYS, SECTIONS, SECTION_RANK; sectionRank(name, i), sortSections(list)
      merge(TypeRegistry, peSections, excludeProps, keepFn) -> sections, propTypeMap
        sections = { { name = "CategoryA", props = { "PropX", ... } }, ... } in display order
        propTypeMap = { PropX = { "Part", "Beam" }, PropY = { "PE" }, ... }
        A property in several groups shows only in the FIRST that claims it (TYPE_NAMES order).
        keepFn(typeName, prop) may drop props; PE props come as typeName "PE".
      randomizableSections(TypeRegistry, peSections, RandomizerRules, excludeSet) -> as merge
      randomizableSectionsByType(TypeRegistry, peSections, RandomizerRules, selectedTypeNames) -> list
]]

local PropertyCatalog = {}

-- The order the TypeRegistry types' sections are built in; PE sections come last
-- (peSections).
PropertyCatalog.TYPE_NAMES = {
    "Part",
    "Beam",
    "BeamNative",
    "PointLight",
    "Sound",
    "Trail",
    "TrailEmitter",
    "Highlight",
    "Attachment",
    "Model",
    "Lightning",
    "CameraShake",
    "Rocks",
    "Rope",
    "Distortion",
    "Container",
    "Matte",
    "Force",
    "Reactor",
    "Blur",
    "Bloom",
    "ColorCorrection",
    "Atmosphere",
    "ImageLabel",
    "PE"
}

-- TypeData clipboard groups carry the Properties panel's section names and members, so
-- the Clipboard, Shifter and Randomizer mirror the panel.

-- Display order shared by the Properties panel (WidgetSections.buildTypeSection, the
-- Blender box), the Clipboard / Shifter categories and the Randomizer: Emission,
-- Appearance (Light / Scale stand in), Blender, Decals, Spawn, Shape, Texture, Motion,
-- Flipbook, the rest as authored, Events, Advanced.
PropertyCatalog.SECTION_RANK = {
    Emission = 10,
    Appearance = 20,
    Light = 20,
    Scale = 20,
    Blender = 25,
    Decals = 26,
    Spawn = 30,
    Shape = 35,
    Texture = 36,
    Motion = 40,
    Flipbook = 41,
    ["Mesh Frames"] = 42,
    Events = 100,
    Advanced = 1000
}

-- Rank for a section name; unlisted sections keep their authored order after Motion.
function PropertyCatalog.sectionRank(name, authoredIndex)
    return PropertyCatalog.SECTION_RANK[name] or (50 + (authoredIndex or 0))
end

-- Stable sort of {name = ...} entries by rank.
function PropertyCatalog.sortSections(list)
    local ranked = {}
    for index, entry in ipairs(list) do
        ranked[index] = { entry = entry, rank = PropertyCatalog.sectionRank(entry.name, index), index = index }
    end
    table.sort(ranked, function(a, b)
        if a.rank ~= b.rank then
            return a.rank < b.rank
        end
        return a.index < b.index
    end)
    local sorted = {}
    for index, item in ipairs(ranked) do
        sorted[index] = item.entry
    end
    return sorted
end

-- Type name -> the ctx field holding its selected items, for per-type paste and shift
-- writes (ToolPanels re-exports it). The names are also the UI's section refs (UI.Part
-- ...), which PropertyInputsEmitType pairs.
PropertyCatalog.TYPE_ITEM_KEYS = {
    Part = "selectedParts",
    Beam = "selectedBeams",
    BeamNative = "selectedBeamNatives",
    PointLight = "selectedPointLights",
    Highlight = "selectedHighlights",
    TrailEmitter = "selectedTrailEmitters",
    Trail = "selectedTrails",
    Attachment = "selectedAttachments",
    Model = "selectedModels",
    Blur = "selectedBlurs",
    Bloom = "selectedBlooms",
    ColorCorrection = "selectedColorCorrections",
    Atmosphere = "selectedAtmospheres",
    ImageLabel = "selectedImageLabels",
    Lightning = "selectedLightnings",
    CameraShake = "selectedCameraShakes",
    Sound = "selectedSounds",
    Rocks = "selectedRocks",
    Rope = "selectedRopes",
    Distortion = "selectedDistortions",
    Container = "selectedContainers",
    Matte = "selectedMattes",
    Force = "selectedForces",
    Reactor = "selectedReactors",
    PE = "selectedPEs"
}

-- One row per type section of the Properties panel: the ctx bucket of selected items, the
-- UI ref of the section's frame, its title, and the Populate function that fills it. In
-- the order SelectionHandler shows the sections, which the Tabs view watches. `native`
-- marks the three that are not transformed items: SelectionHandler repopulates those from
-- their own listeners.
PropertyCatalog.SECTIONS = {
    { key = "selectedParts", section = "MeshSection", title = "Meshes", populate = "populateParts" },
    { key = "selectedBeams", section = "BeamSection", title = "Beams", populate = "populateBeams" },
    { key = "selectedPointLights", section = "PointLightSection", title = "Lights", populate = "populatePointLights" },
    { key = "selectedHighlights", section = "HighlightSection", title = "Highlights", populate = "populateHighlights" },
    {
        key = "selectedTrailEmitters",
        section = "TrailEmitterSection",
        title = "TrailEmitters",
        populate = "populateTrailEmitters"
    },
    { key = "selectedTrails", section = "TrailSection", title = "Trails", populate = "populateTrails", native = true },
    {
        key = "selectedBeamNatives",
        section = "BeamNativeSection",
        title = "BeamNatives",
        populate = "populateBeamNatives",
        native = true
    },
    {
        key = "selectedAttachments",
        section = "AttachmentSection",
        title = "Attachments",
        populate = "populateAttachments"
    },
    { key = "selectedModels", section = "ModelSection", title = "Models", populate = "populateModels" },
    { key = "selectedBlurs", section = "BlurSection", title = "Blurs", populate = "populateBlurs" },
    { key = "selectedBlooms", section = "BloomSection", title = "Blooms", populate = "populateBlooms" },
    {
        key = "selectedColorCorrections",
        section = "ColorCorrectionSection",
        title = "ColorCorrections",
        populate = "populateColorCorrections"
    },
    {
        key = "selectedAtmospheres",
        section = "AtmosphereSection",
        title = "Atmospheres",
        populate = "populateAtmospheres"
    },
    {
        key = "selectedImageLabels",
        section = "ImageLabelSection",
        title = "ImageLabels",
        populate = "populateImageLabels"
    },
    { key = "selectedPEs", section = "PESection", title = "Particles", populate = "populatePEs", native = true },
    { key = "selectedLightnings", section = "LightningSection", title = "Lightnings", populate = "populateLightnings" },
    {
        key = "selectedCameraShakes",
        section = "CameraShakeSection",
        title = "Camera Shakes",
        populate = "populateCameraShakes"
    },
    { key = "selectedSounds", section = "SoundSection", title = "Sounds", populate = "populateSounds" },
    { key = "selectedRocks", section = "RocksSection", title = "Rocks", populate = "populateRocks" },
    { key = "selectedRopes", section = "RopeSection", title = "Ropes", populate = "populateRopes" },
    {
        key = "selectedDistortions",
        section = "DistortionSection",
        title = "Distortions",
        populate = "populateDistortions"
    },
    { key = "selectedContainers", section = "ContainerSection", title = "Containers", populate = "populateContainers" },
    { key = "selectedMattes", section = "MatteSection", title = "Mattes", populate = "populateMattes" },
    { key = "selectedForces", section = "ForceSection", title = "Forces", populate = "populateForces" },
    { key = "selectedReactors", section = "ReactorSection", title = "Reactors", populate = "populateReactors" }
}

-- The Clipboard, the Shifter and ClipShiftFix's paste rely on this return shape and
-- category order.
function PropertyCatalog.merge(TypeRegistry, peSections, excludeProps, keepFn)
    local catOrder, catMap = {}, {} -- catOrder = ordered names, catMap[name] = {props seen set, props array}
    local propTypeMap = {} -- propName -> {typeName, ...}
    local propFirstGroup = {} -- propName -> first group that claimed it, so cross-group duplicates render once
    local T_ = TypeRegistry and TypeRegistry.Types or {}
    -- Collect from all TypeRegistry types. A group marked `borrowed` lists props that
    -- belong to other types (a mesh's Reactor group, TypeDataReactor.giveTo): it is
    -- collected after every other group, so each prop keeps the category its own type
    -- gave it and the group claims only what no other type lists.
    for _, borrowedPass in ipairs({ false, true }) do
        for _, typeName in ipairs(PropertyCatalog.TYPE_NAMES) do
            local cb = T_[typeName] and T_[typeName].clipboard or {}
            for _, cat in ipairs(cb) do
                if (cat.borrowed == true) ~= borrowedPass then
                    continue
                end
                if not catMap[cat.name] then
                    catMap[cat.name] = { seen = {}, props = {} }
                    catOrder[#catOrder + 1] = cat.name
                end
                local cm = catMap[cat.name]
                for _, prop in ipairs(cat.props) do
                    if excludeProps and excludeProps[prop] then
                        continue
                    end
                    if keepFn and not keepFn(typeName, prop) then
                        continue
                    end
                    local firstGroup = propFirstGroup[prop]
                    if firstGroup and firstGroup ~= cat.name then
                        -- Claimed by an earlier group: mapped there only.
                    else
                        if not cm.seen[prop] then
                            cm.seen[prop] = true
                            cm.props[#cm.props + 1] = prop
                        end
                        propFirstGroup[prop] = cat.name
                    end
                    if not propTypeMap[prop] then
                        propTypeMap[prop] = {}
                    end
                    local found = false
                    for _, t in ipairs(propTypeMap[prop]) do
                        if t == typeName then
                            found = true
                            break
                        end
                    end
                    if not found then
                        table.insert(propTypeMap[prop], typeName)
                    end
                end
            end
        end
    end
    -- A caller may pass no PE sections.
    for _, cat in ipairs(peSections or {}) do
        if not catMap[cat.name] then
            catMap[cat.name] = { seen = {}, props = {} }
            catOrder[#catOrder + 1] = cat.name
        end
        local cm = catMap[cat.name]
        for _, prop in ipairs(cat.props) do
            if excludeProps and excludeProps[prop] then
                continue
            end
            if keepFn and not keepFn("PE", prop) then
                continue
            end
            local firstGroup = propFirstGroup[prop]
            if firstGroup and firstGroup ~= cat.name then
                -- Claimed by a TypeRegistry group already.
            else
                if not cm.seen[prop] then
                    cm.seen[prop] = true
                    cm.props[#cm.props + 1] = prop
                end
                propFirstGroup[prop] = cat.name
            end
            if not propTypeMap[prop] then
                propTypeMap[prop] = {}
            end
            local found = false
            for _, t in ipairs(propTypeMap[prop]) do
                if t == "PE" then
                    found = true
                    break
                end
            end
            if not found then
                table.insert(propTypeMap[prop], "PE")
            end
        end
    end
    local result = {}
    for _, name in ipairs(catOrder) do
        result[#result + 1] = { name = name, props = catMap[name].props }
    end
    return PropertyCatalog.sortSections(result), propTypeMap
end

-- merge() kept to the props RandomizerRules.derive gives a rule, in the same shape. Each
-- prop's rule comes from its first non-PE type; PE-only props are dropped (the per-type
-- variant below keeps them). randomizerExcludeSet: an optional {[propKey] = true} of more
-- props to skip.
function PropertyCatalog.randomizableSections(TypeRegistry, peSections, RandomizerRules, randomizerExcludeSet)
    local sections, propTypeMap = PropertyCatalog.merge(TypeRegistry, peSections, randomizerExcludeSet)
    local filtered = {}
    for _, sec in ipairs(sections) do
        local keptProps = {}
        for _, prop in ipairs(sec.props) do
            local types = propTypeMap[prop]
            if not types or #types == 0 then
                continue
            end
            local hasNonPE = false
            for _, t in ipairs(types) do
                if t ~= "PE" then
                    hasNonPE = true
                    break
                end
            end
            if not hasNonPE then
                continue
            end
            -- Types rarely differ in a key's propDef; derive handles that per type when
            -- it writes.
            local firstType
            for _, t in ipairs(types) do
                if t ~= "PE" then
                    firstType = t
                    break
                end
            end
            local propDef
            local typeDef = TypeRegistry.Types and TypeRegistry.Types[firstType]
            if typeDef and typeDef.properties then
                propDef = typeDef.properties[prop]
            end
            local rule = RandomizerRules.derive(firstType, prop, propDef)
            if rule then
                table.insert(keptProps, prop)
            end
        end
        if #keptProps > 0 then
            table.insert(filtered, { name = sec.name, props = keptProps })
        end
    end
    return filtered, propTypeMap
end

-- Like randomizableSections without the cross-type dedupe: one entry per (type,
-- category), so the Randomize panel mirrors the Properties panel and a prop is ticked per
-- type. selectedTypeNames: a set of the types to list; nil lists all, {} none. Returns {
-- typeName, name, props } in TYPE_NAMES order, then each type's clipboard order.
function PropertyCatalog.randomizableSectionsByType(TypeRegistry, peSections, RandomizerRules, selectedTypeNames)
    local result = {}
    local T_ = TypeRegistry and TypeRegistry.Types or {}
    for _, typeName in ipairs(PropertyCatalog.TYPE_NAMES) do
        if selectedTypeNames and not selectedTypeNames[typeName] then
            continue
        end
        local typeDef = T_[typeName]
        -- PE has no TypeRegistry entry: peSections give its props, and a nil propDef
        -- sends derive to its PE_PROP_TYPES map.
        local cb
        if typeName == "PE" then
            cb = peSections or {}
        else
            if not typeDef then
                continue
            end
            cb = typeDef.clipboard or {}
        end
        local sectionOrder = {}
        local sectionMap = {}
        local function addToSection(name, prop)
            if not sectionMap[name] then
                sectionMap[name] = {}
                table.insert(sectionOrder, name)
            end
            for _, existing in ipairs(sectionMap[name]) do
                if existing == prop then
                    return
                end
            end
            table.insert(sectionMap[name], prop)
        end
        for _, cat in ipairs(cb) do
            for _, prop in ipairs(cat.props) do
                local propDef = typeDef and typeDef.properties and typeDef.properties[prop] or nil
                local rule = RandomizerRules.derive(typeName, prop, propDef)
                if rule then
                    addToSection(cat.name, prop)
                end
            end
        end
        local typeSections = {}
        for _, name in ipairs(sectionOrder) do
            table.insert(typeSections, { typeName = typeName, name = name, props = sectionMap[name] })
        end
        for _, entry in ipairs(PropertyCatalog.sortSections(typeSections)) do
            table.insert(result, entry)
        end
    end
    return result
end

return PropertyCatalog
