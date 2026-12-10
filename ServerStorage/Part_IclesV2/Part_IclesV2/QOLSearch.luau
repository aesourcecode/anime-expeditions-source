--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The Properties panel's search: walks PropsScroll (type sections, sub-sections, rows, and the
    rows deeper in toggle groups, decal layers and Blender states), hides rows that do not match,
    and restores the collapse state when cleared.
    (ctx, UI, Connections, populate), required from QOLWiring.
]]

local PropertyCatalog = require(script.Parent.Modules.PropertyCatalog)

return function(ctx, UI, Connections, populate)
    if UI.SearchBox then
        local _searchDebounce = nil
        -- Weak keys: the frames go when the UI is rebuilt.
        local _savedBodyState = setmetatable({}, { __mode = "k" }) -- { [body] = wasVisible } before the first search
        -- Section -> its ctx selection key, read at call time.
        local _sectionCtxKey = {}
        if UI.MeshSection then
            _sectionCtxKey[UI.MeshSection] = "selectedParts"
        end
        if UI.BeamSection then
            _sectionCtxKey[UI.BeamSection] = "selectedBeams"
        end
        if UI.PointLightSection then
            _sectionCtxKey[UI.PointLightSection] = "selectedPointLights"
        end
        if UI.HighlightSection then
            _sectionCtxKey[UI.HighlightSection] = "selectedHighlights"
        end
        if UI.TrailEmitterSection then
            _sectionCtxKey[UI.TrailEmitterSection] = "selectedTrailEmitters"
        end
        if UI.TrailSection then
            _sectionCtxKey[UI.TrailSection] = "selectedTrails"
        end
        if UI.BeamNativeSection then
            _sectionCtxKey[UI.BeamNativeSection] = "selectedBeamNatives"
        end
        if UI.AttachmentSection then
            _sectionCtxKey[UI.AttachmentSection] = "selectedAttachments"
        end
        if UI.ModelSection then
            _sectionCtxKey[UI.ModelSection] = "selectedModels"
        end
        if UI.PESection then
            _sectionCtxKey[UI.PESection] = "selectedPEs"
        end
        -- Without these, search hides a screen section that is being edited.
        if UI.BlurSection then
            _sectionCtxKey[UI.BlurSection] = "selectedBlurs"
        end
        if UI.BloomSection then
            _sectionCtxKey[UI.BloomSection] = "selectedBlooms"
        end
        if UI.ColorCorrectionSection then
            _sectionCtxKey[UI.ColorCorrectionSection] = "selectedColorCorrections"
        end
        if UI.AtmosphereSection then
            _sectionCtxKey[UI.AtmosphereSection] = "selectedAtmospheres"
        end
        if UI.ImageLabelSection then
            _sectionCtxKey[UI.ImageLabelSection] = "selectedImageLabels"
        end
        if UI.LightningSection then
            _sectionCtxKey[UI.LightningSection] = "selectedLightnings"
        end
        if UI.CameraShakeSection then
            _sectionCtxKey[UI.CameraShakeSection] = "selectedCameraShakes"
        end
        if UI.SoundSection then
            _sectionCtxKey[UI.SoundSection] = "selectedSounds"
        end
        if UI.RocksSection then
            _sectionCtxKey[UI.RocksSection] = "selectedRocks"
        end
        if UI.RopeSection then
            _sectionCtxKey[UI.RopeSection] = "selectedRopes"
        end
        if UI.DistortionSection then
            _sectionCtxKey[UI.DistortionSection] = "selectedDistortions"
        end
        if UI.ContainerSection then
            _sectionCtxKey[UI.ContainerSection] = "selectedContainers"
        end
        if UI.MatteSection then
            _sectionCtxKey[UI.MatteSection] = "selectedMattes"
        end
        if UI.ForceSection then
            _sectionCtxKey[UI.ForceSection] = "selectedForces"
        end
        if UI.ReactorSection then
            _sectionCtxKey[UI.ReactorSection] = "selectedReactors"
        end
        local function isSectionSelected(s)
            local key = _sectionCtxKey[s]
            return key ~= nil and #ctx[key] > 0
        end

        local function getRowLabel(row)
            local lb = row:FindFirstChild("LabelBlob")
            if lb then
                local l = lb:FindFirstChild("Label")
                if l and l:IsA("TextLabel") then
                    return l.Text:lower()
                end
            end
            return row.Name:lower()
        end

        -- Matches at the start of the label or after a space or underscore; the query is
        -- escaped, as `(`, `.`, `%`, `[` and `*` would break the pattern.
        local function _escapePattern(s)
            return (s:gsub("[%(%)%.%%%+%-%*%?%[%]%^%$]", "%%%1"))
        end
        local function labelMatches(label, query)
            local esc = _escapePattern(query)
            return label:sub(1, #query) == query or label:find("[%s_]" .. esc) ~= nil
        end

        -- A row is a frame with a LabelBlob; any other frame is searched inside (a toggle
        -- group's "<Key>Fields", a Decals or Blender card and its Body). Shows matching
        -- rows and their holders, hides the rest, returns whether a row matched; nil for
        -- a frame without rows (a header, a banner), which is left alone.
        local function filterFrame(frame, query)
            if frame:FindFirstChild("LabelBlob") then
                local match = labelMatches(getRowLabel(frame), query)
                frame.Visible = match
                return match
            end
            local holdsRows, match = false, false
            for _, child in ipairs(frame:GetChildren()) do
                if child:IsA("Frame") and child.Name ~= "" then
                    local childMatch = filterFrame(child, query)
                    if childMatch ~= nil then
                        holdsRows = true
                        match = match or childMatch
                    end
                end
            end
            if not holdsRows then
                return nil
            end
            frame.Visible = match
            return match
        end

        -- Shows the rows and their holders again, a Body as before the search. Returns
        -- whether `frame` holds a row.
        local function restoreFrame(frame)
            if frame:FindFirstChild("LabelBlob") then
                frame.Visible = true
                return true
            end
            local holdsRows = false
            for _, child in ipairs(frame:GetChildren()) do
                if child:IsA("Frame") and child.Name ~= "" and restoreFrame(child) then
                    holdsRows = true
                end
            end
            if holdsRows then
                local saved = _savedBodyState[frame]
                if saved ~= nil then
                    frame.Visible = saved
                else
                    frame.Visible = true
                end
            end
            return holdsRows
        end

        Connections["PropSearch"] = UI.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            if _searchDebounce then
                task.cancel(_searchDebounce)
            end
            _searchDebounce = task.delay(0.05, function()
                _searchDebounce = nil
                local scroll = UI.PropsScroll
                if not scroll then
                    return
                end
                local query = UI.SearchBox.Text:lower()
                local isSearch = query ~= ""

                if isSearch and next(_savedBodyState) == nil then
                    for _, desc in ipairs(scroll:GetDescendants()) do
                        if desc.Name == "Body" and desc:IsA("Frame") then
                            _savedBodyState[desc] = desc.Visible
                        end
                    end
                end

                for _, ts in ipairs(scroll:GetChildren()) do
                    if not ts:IsA("Frame") then
                        continue
                    end
                    local selVisible = isSectionSelected(ts)
                    if isSearch then
                        local tsBody = ts:FindFirstChild("Body")
                        if not tsBody then
                            ts.Visible = false
                            continue
                        end
                        local anyMatch = false
                        for _, ss in ipairs(tsBody:GetChildren()) do
                            if not ss:IsA("Frame") then
                                continue
                            end
                            local sb = ss:FindFirstChild("Body")
                            if not sb then
                                continue
                            end
                            local secHasMatch = false
                            for _, row in ipairs(sb:GetChildren()) do
                                if not row:IsA("Frame") or row.Name == "" then
                                    continue
                                end
                                local match = filterFrame(row, query) == true
                                row.Visible = match
                                if match then
                                    secHasMatch = true
                                end
                            end
                            sb.Visible = secHasMatch
                            ss.Visible = secHasMatch
                            if secHasMatch then
                                anyMatch = true
                            end
                        end
                        ts.Visible = anyMatch and selVisible
                    else
                        -- Cleared: every row shows, bodies as they were, the section by
                        -- the selection.
                        ts.Visible = selVisible
                        local tsBody = ts:FindFirstChild("Body")
                        if not tsBody then
                            continue
                        end
                        for _, ss in ipairs(tsBody:GetChildren()) do
                            if not ss:IsA("Frame") then
                                continue
                            end
                            ss.Visible = true
                            local sb = ss:FindFirstChild("Body")
                            if not sb then
                                continue
                            end
                            local saved = _savedBodyState[sb]
                            if saved ~= nil then
                                sb.Visible = saved
                            end
                            for _, row in ipairs(sb:GetChildren()) do
                                if row:IsA("Frame") and row.Name ~= "" then
                                    restoreFrame(row)
                                    row.Visible = true
                                end
                            end
                        end
                    end
                    local tsBody = ts:FindFirstChild("Body")
                    if tsBody then
                        for _, ss in ipairs(tsBody:GetChildren()) do
                            if not ss:IsA("Frame") then
                                continue
                            end
                            local hdr = ss:FindFirstChild("Header")
                            if hdr then
                                local arrow = hdr:FindFirstChild("Arrow")
                                if arrow then
                                    local body = ss:FindFirstChild("Body")
                                    arrow.Text = (body and body.Visible) and "\u{25BC}" or "\u{25B6}"
                                end
                            end
                        end
                    end
                end
                if not isSearch then
                    _savedBodyState = {}
                    -- Each selected type fills again, so rows hidden by a rule (Framerate
                    -- in OneShot, a toggle group's, a Force's by Shape) hide again: a
                    -- cleared search showed every row.
                    if populate then
                        for _, entry in ipairs(PropertyCatalog.SECTIONS) do
                            local items = ctx[entry.key] or {}
                            local fill = populate[entry.populate]
                            if #items > 0 and fill then
                                fill(items)
                            end
                        end
                    end
                end
            end)
        end)
    end
end
