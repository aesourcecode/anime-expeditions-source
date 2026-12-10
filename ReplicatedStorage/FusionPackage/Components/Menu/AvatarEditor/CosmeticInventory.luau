local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Availability = require(ReplicatedStorage.Shared.UnitCosmeticAvailability)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local UnitCosmeticMounts = require(ReplicatedStorage.Shared.UnitCosmeticMounts)
local catalog = ReplicatedStorage.Shared.UnitCosmeticCatalog
local editorCache = {}

export type Properties = {
    Inventory: Fusion.UsedAs<{}>,
    Slots: Fusion.UsedAs<{}>
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion)
    local revision = scope:Value(0)
    local editor = not RunService:IsRunning()
    local alive = true
    local queue, queued = {}, {}
    local workers = 0
    local results = {}

    -- The running game reads tiny server-authored flags; no model requests are needed.
    for _, directory in { catalog.Units, catalog.Skins } do
        table.insert(
            scope,
            directory.AttributeChanged:Connect(function()
                revision:set(Fusion.peek(revision) + 1)
            end)
        )
    end
    table.insert(scope, function()
        alive = false
        table.clear(queue)
    end)

    -- UI Labs has no asset dispatcher. Inspect retained sources first, then inspect
    -- missing sources two at a time and destroy the download immediately afterward.
    local function inspectEditor(assetType, assetName)
        local ServerStorage = game:GetService("ServerStorage")
        local retained = ServerStorage.Assets[assetType]:FindFirstChild(assetName)
        if retained then
            return Availability.InspectAsset(retained, assetName)
        end
        local assetList = require(ServerStorage.Modules.AssetList)
        local assetId = (assetList.List[assetType] or {})[assetName]
        if not assetId then
            return 0
        end
        local key = `{assetType}:{assetName}:{assetId}`
        if editorCache[key] ~= nil then
            return editorCache[key]
        end
        local wrapper = game:GetService("InsertService"):LoadAsset(assetId)
        local source = wrapper:GetChildren()[1]
        local value = if source then Availability.InspectAsset(source, assetName) else 0
        wrapper:Destroy()
        editorCache[key] = value
        return value
    end

    local function requestEditor(assetType, assetName)
        local key = `{assetType}:{assetName}`
        if queued[key] or results[key] ~= nil then
            return
        end
        queued[key] = true
        table.insert(queue, { Key = key, Type = assetType, Name = assetName })
        while workers < 2 and #queue > 0 do
            workers += 1
            task.defer(function()
                while alive and #queue > 0 do
                    local request = table.remove(queue, 1)
                    local success, value = pcall(inspectEditor, request.Type, request.Name)
                    if alive then
                        results[request.Key] = if success then value else 0
                        queued[request.Key] = nil
                        revision:set(Fusion.peek(revision) + 1)
                    end
                end
                workers -= 1
            end)
        end
    end

    local requested = scope:Computed(function(use)
        local requests = {}
        for _, item in use(props.Inventory) or {} do
            if item.AssetType == "Unit" then
                requests[`Units:{item.Asset}`] = { "Units", item.Asset }
                if item.Skin then
                    requests[`Skins:{item.Skin}`] = { "Skins", item.Skin }
                end
            end
        end
        return requests
    end)
    if editor then
        scope:Observer(requested):onBind(function()
            for _, request in Fusion.peek(requested) do
                requestEditor(request[1], request[2])
            end
        end)
    end

    local function value(assetType, assetName)
        return if editor then results[`{assetType}:{assetName}`] else catalog[assetType]:GetAttribute(assetName)
    end
    local loading = scope:Computed(function(use)
        use(revision)
        for _, request in use(requested) do
            if value(request[1], request[2]) == nil then
                return true
            end
        end
        return false
    end)
    local inventory = scope:Computed(function(use)
        use(revision)
        local output = {}
        for id, item in use(props.Inventory) or {} do
            if item.AssetType ~= "Unit" then
                output[id] = item
                continue
            end
            local mask = Availability.Variant(value("Units", item.Asset), item.Shiny == true)
            if item.Skin then
                local skinInfo = Information:GetAsset(item.Skin)
                if skinInfo and skinInfo.CopyPlayerAppearance then
                    mask = if Availability.Has(mask, "Animation") then 4 else 0
                else
                    mask = Availability.Variant(value("Skins", item.Skin), item.Shiny == true)
                end
            end
            -- The unit's mount cosmetic is available independently of worn skins.
            if UnitCosmeticMounts.Get(item.Asset) then
                mask = bit32.bor(mask or 0, 1)
            end
            local filtered = table.clone(item)
            filtered.SlotIds = table.clone(item.SlotIds or {})
            for _, slot in use(props.Slots) do
                if slot.CosmeticType and not Availability.Has(mask, slot.CosmeticType) then
                    filtered.SlotIds[slot.Id] = nil
                end
            end
            -- Preserve the record so an old, unsupported equipped cosmetic can be
            -- removed.
            output[id] = filtered
        end
        return output
    end)
    return { Inventory = inventory, Loading = loading }
end
