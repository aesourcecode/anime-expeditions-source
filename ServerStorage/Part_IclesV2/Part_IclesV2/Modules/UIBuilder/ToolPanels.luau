--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Tool panel builders: QMenu, Resize, Retime, Clipboard, Shifter, Hue, FixBanner, Emit
-- Code. The layouts here are Classic's; ToolPanels.builders() hands out ToolLayouts' for
-- the other modes. Shared by both: the property lists, the search wiring and the Hue
-- sliders. Resize / Retime / Clipboard / Shifter build into a deck page from ToolDecks
-- (it fills the deck below its 18 px header, so content keeps a stand-alone panel's y
-- offsets). PE property lists are written here.

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local CodeScroll = require(script.Parent.CodeScroll)
local PropertyCatalog = require(script.Parent.Parent.PropertyCatalog)
local T = C.T
local LAYOUT = C.LAYOUT

local ToolPanels = {}

-- Property key -> label, for the Clipboard and Shifter toggles.
local DISPLAY_NAMES = {
    PartLife = "Linger",
    TotalKeyFrames = "Anim. Steps",
    ShapePartial = "Hollow",
    VelocityVectored = "Dir. Relative",
    InvertMotion = "Reverse Motion",
    RotMode = "Rotation Mode",
    RotSpeedX = "Rot Speed X",
    RotSpeedY = "Rot Speed Y",
    RotSpeedZ = "Rot Speed Z",
    RotX = "Rot X",
    RotY = "Rot Y",
    RotZ = "Rot Z",
    EmissionDirection = "Direction",
    FlipbookMode = "Flipbook Mode",
    FlipbookFramerate = "Framerate",
    FlipbookStartRandom = "Start Random",
    FlipbookReverse = "Reverse",
    MeshFrameMode = "Mesh Frame Mode",
    MeshFrameFramerate = "Mesh Framerate",
    MeshFrameStartRandom = "Mesh Start Random",
    MeshFrameReverse = "Mesh Reverse",
    LightEmission = "Light Emission",
    LightInfluence = "Light Influence",
    TextureLength = "Tex. Length",
    TextureSpeed = "Tex. Speed",
    TextureMode = "Tex. Mode",
    SizeX = "Size X",
    SizeY = "Size Y",
    SizeZ = "Size Z",
    RotSpeed = "Rot Speed",
    PosOffsetX = "Displacement X",
    PosOffsetY = "Displacement Y",
    PosOffsetZ = "Displacement Z",
    DisplacementMode = "Displacement Mode",
    SegmentCount = "Segments",
    GrowthSpeed = "Growth Speed",
    AmplitudeDecay = "Amp. Decay",
    JitterRate = "Jitter Rate",
    ForkChance = "Fork Chance",
    ForkDepth = "Fork Depth",
    ForkLengthScale = "Fork Length",
    TargetMode = "Target Mode",
    ShapeMode = "Shape Mode",
    ScrollSpeed = "Scroll Speed",
    ShapeDirection = "Bolt Direction",
    SagShape = "Sag Shape",
    SeekRadius = "Seek Radius",
    SeekRetarget = "Retarget",
    SeekBias = "Seek Bias",
    RetargetSpeed = "Retarget Speed",
    Gradient = "Gradient",
    Turbulence = "Turbulence",
    TurbulenceFrequency = "Turb. Frequency",
    ShakeAmplitude = "Amplitude",
    ShakeRotAmplitude = "Rot. Amplitude",
    ShakeFrequency = "Frequency",
    ShakeFalloff = "Falloff",
    BurstMode = "Burst Mode",
    ChunkCount = "Chunks",
    ChunkScale = "Chunk Scale",
    TumbleSpeed = "Tumble",
    SinkOut = "Sink Out",
    InheritFloor = "Inherit Floor",
    PinMode = "Pin Mode",
    RopeLength = "Rope Length",
    WindAmplitude = "Wind",
    DriveRate = "Rate x",
    DriveScale = "Scale x",
    DriveTimescale = "Timescale x",
    DriveBrightness = "Brightness x",
    DriveColor = "Color",
    ColorMode = "Color Mode",
    DriveSpreadX = "Spread X +deg",
    DriveSpreadY = "Spread Y +deg",
    DriveLightInfluence = "Light Infl. +",
    DriveLightEmission = "Light Emis. +",
    WindFrequency = "Wind Freq.",
    MotionTarget = "Motion Target",
    LaunchSpeed = "Launch Speed",
    SpawnTarget = "Spawn Target",
    GrowIn = "Grow In",
    DeathMode = "Death Mode",
    DeathWindow = "Death Window",
    BendStiffness = "Bend Stiffness",
    ThicknessProfile = "Taper",
    MotionDirection = "Motion Direction",
    FieldKind = "Field",
    EpicenterMode = "Epicenter",
    NoiseScale = "Noise Scale",
    LensRadius = "Lens Radius",
    AllowOverdrive = "Allow Overdrive",
    Hold = "Resistance",
    HoldSpread = "Resistance Randomness",
    Reacts = "React to Forces",
    PushAlong = "Push Along",
    PushApart = "Push Apart",
    CutNoise = "Cut Noise",
    CutNoiseScale = "Cut Noise Scale",
    Blender = "All States",
    DriveTransparency = "Transparency"
}
ToolPanels.DISPLAY_NAMES = DISPLAY_NAMES

local function _makeSearchBox(parent, yPos)
    local sb = W.makeBlob("Search", parent, UDim2.new(1, 0, 0, 18))
    sb.Position = UDim2.new(0, 0, 0, yPos)
    local box = Instance.new("TextBox")
    box.BackgroundTransparency = 1
    box.PlaceholderText = "Search..."
    box.Text = ""
    box.TextColor3 = T.BrightGold
    box.PlaceholderColor3 = T.DarkGold
    box.Font = T.Font
    box.TextSize = 9
    box.ClearTextOnFocus = false
    box.Size = UDim2.new(1, -4, 1, 0)
    box.Position = UDim2.new(0, 2, 0, 0)
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.BorderSizePixel = 0
    box.Parent = sb
    return box
end

-- Matches at a word start; the query's pattern characters match literally.
local function _escapePattern(s)
    return (s:gsub("[%(%)%.%%%+%-%*%?%[%]%^%$]", "%%%1"))
end
local function _labelMatches(label, q)
    local esc = _escapePattern(q)
    return label:sub(1, #q) == q or label:find("[%s_]" .. esc) ~= nil
end

-- Code that changes row visibility during a search (selection filter, type toggles) calls
-- this, so clearing the search snapshots the filtered state instead of restoring a stale
-- one.
function ToolPanels.invalidateSearchSnapshot(searchBox)
    if searchBox then
        searchBox:SetAttribute("_savedDirty", true)
    end
end

function ToolPanels.wireSearch(searchBox, scrollFrame)
    if not searchBox or not scrollFrame then
        return
    end
    local _saved = {} -- {[frame] = wasVisible} before the search
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local query = searchBox.Text:lower()
        local isSearch = query ~= ""
        -- Marked dirty by invalidateSearchSnapshot: snapshot again from what shows now.
        if searchBox:GetAttribute("_savedDirty") then
            _saved = {}
            searchBox:SetAttribute("_savedDirty", nil)
        end
        -- The first search keystroke snapshots bodies and rows.
        if isSearch and next(_saved) == nil then
            for _, d in ipairs(scrollFrame:GetDescendants()) do
                if
                    d:IsA("Frame")
                    and (
                        d.Name == "Body"
                        or d:GetAttribute("PropRow")
                        or d.Name:match("Section$")
                        or d.Name:match("Sub$")
                    )
                then
                    _saved[d] = d.Visible
                end
            end
            for _, s in ipairs(scrollFrame:GetChildren()) do
                if s:IsA("Frame") then
                    _saved[s] = s.Visible
                end
            end
        end
        if isSearch then
            local hits = {}
            for _, d in ipairs(scrollFrame:GetDescendants()) do
                if d:IsA("Frame") and d:GetAttribute("PropRow") then
                    local lbl = d:FindFirstChildWhichIsA("TextLabel")
                    if lbl then
                        -- SearchText: more names a row answers to (a Blender state's row:
                        -- "State 3 Blender").
                        local extra = d:GetAttribute("SearchText")
                        local match = _saved[d]
                            and (
                                _labelMatches(lbl.Text:lower(), query)
                                or (extra ~= nil and _labelMatches(extra:lower(), query))
                            )
                        d.Visible = match or false
                        if match then
                            local c = d.Parent
                            while c and c ~= scrollFrame do
                                hits[c] = true
                                c = c.Parent
                            end
                        end
                    end
                end
            end
            for _, d in ipairs(scrollFrame:GetDescendants()) do
                if d:IsA("Frame") and (d.Name:match("Section$") or d.Name:match("Sub$")) then
                    d.Visible = hits[d] or false
                elseif d.Name == "Body" and d:IsA("Frame") then
                    d.Visible = hits[d] or false
                end
            end
            for _, s in ipairs(scrollFrame:GetChildren()) do
                if s:IsA("Frame") then
                    s.Visible = hits[s] or false
                end
            end
        else
            for d, vis in pairs(_saved) do
                d.Visible = vis
            end
            _saved = {}
        end
        -- Section arrows follow their bodies.
        for _, d in ipairs(scrollFrame:GetDescendants()) do
            local hdr = d:IsA("Frame") and d:FindFirstChild("Header")
            if hdr then
                local ar = hdr:FindFirstChild("Arrow")
                if ar then
                    local body = d:FindFirstChild("Body")
                    if body then
                        ar.Text = body.Visible and "\u{25BC}" or "\u{25B6}"
                    end
                end
            end
        end
    end)
end

-- PE is a native Roblox class, not in TypeRegistry, so its lists are written here.
-- ToolPanels.PE_SECTIONS gives RandomizerWiring the list Clipboard uses.
ToolPanels.PE_SECTIONS = nil
local PE_SECTIONS = {
    { name = "Emission", props = { "Rate", "Lifetime", "TimeScale", "EmitCount", "EmitDelay", "EmitDuration" } },
    {
        name = "Motion",
        props = {
            "SpreadAngle",
            "Speed",
            "Acceleration",
            "Drag",
            "RotSpeed",
            "VelocityInheritance",
            "WindAffectsDrag"
        }
    },
    {
        name = "Appearance",
        props = {
            "Color",
            "Brightness",
            "Size",
            "Transparency",
            "Squash",
            "Rotation",
            "ZOffset",
            "LightEmission",
            "LightInfluence"
        }
    },
    { name = "Flipbook", props = { "FlipbookFramerate", "FlipbookBlendFrames" } }
}
local PE_SECTIONS_SHIFTER = {
    { name = "Emission", props = { "Rate", "Lifetime", "TimeScale", "EmitCount", "EmitDelay", "EmitDuration" } },
    { name = "Motion", props = { "SpreadAngle", "Speed", "Acceleration", "Drag", "RotSpeed", "VelocityInheritance" } },
    {
        name = "Appearance",
        props = {
            "Brightness",
            "Size",
            "Transparency",
            "Squash",
            "Rotation",
            "ZOffset",
            "LightEmission",
            "LightInfluence"
        }
    },
    { name = "Flipbook", props = { "FlipbookFramerate" } }
}
ToolPanels.PE_SECTIONS = PE_SECTIONS

-- Value types the Shifter can scale (QOL.shiftItems dispatches on typeof).
local SHIFTABLE_TYPES =
    { number = true, NumberRange = true, NumberSequence = true, Vector2 = true, Vector3 = true, UDim2 = true }
-- Item-level emit timing has no TypeData entry; QOL shifts the item attributes directly.
local SHIFTABLE_ITEM_ATTRS = { EmitCount = true, EmitDelay = true, EmitDuration = true }

-- ClipShiftFix reads it as ToolPanels.TYPE_ITEM_KEYS.
local TYPE_ITEM_KEYS = PropertyCatalog.TYPE_ITEM_KEYS

local function _mergeClipboards(TypeRegistry, peSections, excludeProps, keepFn)
    return PropertyCatalog.merge(TypeRegistry, peSections, excludeProps, keepFn)
end

-- Filled during the build; ClipShiftFix reads them.
ToolPanels.propTypeMap = {}
ToolPanels.propTypeMapShifter = {}
ToolPanels.TYPE_ITEM_KEYS = TYPE_ITEM_KEYS

-- Fills the Clipboard list (every type's categories plus PE) and wires its search.
-- Returns each category's addGroup, where ClipShiftFix adds a selection's Blender states
-- and decal layers.
function ToolPanels.fillClipboardList(scroll, searchBox, TypeRegistry)
    local merged, propTypeMap = _mergeClipboards(TypeRegistry, PE_SECTIONS)
    ToolPanels.propTypeMap = propTypeMap
    local _, groups = W.buildPropToggles(scroll, merged, "Properties", 0, DISPLAY_NAMES)
    -- The All States row also answers to "blender".
    for _, row in ipairs(scroll:GetDescendants()) do
        if row:GetAttribute("PropKey") == "Blender" then
            row:SetAttribute("SearchText", "Blender")
        end
    end
    ToolPanels.wireSearch(searchBox, scroll)
    return groups
end

-- Fills the Shifter list: shiftable TypeData props, the item emit timing attrs and
-- PE_SECTIONS_SHIFTER.
function ToolPanels.fillShifterList(scroll, searchBox, TypeRegistry)
    local function shiftable(typeName, prop)
        if typeName == "PE" or SHIFTABLE_ITEM_ATTRS[prop] then
            return true
        end
        local typeDef = TypeRegistry.Types[typeName]
        local def = typeDef and typeDef.properties and typeDef.properties[prop]
        return def ~= nil and SHIFTABLE_TYPES[def.type] == true
    end
    local merged, propTypeMap = _mergeClipboards(TypeRegistry, PE_SECTIONS_SHIFTER, nil, shiftable)
    ToolPanels.propTypeMapShifter = propTypeMap
    local _, groups = W.buildPropToggles(scroll, merged, "Properties", 0, DISPLAY_NAMES)
    ToolPanels.wireSearch(searchBox, scroll)
    return groups
end

function ToolPanels.deckLayout()
    return {
        ReWidth = 150,
        ReMinWidth = 100,
        ToolsWidth = 220,
        ToolsMinWidth = 150,
        Size = 128,
        Time = 110,
        Clipboard = 280,
        Shifter = 280
    }
end

-- The builders for the current mode: this module's (Classic) or ToolLayouts' (same names
-- and refs).
function ToolPanels.builders()
    if C.MODE.Structure.Classic then
        return ToolPanels
    end
    return require(script.Parent.ToolLayouts)
end

function ToolPanels.buildQMenu(sg)
    local panel = Instance.new("Frame")
    panel.Name = "QMenu"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = T.PanelAlpha
    panel.AnchorPoint = Vector2.new(1, 1)
    -- Left of the Settings panel, so both can be open at their default places.
    panel.Position = UDim2.new(1, -(LAYOUT.SettingsWidth + 12 + 8 + 12), 1, -40)
    local QMENU_H = 293
    panel.Size = UDim2.new(0, LAYOUT.HudWidth, 0, QMENU_H)
    panel.ClipsDescendants = true
    panel.Active = true
    panel.Visible = false
    panel.Parent = sg
    W.addCorner(panel, "Big")
    W.addStroke(panel)
    W.addPadding(panel, 4, 4, 4, 4)
    W.addListLayout(panel, 3)
    table.insert(W.getThemed().panels, panel)
    W.attachPanelBackground(panel)
    local db = W.makeBlob("Drag", panel, UDim2.new(1, 0, 0, 22))
    db.LayoutOrder = 0
    local dt = Instance.new("TextLabel")
    dt.BackgroundTransparency = 1
    dt.Text = "Tools"
    dt.TextColor3 = T.Gold
    dt.Font = T.Font
    dt.TextSize = 11
    dt.Size = UDim2.new(1, -18, 1, 0)
    dt.Position = UDim2.new(0, 4, 0, 0)
    dt.TextXAlignment = Enum.TextXAlignment.Left
    dt.Parent = db
    local qClose = Instance.new("TextButton")
    qClose.Name = "Close"
    qClose.BackgroundTransparency = 1
    qClose.Text = "X"
    qClose.TextColor3 = T.DarkGold
    qClose.Font = T.Font
    qClose.TextSize = 10
    qClose.Size = UDim2.new(0, 14, 1, 0)
    qClose.Position = UDim2.new(1, -14, 0, 0)
    qClose.ZIndex = 3
    qClose.Parent = db
    qClose.Activated:Connect(function()
        panel.Visible = false
    end)
    local dh = Instance.new("TextButton")
    dh.BackgroundTransparency = 1
    dh.Text = ""
    dh.Size = UDim2.new(1, -18, 1, 0)
    dh.ZIndex = 2
    dh.Parent = db
    W.makeDraggable(panel, dh)

    -- A scroll body, so the list can outgrow the panel.
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "Content"
    scroll.BackgroundTransparency = 1
    scroll.Size = UDim2.new(1, 0, 1, -25)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = T.ScrollBar
    table.insert(W.getThemed().scrollbars, scroll)
    scroll.BorderSizePixel = 0
    scroll.LayoutOrder = 1
    scroll.Parent = panel
    W.addListLayout(scroll, 3)

    local refs = {}
    for i, name in ipairs({
        "ReSizeTime",
        "Hue",
        "PropertyTools",
        "Randomize",
        "Scan",
        "Insert",
        "EmitCode",
        "ForgeConvert"
    }) do
        refs[name] = W.makeButton("Q_" .. name, scroll, name, UDim2.new(1, 0, 0, 20), T.MutedGold)
        refs[name].TextSize = 10
        refs[name].LayoutOrder = i
    end
    refs.ReSizeTime.Text = "Re: Size/Time"
    refs.PropertyTools.Text = "PropertyTools"
    refs.Insert.Text = "Insert Module"
    refs.Scan.Text = "Scan All"
    refs.EmitCode.Text = "Emit Code"
    refs.ForgeConvert.Text = "Convert from Forge"

    refs.OptToggle = W.makeButton("Q_Opt", scroll, "Opt. Indicator", UDim2.new(1, 0, 0, 20), T.MutedGold)
    refs.OptToggle.TextSize = 10
    refs.OptToggle.LayoutOrder = 9
    refs.OptToggle:SetAttribute("IsOn", false)
    refs.OptToggle.Activated:Connect(function()
        local isOn = not refs.OptToggle:GetAttribute("IsOn")
        refs.OptToggle:SetAttribute("IsOn", isOn)
        refs.OptToggle.TextColor3 = isOn and T.Gold or T.MutedGold
    end)

    W.addCollapseButton(db, { scroll }, {
        panel = panel,
        expandedSize = UDim2.new(0, LAYOUT.HudWidth, 0, QMENU_H),
        collapsedSize = UDim2.new(0, LAYOUT.HudWidth, 0, 30)
    })
    refs.QMenu = panel
    refs.QMenuClose = qClose
    return refs
end

function ToolPanels.buildResize(page)
    local panel = page
    local refs = {}
    local sl, vd, sv, gv = W.makeSlider(panel, 0.5, 2, 1, nil, "%.2fx", true)
    sl.Position = UDim2.new(0, 5, 0, 22)
    sl.Size = UDim2.new(1, -10, 0, 28)
    refs.ResizeGetVal = gv
    refs.ResizeSetVal = sv
    refs.ResizeInput = vd

    local adRow = Instance.new("Frame")
    adRow.BackgroundTransparency = 1
    adRow.Size = UDim2.new(1, 0, 0, 14)
    adRow.Position = UDim2.new(0, 0, 0, 52)
    adRow.Parent = panel
    local adLbl = Instance.new("TextLabel")
    adLbl.BackgroundTransparency = 1
    adLbl.Text = "Include Descendants"
    adLbl.TextColor3 = T.DarkGold
    adLbl.Font = T.Font
    adLbl.TextSize = 8
    adLbl.TextTruncate = Enum.TextTruncate.AtEnd
    adLbl.Size = UDim2.new(1, -34, 1, 0)
    adLbl.Position = UDim2.new(0, 0, 0, 0)
    adLbl.Parent = adRow
    refs.ResizeDescToggle = W.makeToggle("ResDesc", adRow)
    refs.ResizeDescToggle.Position = UDim2.new(1, -30, 0, -1)
    -- On by default: a container is nearly always resized with what is inside it.
    refs.ResizeDescToggle:SetAttribute("IsOn", true)

    local ssRow = Instance.new("Frame")
    ssRow.BackgroundTransparency = 1
    ssRow.Size = UDim2.new(1, 0, 0, 14)
    ssRow.Position = UDim2.new(0, 0, 0, 68)
    ssRow.Parent = panel
    local ssLbl = Instance.new("TextLabel")
    ssLbl.BackgroundTransparency = 1
    ssLbl.Text = "Scale Spawn Area"
    ssLbl.TextColor3 = T.DarkGold
    ssLbl.Font = T.Font
    ssLbl.TextSize = 8
    ssLbl.TextTruncate = Enum.TextTruncate.AtEnd
    ssLbl.Size = UDim2.new(1, -34, 1, 0)
    ssLbl.Position = UDim2.new(0, 0, 0, 0)
    ssLbl.Parent = ssRow
    refs.ResizeScaleShapeToggle = W.makeToggle("ResShape", ssRow)
    refs.ResizeScaleShapeToggle.Position = UDim2.new(1, -30, 0, -1)

    local btnRow = Instance.new("Frame")
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 20)
    btnRow.Position = UDim2.new(0, 0, 1, -24)
    btnRow.Parent = panel
    W.addListLayout(btnRow, 2, Enum.FillDirection.Horizontal)
    refs.ResizeApply = W.makeButton("Ap", btnRow, "Apply", UDim2.new(0.5, -1, 1, 0))
    refs.ResizeApply.LayoutOrder = 0
    refs.ResizeApply.TextSize = 9
    refs.ResizeReset = W.makeButton("Rs", btnRow, "Reset", UDim2.new(0.5, -1, 1, 0), T.DarkGold)
    refs.ResizeReset.LayoutOrder = 1
    refs.ResizeReset.TextSize = 9

    refs.ResizeSlider = sl
    refs.ResizePanel = panel
    return refs
end

function ToolPanels.buildRetime(page)
    local panel = page
    local refs = {}
    local sl, vd, sv, gv = W.makeSlider(panel, 0.5, 2, 1, nil, "%.2fx", true)
    sl.Position = UDim2.new(0, 5, 0, 22)
    sl.Size = UDim2.new(1, -10, 0, 28)
    refs.RetimeGetVal = gv
    refs.RetimeSetVal = sv
    refs.RetimeInput = vd

    local adRow = Instance.new("Frame")
    adRow.BackgroundTransparency = 1
    adRow.Size = UDim2.new(1, 0, 0, 14)
    adRow.Position = UDim2.new(0, 0, 0, 52)
    adRow.Parent = panel
    local adLbl = Instance.new("TextLabel")
    adLbl.BackgroundTransparency = 1
    adLbl.Text = "Include Descendants"
    adLbl.TextColor3 = T.DarkGold
    adLbl.Font = T.Font
    adLbl.TextSize = 8
    adLbl.TextTruncate = Enum.TextTruncate.AtEnd
    adLbl.Size = UDim2.new(1, -34, 1, 0)
    adLbl.Position = UDim2.new(0, 0, 0, 0)
    adLbl.Parent = adRow
    refs.RetimeDescToggle = W.makeToggle("RetDesc", adRow)
    refs.RetimeDescToggle.Position = UDim2.new(1, -30, 0, -1)
    -- On by default: a container is nearly always retimed with what is inside it.
    refs.RetimeDescToggle:SetAttribute("IsOn", true)

    local btnRow = Instance.new("Frame")
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 20)
    btnRow.Position = UDim2.new(0, 0, 1, -24)
    btnRow.Parent = panel
    W.addListLayout(btnRow, 2, Enum.FillDirection.Horizontal)
    refs.RetimeApply = W.makeButton("Ap", btnRow, "Apply", UDim2.new(0.5, -1, 1, 0))
    refs.RetimeApply.LayoutOrder = 0
    refs.RetimeApply.TextSize = 9
    refs.RetimeReset = W.makeButton("Rs", btnRow, "Reset", UDim2.new(0.5, -1, 1, 0), T.DarkGold)
    refs.RetimeReset.LayoutOrder = 1
    refs.RetimeReset.TextSize = 9

    refs.RetimeSlider = sl
    refs.RetimePanel = panel
    return refs
end

function ToolPanels.buildClipboard(page, TypeRegistry)
    local panel = page
    local refs = {}
    local br = Instance.new("Frame")
    br.BackgroundTransparency = 1
    br.Size = UDim2.new(1, 0, 0, 20)
    br.Position = UDim2.new(0, 0, 0, 22)
    br.Parent = panel
    W.addListLayout(br, 2, Enum.FillDirection.Horizontal)
    refs.ClipCopy = W.makeButton("Cp", br, "Copy", UDim2.new(0.5, -1, 1, 0))
    refs.ClipCopy.LayoutOrder = 0
    refs.ClipCopy.TextSize = 9
    refs.ClipPaste = W.makeButton("Ps", br, "Paste", UDim2.new(0.5, -1, 1, 0))
    refs.ClipPaste.LayoutOrder = 1
    refs.ClipPaste.TextSize = 9
    local csb = _makeSearchBox(panel, 46)
    refs.ClipSearch = csb
    local sc = Instance.new("ScrollingFrame")
    sc.Name = "Scroll"
    sc.BackgroundTransparency = 1
    sc.Position = UDim2.new(0, 0, 0, 66)
    sc.Size = UDim2.new(1, 0, 1, -66)
    sc.CanvasSize = UDim2.new(0, 0, 0, 0)
    sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sc.ScrollBarThickness = 2
    sc.ScrollBarImageColor3 = T.ScrollBar
    sc.BorderSizePixel = 0
    sc.Parent = panel
    W.addListLayout(sc, 2)
    table.insert(W.getThemed().scrollbars, sc)

    refs.ClipboardGroups = ToolPanels.fillClipboardList(sc, csb, TypeRegistry)
    refs.ClipboardPanel = panel
    refs.ClipboardScroll = sc
    return refs
end

function ToolPanels.buildShifter(page, TypeRegistry)
    local panel = page
    local refs = {}
    local vw = W.makeBlob("VW", panel, UDim2.new(1, 0, 0, 22))
    vw.Position = UDim2.new(0, 0, 0, 22)
    refs.ShiftInput = Instance.new("TextBox")
    refs.ShiftInput.BackgroundTransparency = 1
    refs.ShiftInput.Text = "1.0"
    refs.ShiftInput.TextColor3 = T.BrightGold
    refs.ShiftInput.Font = T.Font
    refs.ShiftInput.TextSize = 13
    refs.ShiftInput.TextXAlignment = Enum.TextXAlignment.Center
    refs.ShiftInput.ClearTextOnFocus = false
    refs.ShiftInput.Size = UDim2.new(1, -4, 1, 0)
    refs.ShiftInput.Position = UDim2.new(0, 2, 0, 0)
    refs.ShiftInput.BorderSizePixel = 0
    refs.ShiftInput.Parent = vw
    local or2 = Instance.new("Frame")
    or2.BackgroundTransparency = 1
    or2.Size = UDim2.new(1, 0, 0, 20)
    or2.Position = UDim2.new(0, 0, 0, 47)
    or2.Parent = panel
    W.addListLayout(or2, 2, Enum.FillDirection.Horizontal)
    refs.ShiftMul = W.makeButton("Mul", or2, "x", UDim2.new(0.25, -2, 1, 0))
    refs.ShiftMul.LayoutOrder = 0
    refs.ShiftMul.TextSize = 11
    refs.ShiftDiv = W.makeButton("Div", or2, "/", UDim2.new(0.25, -2, 1, 0))
    refs.ShiftDiv.LayoutOrder = 1
    refs.ShiftDiv.TextSize = 11
    refs.ShiftAdd = W.makeButton("Add", or2, "+", UDim2.new(0.25, -2, 1, 0))
    refs.ShiftAdd.LayoutOrder = 2
    refs.ShiftAdd.TextSize = 11
    refs.ShiftSub = W.makeButton("Sub", or2, "-", UDim2.new(0.25, -2, 1, 0))
    refs.ShiftSub.LayoutOrder = 3
    refs.ShiftSub.TextSize = 11
    local er = Instance.new("Frame")
    er.BackgroundTransparency = 1
    er.Size = UDim2.new(1, 0, 0, 14)
    er.Position = UDim2.new(0, 0, 0, 70)
    er.Parent = panel
    local el = Instance.new("TextLabel")
    el.BackgroundTransparency = 1
    el.Text = "Scale Envelope"
    el.TextColor3 = T.DarkGold
    el.Font = T.Font
    el.TextSize = 8
    el.TextTruncate = Enum.TextTruncate.AtEnd
    el.Size = UDim2.new(1, -34, 1, 0)
    el.Parent = er
    refs.EnvelopeToggle = W.makeToggle("Env", er)
    refs.EnvelopeToggle.Position = UDim2.new(1, -30, 0, -1)
    local ssb = _makeSearchBox(panel, 88)
    refs.ShiftSearch = ssb
    local sc = Instance.new("ScrollingFrame")
    sc.Name = "Scroll"
    sc.BackgroundTransparency = 1
    sc.Position = UDim2.new(0, 0, 0, 108)
    sc.Size = UDim2.new(1, 0, 1, -108)
    sc.CanvasSize = UDim2.new(0, 0, 0, 0)
    sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sc.ScrollBarThickness = 2
    sc.ScrollBarImageColor3 = T.ScrollBar
    sc.BorderSizePixel = 0
    sc.Parent = panel
    W.addListLayout(sc, 2)
    table.insert(W.getThemed().scrollbars, sc)

    refs.ShifterGroups = ToolPanels.fillShifterList(sc, ssb, TypeRegistry)
    refs.ShifterPanel = panel
    refs.ShifterScroll = sc
    return refs
end

local UIS = game:GetService("UserInputService")
local HANDLE_H = 8

-- The handle lands exactly on the neutral value within this many screen pixels of it.
local SNAP_PIXELS = 5

-- A vertical slider on a gradient. xScale: its place, 0-1. trackHeightTrim / trackTop:
-- how much shorter than `parent` the track is and where it starts. step: values are whole
-- multiples of it. Returns getVal, setVal, track, bindReadout(box, scale, suffix).
local function makeVSlider(parent, xScale, gradient, minVal, maxVal, defaultVal, trackHeightTrim, trackTop, step)
    local track = Instance.new("Frame")
    track.Name = "Track"
    track.BorderSizePixel = 0
    W.layProps(track, function()
        return {
            Size = UDim2.new(0.2, 0, 1, -W.measure(trackHeightTrim)),
            Position = UDim2.new(xScale, 0, 0, W.measure(trackTop))
        }
    end)
    track.AnchorPoint = Vector2.new(0.5, 0)
    track.BackgroundColor3 = Color3.new(1, 1, 1)
    track.Parent = parent
    local cr = Instance.new("UICorner")
    cr.CornerRadius = UDim.new(0, 4)
    cr.Parent = track
    local gr = Instance.new("UIGradient")
    gr.Rotation = 90
    gr.Parent = track
    gr.Color = gradient
    local handle = Instance.new("Frame")
    handle.Name = "Handle"
    handle.BorderSizePixel = 0
    handle.BackgroundColor3 = Color3.new(1, 1, 1)
    handle.Size = UDim2.new(1, 4, 0, HANDLE_H)
    handle.AnchorPoint = Vector2.new(0.5, 0.5)
    handle.Position = UDim2.new(0.5, 0, 0.5, 0)
    -- White whatever the theme.
    handle:SetAttribute("_noColorRemap", true)
    handle.ZIndex = 3
    handle.Parent = track
    local hc = Instance.new("UICorner")
    hc.CornerRadius = UDim.new(0, 3)
    hc.Parent = handle
    local hs = Instance.new("UIStroke")
    hs.Color = Color3.new(0, 0, 0)
    hs.Thickness = 1
    hs.Parent = handle

    local current = defaultVal
    local dragging = false
    local showValue = nil
    local lowest, highest = math.min(minVal, maxVal), math.max(minVal, maxVal)

    local function setVal(value)
        current = math.clamp(math.round(value / step) * step, lowest, highest)
        handle.Position = UDim2.new(0.5, 0, (current - minVal) / (maxVal - minVal), 0)
        if showValue then
            showValue()
        end
    end
    local function getVal()
        return current
    end

    local function setFromMouse(mouseY)
        local height = track.AbsoluteSize.Y
        local share = math.clamp((mouseY - track.AbsolutePosition.Y) / height, 0, 1)
        local neutral = (defaultVal - minVal) / (maxVal - minVal)
        if math.abs(share - neutral) * height <= SNAP_PIXELS then
            share = neutral
        end
        setVal(minVal + share * (maxVal - minVal))
    end

    local btn = Instance.new("TextButton")
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.ZIndex = 4
    btn.Parent = track
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
        end
    end)
    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    local connections = W.getUISConnections()
    table.insert(
        connections,
        UIS.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                setFromMouse(input.Position.Y)
            end
        end)
    )
    table.insert(
        connections,
        UIS.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
    )
    btn.Activated:Connect(function()
        setFromMouse(UIS:GetMouseLocation().Y)
    end)

    local function bindReadout(box, scale, suffix)
        showValue = function()
            local shown = math.round(current * scale)
            box.Text = (shown == 0 and "0" or string.format("%+d", shown)) .. suffix
        end
        box.FocusLost:Connect(function()
            -- Whatever is not part of a number goes: the suffix, a plus sign, spaces.
            local typed = tonumber((string.gsub(box.Text, "[^%d%.%-]", "")))
            if typed then
                setVal(typed / scale)
            else
                showValue()
            end
        end)
        showValue()
    end

    setVal(defaultVal)
    return getVal, setVal, track, bindReadout
end

local hueGrad = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
    ColorSequenceKeypoint.new(0.167, Color3.fromHSV(0.167, 1, 1)),
    ColorSequenceKeypoint.new(0.333, Color3.fromHSV(0.333, 1, 1)),
    ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
    ColorSequenceKeypoint.new(0.667, Color3.fromHSV(0.667, 1, 1)),
    ColorSequenceKeypoint.new(0.833, Color3.fromHSV(0.833, 1, 1)),
    ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1))
})
-- Saturation, from white to full red.
local satGrad = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
    ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1))
})
local valGrad = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
    ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0))
})

-- The Hue, Saturation and Value sliders, get / set written into refs; whole degrees and
-- percent. The layout's makeReadout(index, xScale) -> TextBox shows each value and takes
-- a typed one.
function ToolPanels.buildHueSliders(parent, refs, trackHeightTrim, trackTop, makeReadout)
    local sliders = {
        { name = "Hue", gradient = hueGrad, min = -0.5, max = 0.5, step = 1 / 360, scale = 360, suffix = "\u{00B0}" },
        { name = "Sat", gradient = satGrad, min = -1, max = 1, step = 0.01, scale = 100, suffix = "%" },
        { name = "Val", gradient = valGrad, min = 1, max = -1, step = 0.01, scale = 100, suffix = "%" }
    }
    for index, slider in ipairs(sliders) do
        local xScale = (index * 2 - 1) / 6
        local getVal, setVal, _, bindReadout = makeVSlider(
            parent,
            xScale,
            slider.gradient,
            slider.min,
            slider.max,
            0,
            trackHeightTrim,
            trackTop,
            slider.step
        )
        refs[slider.name .. "GetVal"] = getVal
        refs[slider.name .. "SetVal"] = setVal
        bindReadout(makeReadout(index, xScale), slider.scale, slider.suffix)
    end
end

function ToolPanels.buildHueChanger(sg)
    local panel = W.makeToolPanel(sg, "HueChanger", 80, 360)
    -- The panel's full name does not fit beside the header buttons at this width.
    W.toolChrome(panel).title.Text = "Hue"
    local refs = {}
    -- Value under each track, between the letters and the buttons.
    local function makeReadout(_, xScale)
        local box = Instance.new("TextBox")
        box.Name = "Readout"
        box.BorderSizePixel = 0
        box.BackgroundColor3 = T.BlobBg
        box.BackgroundTransparency = T.BlobAlpha
        box.Text = "0"
        box.TextColor3 = T.BrightGold
        box.Font = T.Font
        box.TextSize = 8
        box.ClearTextOnFocus = false
        box.AnchorPoint = Vector2.new(0.5, 0)
        box.Size = UDim2.new(0.33, -2, 0, 14)
        box.Position = UDim2.new(xScale, 0, 1, -48)
        box.Parent = panel
        W.addCorner(box, UDim.new(0, 3))
        table.insert(W.getThemed().blobs, box)
        return box
    end
    ToolPanels.buildHueSliders(panel, refs, 90, 26, makeReadout)

    -- Letters under the tracks, at the same X scale.
    local function addLabel(text, xScale)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextColor3 = T.MutedGold
        l.Font = T.Font
        l.TextSize = 7
        l.TextXAlignment = Enum.TextXAlignment.Center
        l.AnchorPoint = Vector2.new(0.5, 0)
        l.Size = UDim2.new(0.2, 0, 0, 10)
        l.Position = UDim2.new(xScale, 0, 1, -62)
        l.Parent = panel
    end
    addLabel("H", 1 / 6)
    addLabel("S", 3 / 6)
    addLabel("V", 5 / 6)

    local btnRow = Instance.new("Frame")
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 20)
    btnRow.Position = UDim2.new(0, 0, 1, -24)
    btnRow.Parent = panel
    W.addListLayout(btnRow, 2, Enum.FillDirection.Horizontal)
    refs.HueApply = W.makeButton("Ap", btnRow, "Apply", UDim2.new(0.5, -1, 1, 0))
    refs.HueApply.LayoutOrder = 0
    refs.HueApply.TextSize = 9
    refs.HueReset = W.makeButton("Rs", btnRow, "Reset", UDim2.new(0.5, -1, 1, 0), T.DarkGold)
    refs.HueReset.LayoutOrder = 1
    refs.HueReset.TextSize = 9

    refs.HuePanel = panel
    return refs
end

function ToolPanels.buildFixBanner(sg)
    local banner = Instance.new("Frame")
    banner.Name = "FixBanner"
    banner.BackgroundColor3 = T.PanelBg
    banner.BackgroundTransparency = T.PanelAlpha
    banner.Position = UDim2.new(1, -140, 0.5, -40)
    banner.Size = UDim2.new(0, 128, 0, 0)
    banner.AutomaticSize = Enum.AutomaticSize.Y
    banner.Visible = false
    banner.Parent = sg
    W.addCorner(banner, "Big")
    W.addStroke(banner)
    W.addPadding(banner, 6, 6, 6, 6)
    W.addListLayout(banner, 4)
    table.insert(W.getThemed().panels, banner)

    local refs = {}

    local titleBlob = W.makeBlob("TitleBlob", banner, UDim2.new(1, 0, 0, 24))
    titleBlob.LayoutOrder = 0
    refs.FixTitleLabel = Instance.new("TextLabel")
    refs.FixTitleLabel.BackgroundTransparency = 1
    refs.FixTitleLabel.Text = "Issues Found"
    refs.FixTitleLabel.TextColor3 = T.Gold
    refs.FixTitleLabel.Font = T.Font
    refs.FixTitleLabel.TextSize = 11
    refs.FixTitleLabel.TextXAlignment = Enum.TextXAlignment.Center
    refs.FixTitleLabel.Size = UDim2.new(1, 0, 1, 0)
    refs.FixTitleLabel.Parent = titleBlob

    local countBlob = W.makeBlob("CountBlob", banner, UDim2.new(1, 0, 0, 20))
    countBlob.LayoutOrder = 1
    refs.FixCountLabel = Instance.new("TextLabel")
    refs.FixCountLabel.BackgroundTransparency = 1
    refs.FixCountLabel.Text = "0 items"
    refs.FixCountLabel.TextColor3 = T.BrightGold
    refs.FixCountLabel.Font = T.Font
    refs.FixCountLabel.TextSize = 10
    refs.FixCountLabel.TextXAlignment = Enum.TextXAlignment.Center
    refs.FixCountLabel.Size = UDim2.new(1, 0, 1, 0)
    refs.FixCountLabel.Parent = countBlob

    refs.FixButton = W.makeButton("FixBtn", banner, "Fix", UDim2.new(1, 0, 0, 28), T.Green)
    refs.FixButton.TextSize = 13
    refs.FixButton.LayoutOrder = 2

    refs.MigrateButton =
        W.makeButton("MigrateBtn", banner, "Upgrade Format", UDim2.new(1, 0, 0, 28), Color3.fromRGB(100, 160, 230))
    refs.MigrateButton.TextSize = 13
    refs.MigrateButton.LayoutOrder = 3
    refs.MigrateButton.Visible = false

    refs.FixDismiss = W.makeButton("Dismiss", banner, "Dismiss", UDim2.new(1, 0, 0, 22), T.DarkGold)
    refs.FixDismiss.TextSize = 9
    refs.FixDismiss.LayoutOrder = 4
    refs.FixDismiss.Activated:Connect(function()
        banner.Visible = false
    end)

    refs.FixBanner = banner
    return refs
end

function ToolPanels.buildEmitCode(sg)
    local panel = W.makeToolPanel(sg, "Emit Code", 260, 220)
    local refs = {}
    local codeWrap = Instance.new("Frame")
    codeWrap.Name = "CodeWrap"
    codeWrap.BackgroundColor3 = T.PanelBg
    codeWrap.BackgroundTransparency = T.PanelAlpha
    codeWrap.BorderSizePixel = 0
    codeWrap.Size = UDim2.new(1, 0, 1, -50)
    codeWrap.Position = UDim2.new(0, 0, 0, 22)
    codeWrap.ClipsDescendants = true
    codeWrap.Parent = panel
    W.addCorner(codeWrap)
    W.addStroke(codeWrap)
    table.insert(W.getThemed().panels, codeWrap)
    local codeBox = Instance.new("TextBox")
    codeBox.Name = "CodeBox"
    codeBox.BackgroundTransparency = 1
    codeBox.Text = "-- Select Part-Icle items to generate emit code"
    codeBox.TextColor3 = T.BrightGold
    codeBox.Font = Enum.Font.Code
    codeBox.TextSize = 10
    codeBox.TextXAlignment = Enum.TextXAlignment.Left
    codeBox.TextYAlignment = Enum.TextYAlignment.Top
    codeBox.TextWrapped = true
    codeBox.MultiLine = true
    codeBox.ClearTextOnFocus = false
    codeBox.TextEditable = false
    codeBox:SetAttribute("_noFontOverride", true)
    codeBox.BorderSizePixel = 0
    CodeScroll.hold(codeWrap, codeBox, 4, 3)
    refs.EmitCodeBox = codeBox
    local btnRow = Instance.new("Frame")
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 22)
    btnRow.Position = UDim2.new(0, 0, 1, -26)
    btnRow.Parent = panel
    W.addListLayout(btnRow, 4, Enum.FillDirection.Horizontal)
    refs.EmitCodeCopy = W.makeButton("Cp", btnRow, "Select All", UDim2.new(0.5, -2, 1, 0))
    refs.EmitCodeCopy.LayoutOrder = 0
    refs.EmitCodeCopy.TextSize = 9
    refs.EmitCodeRun = W.makeButton("Rn", btnRow, "Run", UDim2.new(0.5, -2, 1, 0), T.Green)
    refs.EmitCodeRun.LayoutOrder = 1
    refs.EmitCodeRun.TextSize = 9
    refs.EmitCodePanel = panel
    return refs
end

return ToolPanels
