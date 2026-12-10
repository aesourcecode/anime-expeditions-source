--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- The Properties panel: its shell, the Tabs view and each type's section.
-- buildProperties(screenGui) -> refs.
local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local WidgetEvents = require(script.Parent.WidgetEvents)
local PropertiesTabs = require(script.Parent.PropertiesTabs)
local PropertiesShell = require(script.Parent.PropertiesShell)
local T = C.T
local LAYOUT = C.LAYOUT
local BuildProperties = {}

-- Adds the type's own Events section at the bottom of its body; returns its refs
-- (refs.<Type>.Events).
local function appendEventsTo(typeRefs, section, typeName, layoutOrder)
    if not section then
        return
    end
    local body = section:FindFirstChild("Body") or section
    typeRefs.Events = WidgetEvents.buildEventsSection(body, typeName, layoutOrder)
end

function BuildProperties.buildProperties(screenGui)
    local panel = Instance.new("Frame")
    panel.Name = "PropertiesPanel"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = T.PanelAlpha
    W.layProps(panel, function()
        return {
            Position = UDim2.new(1, -LAYOUT.PropsX, 0, LAYOUT.PropsY),
            Size = UDim2.new(0, LAYOUT.PropsWidth, 0, LAYOUT.PropsHeight)
        }
    end)
    panel.ClipsDescendants = true
    panel.Active = true
    panel.Visible = false
    panel.Parent = screenGui
    W.addCorner(panel, "Big")
    W.addStroke(panel)
    table.insert(W.getThemed().panels, panel)
    W.attachPanelBackground(panel)
    W.makeResizable(panel, 200, 100)
    -- Its rows scroll, so it gives way to a panel opened over it (PanelPush).
    W.allowPush(panel, 200, 100)
    local refs = {}

    local shell = PropertiesShell.build(W, panel)
    local header, searchWrap, scroll = shell.header, shell.searchWrap, shell.scroll
    refs.CloseButton = shell.closeButton
    refs.SearchBox = shell.searchBox

    -- Tabs view: the alternative to this list, switched from the header.
    local tabs = PropertiesTabs.create(W, panel, {
        header = header,
        searchWrap = searchWrap,
        searchBox = shell.searchBox,
        scroll = scroll,
        top = shell.top,
        scrollbar = shell.scrollbar
    })
    W.addCollapseButton(header, { searchWrap, scroll, tabs.CollapseProbe }, {
        panel = panel,
        expandedSize = UDim2.new(0, LAYOUT.PropsWidth, 0, LAYOUT.PropsHeight),
        collapsedSize = function()
            local height = type(shell.collapsedHeight) == "function" and shell.collapsedHeight()
                or shell.collapsedHeight
            return UDim2.new(0, LAYOUT.PropsWidth, 0, height)
        end,
        arrowPos = shell.arrowPosition
    })

    local Defs = require(script.Parent.BuildPropertiesDefs)()

    -- MeshGroups.Reactor is hidden by Populate/PopulateReactor while every selected mesh
    -- is in Animate.
    refs.MeshSection, refs.Part, refs.MeshGroups = W.buildTypeSection(scroll, "Meshes", Defs.partDefs, 0)
    refs.MeshSection.Visible = false
    appendEventsTo(refs.Part, refs.MeshSection, "Part", 100)
    -- Decal layers list (PopulateDecals rebuilds it per selection).
    do
        local partBody = refs.MeshSection:FindFirstChild("Body")
        if partBody then
            refs.DecalSection, refs.DecalAddBtn, refs.DecalList =
                W.makeListBox(partBody, "Decals", "+ Add Decal", "DecalAdd", "DecalList")
        end
    end
    -- Mesh Frames: frame count + Set from selection / Clear (PopulateMeshFrames wires
    -- them).
    do
        local partBody = refs.MeshSection:FindFirstChild("Body")
        local framesSection = partBody and partBody:FindFirstChild("MeshFramesSection")
        local framesBody = framesSection and framesSection:FindFirstChild("Body")
        if framesBody then
            W.makeRow(framesBody, "Frames", function(row)
                local holder = Instance.new("Frame")
                holder.Name = "FramesContent"
                holder.BackgroundTransparency = 1
                holder.Parent = row
                local layout = W.addListLayout(holder, 4, Enum.FillDirection.Horizontal)
                layout.VerticalAlignment = Enum.VerticalAlignment.Center
                refs.MeshFramesCount = W.makeLabel("Count", holder, "0", T.BrightGold, T.Font, 11)
                refs.MeshFramesCount.Size = UDim2.new(0, 30, 1, 0)
                refs.MeshFramesCount.LayoutOrder = 0
                refs.MeshFramesSetBtn =
                    W.makeButton("MeshFramesSet", holder, "Set from selection", UDim2.new(0, 104, 0, 20), T.MutedGold)
                refs.MeshFramesSetBtn.TextSize = 9
                refs.MeshFramesSetBtn.LayoutOrder = 1
                refs.MeshFramesClearBtn =
                    W.makeButton("MeshFramesClear", holder, "Clear", UDim2.new(0, 44, 0, 20), T.MutedGold)
                refs.MeshFramesClearBtn.TextSize = 9
                refs.MeshFramesClearBtn.LayoutOrder = 2
                return holder
            end, 5)
        end
    end

    refs.BeamSection, refs.Beam = W.buildTypeSection(scroll, "Beams", Defs.beamDefs, 1)
    refs.BeamSection.Visible = false
    appendEventsTo(refs.Beam, refs.BeamSection, "Beam", 100)

    do
        local beamBody = refs.BeamSection:FindFirstChild("Body")
        if beamBody then
            refs.BlenderSection, refs.BlenderAddBtn, refs.BlenderStateList =
                W.makeBlenderBox(beamBody, "AddState", "StateList")
        end
    end

    refs.PointLightSection, refs.PointLight = W.buildTypeSection(scroll, "Lights", Defs.plDefs, 2)
    refs.PointLightSection.Visible = false
    appendEventsTo(refs.PointLight, refs.PointLightSection, "PointLight", 100)

    refs.HighlightSection, refs.Highlight = W.buildTypeSection(scroll, "Highlights", Defs.hlDefs, 2)
    refs.HighlightSection.Visible = false
    appendEventsTo(refs.Highlight, refs.HighlightSection, "Highlight", 100)

    refs.TrailSection, refs.Trail = W.buildTypeSection(scroll, "Trails", Defs.trailDefs, 3)
    refs.TrailSection.Visible = false

    local BPBN = require(script.Parent.BuildPropertiesBeamNative)
    BPBN.buildSection(scroll, refs, 3)

    refs.TrailEmitterSection, refs.TrailEmitter = W.buildTypeSection(scroll, "TrailEmitters", Defs.teDefs, 3)
    refs.TrailEmitterSection.Visible = false
    appendEventsTo(refs.TrailEmitter, refs.TrailEmitterSection, "TrailEmitter", 100)

    do
        local teBody = refs.TrailEmitterSection:FindFirstChild("Body")
        if teBody then
            refs.TrailBlenderSection, refs.TrailBlenderAddBtn, refs.TrailBlenderStateList =
                W.makeBlenderBox(teBody, "TrailAddState", "TrailStateList")
        end
    end

    refs.AttachmentSection, refs.Attachment = W.buildTypeSection(scroll, "Attachments", Defs.attachDefs, 4)
    refs.AttachmentSection.Visible = false
    appendEventsTo(refs.Attachment, refs.AttachmentSection, "Attachment", 100)

    refs.ModelSection, refs.Model = W.buildTypeSection(scroll, "Models", Defs.modelDefs, 5)
    appendEventsTo(refs.Model, refs.ModelSection, "Model", 100)
    refs.ModelSection.Visible = false

    refs.PESection, refs.PE = W.buildTypeSection(scroll, "Particles", Defs.peDefs, 6)
    refs.PESection.Visible = false

    -- Blur, Bloom, ColorCorrection, Atmosphere and ImageLabel.
    local BPS = require(script.Parent.BuildPropertiesScreen)
    BPS.buildSections(scroll, refs)

    local BPL = require(script.Parent.BuildPropertiesLightning)
    BPL.buildSection(scroll, refs)

    local BPCS = require(script.Parent.BuildPropertiesCameraShake)
    BPCS.buildSection(scroll, refs)

    local BPSnd = require(script.Parent.BuildPropertiesSound)
    BPSnd.buildSection(scroll, refs)

    local BPR = require(script.Parent.BuildPropertiesRocks)
    BPR.buildSection(scroll, refs)

    local BPRope = require(script.Parent.BuildPropertiesRope)
    BPRope.buildSection(scroll, refs)

    local BPDS = require(script.Parent.BuildPropertiesDistortion)
    BPDS.buildSection(scroll, refs)

    local BPContainer = require(script.Parent.BuildPropertiesContainer)
    BPContainer.buildSection(scroll, refs)

    local BPMatte = require(script.Parent.BuildPropertiesMatte)
    BPMatte.buildSection(scroll, refs)

    local BPForce = require(script.Parent.BuildPropertiesForce)
    BPForce.buildSection(scroll, refs)

    local BPReactor = require(script.Parent.BuildPropertiesReactor)
    BPReactor.buildSection(scroll, refs)

    tabs.attach()
    refs.PropsTabs = tabs
    refs.PropsTabsHost = tabs.Host
    refs.PropsPanel = panel
    refs.PropsScroll = scroll
    return refs
end

return BuildProperties
