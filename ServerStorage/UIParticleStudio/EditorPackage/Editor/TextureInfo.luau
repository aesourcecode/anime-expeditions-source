-- Authoring only: dimension lookup is explicitly requested from Texture Setup. Watching
-- an image, browsing, and refreshing never request editable-image access.
type Info = typeof(table.freeze({ DetectedSize = nil :: Vector2?, Size = nil :: Vector2?, Status = "" }))
type Entry = {
    Id: string,
    Info: Info,
    Listeners: { [(Info) -> ()]: boolean },
    Loading: boolean?,
    Queued: boolean?,
    Used: number
}
type Library = {
    Get: (Library, string) -> { Size: Vector2? }?,
    Watch: (Library, { unknown }, () -> ()) -> ()
}
local TextureInfo = {}
function TextureInfo.Normalize(value: unknown): string
    if type(value) ~= "string" then
        return ""
    end
    value = value:match("^%s*(.-)%s*$") :: string
    local lower = value:lower()
    local id = lower:match("^(%d+)$") or lower:match("^rbxassetid://(%d+)$")
    if not id then
        local address = lower:match("^[^#]*") :: string
        local host, path, query = address:match("^https?://([^/]+)(/[^?]*)%?(.*)$")
        local asset = (host == "www.roblox.com" or host == "roblox.com") and (path == "/asset" or path == "/asset/")
        local delivery = host == "assetdelivery.roblox.com" and (path == "/v1/asset" or path == "/v1/asset/")
        -- Do not discard version selectors or unknown query parameters: they can refer to
        -- different content. Fragments are not part of the asset request.
        if asset or delivery then
            id = (query :: string):match("^id=(%d+)&*$")
        end
    end
    if id then
        return "rbxassetid://" .. (id:gsub("^0+", ""):gsub("^$", "0"))
    end
    return value
end
function TextureInfo.Label(info: Info): string
    if info.Size then
        return string.format("%d x %d px", info.Size.X, info.Size.Y)
            .. (if info.Status == "Manual" then " (manual)" else "")
    end
    return if info.Status == "Empty"
        then "No image"
        else if info.Status == "Unavailable"
            then "Unavailable"
            else if info.Status == "Pending" then "Loading..." else "Not set"
end
TextureInfo.Help =
    "Saved or explicitly detected image dimensions in pixels. Browsing never requests editable-image access. Enter a manual size in Setup, or click Detect size for an asset you can edit. Roblox may reject detection for unshared images. Setup includes a flipbook player and texture grid for checking your values."

function TextureInfo.new(scope: { unknown }, library: Library?)
    local api: any = {}
    local cache: { [string]: Entry } = {}
    local queue: { Entry } = {}
    local alive, running, clock = true, false, 0
    local empty = table.freeze({ Status = "Empty" } :: Info)
    local function infoFor(id: string, info: Info): Info
        local record = if library then library:Get(id) else nil
        if record and record.Size then
            return table.freeze({ Status = "Manual", Size = record.Size, DetectedSize = info.Size })
        end
        return info
    end
    function api:Peek(value)
        local id = TextureInfo.Normalize(value)
        local entry = cache[id]
        return infoFor(id, if entry then entry.Info else if id == "" then empty else { Status = "Unknown" })
    end
    local function publish(entry: Entry)
        -- A callback can unsubscribe itself; iterate a snapshot.
        local listeners = table.clone(entry.Listeners)
        for listener in listeners do
            if alive and entry.Listeners[listener] then
                listener(infoFor(entry.Id, entry.Info))
            end
        end
    end
    local function prune()
        local count, oldest, stamp = 0, nil, math.huge
        for id, entry in cache do
            count += 1
            if not entry.Loading and not next(entry.Listeners) and entry.Used < stamp then
                oldest, stamp = id, entry.Used
            end
        end
        if count > 256 and oldest then
            cache[oldest] = nil
        end
    end
    local function start()
        if running or not alive then
            return
        end
        running = true
        task.defer(function()
            while alive and #queue > 0 do
                local entry = table.remove(queue, 1) :: Entry
                entry.Queued = false
                if cache[entry.Id] ~= entry or not next(entry.Listeners) then
                    continue
                end
                entry.Loading = true
                local editable, size
                local ok = pcall(function()
                    editable = game:GetService("AssetService"):CreateEditableImageAsync(Content.fromUri(entry.Id))
                    if editable then
                        size = editable.Size
                    end
                end)
                -- Never cancel this worker while Roblox is yielding: it must reach
                -- Destroy even if the story/modal closes during the request.
                if editable then
                    editable:Destroy()
                end
                entry.Loading = false
                if not alive then
                    break
                end
                entry.Info = table.freeze(if ok
                        and typeof(size) == "Vector2"
                        and size.X > 0
                        and size.Y > 0
                    then { Status = "Ready", Size = size }
                    else { Status = "Unavailable" })
                publish(entry)
                prune()
            end
            running = false
        end)
    end
    local function enqueue(entry: Entry)
        if entry.Queued or entry.Loading then
            return
        end
        entry.Queued = true
        table.insert(queue, entry)
        start()
    end
    function api:Watch(owner, callback)
        local watching = true
        local current: Entry? = nil
        local function deliver(info: Info)
            if alive and watching then
                callback(info)
            end
        end
        local function detach()
            if current then
                current.Listeners[deliver] = nil
                if not next(current.Listeners) and current.Queued then
                    for i = #queue, 1, -1 do
                        if queue[i] == current then
                            table.remove(queue, i)
                        end
                    end
                    current.Queued = false
                    current.Info = table.freeze({ Status = "Unknown" } :: Info)
                end
                current = nil
            end
        end
        table.insert(owner, function()
            watching = false
            detach()
        end)
        return function(value)
            if not alive or not watching then
                return
            end
            local id = TextureInfo.Normalize(value)
            if current and current.Id == id then
                return
            end
            detach()
            if id == "" then
                deliver(empty)
                return
            end
            clock += 1
            local entry = cache[id]
            if not entry then
                const created: Entry =
                    { Id = id, Info = table.freeze({ Status = "Unknown" } :: Info), Listeners = {}, Used = clock }
                entry = created
                cache[id] = entry
            end
            entry.Used = clock
            current = entry
            entry.Listeners[deliver] = true
            local info = infoFor(id, entry.Info)
            deliver(info)
            prune()
        end
    end
    function api:Refresh()
        if not alive then
            return
        end
        for _, entry in cache do
            if next(entry.Listeners) then
                publish(entry)
            end
        end
    end
    function api:Detect(value)
        local entry = cache[TextureInfo.Normalize(value)]
        if alive and entry and next(entry.Listeners) and not entry.Loading and not entry.Queued then
            entry.Info = table.freeze({ Status = "Pending" } :: Info)
            publish(entry)
            enqueue(entry)
        end
    end
    if library then
        library:Watch(scope, function()
            for _, entry in cache do
                publish(entry)
            end
        end)
    end
    table.insert(scope, function()
        alive = false
        for _, entry in cache do
            table.clear(entry.Listeners)
        end
        table.clear(queue)
        table.clear(cache)
    end)
    return api
end
return TextureInfo
