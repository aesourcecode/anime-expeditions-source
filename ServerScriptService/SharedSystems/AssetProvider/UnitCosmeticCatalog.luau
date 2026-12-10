-- Publishes compact availability when the existing dispatcher loads unit/skin assets. No
-- extra models are loaded or replicated for the editor's filters.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Availability = require(ReplicatedStorage.Shared.UnitCosmeticAvailability)
local Information = require(ReplicatedStorage.Shared.Information)
local AssetList = require(ServerStorage.Modules.AssetList)

return function()
    local catalog = ReplicatedStorage.Shared.UnitCosmeticCatalog
    local connections = {}
    for _, assetType in { "Units", "Skins" } do
        local directory = ServerStorage.Assets[assetType]
        local entries = catalog[assetType]
        local pending = {}
        local watched = {}
        local alive = true

        local function refresh(name)
            pending[name] = nil
            if not alive then
                return
            end
            local source = directory:FindFirstChild(name)
            entries:SetAttribute(name, if source then Availability.InspectAsset(source, name) else nil)
        end
        local function schedule(name)
            if not pending[name] then
                pending[name] = task.defer(refresh, name)
            end
        end
        local function watch(source)
            if watched[source] then
                return
            end
            local name = source.Name
            local function changed()
                schedule(name)
            end
            -- Capture the owner before removal; deferred signals may run after a removed
            -- descendant has already lost its parent.
            watched[source] = {
                source.DescendantAdded:Connect(changed),
                source.DescendantRemoving:Connect(changed)
            }
            refresh(name)
        end
        local function unwatch(source)
            for _, connection in watched[source] or {} do
                connection:Disconnect()
            end
            watched[source] = nil
            schedule(source.Name)
        end

        for _, source in directory:GetChildren() do
            watch(source)
        end
        local informationType = if assetType == "Units" then "Unit" else "Skin"
        for name in Information:GetAssetsByType(informationType) or {} do
            if not directory:FindFirstChild(name) and not (AssetList.List[assetType] or {})[name] then
                entries:SetAttribute(name, 0)
            end
        end
        table.insert(connections, directory.ChildAdded:Connect(watch))
        table.insert(connections, directory.ChildRemoved:Connect(unwatch))
        table.insert(connections, function()
            alive = false
            for _, sourceConnections in watched do
                for _, connection in sourceConnections do
                    connection:Disconnect()
                end
            end
            for _, thread in pending do
                task.cancel(thread)
            end
        end)
    end
    return function()
        for _, connection in connections do
            if typeof(connection) == "RBXScriptConnection" then
                connection:Disconnect()
            else
                connection()
            end
        end
    end
end
