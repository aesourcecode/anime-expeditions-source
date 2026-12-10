-- Recycle visible rows. Resolve one known flipbook per visible tile without expanding
-- catalog uses or requesting metadata; animate with direct writes.
const Fusion = require("@packages/Fusion")
local W = require(script.Parent.Widgets)
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local C = W.Colors
local Grid: any = { Sizes = { Small = 88, Medium = 120, Large = 160 } }
type Scope = typeof(Fusion.scoped(Fusion))
type Entry<T> = T & {
    Flipbooks: { unknown },
    Summary: { Animated: boolean }?,
    Value: string
}
type Flipbook = { Columns: number, FPS: number?, FrameSize: Vector2, Frames: number, RandomStart: boolean? }
type Setup = {
    Flipbook: (Flipbook | false)?,
    ImageRectOffset: Vector2?,
    Native: { Layout: string?, Rows: number }?,
    NeedsReview: boolean?,
    NeedsSize: boolean?
}
type Handlers<T> = {
    Choose: (Entry<T>, TextButton) -> (),
    Delete: ((Entry<T>) -> ())?,
    Favorite: (Entry<T>) -> (),
    IsFavorite: (Entry<T>) -> boolean,
    Preview: ((Entry<T>) -> (Setup?, (number | NumberRange)?))?,
    Range: (number, number, number) -> (),
    Setup: (Entry<T>) -> (),
    Tooltip: (Entry<T>) -> string
}
type App = {
    BindTooltip: (self: App, scope: Scope, gui: GuiObject, name: string, help: string | (() -> string)) -> (),
    HideTooltip: (self: App) -> (),
    MarkSessionDirty: (self: App) -> (),
    Scale: (self: App) -> number,
    TextureLoadCache: { [string]: boolean }?,
    TextureThumbnailSize: string?
}
type Row<T> = {
    Animated: TextLabel,
    Border: UIStroke,
    Button: TextButton,
    Columns: number?,
    Delete: TextButton,
    Entry: Entry<T>?,
    Failed: boolean,
    Failure: TextLabel,
    Favorite: TextButton,
    FetchStatus: Enum.AssetFetchStatus?,
    Frame: number?,
    Frames: number?,
    FrameSize: Vector2?,
    Hovered: boolean,
    Image: ImageLabel,
    IsSelected: boolean?,
    LoadConnection: RBXScriptConnection?,
    Loaded: boolean,
    LoadGeneration: number?,
    LoadKey: string?,
    Offset: Vector2?,
    Phase: number?,
    PreviewEntry: Entry<T>?,
    PreviewRevision: number?,
    RandomStart: boolean?,
    Rate: number?,
    RelativeRows: number?,
    Selected: Frame,
    Setup: TextButton,
    Star: TextLabel,
    Starred: boolean,
    Viewport: Frame
}
type AnimatedRow<T> = Row<T> & {
    Columns: number,
    Frames: number,
    FrameSize: Vector2,
    Offset: Vector2,
    Phase: number,
    Rate: number
}
type Layout = {
    Canvas: number,
    Columns: number,
    First: number,
    Last: number,
    Side: number,
    Stride: number,
    VisibleFirst: number,
    VisibleLast: number,
    Y: number
}

function Grid.Layout(width: number, height: number, scrollY: number, count: number, size: number): Layout
    -- Bound thumbnail work by the viewport, including unusually large displays.
    local minimum = math.max(size, height / 12)
    local columns = math.clamp(math.floor((width + 6) / (minimum + 6)), 1, 16)
    local side = math.max(1, math.floor((width - (columns - 1) * 6) / columns))
    local stride = side + 6
    local totalRows = math.ceil(count / columns)
    local canvas = math.max(0, totalRows * stride - 6) + W.Metrics.ScrollTop + W.Metrics.ScrollBottom
    local y = math.clamp(scrollY, 0, math.max(0, canvas - height))
    local top = math.max(0, math.floor((y - W.Metrics.ScrollTop) / stride))
    local firstRow = math.max(0, top - 1)
    local lastRow = math.min(totalRows, top + math.ceil(height / stride) + 1)
    return {
        Columns = columns,
        Side = side,
        Stride = stride,
        Canvas = canvas,
        Y = y,
        First = firstRow * columns + 1,
        Last = math.min(count, lastRow * columns),
        VisibleFirst = if count == 0 then 0 else math.min(count, top * columns + 1),
        VisibleLast = math.clamp(math.ceil((y + height - W.Metrics.ScrollTop) / stride) * columns, 0, count)
    }
end

function Grid.new<T>(scope: Scope, scroll: ScrollingFrame, app: App, handlers: Handlers<T>)
    local api: any = {}
    local items: { Entry<T> }, selected: { [string]: boolean }, rows: { [number]: Row<T> } = {}, {}, {}
    local alive, enabled, shown, rendering = true, true, true, false
    local revision = 0
    local lastKey: string? = nil
    local previewRevision = 0
    local active: { AnimatedRow<T> } = {}
    local connection: RBXScriptConnection? = nil
    local elapsed = 0
    local playback: (Layout) -> ()
    local rebuilding = false
    -- Success belongs to an image, not its recycled tile. Share this small cache across
    -- both texture menus for the life of the editor, never in saved data.
    local loadedImages: { [string]: boolean } = app.TextureLoadCache or {}
    app.TextureLoadCache = loadedImages
    local size = Grid.Sizes[app.TextureThumbnailSize] or Grid.Sizes.Small
    local current: Layout? = nil
    local function paint(row: Row<T>)
        row.Border.Thickness = if row.IsSelected then 2 else 1
        W.SetColor(row.Border, "Color", if row.IsSelected then C.Accent else C.Border)
        row.Failure.Position = UDim2.new(1, if row.IsSelected then -33 else -21, 0, 5)
        row.Failure.Visible = row.Failed == true
    end
    local function unwatch(row: {
        LoadConnection: RBXScriptConnection?,
        LoadGeneration: number?,
        LoadKey: string?
    })
        if row.LoadConnection then
            row.LoadConnection:Disconnect()
            row.LoadConnection = nil
        end
        row.LoadKey = nil
        row.LoadGeneration = (row.LoadGeneration or 0) + 1
    end
    local function loadStatus(row: Row<T>, status: Enum.AssetFetchStatus?)
        local id = row.Entry and row.Entry.Value
        if not id or row.Image.Image ~= id then
            return
        end
        row.FetchStatus = status
        row.Loaded = loadedImages[id] == true or row.Image.IsLoaded == true or status == Enum.AssetFetchStatus.Success
        if row.Loaded then
            loadedImages[id] = true
            unwatch(row)
        end
        -- Slow/queued requests and engine timeouts are inconclusive. Only an explicit
        -- fetch Failure may show a badge, and success always wins.
        row.Failed = not row.Loaded and status == Enum.AssetFetchStatus.Failure
        paint(row)
    end
    local function watch(row: Row<T>)
        local id = (row.Entry :: Entry<T>).Value
        if loadedImages[id] then
            loadStatus(row, Enum.AssetFetchStatus.Success)
            return
        end
        if row.LoadKey == id then
            return
        end
        unwatch(row)
        row.LoadKey = id
        row.FetchStatus = nil
        local generation = row.LoadGeneration
        local ok, signal = pcall(ContentProvider.GetAssetFetchStatusChangedSignal, ContentProvider, id)
        if ok then
            row.LoadConnection = signal:Connect(function(status)
                -- Disconnected callbacks can already be queued while a tile is
                -- reassigned. Never apply an old asset's result to the new image.
                if
                    not alive
                    or row.LoadGeneration ~= generation
                    or row.LoadKey ~= id
                    or not row.Entry
                    or row.Entry.Value ~= id
                then
                    return
                end
                loadStatus(row, status)
                if current and not rendering and not rebuilding then
                    playback(current)
                end
            end)
        end
        local fetched, status = pcall(ContentProvider.GetAssetFetchStatus, ContentProvider, id)
        loadStatus(row, if fetched then status else nil)
    end
    local function visible()
        if not scroll.Parent then
            return false
        end
        local node: Instance? = scroll
        while node do
            if (node:IsA("GuiObject") and not node.Visible) or (node:IsA("LayerCollector") and not node.Enabled) then
                return false
            end
            node = node.Parent
        end
        return true
    end
    local function draw(row: {
        Columns: number,
        Frame: number?,
        FrameSize: Vector2,
        Image: ImageLabel,
        Offset: Vector2,
        Phase: number,
        RelativeRows: number?
    })
        local frame = math.floor(row.Phase)
        if frame == row.Frame then
            return
        end
        row.Frame = frame
        if row.RelativeRows then
            -- Native grids describe equal cells without pixel dimensions. Move the full
            -- sheet behind a one-cell viewport; never guess crop pixels.
            row.Image.Position = UDim2.fromScale(-(frame % row.Columns), -math.floor(frame / row.Columns))
        else
            local offset = row.Offset
                + Vector2.new(
                    (frame % row.Columns) * row.FrameSize.X,
                    math.floor(frame / row.Columns) * row.FrameSize.Y
                )
            if row.Image.ImageRectOffset ~= offset then
                row.Image.ImageRectOffset = offset
            end
        end
    end
    local function resetPreview(row: Row<T>)
        row.PreviewEntry = nil
        row.Frames = nil
        row.Frame = nil
        row.Phase = 0
        row.RelativeRows = nil
        row.Image.Position = UDim2.fromScale(0, 0)
        row.Image.Size = UDim2.fromScale(1, 1)
        row.Image.ScaleType = Enum.ScaleType.Fit
        if row.Image.ImageRectSize ~= Vector2.zero then
            row.Image.ImageRectSize = Vector2.zero
        end
        if row.Image.ImageRectOffset ~= Vector2.zero then
            row.Image.ImageRectOffset = Vector2.zero
        end
    end
    local function prepare(row: Row<T>)
        if row.PreviewEntry == row.Entry and row.PreviewRevision == previewRevision then
            return
        end
        local setup: Setup?, lifetime: (number | NumberRange)? = nil, nil
        if handlers.Preview then
            setup, lifetime = handlers.Preview(row.Entry :: Entry<T>)
        end
        local native = setup and setup.NeedsSize and setup.Native
        local relativeRows = if native and native.Layout ~= "None" then native.Rows else nil
        local book = setup and (not setup.NeedsSize or relativeRows) and not setup.NeedsReview and setup.Flipbook
        if type(book) ~= "table" then
            resetPreview(row)
        else
            -- Sources are validated before they reach the grid. Keep a small numeric
            -- snapshot so refresh/selection changes preserve unchanged playback.
            if typeof(lifetime) == "NumberRange" then
                lifetime = lifetime.Min * 0.5 + lifetime.Max * 0.5
            end
            if type(lifetime) ~= "number" or lifetime ~= lifetime or math.abs(lifetime) == math.huge then
                lifetime = 1
            end
            lifetime = math.max(0.001, lifetime :: number)
            local rate = if (book.FPS or 0) > 0 then book.FPS :: number else book.Frames / lifetime
            local offset = (setup :: Setup).ImageRectOffset or Vector2.zero
            local randomStart = book.RandomStart == true
            local changed = row.FrameSize ~= book.FrameSize
                or row.Offset ~= offset
                or row.Columns ~= book.Columns
                or row.Frames ~= book.Frames
                or row.Rate ~= rate
                or row.RandomStart ~= randomStart
                or row.RelativeRows ~= relativeRows
            row.FrameSize, row.Offset, row.Columns, row.Frames, row.Rate, row.RandomStart =
                book.FrameSize, offset, book.Columns, book.Frames, rate, randomStart
            row.RelativeRows = relativeRows
            if changed then
                row.Phase = if randomStart then math.random(0, book.Frames - 1) else 0
                row.Frame = nil
            end
            if relativeRows then
                row.Image.ImageRectSize = Vector2.zero
                row.Image.ImageRectOffset = Vector2.zero
                row.Image.ScaleType = Enum.ScaleType.Stretch
                row.Image.Size = UDim2.fromScale(book.Columns, relativeRows)
            else
                row.Image.Position = UDim2.fromScale(0, 0)
                row.Image.Size = UDim2.fromScale(1, 1)
                row.Image.ScaleType = Enum.ScaleType.Fit
                if row.Image.ImageRectSize ~= book.FrameSize then
                    row.Image.ImageRectSize = book.FrameSize
                end
            end
            draw(row :: AnimatedRow<T>)
        end
        row.PreviewEntry = row.Entry
        row.PreviewRevision = previewRevision
    end
    local function tick(dt: number)
        if not alive or not enabled or not shown or not visible() then
            elapsed = 0
            return
        end
        elapsed += dt
        if elapsed < 1 / 30 then
            return
        end
        local step = elapsed
        elapsed = 0

        for i = #active, 1, -1 do
            local row = active[i]
            if row.Failed then
                table.remove(active, i)
                continue
            end
            -- Gallery previews replay even one-shot sheets, without changing their
            -- exported Loop setting. Phase stays bounded during long editing sessions.
            row.Phase = (row.Phase + step * row.Rate) % row.Frames
            draw(row)
        end
        if #active == 0 and connection then
            connection:Disconnect()
            connection = nil
            elapsed = 0
        end
    end
    playback = function(layout: Layout)
        if rebuilding then
            return
        end
        rebuilding = true
        table.clear(active)
        for _, row in rows do
            local index = row.Button.LayoutOrder
            if
                enabled
                and shown
                and row.Entry
                and row.Button.Visible
                and index >= layout.VisibleFirst
                and index <= layout.VisibleLast
            then
                prepare(row)
                watch(row)
                if row.Frames and row.Frames > 1 and not row.Failed then
                    active[#active + 1] = row :: AnimatedRow<T>
                end
            else
                unwatch(row)
            end
        end
        if #active > 0 and not connection then
            elapsed = 0
            connection = RunService.Heartbeat:Connect(tick)
        elseif #active == 0 and connection then
            connection:Disconnect()
            connection = nil
            elapsed = 0
        end
        rebuilding = false
    end

    local function hover(row: Row<T>, value: boolean)
        row.Hovered = value
        row.Setup.Visible = value
        row.Delete.Visible = value
        row.Favorite.Visible = value or row.Starred
    end
    local function create(index: number): Row<T>
        -- Controls are assigned below before the row is exposed to the recycler.
        local row = { Hovered = false, Starred = false, Loaded = false, Failed = false } :: Row<T>
        row.Button = W.Button(scope, scroll, "", function()
            if enabled and row.Entry then
                handlers.Choose(row.Entry, row.Button)
            end
        end, { Name = "UsedTexture" .. index, BackgroundColor3 = C.Input })
        row.Border = W.Stroke(scope, row.Button, { Color = C.Border, Thickness = 1 })
        -- Subtle checker corners keep pale and dark effects visible in every theme.
        for _, position in { Vector2.zero, Vector2.new(0.5, 0.5) } do
            W.Frame(scope, row.Button, {
                Position = UDim2.new(position.X, 3, position.Y, 3),
                Size = UDim2.new(0.5, -6, 0.5, -6),
                BackgroundTransparency = 0.6,
                BackgroundColor3 = C.Border
            })
        end
        row.Viewport = W.Frame(scope, row.Button, {
            Name = "TextureViewport",
            Position = UDim2.fromOffset(4, 4),
            Size = UDim2.new(1, -8, 1, -8),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            ZIndex = row.Button.ZIndex + 2
        })
        row.Image = scope:New "ImageLabel" {
            Parent = row.Viewport,
            Name = "TextureThumbnail",
            Position = UDim2.fromScale(0, 0),
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ImageColor3 = Color3.new(1, 1, 1),
            ImageRectOffset = Vector2.zero,
            ImageRectSize = Vector2.zero,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = row.Button.ZIndex + 2
        } :: ImageLabel
        row.Selected = W.Frame(scope, row.Button, {
            Name = "TextureSelected",
            Position = UDim2.new(1, -13, 0, 5),
            Size = UDim2.fromOffset(8, 8),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Accent,
            ZIndex = row.Image.ZIndex + 1
        })
        W.Corner(scope, row.Selected, 4)
        row.Animated = W.Icon(scope, row.Button, "Play", C.Text, {
            Name = "TextureFlipbook",
            Filled = true,
            AnchorPoint = Vector2.zero,
            Position = UDim2.new(0, 5, 1, -21),
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 0.2,
            BackgroundColor3 = C.Input,
            ZIndex = row.Image.ZIndex + 1
        })
        W.Corner(scope, row.Animated, 3)
        row.Failure = W.Icon(scope, row.Button, "Close", C.Error, {
            Name = "TextureLoadFailed",
            AnchorPoint = Vector2.zero,
            Position = UDim2.new(1, -21, 0, 5),
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Panel,
            ZIndex = row.Image.ZIndex + 1,
            Visible = false
        })
        W.Corner(scope, row.Failure, 4)
        row.Setup = W.Button(scope, row.Button, "", function()
            if enabled and row.Entry then
                handlers.Setup(row.Entry)
            end
        end, {
            Name = "SetupUsedTexture" .. index,
            Position = UDim2.new(1, -38, 1, -38),
            Size = UDim2.fromOffset(32, 32),
            BackgroundColor3 = C.Raised,
            ZIndex = row.Image.ZIndex + 2,
            Visible = false
        })
        W.Icon(scope, row.Setup, "Options", C.Text, { Size = UDim2.fromOffset(20, 20), Filled = true })
        W.Stroke(scope, row.Setup, { Color = C.Border })
        row.Delete = W.Button(scope, row.Button, "", function()
            if enabled and row.Entry and handlers.Delete then
                handlers.Delete(row.Entry)
            end
        end, {
            Name = "DeleteUsedTexture" .. index,
            Position = UDim2.new(0, 6, 1, -38),
            Size = UDim2.fromOffset(32, 32),
            BackgroundColor3 = C.Raised,
            ZIndex = row.Image.ZIndex + 2,
            Visible = false
        })
        W.Icon(scope, row.Delete, "Delete", C.Text, { Size = UDim2.fromOffset(20, 20), Filled = true })
        W.Stroke(scope, row.Delete, { Color = C.Border })
        row.Favorite = W.Button(scope, row.Button, "", function()
            if enabled and row.Entry then
                handlers.Favorite(row.Entry)
            end
        end, {
            Name = "FavoriteUsedTexture" .. index,
            Position = UDim2.fromOffset(6, 6),
            Size = UDim2.fromOffset(32, 32),
            BackgroundColor3 = C.Raised,
            ZIndex = row.Image.ZIndex + 2,
            Visible = false
        })
        W.Stroke(scope, row.Favorite, { Color = C.Border })
        row.Star = W.Icon(scope, row.Favorite, "Sparkle", C.Text, { Size = UDim2.fromOffset(20, 20) })
        local failureHelp =
            "Roblox reported that this texture could not be fetched. It may be unavailable or restricted. A successful load clears this badge."
        app:BindTooltip(scope, row.Button, "Texture", function()
            return (if row.Failed then failureHelp .. "\n" else "")
                .. (if row.Entry then handlers.Tooltip(row.Entry) else "")
        end)
        app:BindTooltip(scope, row.Failure, "Texture Not Loaded", failureHelp)
        app:BindTooltip(scope, row.Setup, "Texture Setup", "Preview this image, set dimensions, or edit its flipbook.")
        app:BindTooltip(
            scope,
            row.Delete,
            "Remove Texture",
            "Remove this image from the browser and saved texture catalog. Confirmation is required; existing effects stay unchanged."
        )
        app:BindTooltip(scope, row.Favorite, "Favorite", "Star this image to find it in Favorites.")
        table.insert(
            scope,
            row.Button.MouseEnter:Connect(function()
                hover(row, true)
            end)
        )
        table.insert(
            scope,
            row.Button.MouseLeave:Connect(function()
                hover(row, false)
            end)
        )
        table.insert(
            scope,
            row.Image:GetPropertyChangedSignal("IsLoaded"):Connect(function()
                loadStatus(row, row.FetchStatus)
                if current and not rendering and not rebuilding then
                    playback(current)
                end
            end)
        )
        return row
    end

    function api:Render()
        if not alive or rendering then
            return
        end
        rendering = true
        local scale = math.max(app:Scale(), 0.001)
        local window = scroll.AbsoluteWindowSize or scroll.AbsoluteSize
        if window.X <= 0 or window.Y <= 0 then
            window = scroll.AbsoluteSize
        end
        local width = math.max(1, window.X / scale - W.Metrics.ScrollLeft - W.Metrics.ScrollRight)
        local height = math.max(1, window.Y / scale)
        local layout: Layout = Grid.Layout(width, height, scroll.CanvasPosition.Y / scale, #items, size)
        current = layout
        local canvas = UDim2.fromOffset(0, layout.Canvas)
        if scroll.CanvasSize ~= canvas then
            scroll.CanvasSize = canvas
        end
        if math.abs(scroll.CanvasPosition.Y - layout.Y * scale) > 0.5 then
            scroll.CanvasPosition = Vector2.new(0, layout.Y * scale)
        end
        local key = layout.First .. ":" .. layout.Last .. ":" .. layout.Columns .. ":" .. layout.Side .. ":" .. revision
        if key ~= lastKey then
            lastKey = key
            app:HideTooltip()
            local capacity = math.max(1, math.min(#items, (math.ceil(height / layout.Stride) + 2) * layout.Columns))
            local used = {}
            for index = layout.First, layout.Last do
                -- Keep overlapping images on the same controls as the view scrolls.
                local slot = (index - 1) % capacity + 1
                used[slot] = true
                local entry = items[index]
                local row = rows[slot]
                if not row then
                    row = create(slot)
                    rows[slot] = row
                end
                if not row.Entry or row.Entry.Value ~= entry.Value then
                    unwatch(row)
                    hover(row, false)
                    row.Entry = nil
                    resetPreview(row)
                    row.Loaded = false
                    row.Failed = false
                    row.FetchStatus = nil
                end
                row.Entry = entry
                row.Button.Visible = true
                row.Button.LayoutOrder = index
                row.Button.Position = UDim2.fromOffset(
                    ((index - 1) % layout.Columns) * layout.Stride,
                    math.floor((index - 1) / layout.Columns) * layout.Stride
                )
                row.Button.Size = UDim2.fromOffset(layout.Side, layout.Side)
                if row.Image.Image ~= entry.Value then
                    row.Image.Image = entry.Value
                end
                local isSelected = selected[entry.Value] == true
                row.IsSelected = isSelected
                row.Selected.Visible = isSelected
                paint(row)
                row.Animated.Visible = #entry.Flipbooks > 0 or (entry.Summary and entry.Summary.Animated) == true
                row.Starred = handlers.IsFavorite(entry)
                W.SetIcon(row.Star, "Sparkle", row.Starred)
                W.SetColor(row.Star, "TextColor3", if row.Starred then C.Accent else C.Text)
                hover(row, row.Hovered)
            end
            for slot, row in rows do
                if not used[slot] then
                    unwatch(row)
                    row.Entry = nil
                    row.Button.Visible = false
                    row.Image.Image = ""
                    resetPreview(row)
                    hover(row, false)
                end
            end
        end
        playback(layout)
        handlers.Range(layout.VisibleFirst, layout.VisibleLast, #items)
        rendering = false
    end
    function api:Set(values: { Entry<T> }, selection: { [string]: boolean }?)
        items = values
        selected = selection or {}
        revision += 1
        previewRevision += 1
        self:Render()
    end
    function api:Select(selection: { [string]: boolean })
        selected = selection
        revision += 1
        self:Render()
    end
    function api:Enable(value: boolean)
        enabled = value
        for _, row in rows do
            row.Button.Interactable = value
            row.Setup.Interactable = value
            row.Favorite.Interactable = value
            row.Delete.Interactable = value
        end
        if current then
            playback(current)
        end
    end
    function api:Show(value: boolean)
        shown = value
        if current then
            playback(current)
        end
    end
    function api:Size(value: string)
        size = assert(Grid.Sizes[value])
        app.TextureThumbnailSize = value
        app:MarkSessionDirty()
        revision += 1
        scroll.CanvasPosition = Vector2.zero
        self:Render()
    end
    function api:Jump(index: number)
        if not current then
            self:Render()
        end
        if current then
            index = math.clamp(math.floor(index), 1, math.max(1, #items))
            scroll.CanvasPosition = Vector2.new(
                0,
                math.floor((index - 1) / current.Columns) * current.Stride * math.max(app:Scale(), 0.001)
            )
            self:Render()
        end
    end
    table.insert(
        scope,
        scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            api:Render()
        end)
    )
    table.insert(
        scope,
        scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            revision += 1
            api:Render()
        end)
    )
    table.insert(
        scope,
        scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function()
            revision += 1
            api:Render()
        end)
    )
    table.insert(scope, function()
        alive = false
        if connection then
            connection:Disconnect()
            connection = nil
        end
        for _, row in rows do
            unwatch(row)
        end
        items, selected, rows, active = {}, {}, {}, {}
    end)
    return api
end
return Grid
