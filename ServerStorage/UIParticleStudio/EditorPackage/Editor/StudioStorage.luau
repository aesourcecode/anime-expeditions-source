-- Saved place data lives beside EditorPackage, never inside that replaceable folder.
local ServerStorage = game:GetService("ServerStorage")
local Storage = { RootName = "UIParticleStudio", Path = "ServerStorage.UIParticleStudio" }
local names = { UIParticleExports = true, UIParticleTextureLibrary = true, UIParticleTextureLibraryBackups = true }
local function child(parent: Instance, name: string): Instance?
    local found = nil
    for _, node in parent:GetChildren() do
        if node.Name == name then
            assert(not found, "Duplicate storage folder: " .. parent:GetFullName() .. "." .. name)
            found = node
        end
    end
    return found
end
function Storage.Root(create: boolean?): Folder?
    local root = child(ServerStorage, Storage.RootName)
    assert(not root or root:IsA("Folder"), Storage.Path .. " must be a Folder")
    if not root and create then
        root = Instance.new("Folder")
        root.Name = Storage.RootName
        root.Archivable = true
        root.Parent = ServerStorage
    end
    return root
end
function Storage.Folder(name: string, create: boolean?): Folder?
    local root = Storage.Root(create)
    local result = root and child(root, name)
    assert(not result or result:IsA("Folder"), Storage.Path .. "." .. name .. " must be a Folder")
    if not result and create then
        result = Instance.new("Folder")
        result.Name = name
        result.Archivable = true
        result.Parent = root
    end
    return result
end
function Storage.Initialize(): Folder
    local root = Storage.Root(true) :: Folder
    -- Check all collisions before moving anything. Preserve catalog identities, chunk
    -- names and exported config keys instead of re-encoding saved data.
    local moves = {}
    for name in names do
        local old = child(ServerStorage, name)
        if old then
            assert(old:IsA("Folder"), "ServerStorage." .. name .. " must be a Folder")
            local existing = child(root, name)
            assert(
                not existing,
                "Both ServerStorage."
                    .. name
                    .. " and "
                    .. Storage.Path
                    .. "."
                    .. name
                    .. " exist. Keep the folder you use at the new location and rename the other before reopening. Neither was modified."
            )
            moves[#moves + 1] = old
        end
    end
    for _, folder in moves do
        folder.Parent = root
    end
    return root
end
function Storage.ResolvePath(path: { string }): { string }
    local result = table.clone(path)
    if result[1] == "ServerStorage" and names[result[2]] then
        table.insert(result, 2, Storage.RootName)
    end
    return result
end
return Storage
