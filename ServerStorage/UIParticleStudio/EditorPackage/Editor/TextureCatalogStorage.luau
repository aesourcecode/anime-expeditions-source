-- Editor-only compact catalog storage. Publish the manifest only after every new chunk
-- has been written and read back. Single-image edits replace one bucket.
local HttpService = game:GetService("HttpService")
local Parse = require(script.Parent.DataParser)
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
local Store: any = {
    KEY = "UIParticleStudio_TextureLibrary_v1",
    Buckets = 64,
    PartBytes = 131072,
    MaxBytes = 134217728,
    MaxImages = 100000
}
local fallback = {}
local writers = setmetatable({}, { __mode = "k" })
local function bucket(id)
    local n = 0
    for i = 1, #id do
        n = (n * 131 + string.byte(id, i)) % Store.Buckets
    end
    return tostring(n + 1)
end
local function vector(v)
    return if v then { v.X, v.Y } else false
end
local function unvector(v)
    return if v then Vector2.new(v[1], v[2]) else nil
end
local function setup(v): false | { unknown }
    if not v then
        return false
    end
    local b = v.Flipbook
    return {
        if b
            then {
                b.FrameSize.X,
                b.FrameSize.Y,
                b.Columns,
                b.Frames,
                b.FPS or 0,
                b.Loop == true,
                b.RandomStart == true
            }
            else false,
        vector(v.ImageRectOffset or Vector2.zero),
        vector(v.ImageRectSize or Vector2.zero)
    }
end
local function unsetup(v): { Flipbook: unknown, ImageRectOffset: Vector2?, ImageRectSize: Vector2? }?
    if not v then
        return nil
    end
    local b = v[1]
    return {
        Flipbook = if b
            then {
                FrameSize = Vector2.new(b[1], b[2]),
                Columns = b[3],
                Frames = b[4],
                FPS = b[5],
                Loop = b[6],
                RandomStart = b[7]
            }
            else false,
        ImageRectOffset = unvector(v[2]),
        ImageRectSize = unvector(v[3])
    }
end
local function native(v): false | { unknown }
    if not v then
        return false
    end
    local life = v.Lifetime
    return {
        v.Layout,
        v.Columns,
        v.Rows,
        v.Mode,
        v.Framerate.Min,
        v.Framerate.Max,
        v.StartRandom == true,
        v.BlendFrames == true,
        if life then life.Min else false,
        if life then life.Max else false,
        v.FramerateNote or false
    }
end
local function unnative(v)
    return {
        Layout = v[1],
        Columns = v[2],
        Rows = v[3],
        Mode = v[4],
        Framerate = NumberRange.new(v[5], v[6]),
        StartRandom = v[7],
        BlendFrames = v[8],
        Lifetime = if v[9] ~= false then NumberRange.new(v[9], v[10]) else nil,
        FramerateNote = if v[11] ~= false then v[11] else nil
    }
end
function Store.Encode(records, check)
    local packed = { Version = 2, Strings = {}, Natives = {}, FolderSets = {}, Images = {} }
    local strings, natives, folders = {}, {}, {}
    local function intern(text)
        -- Zero means absent, not empty: instance names and path segments can be empty,
        -- and a name ending in a dot also produces an empty final segment.
        if text == nil then
            return 0
        end
        assert(type(text) == "string", "Invalid texture catalog string")
        local id = strings[text]
        if not id then
            id = #packed.Strings + 1
            packed.Strings[id] = text
            strings[text] = id
        end
        return id
    end
    local ids = {}
    for id in records do
        ids[#ids + 1] = id
    end
    table.sort(ids)
    local work = 0
    for _, id in ids do
        local record = records[id]
        local sources, alternates = {}, {}
        for _, source in record.Sources do
            local n = native(source.Native)
            local ni = 0
            if n then
                local key = Serialize(n)
                ni = natives[key]
                if not ni then
                    ni = #packed.Natives + 1
                    packed.Natives[ni] = n
                    natives[key] = ni
                end
            end
            local fi = 0
            if source.Folders and #source.Folders > 0 then
                local key = Serialize(source.Folders)
                fi = folders[key]
                if not fi then
                    local list = {}
                    for _, folder in source.Folders do
                        list[#list + 1] = intern(folder)
                    end
                    fi = #packed.FolderSets + 1
                    packed.FolderSets[fi] = list
                    folders[key] = fi
                end
            end
            local prefix, leaf = source.Path:match("^(.*)%.([^%.]*)$")
            sources[#sources + 1] =
                { intern(prefix), intern(leaf or source.Path), source.Kind, ni, intern(source.Note), fi }
            work += 1
            if check and work % 128 == 0 then
                check()
            end
        end
        for _, value in record.Alternates or {} do
            alternates[#alternates + 1] = setup(value)
        end
        packed.Images[#packed.Images + 1] = {
            id,
            vector(record.Size),
            setup(record.Setup),
            alternates,
            sources,
            record.Favorite == true,
            record.Removed == true
        }
        work += 1
        if check and work % 128 == 0 then
            check()
        end
    end
    return HttpService:JSONEncode(packed)
end
function Store.Decode(text, check)
    local packed = HttpService:JSONDecode(text)
    assert(
        type(packed) == "table"
            and packed.Version == 2
            and type(packed.Images) == "table"
            and type(packed.Strings) == "table"
            and type(packed.Natives) == "table"
            and type(packed.FolderSets) == "table",
        "Invalid texture catalog chunk"
    )
    local function stringAt(index): string?
        if index == 0 then
            return nil
        end
        local value = packed.Strings[index]
        assert(type(value) == "string", "Invalid texture catalog string")
        return value
    end
    local natives, folders = {}, {}
    for i, value in packed.Natives do
        natives[i] = unnative(value)
    end
    -- Previous v2 chunks used zero for both nil and empty strings. These fields are
    -- required strings, so recover zero as empty without accepting bad refs.
    for i, list in packed.FolderSets do
        local values = {}
        for _, index in list do
            values[#values + 1] = stringAt(index) or ""
        end
        folders[i] = values
    end
    local records = {}
    local work = 0
    for _, row in packed.Images do
        local id = row[1]
        assert(type(id) == "string" and records[id] == nil, "Invalid or duplicated texture ID")
        assert(row[7] == nil or type(row[7]) == "boolean", "Invalid removed texture marker")
        local record = {
            Size = unvector(row[2]),
            Setup = unsetup(row[3]),
            Sources = {},
            Favorite = if row[6] then true else nil,
            Removed = if row[7] then true else nil
        }
        if #row[4] > 0 then
            record.Alternates = {}
            for _, s in row[4] do
                record.Alternates[#record.Alternates + 1] = unsetup(s)
            end
        end
        for _, s in row[5] do
            local prefix, leaf = stringAt(s[1]), stringAt(s[2]) or ""
            assert(s[4] == 0 or natives[s[4]], "Invalid stored flipbook reference")
            assert(s[6] == 0 or folders[s[6]], "Invalid stored folder reference")
            record.Sources[#record.Sources + 1] = {
                Path = (if prefix then prefix .. "." else "") .. leaf,
                Kind = s[3],
                Native = natives[s[4]],
                Note = stringAt(s[5]),
                Folders = folders[s[6]]
            }
            work += 1
            if check and work % 128 == 0 then
                check()
            end
        end
        records[id] = record
        work += 1
        if check and work % 128 == 0 then
            check()
        end
    end
    return records
end
Store.PreviousKey = Store.KEY .. "_previous"
function Store.new(pluginObject, lockOwner, keepPrevious)
    local api: any = {}
    local cachedRaw, cachedRecords, cachedManifest = nil, nil, nil
    local owner = lockOwner or pluginObject or fallback
    local function get(key)
        local value = if pluginObject then pluginObject:GetSetting(key) else fallback[key]
        -- A plugin setting read can temporarily return nil. Retry before treating an
        -- existing catalog/chunk as absent; never turn a failed read into a save.
        if value == nil and pluginObject then
            value = pluginObject:GetSetting(key)
        end
        return value
    end
    local function set(key, value)
        if pluginObject then
            pluginObject:SetSetting(key, value)
        else
            fallback[key] = value
        end
    end
    local function keys(reference)
        assert(
            type(reference) == "table" and type(reference.Keys) == "table" and #reference.Keys <= 2048,
            "Invalid catalog chunk list"
        )
        for _, key in reference.Keys do
            assert(
                type(key) == "string" and key:sub(1, #Store.KEY + 3) == Store.KEY .. "_c_",
                "Invalid catalog chunk key"
            )
        end
        return reference.Keys
    end
    function api:Read(check, allowIncomplete)
        for attempt = 1, 2 do
            local raw = get(Store.KEY)
            if cachedRecords and raw == cachedRaw then
                if allowIncomplete and cachedManifest and cachedManifest.Version == 2 then
                    local missing = {}
                    for id, reference in cachedManifest.Buckets do
                        local bytes = 0
                        for _, key in keys(reference) do
                            local piece = get(key)
                            if type(piece) ~= "string" or #piece > Store.PartBytes then
                                bytes = -1
                                break
                            end
                            bytes += #piece
                        end
                        if bytes ~= reference.Bytes then
                            missing[#missing + 1] = tostring(id)
                        end
                    end
                    if #missing > 0 then
                        -- The exact committed revision is still in memory. Preserve its
                        -- settings when an explicit edit repairs missing disk chunks.
                        table.sort(missing)
                        return cachedRecords,
                            raw,
                            { Buckets = missing, Readable = cachedManifest.Count, Unavailable = 0, FromMemory = true }
                    end
                end
                return cachedRecords, raw
            end
            if raw == nil then
                cachedRaw, cachedRecords, cachedManifest = nil, {}, nil
                return cachedRecords, nil
            end
            assert(type(raw) == "string" and #raw <= Store.MaxBytes, "Invalid saved texture catalog")
            local manifest = HttpService:JSONDecode(raw)
            assert(type(manifest) == "table", "Invalid saved texture catalog")
            local records = {}
            local recovery = nil
            local ok, err = pcall(function()
                if manifest.Version == 1 then
                    assert(type(manifest.Records) == "table", "Invalid legacy texture catalog")
                    local count = 0
                    for id, text in manifest.Records do
                        records[id] = Parse(text)
                        count += 1
                        if check and count % 128 == 0 then
                            check()
                        end
                    end
                else
                    assert(
                        manifest.Version == 2 and type(manifest.Buckets) == "table",
                        "Unsupported saved texture catalog"
                    )
                    local bytes, count = 0, 0
                    local missing = {}
                    for bucketId, reference in manifest.Buckets do
                        local pieces = {}
                        local problem = nil
                        for _, key in keys(reference) do
                            local piece = get(key)
                            if type(piece) ~= "string" or #piece > Store.PartBytes then
                                problem = "Missing or invalid texture chunk: " .. key
                                break
                            end
                            bytes += #piece
                            assert(bytes <= Store.MaxBytes, "Saved texture catalog exceeds 128 MB")
                            pieces[#pieces + 1] = piece
                            if check then
                                check()
                            end
                        end
                        local text = table.concat(pieces)
                        if not problem and #text ~= reference.Bytes then
                            problem = "Incomplete texture bucket: " .. tostring(bucketId)
                        end
                        if problem then
                            assert(
                                allowIncomplete,
                                problem
                                    .. ". Reopen the updated editor and import your VFX folders to repair the catalog."
                            )
                            missing[#missing + 1] = tostring(bucketId)
                        else
                            -- Decode/validation errors are not silently discarded. Only
                            -- physically missing/incomplete buckets use this recovery
                            -- path.
                            for id, record in Store.Decode(text, check) do
                                assert(not records[id], "Duplicate image in saved catalog")
                                records[id] = record
                                count += 1
                            end
                        end
                    end
                    assert(
                        type(manifest.Count) == "number"
                            and manifest.Count % 1 == 0
                            and manifest.Count >= count
                            and manifest.Count <= Store.MaxImages,
                        "Invalid saved texture count"
                    )
                    if #missing > 0 then
                        table.sort(missing)
                        recovery = { Buckets = missing, Readable = count, Unavailable = manifest.Count - count }
                    else
                        assert(count == manifest.Count, "Incomplete saved texture catalog. Retry Refresh.")
                    end
                end
            end)
            if get(Store.KEY) ~= raw then
                if attempt == 2 then
                    error("Texture catalog changed while loading. Retry Refresh.")
                end
                continue
            end
            if not ok then
                error(err, 0)
            end
            -- Do not cache a partial read as a complete catalog.
            if recovery then
                cachedRaw, cachedRecords, cachedManifest = nil, nil, nil
            else
                cachedRaw, cachedRecords, cachedManifest = raw, records, manifest
            end
            return records, raw, recovery
        end
        error("Texture catalog could not be loaded")
    end
    function api:Write(records, changed, base, check, progress, rebuild)
        assert(not writers[owner], "Another texture save is running. Retry after it finishes.")
        assert(get(Store.KEY) == base, "Texture catalog changed in another story. Retry this operation.")
        writers[owner] = true
        local staged = {}
        local publishing = false
        local previous = if rebuild then nil else cachedManifest
        local ok, result = pcall(function()
            local touched = {}
            for id in changed do
                touched[bucket(id)] = true
            end
            if not previous or previous.Version ~= 2 then
                for id in records do
                    touched[bucket(id)] = true
                end
            end
            local groups = {}
            for b in touched do
                groups[b] = {}
            end
            local count = 0
            for id, record in records do
                count += 1
                local group = groups[bucket(id)]
                if group then
                    group[id] = record
                end
                if check and count % 512 == 0 then
                    check()
                end
            end
            assert(count <= Store.MaxImages, "Texture catalog supports up to 100000 unique images")
            local manifest = {
                Version = 2,
                Revision = HttpService:GenerateGUID(false),
                Count = count,
                Buckets = if previous and previous.Version == 2 then table.clone(previous.Buckets) else {}
            }
            local buckets = {}
            for b in groups do
                buckets[#buckets + 1] = b
            end
            table.sort(buckets)
            for index, b in buckets do
                if check then
                    check()
                end
                local text = Store.Encode(groups[b], check)
                local reference = { Keys = {}, Bytes = #text }
                local offset = 1
                while offset <= #text do
                    if check then
                        check()
                    end
                    local key = Store.KEY .. "_c_" .. manifest.Revision .. "_" .. b .. "_" .. (#reference.Keys + 1)
                    local last = math.min(#text, offset + Store.PartBytes - 1)
                    -- Plugin settings encode strings as JSON; never split a UTF-8
                    -- codepoint.
                    while last < #text and string.byte(text, last + 1) >= 128 and string.byte(text, last + 1) < 192 do
                        last -= 1
                    end
                    local part = text:sub(offset, last)
                    offset = last + 1
                    staged[#staged + 1] = key
                    set(key, part)
                    assert(get(key) == part, "A texture chunk could not be saved. Retry before closing.")
                    reference.Keys[#reference.Keys + 1] = key
                end
                manifest.Buckets[b] = reference
                if progress then
                    progress(index, #buckets, "Saving")
                end
            end
            local total = 0
            for _, reference in manifest.Buckets do
                total += reference.Bytes
            end
            assert(total <= Store.MaxBytes, "Texture catalog exceeds 128 MB of compact metadata")
            if check then
                check()
            end
            assert(get(Store.KEY) == base, "Texture catalog changed in another story. Retry this operation.")
            local raw = HttpService:JSONEncode(manifest)
            local retired = previous
            if keepPrevious then
                -- Keep one complete prior revision. Immediate retirement left stale
                -- manifests (for example after an undo) referencing deleted chunks.
                local old = get(Store.PreviousKey)
                retired = nil
                if old then
                    local valid, value = pcall(HttpService.JSONDecode, HttpService, old)
                    if valid and type(value) == "table" and value.Version == 2 then
                        retired = value
                    end
                end
                set(Store.PreviousKey, base)
                assert(get(Store.PreviousKey) == base, "Texture catalog backup could not be verified")
            end
            publishing = true
            set(Store.KEY, raw)
            assert(
                get(Store.KEY) == raw,
                "Texture catalog commit could not be verified. Retry Refresh before saving again."
            )
            cachedRaw, cachedRecords, cachedManifest = raw, records, manifest
            -- Retire only chunks absent from both the new and retained revisions. Cleanup
            -- is best-effort after a verified commit, never part of its success.
            pcall(function()
                local retained = {}
                for _, reference in manifest.Buckets do
                    for _, key in keys(reference) do
                        retained[key] = true
                    end
                end
                if keepPrevious and previous and previous.Version == 2 then
                    for _, reference in previous.Buckets do
                        for _, key in keys(reference) do
                            retained[key] = true
                        end
                    end
                end
                if retired and retired.Version == 2 then
                    for _, reference in retired.Buckets do
                        for _, key in keys(reference) do
                            if not retained[key] then
                                set(key, nil)
                            end
                        end
                    end
                end
            end)
            return raw
        end)
        writers[owner] = nil
        if not ok then
            -- Once publishing starts its outcome may be uncertain: retain chunks so a
            -- committed manifest can never point at deleted data.
            if not publishing then
                for _, key in staged do
                    pcall(set, key, nil)
                end
            end
            error(result, 0)
        end
        return result
    end
    function api:Destroy()
        cachedRaw, cachedRecords, cachedManifest = nil, nil, nil
    end
    return api
end
return Store
