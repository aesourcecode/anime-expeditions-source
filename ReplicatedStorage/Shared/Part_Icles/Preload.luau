--[[
    Preload  -  asks the engine for images ahead of their first use, so a flipbook's first
    frames are there when they are shown.

    ContentProvider:PreloadAsync loads what an INSTANCE refers to (a Decal's Texture, an
    ImageLabel's Image). A content id handed over as a string is refused: the call answers
    AssetFetchStatus.Failure within a frame or two and nothing is loaded (measured in Studio,
    2026-10-12, on images of three owners; the same ids in a Decal took 0.6 to 1.3 s and
    loaded). So an id is wrapped in an ImageLabel that is never parented.

      Preload.ask(entries)   fire and forget; an id given as a string is asked for once a session
      Preload.wait(entries)  yields until the engine has answered for every entry
    entries: an array of instances and / or content id strings.

    Loading is not keeping: the engine may drop an image nothing shows. Modules/Part/TexturePin
    keeps images resident (the Preload Texture switch).
]]

local ContentProvider = game:GetService("ContentProvider")

local Preload = {}

-- Content ids already asked for through Preload.ask.
local asked = {}

-- The entries as instances; the second value lists the carriers made here, to be
-- destroyed.
local function carriersFor(entries, once)
    local instances = {}
    local made = {}
    for _, entry in ipairs(entries) do
        if typeof(entry) == "Instance" then
            table.insert(instances, entry)
        elseif type(entry) == "string" and entry ~= "" and not (once and asked[entry]) then
            if once then
                asked[entry] = true
            end
            local carrier = Instance.new("ImageLabel")
            carrier.Image = entry
            table.insert(instances, carrier)
            table.insert(made, carrier)
        end
    end
    return instances, made
end

local function load(instances, made)
    if #instances > 0 then
        pcall(ContentProvider.PreloadAsync, ContentProvider, instances)
    end
    for _, carrier in ipairs(made) do
        carrier:Destroy()
    end
end

function Preload.ask(entries)
    local instances, made = carriersFor(entries, true)
    if #instances == 0 then
        return
    end
    task.spawn(load, instances, made)
end

function Preload.wait(entries)
    local instances, made = carriersFor(entries, false)
    load(instances, made)
end

return Preload
