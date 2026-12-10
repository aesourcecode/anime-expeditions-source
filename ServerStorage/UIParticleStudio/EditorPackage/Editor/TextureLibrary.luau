-- Editor-only texture catalog. Scanning only reads instances, never runs scripts.
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
local S = require(script.Parent.Schema)
local Info = require(script.Parent.TextureInfo)
local Storage = require(script.Parent.TextureCatalogStorage)
local PlaceStore = require(script.Parent.TextureCatalogPlaceStore)
local Library: any = {}
type Native = {
    BlendFrames: boolean?,
    Columns: number,
    Framerate: unknown,
    FramerateNote: string?,
    Layout: string,
    Lifetime: unknown,
    Mode: string,
    Rows: number,
    StartRandom: boolean?
}
type Flipbook = {
    Columns: number,
    FPS: number?,
    FrameSize: Vector2,
    Frames: number,
    Loop: boolean?,
    RandomStart: boolean?
}
type Setup = {
    Flipbook: Flipbook | false,
    ImageRectOffset: Vector2?,
    ImageRectSize: Vector2?,
    Native: Native?,
    NeedsSize: boolean?,
    Note: string?
}
type Source = { Folders: { string }?, Key: string, Kind: string, Native: Native?, Note: string?, Path: string }
type Record = {
    Alternates: { Setup }?,
    Favorite: boolean?,
    Removed: boolean?,
    Setup: Setup?,
    Size: Vector2?,
    Sources: { Source },
    [string]: unknown
}
type Catalog = { Textures: { [string]: Record }, Version: number }
type Progress = (number, number, string, number?) -> ()
type Report = {
    Added: number?,
    Found: number,
    Scanned: number,
    Skipped: number,
    Unique: number,
    Variants: number?,
    Warning: string?
}
type Summary = {
    Animated: boolean,
    Favorite: boolean,
    Folders: { [string]: boolean },
    Id: string,
    Imported: boolean,
    PreviewNative: Native?,
    Saved: boolean,
    Search: string
}
type FolderSummary = { Count: number, Name: string }
type CatalogStorage = {
    Destroy: (CatalogStorage) -> (),
    HasPendingMigration: boolean?,
    HasPendingRepair: boolean?,
    HistoryChanged: ((CatalogStorage) -> ())?,
    Migrate: ((CatalogStorage, { [string]: Record }, unknown, (() -> ())?) -> unknown)?,
    Read: (CatalogStorage, (() -> ())?) -> ({ [string]: Record }, unknown),
    Revision: (CatalogStorage) -> unknown,
    Warning: string?,
    Write: (CatalogStorage, { [string]: Record }, { [string]: boolean }, unknown, (() -> ())?, Progress?) -> unknown
}
local function integer(n: unknown, low: number, high: number): boolean?
    return type(n) == "number" and S.Finite(n) and n % 1 == 0 and n >= low and n <= high
end
local function finiteRange(value: unknown): NumberRange?
    local low: unknown, high: unknown
    if type(value) == "number" and S.Finite(value) then
        low, high = value, value
    elseif typeof(value) == "NumberRange" then
        low, high = value.Min, value.Max
    elseif type(value) == "table" then
        local range = value :: { [string]: unknown }
        low, high = range.Min, range.Max
    end
    if type(low) ~= "number" or type(high) ~= "number" or not S.Finite(low) or not S.Finite(high) or low > high then
        return nil
    end
    local range = NumberRange.new(low :: number, high :: number)
    return if S.Finite(range.Min) and S.Finite(range.Max) then range else nil
end
local function normalizeNative(native: Native): Native
    assert(
        type(native) == "table"
            and type(native.Layout) == "string"
            and type(native.Mode) == "string"
            and integer(native.Columns, 1, 10000)
            and integer(native.Rows, 1, 10000)
            and native.Columns * native.Rows <= 10000,
        "Invalid imported flipbook grid"
    )
    -- Source metadata is not a UI config: unused/legacy rates can be negative, and only
    -- the converted UI setup should obey the editor's FPS limits.
    local rate = finiteRange(native.Framerate)
    if not rate then
        native.FramerateNote =
            "Source framerate was unavailable or invalid. The UI setup uses lifetime timing; review FPS in Setup."
    end
    native.Framerate = rate or NumberRange.new(0)
    native.Lifetime = finiteRange(native.Lifetime)
    return native
end
local function sourceKey(source: Source): string
    return Serialize({ source.Path, source.Kind, source.Native })
end
local function mergeSources(record: Record, sources: { Source }): (number, boolean)
    local seen = {}
    for _, source in record.Sources do
        seen[source.Key] = source
    end
    local added, changed = 0, false
    for _, source in sources do
        local existing = seen[source.Key]
        if not existing then
            record.Sources[#record.Sources + 1] = source
            seen[source.Key] = source
            added += 1
            changed = true
        elseif source.Folders then
            local folders = table.clone(existing.Folders or {})
            for _, folder in source.Folders do
                if not table.find(folders, folder) then
                    folders[#folders + 1] = folder
                    changed = true
                end
            end
            existing.Folders = if #folders > 0 then folders else nil
        end
    end
    return added, changed
end
function Library.ValidateSize(size: Vector2): Vector2
    assert(
        typeof(size) == "Vector2" and integer(size.X, 1, 16384) and integer(size.Y, 1, 16384),
        "Image dimensions must be whole pixels from 1 to 16384"
    )
    return size
end
function Library.ValidateSetup(setup: Setup): Setup
    assert(
        type(setup) == "table" and (setup.Flipbook == false or type(setup.Flipbook) == "table"),
        "Invalid texture setup"
    )
    S.Validate({
        Texture = "",
        Flipbook = if setup.Flipbook == false then nil else setup.Flipbook,
        ImageRectOffset = setup.ImageRectOffset,
        ImageRectSize = setup.ImageRectSize
    })
    return setup
end
function Library.SetupKey(setup: Setup): string
    local book = setup.Flipbook
    return Serialize({
        Flipbook = if book
            then {
                FrameSize = book.FrameSize,
                Columns = book.Columns,
                Frames = book.Frames,
                FPS = book.FPS or 0,
                Loop = book.Loop == true,
                RandomStart = book.RandomStart == true
            }
            else false,
        ImageRectOffset = setup.ImageRectOffset or Vector2.zero,
        ImageRectSize = if book then nil else setup.ImageRectSize or Vector2.zero,
        NeedsSize = setup.NeedsSize == true
    })
end
local function mergeSetup(record: Record, setup: Setup?)
    if not setup then
        return
    end
    Library.ValidateSetup(setup)
    if not record.Setup then
        record.Setup = setup
        return
    end
    local key = Library.SetupKey(setup)
    if key == Library.SetupKey(record.Setup) then
        return
    end
    for _, other in record.Alternates or {} do
        if Library.SetupKey(other) == key then
            return
        end
    end
    if not record.Alternates then
        record.Alternates = {}
    end
    local alternates = record.Alternates :: { Setup }
    alternates[#alternates + 1] = setup
end
local function validate(data: Catalog): Catalog
    assert(
        type(data) == "table" and data.Version == 1 and type(data.Textures) == "table",
        "Unsupported texture catalog"
    )
    local count = 0
    for id, record in data.Textures do
        count += 1
        assert(count <= Storage.MaxImages, "Texture catalog supports up to 100000 unique images")
        assert(
            type(id) == "string"
                and id ~= ""
                and #id <= 2048
                and type(record) == "table"
                and type(record.Sources) == "table",
            "Invalid texture catalog entry"
        )
        assert(record.Removed == nil or type(record.Removed) == "boolean", "Invalid removed texture marker")
        if record.Size then
            Library.ValidateSize(record.Size)
        end
        if record.Setup then
            Library.ValidateSetup(record.Setup)
        end
        if record.Alternates then
            assert(type(record.Alternates) == "table", "Invalid saved texture setups")
            for _, setup in record.Alternates do
                Library.ValidateSetup(setup)
            end
        end
        for _, source in record.Sources do
            assert(
                type(source.Path) == "string" and type(source.Kind) == "string" and type(source.Key) == "string",
                "Invalid imported texture source"
            )
            if source.Folders then
                assert(type(source.Folders) == "table", "Invalid texture folders")
                for _, folder in source.Folders do
                    assert(type(folder) == "string", "Invalid texture folder")
                end
            end
            local n = source.Native
            if n then
                assert(
                    type(n.Layout) == "string"
                        and type(n.Mode) == "string"
                        and integer(n.Columns, 1, 10000)
                        and integer(n.Rows, 1, 10000)
                        and n.Columns * n.Rows <= 10000,
                    "Invalid imported flipbook grid"
                )
                assert(
                    typeof(n.Framerate) == "NumberRange"
                        and S.Finite(n.Framerate.Min)
                        and S.Finite(n.Framerate.Max)
                        and n.Framerate.Min <= n.Framerate.Max,
                    "Invalid imported framerate"
                )
                assert(n.FramerateNote == nil or type(n.FramerateNote) == "string", "Invalid imported framerate note")
            end
        end
    end
    return data
end
function Library.NativeSetup(native: Native?, size: Vector2?): Setup
    if not native or native.Layout == "None" then
        return { Flipbook = false, ImageRectOffset = Vector2.zero, ImageRectSize = Vector2.zero }
    end
    local columns, rows = native.Columns, native.Rows
    local rate = finiteRange(native.Framerate) or NumberRange.new(0)
    local midpoint = rate.Min * 0.5 + rate.Max * 0.5
    local fps = if native.Mode == "OneShot" then 0 else math.clamp(midpoint, 0, 10000)
    local notes = {}
    if native.Mode ~= "OneShot" then
        if native.FramerateNote then
            notes[#notes + 1] = native.FramerateNote
        end
        if fps ~= midpoint then
            notes[#notes + 1] = "Source FPS "
                .. rate.Min
                .. " - "
                .. rate.Max
                .. " is outside the UI editor's 0 - 10000 range. The UI setup uses "
                .. fps
                .. "; review FPS in Setup."
        end
        if fps == 0 then
            notes[#notes + 1] =
                "UI FPS 0 plays across the particle lifetime; it does not freeze a native flipbook frame."
        end
    end
    if native.Mode == "PingPong" or native.Mode == "Random" then
        notes[#notes + 1] = "Source mode "
            .. native.Mode
            .. " is stored; the UI component uses sequential looping frames."
    end
    if native.Mode ~= "OneShot" and rate.Min ~= rate.Max and fps == midpoint then
        notes[#notes + 1] = "Source FPS "
            .. rate.Min
            .. " - "
            .. rate.Max
            .. " is stored; the UI setup uses its midpoint."
    end
    if native.BlendFrames then
        notes[#notes + 1] = "Source frame blending is stored; the UI component displays discrete frames."
    end
    local dimensions = size or Vector2.new(columns * 64, rows * 64)
    return {
        Flipbook = {
            FrameSize = Vector2.new(
                math.max(1, math.floor(dimensions.X / columns)),
                math.max(1, math.floor(dimensions.Y / rows))
            ),
            Columns = columns,
            Frames = columns * rows,
            FPS = fps,
            Loop = native.Mode ~= "OneShot",
            RandomStart = native.StartRandom == true
        },
        ImageRectOffset = Vector2.zero,
        ImageRectSize = Vector2.zero,
        NeedsSize = size == nil,
        Native = S.Clone(native),
        Note = table.concat(notes, "\n")
    }
end
local function readNative(instance: ParticleEmitter): Native
    local layout = instance.FlipbookLayout.Name
    local columns = ({ Grid2x2 = 2, Grid4x4 = 4, Grid8x8 = 8 })[layout] or 1
    local rows = columns
    if layout == "Custom" then
        columns, rows = instance.FlipbookSizeX, instance.FlipbookSizeY
    end
    assert(
        integer(columns, 1, 10000) and integer(rows, 1, 10000) and columns * rows <= 10000,
        "Unsupported source grid"
    )
    local blend = false
    pcall(function()
        blend = instance.FlipbookBlendFrames
    end)
    return normalizeNative({
        Layout = layout,
        Columns = columns,
        Rows = rows,
        Mode = instance.FlipbookMode.Name,
        Framerate = instance.FlipbookFramerate,
        StartRandom = instance.FlipbookStartRandom,
        BlendFrames = blend,
        Lifetime = instance.Lifetime
    })
end
function Library.Scan(
    roots: { Instance },
    cancelled: (() -> boolean)?,
    progress: Progress?
): ({ [string]: Record }?, Report | string)
    assert(#roots > 0, "Select a VFX folder or model in Studio Explorer first")
    local stack: { { Instance: Instance, Folders: { string } } } = {}
    local visited: { [Instance]: boolean } = {}
    local result: { [string]: Record } = {}
    local processed, found, skipped, unique = 0, 0, 0, 0
    for _, root in roots do
        local folders = {}
        local parent = root.Parent
        while parent do
            if parent:IsA("Folder") or parent:IsA("Model") then
                table.insert(folders, 1, parent:GetFullName())
            end
            parent = parent.Parent
        end
        stack[#stack + 1] = { Instance = root, Folders = folders }
    end
    while #stack > 0 do
        if cancelled and cancelled() then
            return nil, "Cancelled"
        end
        local nextItem = table.remove(stack) :: { Instance: Instance, Folders: { string } }
        local instance = nextItem.Instance
        local folders = nextItem.Folders
        if visited[instance] then
            continue
        end
        visited[instance] = true
        processed += 1
        if instance:IsA("Folder") or instance:IsA("Model") then
            folders = table.clone(folders)
            folders[#folders + 1] = instance:GetFullName()
        end
        for _, child in instance:GetChildren() do
            stack[#stack + 1] = { Instance = child, Folders = folders }
        end
        if instance:IsA("ParticleEmitter") or instance:IsA("Beam") then
            local id = Info.Normalize(instance.Texture)
            if id ~= "" then
                local source = {
                    Path = instance:GetFullName(),
                    Kind = instance.ClassName,
                    Folders = if #folders > 0 then folders else nil
                } :: Source
                if instance:IsA("ParticleEmitter") then
                    local ok, value = pcall(readNative, instance)
                    if ok then
                        source.Native = value
                    else
                        skipped += 1
                        source.Note = "Could not read source flipbook properties. Configure this image in Setup."
                    end
                end
                source.Key = sourceKey(source)
                local entry = result[id]
                if not entry then
                    entry = { Sources = {} } :: Record
                    result[id] = entry
                    unique += 1
                    assert(unique <= Storage.MaxImages, "Selection contains more than 100000 unique images")
                end
                entry.Sources[#entry.Sources + 1] = source
                found += 1
            end
        end
        if processed % 200 == 0 then
            if progress then
                progress(processed, found, "Scanning", unique)
            end
            task.wait()
        end
    end
    if cancelled and cancelled() then
        return nil, "Cancelled"
    end
    return result, { Scanned = processed, Found = found, Unique = unique, Skipped = skipped }
end
function Library.new(scope: { unknown }, pluginObject: Plugin?, storageOverride: CatalogStorage?)
    local api: any = { Revision = 0 }
    local alive = true
    local callbacks: { [() -> ()]: boolean } = {}
    local storage: CatalogStorage = storageOverride or PlaceStore.new(pluginObject)
    local data: Catalog = { Version = 1, Textures = {} }
    local token: unknown = nil
    local index: { Summary }?, folderIndex: { FolderSummary }? = nil, nil
    local CANCEL = {}
    table.insert(scope, function()
        alive = false
        table.clear(callbacks)
        data = { Version = 1, Textures = {} }
        index, folderIndex = nil, nil
        storage:Destroy()
    end)
    local function checkpoint(cancelled: (() -> boolean)?, yielding: boolean?): () -> ()
        local last = os.clock()
        return function()
            if not alive or (cancelled and cancelled()) then
                error(CANCEL, 0)
            end
            if yielding and task.wait and os.clock() - last >= 0.008 then
                task.wait()
                last = os.clock()
            end
            if not alive or (cancelled and cancelled()) then
                error(CANCEL, 0)
            end
        end
    end
    local function read(check: (() -> ())?): (Catalog, unknown)
        local records, raw = storage:Read(check)
        api.Warning = storage.Warning
        if raw == token and api.Revision > 0 and not storage.HasPendingMigration and not storage.HasPendingRepair then
            return data, raw
        end
        local decoded: Catalog = { Version = 1, Textures = {} }
        local ids: { string } = {}
        for id in records do
            assert(type(id) == "string", "Invalid saved texture ID")
            ids[#ids + 1] = id
        end
        table.sort(ids, function(a: string, b: string)
            local ac, bc = a == Info.Normalize(a), b == Info.Normalize(b)
            return if ac ~= bc then ac else a < b
        end)
        for i, key in ids do
            local id = Info.Normalize(key)
            assert(id ~= "", "Invalid saved texture ID")
            local record = records[key]
            assert(type(record) == "table" and type(record.Sources) == "table", "Invalid texture catalog entry")
            assert(record.Removed == nil or type(record.Removed) == "boolean", "Invalid removed texture marker")
            for j, source in record.Sources do
                assert(
                    type(source) == "table" and type(source.Path) == "string" and type(source.Kind) == "string",
                    "Invalid imported texture source"
                )
                if source.Native then
                    source.Native = normalizeNative(source.Native)
                end
                -- Older imports did not retain folder ancestry; retain their parent path.
                if not source.Folders then
                    local parent = source.Path:match("^(.*)%.[^%.]+$")
                    source.Folders = if parent then { parent } else nil
                end
                source.Key = sourceKey(source)
                if check and j % 128 == 0 then
                    check()
                end
            end
            local existing = decoded.Textures[id]
            if not existing then
                existing = { Sources = {}, Removed = if record.Removed == true then true else nil } :: Record
                decoded.Textures[id] = existing
            end
            if not existing.Removed then
                if existing.Size == nil then
                    existing.Size = record.Size
                end
                existing.Favorite = if existing.Favorite or record.Favorite then true else nil
                mergeSetup(existing, record.Setup)
                if record.Alternates then
                    assert(type(record.Alternates) == "table", "Invalid saved texture setups")
                    for _, setup in record.Alternates do
                        mergeSetup(existing, setup)
                    end
                end
                mergeSources(existing, record.Sources)
            end
            if check and i % 128 == 0 then
                check()
            end
        end
        validate(decoded)
        if storage.Migrate then
            raw = storage:Migrate(decoded.Textures, raw, check)
        end
        return decoded, raw
    end
    local function publish()
        api.Revision += 1
        index, folderIndex = nil, nil
        for fn in table.clone(callbacks) do
            if alive and callbacks[fn] then
                fn()
            end
        end
    end
    function api:Refresh(cancelled: (() -> boolean)?)
        local nextData, raw = read(checkpoint(cancelled, true))
        data, token = nextData, raw
        self.Error = nil
        publish()
    end
    function api:Watch(owner: { unknown }, callback: () -> ())
        callbacks[callback] = true
        table.insert(owner, function()
            callbacks[callback] = nil
        end)
    end
    function api:IsRemoved(id: string): boolean
        local record = data.Textures[Info.Normalize(id)]
        return record ~= nil and record.Removed == true
    end
    function api:Get(id: string): Record?
        local record = data.Textures[Info.Normalize(id)]
        return if record and not record.Removed then record else nil
    end
    function api:List()
        local list: { { Id: string, Record: Record } } = {}
        for id, record in data.Textures do
            if not record.Removed then
                list[#list + 1] = { Id = id, Record = S.Clone(record) }
            end
        end
        table.sort(list, function(a: { Id: string }, b: { Id: string })
            return a.Id < b.Id
        end)
        return list
    end
    function api:Index()
        if index then
            return index, folderIndex
        end
        local summaries: { Summary }, counts: { [string]: number } = {}, {}
        for id, record in data.Textures do
            if record.Removed then
                continue
            end
            local search = { id }
            local folders: { [string]: boolean } = {}
            local animated = record.Setup and record.Setup.Flipbook ~= false or false
            local previewNative: Native? = nil
            for _, setup in record.Alternates or {} do
                animated = animated or setup.Flipbook ~= false
            end
            for _, source in record.Sources do
                search[#search + 1] = source.Kind .. " / " .. source.Path
                animated = animated or (source.Native ~= nil and source.Native.Layout ~= "None")
                if not previewNative and source.Native and source.Native.Layout ~= "None" then
                    previewNative = source.Native
                end
                for _, folder in source.Folders or {} do
                    folders[folder] = true
                end
            end
            for folder in folders do
                counts[folder] = (counts[folder] or 0) + 1
            end
            summaries[#summaries + 1] = {
                Id = id,
                Search = table.concat(search, "\n"):lower(),
                Imported = #record.Sources > 0,
                Saved = record.Setup ~= nil or record.Favorite == true,
                Favorite = record.Favorite == true,
                Animated = animated,
                Folders = folders,
                PreviewNative = previewNative
            }
        end
        table.sort(summaries, function(a: Summary, b: Summary)
            return a.Id < b.Id
        end)
        local folders: { FolderSummary } = {}
        for name, count in counts do
            folders[#folders + 1] = { Name = name, Count = count }
        end
        table.sort(folders, function(a: FolderSummary, b: FolderSummary)
            return a.Name < b.Name
        end)
        index, folderIndex = summaries, folders
        return summaries, folders
    end
    local function write(
        change: ({ [string]: Record }, () -> ()) -> { [string]: boolean },
        cancelled: (() -> boolean)?,
        progress: Progress?
    )
        local check = checkpoint(cancelled, true)
        check()
        local loaded, base = read(check)
        local records = table.clone(loaded.Textures)
        local changed = change(records, check)
        if not next(changed) and not storage.HasPendingRepair then
            if token ~= base then
                data, token = loaded, base
                publish()
            end
            return
        end
        local subset = {}
        for id in changed do
            subset[id] = records[id]
        end
        validate({ Version = 1, Textures = subset })
        local raw = storage:Write(records, changed, base, check, progress)
        data, token = { Version = 1, Textures = records }, raw
        api.Error = nil
        api.Warning = storage.Warning
        publish()
    end
    function api:Remove(id: string)
        id = Info.Normalize(id)
        assert(id ~= "", "Choose an image first")
        write(function(records)
            if records[id] and records[id].Removed then
                return {}
            end
            -- Retain only an exclusion marker so project references do not bring this
            -- image back on Refresh. Explicit import/Save can restore it.
            records[id] = { Sources = {}, Removed = true }
            return { [id] = true }
        end)
    end
    function api:Save(id: string, size: Vector2?, setup: Setup)
        id = Info.Normalize(id)
        assert(id ~= "", "Enter an image ID before saving")
        if size then
            Library.ValidateSize(size)
        end
        Library.ValidateSetup(setup)
        write(function(records)
            local previous = records[id]
            local record: Record = if previous and not previous.Removed then S.Clone(previous) else { Sources = {} }
            record.Size = size
            record.Setup = {
                Flipbook = S.Clone(setup.Flipbook),
                ImageRectOffset = setup.ImageRectOffset or Vector2.zero,
                ImageRectSize = setup.ImageRectSize or Vector2.zero
            }
            local alternates = record.Alternates
            record.Alternates = nil
            for _, other in alternates or {} do
                mergeSetup(record, other)
            end
            if previous and Serialize(previous) == Serialize(record) then
                return {}
            end
            records[id] = record
            return { [id] = true }
        end)
    end
    function api:SetFavorite(id: string, favorite: boolean)
        id = Info.Normalize(id)
        assert(id ~= "", "Choose an image first")
        write(function(records)
            local record: Record = if records[id] and not records[id].Removed
                then S.Clone(records[id])
                else { Sources = {} }
            if (record.Favorite == true) == favorite then
                return {}
            end
            record.Favorite = if favorite then true else nil
            records[id] = record
            return { [id] = true }
        end)
    end
    function api:Import(roots: { Instance }, cancelled: (() -> boolean)?, progress: Progress?): Report?
        local imported, scanResult = Library.Scan(roots, function()
            return not alive or (cancelled and cancelled())
        end, progress)
        if not imported or not alive or (cancelled and cancelled()) then
            return nil
        end
        local report = scanResult :: Report
        local added, variants = 0, 0
        local ok, err = pcall(function()
            write(function(records, check)
                local changed = {}
                local count = 0
                for id, entry in imported do
                    local record = records[id]
                    if record and not record.Removed then
                        record = S.Clone(record)
                    else
                        record = { Sources = {} }
                        added += 1
                    end
                    local extra, modified = mergeSources(record, entry.Sources)
                    variants += extra
                    if modified then
                        records[id] = record
                        changed[id] = true
                    end
                    count += 1
                    if count % 128 == 0 then
                        if progress then
                            progress(count, report.Unique, "Merging")
                        end
                        check()
                    end
                end
                return changed
            end, cancelled, progress)
        end)
        if not ok then
            if err == CANCEL then
                return nil
            end
            error(err, 0)
        end
        report.Added = added
        report.Variants = variants
        report.Warning = self.Warning
        return report
    end
    -- Native undo restores the manifest and every chunk as one unit. Invalidate only when
    -- that manifest actually changed; unrelated particle edits must not scan a large
    -- texture library. Coalesce restoration outside the event.
    local history = game:GetService("ChangeHistoryService")
    if pluginObject and not storageOverride and history.OnUndo and history.OnRedo then
        local generation = 0
        local function restored()
            if not alive then
                return
            end
            generation += 1
            local revision = generation
            local ok, raw = pcall(function()
                return storage:Revision()
            end)
            if ok and raw == token then
                return
            end
            if storage.HistoryChanged then
                storage:HistoryChanged()
            end
            task.defer(function()
                if not alive or generation ~= revision then
                    return
                end
                local success, err = pcall(function()
                    api:Refresh(function()
                        return generation ~= revision
                    end)
                end)
                if not success and alive and generation == revision then
                    api.Error = tostring(err)
                    publish()
                end
            end)
        end
        table.insert(scope, history.OnUndo:Connect(restored))
        table.insert(scope, history.OnRedo:Connect(restored))
    end
    -- Do not yield halfway through the story's component construction. Explicit
    -- Refresh/import operations yield while the mounted editor remains responsive.
    local ok, err = pcall(function()
        local loaded, raw = read(checkpoint(nil, false))
        data, token = loaded, raw
        api.Revision = 1
    end)
    if not ok and alive then
        api.Error = tostring(err)
    end
    return api
end
return Library
