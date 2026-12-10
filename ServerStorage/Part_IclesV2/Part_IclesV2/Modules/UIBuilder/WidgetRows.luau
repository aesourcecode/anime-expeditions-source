--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetRows  -  one builder per row type of the Properties panel, and buildTypeSection, which
    lays a type's sections and rows out from its row definitions.
    Loaded by Widgets.luau after WidgetSections; adds buildTypeSection to W.
]]

local C = require(script.Parent.Constants)
local PropertyCatalog = require(script.Parent.Parent.PropertyCatalog)
local BuildPacer = require(script.Parent.BuildPacer)
local T = C.T
local LAYOUT = C.LAYOUT

return function(W)
    local addCorner, addListLayout = W.addCorner, W.addListLayout

    -- Type sections' order in the list: each type has its own place, so none tie.
    local TYPE_ORDER = {
        Meshes = 0,
        Beams = 1,
        Lights = 2,
        Highlights = 3,
        Trails = 4,
        BeamNatives = 5,
        TrailEmitters = 6,
        Lightnings = 7,
        ["Camera Shakes"] = 8,
        Rocks = 9,
        Ropes = 10,
        Distortions = 11,
        Attachments = 12,
        Models = 13,
        Particles = 14,
        Blurs = 15,
        Blooms = 16,
        ColorCorrections = 17,
        Atmospheres = 18,
        ImageLabels = 19,
        Sounds = 20,
        Containers = 21,
        Forces = 22,
        Reactors = 23
    }

    -- Classic's labels are one line, cut off: a row with a long label may name a shorter
    -- one for it.
    local function forMode(rowDef)
        if rowDef.classicLabel and C.MODE.Structure.Classic then
            rowDef = table.clone(rowDef)
            rowDef.label = rowDef.classicLabel
        end
        return rowDef
    end

    local ROW_BUILDERS = {}
    ROW_BUILDERS.select = function(r, sb, d, ri)
        r[d.key] = {}
        W.makeRow(sb, d.label, function(p)
            local btn, frame, selLbl, dotsBtn = W.makeSelectButton(d.key, nil, d.color)
            frame.Parent = p
            r[d.key].graphBtn = btn
            r[d.key].selectLabel = selLbl
            r[d.key].dotsBtn = dotsBtn
            return frame
        end, ri)
    end
    ROW_BUILDERS.graph = function(r, sb, d, ri)
        r[d.key] = {}
        local row = W.makeRow(sb, d.label, function(p)
            local refs = W.makeGraphRow(d.key, nil)
            refs.frame.Parent = p
            r[d.key] = refs
            return refs.frame
        end, ri)
        r[d.key].row = row
    end
    ROW_BUILDERS.color = function(r, sb, d, ri)
        r[d.key] = {}
        local row = W.makeRow(sb, d.label, function(p)
            local refs = W.makeColorRow(d.key, nil)
            refs.frame.Parent = p
            r[d.key] = refs
            return refs.frame
        end, ri)
        r[d.key].row = row
    end
    -- Every row builder stores its row Frame as r[d.key].row, so callers show or hide it
    -- directly.
    ROW_BUILDERS.input = function(r, sb, d, ri)
        r[d.key] = {}
        local row = W.makeRow(sb, d.label, function(p)
            local tb, frame = W.makeInput(d.key, nil, d.default or "0", d.placeholder)
            frame.Parent = p
            r[d.key].input = tb
            return frame
        end, ri)
        r[d.key].row = row
    end
    ROW_BUILDERS.toggle = function(r, sb, d, ri)
        r[d.key] = {}
        local row = W.makeRow(sb, d.label, function(p)
            local tog, wrap = W.makeToggleInBlob(d.key .. "Toggle", nil)
            wrap.Parent = p
            r[d.key].toggle = tog
            return wrap
        end, ri)
        r[d.key].row = row
    end
    ROW_BUILDERS.dropdown = function(r, sb, d, ri)
        r[d.key] = {}
        local row = W.makeRow(sb, d.label, function(p)
            local btn, frame, soc = W.makeDropdown(d.key, nil, d.options, d.default)
            frame.Parent = p
            r[d.key].dropdown = btn
            r[d.key].setOnChanged = soc
            return frame
        end, ri)
        r[d.key].row = row
    end
    ROW_BUILDERS.expandable_select = function(r, sb, d, ri)
        local ac = {}
        for _, a in ipairs({ "X", "Y", "Z" }) do
            table.insert(ac, {
                key = d.key .. a,
                label = a,
                builder = function(p, i)
                    return W.makeAxisGraphRow(p, a, T["Axis" .. a], i, true)
                end
            })
        end
        local _, elems, batchBtn, getChecked = W.makeExpandable(sb, d.label, ac, ri, true)
        for _, a in ipairs({ "X", "Y", "Z" }) do
            r[d.key .. a] = elems[d.key .. a]
        end
        r[d.key .. "_batchBtn"] = batchBtn
        r[d.key .. "_getChecked"] = getChecked
    end
    ROW_BUILDERS.expandable_input = function(r, sb, d, ri)
        local ac = {}
        for _, a in ipairs({ "X", "Y", "Z" }) do
            table.insert(ac, {
                key = d.key .. a,
                label = a,
                builder = function(p, i)
                    return W.makeAxisInputRow(p, a, T["Axis" .. a], i, d.placeholder)
                end
            })
        end
        local _, elems = W.makeExpandable(sb, d.label, ac, ri)
        for _, a in ipairs({ "X", "Y", "Z" }) do
            r[d.key .. a] = elems[d.key .. a]
        end
    end
    -- A small `*` button on the row's LabelBlob, stored on its refs;
    -- Connectors.cConfigButton wires it.
    local function addConfigCog(refTable, rowFrame, d)
        if not d.config then
            return
        end
        local labelBlob = rowFrame:FindFirstChild("LabelBlob")
        if not labelBlob then
            return
        end
        local cog = Instance.new("TextButton")
        cog.Name = d.key .. "ConfigBtn"
        cog.BackgroundColor3 = T.BlobBg
        cog.BackgroundTransparency = T.BlobAlpha
        cog.Text = "*"
        cog.TextColor3 = T.BrightGold
        cog.Font = T.Font
        cog.TextSize = 11
        cog.Size = UDim2.new(0, 16, 0, 16)
        cog.AnchorPoint = Vector2.new(0, 0.5)
        cog.Position = UDim2.new(0, 2, 0.5, 0)
        cog.BorderSizePixel = 0
        cog.Parent = labelBlob
        addCorner(cog, UDim.new(0, 3))
        table.insert(W.getThemed().blobs, cog)
        local labelInst = labelBlob:FindFirstChild("Label")
        if labelInst then
            labelInst.Position = UDim2.new(0, 22, 0, 0)
            labelInst.Size = UDim2.new(1, -22, 1, 0)
            -- The row's label slot fits it to its column less the cog (Widgets.makeRow).
            labelInst:SetAttribute("_labelInset", 22)
            W.fitRowLabel(labelInst, LAYOUT.LabelWidth - 22)
        end
        refTable.configBtn = cog
        refTable.configKind = d.config
    end

    local function buildInlineAxis(r, sb, d, ri, maker)
        local axes = d.axes or { "X", "Y", "Z" }
        -- evenAttrs rides in the row's config beside the axis-link data; only
        -- makeInlineAxisInput reads it.
        local evenAttrs = d.config and d.config.evenAttrs or nil
        W.makeRow(sb, d.label, function(p)
            local refs = maker(p, d.key, axes, ri, d.placeholder, evenAttrs)
            refs.row.Size = UDim2.new(1, 0, 1, 0)
            refs.row.Position = UDim2.new(0, 0, 0, 0)
            r[d.key] = refs
            addConfigCog(r[d.key], p, d)
            return refs.row
        end, ri)
    end
    ROW_BUILDERS.axis_select = function(r, sb, d, ri)
        buildInlineAxis(r, sb, d, ri, W.makeInlineAxisSelect)
    end
    ROW_BUILDERS.axis_graph_select = function(r, sb, d, ri)
        buildInlineAxis(r, sb, d, ri, W.makeInlineAxisGraphSelect)
    end
    ROW_BUILDERS.axis_input = function(r, sb, d, ri)
        buildInlineAxis(r, sb, d, ri, W.makeInlineAxisInput)
    end
    ROW_BUILDERS.link_axes = function(r, sb, d, ri)
        r[d.key] = {}
        local row = W.makeRow(sb, d.label, function(p)
            local refs = W.makeInlineAxisToggle(p, d.key, d.groups)
            r[d.key] = refs
            return refs.frame
        end, ri)
        r[d.key].row = row
    end
    ROW_BUILDERS.toggle_group = function(r, sb, d, ri)
        r[d.key] = {}
        W.makeRow(sb, d.label, function(p)
            local tog, wrap = W.makeToggleInBlob(d.key .. "Toggle", nil)
            wrap.Parent = p
            r[d.key].toggle = tog
            return wrap
        end, ri)
        if d.children then
            local cf = Instance.new("Frame")
            cf.Name = d.key .. "Fields"
            cf.BackgroundTransparency = 1
            cf.Size = UDim2.new(1, 0, 0, 0)
            cf.AutomaticSize = Enum.AutomaticSize.Y
            cf.LayoutOrder = ri + 100
            cf.Parent = sb
            addListLayout(cf, 3)
            r[d.key].fields = cf
            for ci, cDef in ipairs(d.children) do
                cDef = forMode(cDef)
                local cb = ROW_BUILDERS[cDef.type]
                if cb then
                    cb(r, cf, cDef, ci)
                end
                BuildPacer.step()
            end
        end
    end
    ROW_BUILDERS.path = function(r, sb, d, ri)
        r[d.key] = {}
        -- .row as other rows have it, so a mode (Lightning's TargetMode) can hide picker
        -- rows.
        r[d.key].row = W.makeRow(sb, d.label, function(p)
            local lbl, frame = W.makePathLabel(d.key, nil)
            frame.Parent = p
            r[d.key].label = lbl
            addConfigCog(r[d.key], p, d)
            return frame
        end, ri)
    end
    -- A row of buttons acting on the selection: d.buttons = { { key, text }, ... }; the
    -- section's own wiring connects r[d.key].buttons[key].
    ROW_BUILDERS.buttons = function(r, sb, d, ri)
        r[d.key] = { buttons = {} }
        local count = #d.buttons
        local gap = 4
        local row = W.makeRow(sb, d.label, function(p)
            local holder = Instance.new("Frame")
            holder.Name = d.key
            holder.BackgroundTransparency = 1
            holder.Parent = p
            addListLayout(holder, gap, Enum.FillDirection.Horizontal)
            for index, spec in ipairs(d.buttons) do
                local button = W.makeButton(
                    d.key .. spec.key,
                    holder,
                    spec.text,
                    UDim2.new(1 / count, -gap * (count - 1) / count, 1, 0)
                )
                button.LayoutOrder = index
                r[d.key].buttons[spec.key] = button
            end
            return holder
        end, ri)
        r[d.key].row = row
    end
    -- The item's Hit Filter as the Events section shows it: r[d.key] = { row, label,
    -- dotsBtn }, wired by EventsConnectors.wireHitFilter and filled by
    -- EventsPopulate.populateHitFilter.
    ROW_BUILDERS.hit_filter = function(r, sb, d, ri)
        -- Required at build, not load: WidgetEventShapes requires Widgets, which loads
        -- this file.
        local shapes = require(script.Parent.WidgetEventShapes).current()
        local ref = {}
        ref.row = W.makeRow(sb, d.label, function(p)
            local holder = Instance.new("Frame")
            holder.Name = d.key
            holder.BackgroundTransparency = 1
            holder.Parent = p
            ref.label, ref.dotsBtn = shapes.summary(holder)
            return holder
        end, ri)
        r[d.key] = ref
    end
    ROW_BUILDERS.wip = function(r, sb, d, ri)
        r[d.key] = {}
        W.makeRow(sb, d.label, function(p)
            local f = W.makeBlob(d.key .. "Wip", nil, UDim2.new(1, -LAYOUT.ContentOffset, 0, LAYOUT.RowHeight))
            local lbl = Instance.new("TextLabel")
            lbl.BackgroundTransparency = 1
            lbl.Text = "WIP"
            lbl.TextColor3 = T.DarkGold
            lbl.Font = T.Font
            lbl.TextSize = 9
            lbl.TextXAlignment = Enum.TextXAlignment.Center
            lbl.Size = UDim2.new(1, 0, 1, 0)
            lbl.Parent = f
            f.Parent = p
            return f
        end, ri)
    end

    -- Returns the type's section frame, its row refs by key, and each group's frame by
    -- name (the live one in the list and the Tabs view alike, so a fill hides a whole
    -- group through it).
    function W.buildTypeSection(scrollParent, typeName, propDefs, order)
        local typeContainer, typeBody =
            W.makeSection(scrollParent, typeName, TYPE_ORDER[typeName] or order, false, typeName, 1)
        local r = {}
        local groups = {}
        -- PropertyCatalog.SECTION_RANK orders sections; array order only orders those it
        -- does not name.
        for si, secDef in ipairs(propDefs) do
            local group, secBody = W.makeSection(
                typeBody,
                secDef.name,
                PropertyCatalog.sectionRank(secDef.name, si),
                secDef.collapsed,
                typeName .. "/" .. secDef.name
            )
            groups[secDef.name] = group
            for ri, rowDef in ipairs(secDef.rows) do
                rowDef = forMode(rowDef)
                local builder = ROW_BUILDERS[rowDef.type]
                if builder then
                    builder(r, secBody, rowDef, ri)
                end
                -- Path and axis rows add their asterisk as they build; any other row with
                -- a `config` gets it here.
                local built = r[rowDef.key]
                if rowDef.config and type(built) == "table" and built.row and not built.configBtn then
                    addConfigCog(built, built.row, rowDef)
                end
                BuildPacer.step()
            end
        end
        return typeContainer, r, groups
    end
end
