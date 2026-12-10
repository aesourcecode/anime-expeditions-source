-- Path Node Generator Select path pieces (or a folder that holds them) and click
-- Generate. A numbered folder of nodes is created in Workspace and selected. Curves get
-- nodes along the turn, and every node faces the next one.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Selection = game:GetService("Selection")

local Style = Enum.StudioStyleGuideColor
local Modifier = Enum.StudioStyleGuideModifier

local FONT = Enum.Font.BuilderSans
local FONT_BOLD = Enum.Font.BuilderSansBold

local OUTPUT_NAME = "PathNodes"
local MERGE_DISTANCE = 0.5 -- points closer than this become one node
local FLAT = Vector3.new(1, 0, 1)
local DEFAULT_SETTINGS = {
    NodesPerCurve = 4,
    Height = 0.25
}

-- // Settings (saved between sessions)
local config = {}
for key, default in DEFAULT_SETTINGS do
    local saved = plugin:GetSetting(key)
    config[key] = if saved ~= nil then saved else default
end

-- // Reading path pieces
type Axis = { Vector: Vector3, Size: number }
type Link = { Piece: Piece, Port: number }
type Curve = { Center: Vector3, Arms: { Vector3 } }
type Piece = { Part: BasePart, Ports: { Vector3 }, Links: { [number]: Link }, Curve: Curve? }
type End = { Piece: Piece, Index: number, Point: Vector3, Inward: Vector3, Slides: boolean }

-- The local axis closest to world up is the piece's thickness, the other two lie flat
local function getAxes(part: BasePart): (Axis, Axis, Axis)
    local cframe, size = part.CFrame, part.Size
    local axes = {
        { Vector = cframe.RightVector, Size = size.X },
        { Vector = cframe.UpVector, Size = size.Y },
        { Vector = cframe.LookVector, Size = size.Z }
    }
    table.sort(axes, function(a, b)
        return math.abs(a.Vector.Y) > math.abs(b.Vector.Y)
    end)

    local up, long, short = axes[1], axes[2], axes[3]
    if up.Vector.Y < 0 then
        up = { Vector = -up.Vector, Size = up.Size }
    end
    if long.Size < short.Size then
        long, short = short, long
    end
    return up, long, short
end

-- Flat, visible parts at least a stud wide count as path pieces (skips portals, nodes and
-- trim lines)
local function isPathPiece(part: BasePart): boolean
    if part.Transparency >= 1 then
        return false
    end
    local up, _, short = getAxes(part)
    return short.Size >= 1 and up.Size <= short.Size / 2
end

-- Ends are matched from above, so small height differences between pieces don't matter
local function flatDistance(a: Vector3, b: Vector3): number
    return ((a - b) * FLAT).Magnitude
end

local function getSelectedPieces(): { BasePart }
    local parts, seen = {}, {}
    local function add(instance: Instance)
        if instance:IsA("BasePart") and not seen[instance] and isPathPiece(instance) then
            seen[instance] = true
            table.insert(parts, instance)
        end
    end
    for _, item in Selection:Get() do
        add(item)
        for _, descendant in item:GetDescendants() do
            add(descendant)
        end
    end
    return parts
end

-- A curve turns a quarter circle around one corner of its box. Each corner is an option,
-- with arms that run from that corner to the middle of the path at each open end.
local function getCurveOptions(long: Axis, short: Axis, top: Vector3, width: number): { Curve }
    local options = {}
    for _, signs in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
        local toLong = long.Vector * (long.Size / 2 * signs[1])
        local toShort = short.Vector * (short.Size / 2 * signs[2])
        table.insert(options, {
            Center = top + toLong + toShort,
            Arms = {
                -toLong.Unit * (long.Size - width / 2),
                -toShort.Unit * (short.Size - width / 2)
            }
        })
    end
    return options
end

-- Picks the corner whose open ends line up with the pieces around it, settling curves
-- next to straights first
local function resolveCurves(curves: { any }, known: { Vector3 }, width: number)
    local function distanceToKnown(point: Vector3): number
        local best = width * 4
        for _, port in known do
            best = math.min(best, flatDistance(port, point))
        end
        return best
    end

    while #curves > 0 do
        local best
        for index, curve in curves do
            for _, option in curve.Options do
                local cost = distanceToKnown(option.Center + option.Arms[1])
                    + distanceToKnown(option.Center + option.Arms[2])
                if not best or cost < best.Cost then
                    best = { Index = index, Option = option, Cost = cost }
                end
            end
        end

        local curve = table.remove(curves, best.Index)
        local option: Curve = best.Option
        curve.Piece.Curve = option
        curve.Piece.Ports = { option.Center + option.Arms[1], option.Center + option.Arms[2] }
        table.insert(known, curve.Piece.Ports[1])
        table.insert(known, curve.Piece.Ports[2])
    end
end

local function buildPieces(parts: { BasePart }): ({ Piece }, number)
    -- Straights are as wide as the path, so the narrowest piece gives the path width
    local width = math.huge
    for _, part in parts do
        local _, _, short = getAxes(part)
        width = math.min(width, short.Size)
    end

    local pieces, curves, known = {}, {}, {}
    for _, part in parts do
        local up, long, short = getAxes(part)
        local top = part.Position + up.Vector * (up.Size / 2)
        local piece: Piece = { Part = part, Ports = {}, Links = {} }

        if short.Size <= width * 1.5 then
            local half = long.Vector * (long.Size / 2)
            piece.Ports = { top + half, top - half }
            table.insert(known, piece.Ports[1])
            table.insert(known, piece.Ports[2])
        else
            table.insert(curves, { Piece = piece, Options = getCurveOptions(long, short, top, width) })
        end
        table.insert(pieces, piece)
    end

    resolveCurves(curves, known, width)
    return pieces, width
end

-- Each end knows which way the piece continues from it, and straights can be trimmed or
-- extended
local function getEnds(piece: Piece): { End }
    local ends = {}
    for index, point in piece.Ports do
        local inward = if piece.Curve then piece.Curve.Arms[3 - index] else piece.Ports[3 - index] - point
        table.insert(ends, {
            Piece = piece,
            Index = index,
            Point = point,
            Inward = (inward * FLAT).Unit,
            Slides = piece.Curve == nil
        })
    end
    return ends
end

-- Where the path passes from one piece into the next, or nil if these ends don't meet.
-- Straight ends move to the joint, so overlapping or slightly short pieces still connect.
local function getJoint(a: End, b: End, width: number): (Vector3?, number)
    local gap, overlap = width * 0.75, width * 2
    local facing = a.Inward:Dot(b.Inward)
    local offset = (b.Point - a.Point) * FLAT

    if facing < -0.99 then
        -- In line and facing each other
        local along = offset:Dot(-a.Inward)
        local lateral = (offset + a.Inward * along).Magnitude
        local minimum = if a.Slides or b.Slides then -overlap else -gap
        if lateral > width / 2 or along < minimum or along > gap then
            return nil, 0
        end
        local point = if a.Slides and not b.Slides
            then b.Point
            elseif b.Slides and not a.Slides then a.Point
            else a.Point:Lerp(b.Point, 0.5)
        return point, lateral + math.abs(along)
    end

    if a.Slides and b.Slides and math.abs(facing) < 0.99 then
        -- Two straights at an angle meet where their center lines cross
        local outA, outB = -a.Inward, -b.Inward
        local cross = outA.X * outB.Z - outA.Z * outB.X
        local distanceA = (offset.X * outB.Z - offset.Z * outB.X) / cross
        local distanceB = (offset.X * outA.Z - offset.Z * outA.X) / cross
        local reach = gap + width / 2
        if distanceA < -overlap or distanceA > reach or distanceB < -overlap or distanceB > reach then
            return nil, 0
        end
        local corner = a.Point + outA * distanceA
        return Vector3.new(corner.X, (a.Point.Y + b.Point.Y) / 2, corner.Z), math.abs(distanceA) + math.abs(distanceB)
    end
    return nil, 0
end

-- Joins the ends that meet, best fits first
local function linkPieces(pieces: { Piece }, width: number)
    local ends = {}
    for _, piece in pieces do
        for _, pieceEnd in getEnds(piece) do
            table.insert(ends, pieceEnd)
        end
    end

    local joints = {}
    for i, a in ends do
        for j = i + 1, #ends do
            local b = ends[j]
            if a.Piece ~= b.Piece then
                local point, cost = getJoint(a, b, width)
                if point then
                    table.insert(joints, { A = a, B = b, Point = point, Cost = cost })
                end
            end
        end
    end
    table.sort(joints, function(x, y)
        return x.Cost < y.Cost
    end)

    for _, joint in joints do
        local a, b = joint.A, joint.B
        if not a.Piece.Links[a.Index] and not b.Piece.Links[b.Index] then
            a.Piece.Links[a.Index] = { Piece = b.Piece, Port = b.Index }
            b.Piece.Links[b.Index] = { Piece = a.Piece, Port = a.Index }
            a.Piece.Ports[a.Index] = joint.Point
            b.Piece.Ports[b.Index] = joint.Point
        end
    end
end

local function getPiecePoints(piece: Piece, entry: number): { Vector3 }
    local curve = piece.Curve
    if not curve then
        return { piece.Ports[entry], piece.Ports[3 - entry] }
    end

    local points = {}
    local count = config.NodesPerCurve
    for i = 0, count - 1 do
        local alpha = i / (count - 1)
        local angle = (if entry == 1 then alpha else 1 - alpha) * math.pi / 2
        table.insert(points, curve.Center + curve.Arms[1] * math.cos(angle) + curve.Arms[2] * math.sin(angle))
    end
    return points
end

-- Merges touching points, then drops points in the middle of straight runs
local function cleanPoints(points: { Vector3 }): { Vector3 }
    local merged = {}
    for _, point in points do
        local last = merged[#merged]
        if not last or (point - last).Magnitude > MERGE_DISTANCE then
            table.insert(merged, point)
        end
    end

    local result = { merged[1] }
    for i = 2, #merged - 1 do
        local incoming = (merged[i] - result[#result]).Unit
        local outgoing = (merged[i + 1] - merged[i]).Unit
        if incoming:Dot(outgoing) < 0.99999 then
            table.insert(result, merged[i])
        end
    end
    if #merged > 1 then
        table.insert(result, merged[#merged])
    end
    return result
end

-- Each node faces the next one (the last keeps the previous direction)
local function getFacingCFrames(positions: { Vector3 }): { CFrame }
    local cframes = {}
    for i, position in positions do
        local target = positions[i + 1] or (positions[i - 1] and position + (position - positions[i - 1]))
        local flatTarget = target and Vector3.new(target.X, position.Y, target.Z)
        cframes[i] = if flatTarget and (flatTarget - position).Magnitude > 1e-3
            then CFrame.lookAt(position, flatTarget)
            else CFrame.new(position)
    end
    return cframes
end

local function isOnPiece(point: Vector3, part: BasePart): boolean
    local _, long, short = getAxes(part)
    local offset = (point - part.Position) * FLAT
    return math.abs(offset:Dot(long.Vector)) <= long.Size / 2 and math.abs(offset:Dot(short.Vector)) <= short.Size / 2
end

-- True when two straights cross somewhere other than a shared end
local function straightsCross(a: Piece, b: Piece): boolean
    local function side(p: Vector3, q: Vector3, r: Vector3): number
        return (q.X - p.X) * (r.Z - p.Z) - (q.Z - p.Z) * (r.X - p.X)
    end
    local a1, a2, b1, b2 = a.Ports[1], a.Ports[2], b.Ports[1], b.Ports[2]
    return side(b1, b2, a1) * side(b1, b2, a2) < 0 and side(a1, a2, b1) * side(a1, a2, b2) < 0
end

-- Returns the node CFrames for each separate path, or an error message and the pieces to
-- point at
local function buildPaths(parts: { BasePart }): ({ { CFrame } }?, string?, { BasePart }?)
    local pieces, width = buildPieces(parts)
    linkPieces(pieces, width)

    local openEnds = {}
    for _, piece in pieces do
        for index = 1, 2 do
            if not piece.Links[index] then
                table.insert(openEnds, { Piece = piece, Index = index })
            end
        end
    end

    -- Where paths branch or cross there's no way to tell which way each one goes
    local problems = {}
    local function addProblem(piece: Piece)
        if not table.find(problems, piece.Part) then
            table.insert(problems, piece.Part)
        end
    end
    for _, open in openEnds do
        for _, other in pieces do
            if other ~= open.Piece and isOnPiece(open.Piece.Ports[open.Index], other.Part) then
                addProblem(open.Piece)
                addProblem(other)
            end
        end
    end
    for i, a in pieces do
        for j = i + 1, #pieces do
            local b = pieces[j]
            if not a.Curve and not b.Curve and straightsCross(a, b) then
                addProblem(a)
                addProblem(b)
            end
        end
    end
    if #problems > 0 then
        return nil,
            "Paths branch or cross at the selected pieces, so there's no way to tell which way each one goes. Select one path's pieces at a time.",
            problems
    end

    -- Walk each path from one open end to the other
    local paths, visited = {}, {}
    for _, open in openEnds do
        if visited[open.Piece] then
            continue
        end

        local points = {}
        local piece: Piece?, entry: number? = open.Piece, open.Index
        while piece and not visited[piece] do
            visited[piece] = true
            for _, point in getPiecePoints(piece, entry :: number) do
                table.insert(points, point)
            end
            local link = piece.Links[3 - (entry :: number)]
            piece, entry = link and link.Piece, link and link.Port
        end

        local positions = {}
        for _, point in cleanPoints(points) do
            table.insert(positions, point + Vector3.yAxis * config.Height)
        end
        table.insert(paths, getFacingCFrames(positions))
    end

    local loose = {}
    for _, piece in pieces do
        if not visited[piece] then
            table.insert(loose, piece.Part)
        end
    end
    if #loose > 0 then
        return nil, "The selected pieces form a closed loop, so there's no start or end.", loose
    end
    return paths
end

local function getSortedNodes(folder: Instance): { BasePart }
    local nodes = {}
    for _, child in folder:GetChildren() do
        if child:IsA("BasePart") and tonumber(child.Name) then
            table.insert(nodes, child)
        end
    end
    table.sort(nodes, function(a, b)
        return tonumber(a.Name) < tonumber(b.Name)
    end)
    return nodes
end

local function getFreeName(parent: Instance, name: string): string
    local candidate, number = name, 1
    while parent:FindFirstChild(candidate) do
        number += 1
        candidate = `{name}{number}`
    end
    return candidate
end

-- // Widget
local toolbar = plugin:CreateToolbar("Path Nodes")
local toggleButton = toolbar:CreateButton("PathNodeGenerator", "Generate path nodes from path pieces", "", "Path Nodes")
toggleButton.ClickableWhenViewportHidden = true

local widget = plugin:CreateDockWidgetPluginGui(
    "PathNodeGenerator",
    DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, false, false, 280, 440, 240, 300)
)
widget.Name = "PathNodeGenerator"
widget.Title = "Path Nodes"

local painters = {}
local function paint(painter: () -> ())
    table.insert(painters, painter)
    painter()
end
local function themeColor(style: Enum.StudioStyleGuideColor, modifier: Enum.StudioStyleGuideModifier?): Color3
    return settings().Studio.Theme:GetColor(style, modifier or Modifier.Default)
end
settings().Studio.ThemeChanged:Connect(function()
    for _, painter in painters do
        painter()
    end
end)

local layoutOrder = 0
local function nextOrder(): number
    layoutOrder += 1
    return layoutOrder
end

local function addCorner(parent: Instance, radius: number)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = parent
end

local function addPadding(parent: Instance, pixels: number)
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, pixels)
    padding.PaddingBottom = UDim.new(0, pixels)
    padding.PaddingLeft = UDim.new(0, pixels)
    padding.PaddingRight = UDim.new(0, pixels)
    padding.Parent = parent
end

local function addList(parent: Instance, spacing: number)
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, spacing)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = parent
end

local function addStroke(parent: Instance, style: Enum.StudioStyleGuideColor)
    local stroke = Instance.new("UIStroke")
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = parent
    paint(function()
        stroke.Color = themeColor(style)
    end)
end

local function newText(
    parent: Instance,
    text: string,
    textSize: number?,
    style: Enum.StudioStyleGuideColor?,
    bold: boolean?
): TextLabel
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 0)
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.Font = if bold then FONT_BOLD else FONT
    label.TextSize = textSize or 14
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = text
    label.LayoutOrder = nextOrder()
    label.Parent = parent
    paint(function()
        label.TextColor3 = themeColor(style or Style.MainText)
    end)
    return label
end

local root = Instance.new("ScrollingFrame")
root.Size = UDim2.fromScale(1, 1)
root.BorderSizePixel = 0
root.ScrollBarThickness = 6
root.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
root.CanvasSize = UDim2.new()
root.AutomaticCanvasSize = Enum.AutomaticSize.Y
root.Parent = widget
addPadding(root, 12)
addList(root, 12)
paint(function()
    root.BackgroundColor3 = themeColor(Style.MainBackground)
    root.ScrollBarImageColor3 = themeColor(Style.ScrollBar)
end)

local function newSection(title: string): Frame
    local section = Instance.new("Frame")
    section.Size = UDim2.fromScale(1, 0)
    section.AutomaticSize = Enum.AutomaticSize.Y
    section.LayoutOrder = nextOrder()
    section.Parent = root
    addCorner(section, 6)
    addPadding(section, 10)
    addList(section, 8)
    addStroke(section, Style.Border)
    paint(function()
        section.BackgroundColor3 = themeColor(Style.Titlebar)
    end)

    newText(section, string.upper(title), 12, Style.SubText, true)
    return section
end

local function newButton(parent: Instance, text: string, primary: boolean, onClick: () -> ()): TextButton
    local button = Instance.new("TextButton")
    button.AutoButtonColor = false
    button.Size = UDim2.new(1, 0, 0, if primary then 34 else 28)
    button.Font = if primary then FONT_BOLD else FONT
    button.TextSize = if primary then 15 else 14
    button.Text = text
    button.LayoutOrder = nextOrder()
    button.Parent = parent
    addCorner(button, 4)
    if not primary then
        addStroke(button, Style.ButtonBorder)
    end

    local background = if primary then Style.DialogMainButton else Style.Button
    local textStyle = if primary then Style.DialogMainButtonText else Style.ButtonText
    local hovering, pressed = false, false
    local function repaint()
        local modifier = if pressed then Modifier.Pressed elseif hovering then Modifier.Hover else Modifier.Default
        button.BackgroundColor3 = themeColor(background, modifier)
        button.TextColor3 = themeColor(textStyle, modifier)
    end
    button.MouseEnter:Connect(function()
        hovering = true
        repaint()
    end)
    button.MouseLeave:Connect(function()
        hovering, pressed = false, false
        repaint()
    end)
    button.MouseButton1Down:Connect(function()
        pressed = true
        repaint()
    end)
    button.MouseButton1Up:Connect(function()
        pressed = false
        repaint()
    end)
    button.Activated:Connect(onClick)
    paint(repaint)
    return button
end

local function newNumberSetting(parent: Instance, labelText: string, key: string, minimum: number, whole: boolean?)
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 26)
    row.LayoutOrder = nextOrder()
    row.Parent = parent

    local label = newText(row, labelText)
    label.AutomaticSize = Enum.AutomaticSize.None
    label.Size = UDim2.fromScale(0.65, 1)
    label.TextWrapped = false
    label.TextTruncate = Enum.TextTruncate.AtEnd

    local box = Instance.new("TextBox")
    box.AnchorPoint = Vector2.new(1, 0)
    box.Position = UDim2.fromScale(1, 0)
    box.Size = UDim2.fromScale(0.35, 1)
    box.ClearTextOnFocus = false
    box.Font = FONT
    box.TextSize = 14
    box.Text = tostring(config[key])
    box.Parent = row
    addCorner(box, 4)
    addStroke(box, Style.InputFieldBorder)
    paint(function()
        box.BackgroundColor3 = themeColor(Style.InputFieldBackground)
        box.TextColor3 = themeColor(Style.MainText)
    end)

    box.FocusLost:Connect(function()
        local value = tonumber(box.Text)
        if value then
            config[key] = math.max(minimum, if whole then math.floor(value) else value)
            plugin:SetSetting(key, config[key])
        end
        box.Text = tostring(config[key])
    end)
end

newText(root, "Path Nodes", 18, Style.MainText, true)

-- Generate
local generateSection = newSection("Generate")
newText(
    generateSection,
    "Select path pieces, or a folder or model that holds them. Each path becomes a numbered node folder in Workspace, and gets selected.",
    13,
    Style.SubText
)
local selectionLabel = newText(generateSection, "", 14, Style.MainText, true)

local statusLabel: TextLabel
local statusIsError = false
local function setStatus(text: string, isError: boolean?)
    statusIsError = isError == true
    statusLabel.Text = text
    statusLabel.TextColor3 = themeColor(if statusIsError then Style.ErrorText else Style.SubText)
end

local function generate()
    local parts = getSelectedPieces()
    if #parts == 0 then
        setStatus("Select path pieces, or a folder that holds them.", true)
        return
    end

    local paths, problem, problemParts = buildPaths(parts)
    if not paths then
        if problemParts then
            Selection:Set(problemParts)
        end
        setStatus(problem :: string, true)
        return
    end

    local recording = ChangeHistoryService:TryBeginRecording("Generate path nodes")
    local folders, names = {}, {}
    for _, cframes in paths do
        local folder = Instance.new("Folder")
        folder.Name = getFreeName(workspace, OUTPUT_NAME)
        for index, cframe in cframes do
            local node = Instance.new("Part")
            node.Name = tostring(index)
            node.Size = Vector3.one
            node.Anchored = true
            node.CanCollide = false
            node.CanQuery = false
            node.CanTouch = false
            node.Transparency = 1
            node.CFrame = cframe
            node.Parent = folder
        end
        folder.Parent = workspace
        table.insert(folders, folder)
        table.insert(names, `{folder.Name} ({#cframes} nodes)`)
    end
    if recording then
        ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
    end

    Selection:Set(folders)
    setStatus(
        `Created in Workspace: {table.concat(names, ", ")}. Move {if #folders == 1 then "it" else "each one"} into your map's Paths folder and rename it to its path number.`
    )
end
newButton(generateSection, "Generate Nodes", true, generate)

-- Direction
local directionSection = newSection("Direction")
newText(
    directionSection,
    "Node 1 is where enemies start. If they should walk the other way, select the node folder and reverse it.",
    13,
    Style.SubText
)

local function reverseSelected()
    local folders = {}
    for _, item in Selection:Get() do
        local folder = if item:IsA("BasePart") then item.Parent else item
        if folder and not table.find(folders, folder) and #getSortedNodes(folder) >= 2 then
            table.insert(folders, folder)
        end
    end
    if #folders == 0 then
        setStatus("Select a node folder (or a node in it) to reverse.", true)
        return
    end

    local recording = ChangeHistoryService:TryBeginRecording("Reverse path nodes")
    for _, folder in folders do
        local nodes = getSortedNodes(folder)
        local positions = {}
        for i = #nodes, 1, -1 do
            table.insert(positions, nodes[i].Position)
        end
        for i, cframe in getFacingCFrames(positions) do
            local node = nodes[#nodes + 1 - i]
            node.Name = tostring(i)
            node.CFrame = cframe
        end
    end
    if recording then
        ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
    end
    setStatus(`Reversed {#folders} path{if #folders == 1 then "" else "s"}.`)
end
newButton(directionSection, "Reverse Direction", false, reverseSelected)

-- Settings
local settingsSection = newSection("Settings")
newNumberSetting(settingsSection, "Nodes per curve", "NodesPerCurve", 2, true)
newNumberSetting(settingsSection, "Height above path", "Height", -10)

statusLabel = newText(root, "", 13, Style.SubText)
paint(function()
    statusLabel.TextColor3 = themeColor(if statusIsError then Style.ErrorText else Style.SubText)
end)

local function refreshSelection()
    if not widget.Enabled then
        return
    end
    local count = #getSelectedPieces()
    selectionLabel.Text = if count == 0
        then "No path pieces selected"
        else `{count} path piece{if count == 1 then "" else "s"} selected`
end

-- // Lifecycle
Selection.SelectionChanged:Connect(refreshSelection)

toggleButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)

widget:GetPropertyChangedSignal("Enabled"):Connect(function()
    toggleButton:SetActive(widget.Enabled)
    refreshSelection()
end)

toggleButton:SetActive(widget.Enabled)
refreshSelection()
