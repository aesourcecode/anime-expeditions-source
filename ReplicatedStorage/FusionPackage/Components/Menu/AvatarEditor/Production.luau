local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Appearance = require(script.Parent.Appearance)
local Constants = require(Package.Constants)
local DefaultSlots = require(script.Parent.DefaultSlots)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    AvatarEditor = require(script.Parent),
    TitleProcessor = require(Package.Components.Processors.Asset.Title)
}

type Properties = {
    SceneryModel: Fusion.UsedAs<Model?>?,
    OnClose: (() -> ())?
}

local function itemKey(assetType: string, nativeId: string): string
    return `{assetType}:{nativeId}`
end

local function ownedInventory(use, dataKey: string)
    local imported = Dependencies[dataKey]
    local inventory = imported and use(imported)
    if inventory then
        return inventory
    end
    local playerData = use(Dependencies.PlayerData) or {}
    return playerData[dataKey] or {}
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local player = Players.LocalPlayer
    assert(player, "AvatarEditor.Production must run on the client")

    -- Inventory and equipped state are authoritative replicas. Selecting an item never
    -- mutates the inventory or equips anything until the action is pressed.
    local information = Dependencies.Information
    local slots = DefaultSlots(information)
    local slotLookup = {}
    for _, slot in slots do
        slotLookup[slot.Id] = slot
    end

    local inventory = scope:Computed(function(use)
        use(Dependencies.Assets)
        local output = {}
        local processedKeys = {}

        for _, slot in slots do
            if processedKeys[slot.DataKey] then
                continue
            end
            processedKeys[slot.DataKey] = true

            local records = table.clone(ownedInventory(use, slot.DataKey))
            if slot.AssetType == "Emote" then
                for assetName, assetInfo in information:GetAssetsByType("Emote") or {} do
                    if assetInfo.Owned and records[assetName] == nil then
                        records[assetName] = { Asset = assetName, Amount = 1 }
                    end
                end
            end

            for nativeId, record in records do
                -- Live inventories contain per-item states; UI Labs fixtures use plain
                -- records.
                record = use(record)
                if typeof(record) ~= "table" then
                    continue
                end
                local asset = record.Asset or nativeId
                local assetInfo = information:GetAsset(asset)
                if not assetInfo then
                    continue
                end

                local item = table.clone(record)
                item.Asset = asset
                item.NativeId = nativeId
                item.AssetType = slot.AssetType
                item.DisplayName = assetInfo.DisplayName or asset
                item.Description = assetInfo.Description
                item.RarityOrder = Constants.OrderedRarities[assetInfo.Rarity] or 0
                item.SlotIds = {}

                for _, candidate in slots do
                    if candidate.AssetType ~= slot.AssetType then
                        continue
                    end
                    if candidate.CosmeticType and not information:IsCosmeticAvaliable(asset) then
                        continue
                    end
                    if candidate.AccessorySubType and candidate.AccessorySubType ~= assetInfo.SubType then
                        continue
                    end
                    item.SlotIds[candidate.Id] = true
                end

                if next(item.SlotIds) then
                    output[itemKey(slot.AssetType, nativeId)] = item
                end
            end
        end
        return output
    end)

    local equipped = scope:Computed(function(use)
        local playerData = use(Dependencies.PlayerData) or {}
        local cosmeticData = playerData.CosmeticData or {}
        local profileData = playerData.ProfileData or {}
        local emotes = playerData.EquippedEmotes or {}
        local mounts = playerData.EquippedMounts or {}
        local records = use(inventory)
        local output = {}

        for _, slot in slots do
            local nativeId
            if slot.CosmeticType then
                nativeId = cosmeticData[slot.CosmeticType]
            elseif slot.MountIndex then
                nativeId = mounts[tostring(slot.MountIndex)]
            elseif slot.EmoteIndex then
                nativeId = emotes[tostring(slot.EmoteIndex)]
            elseif slot.AssetType == "Title" then
                nativeId = profileData.EquippedTitle
            elseif slot.AccessorySubType then
                for _, item in records do
                    if item.AssetType == "Accessory" and item.PlayerEquipped and item.SlotIds[slot.Id] then
                        nativeId = item.NativeId
                        break
                    end
                end
            end
            if nativeId then
                output[slot.Id] = itemKey(slot.AssetType, nativeId)
            end
        end
        return output
    end)

    local titleStates = scope:TitleProcessor({
        ID = scope:KeyOf(Dependencies.PlayerData, "ProfileData", "EquippedTitle")
    })
    local busy = scope:Value(false)
    local status = scope:Value("")
    local pendingAction
    local pendingTimeout

    -- Keep a base character for this avatar lifetime. Equipment replicas feed the
    -- incremental preview; cosmetic replication must not recreate its skeleton.
    local avatarModel = scope:Value()
    local animation = scope:Value()
    local characterConnections = {}
    local currentAvatar
    local currentAnimation
    local pendingClone
    local destroyed = false

    local function replacePreview()
        pendingClone = nil
        if destroyed then
            return
        end
        local character = player.Character
        if not character or not character:FindFirstChild("HumanoidRootPart") then
            return
        end

        local archivable = character.Archivable
        character.Archivable = true
        local success, clone = pcall(character.Clone, character)
        character.Archivable = archivable
        if not success or not clone then
            return
        end

        Appearance.ClearEquipped(clone)

        local animate = clone:FindFirstChild("Animate")
        local idleFolder = animate and animate:FindFirstChild("idle")
        local idle = idleFolder and idleFolder:FindFirstChildWhichIsA("Animation")
        local defaultIdle = Appearance.GetDefaultAnimation() or idle
        local idleAnimation = defaultIdle and defaultIdle:Clone()

        for _, descendant in clone:GetDescendants() do
            if
                descendant:IsA("LuaSourceContainer")
                or descendant:IsA("Tool")
                or descendant:IsA("BillboardGui")
                or descendant:IsA("SurfaceGui")
            then
                descendant:Destroy()
            elseif descendant:IsA("BasePart") then
                descendant.CanCollide = false
                descendant.CanTouch = false
                descendant.CanQuery = false
            end
        end
        clone.Name = "AvatarEditorPreview"

        local oldAvatar = currentAvatar
        local oldAnimation = currentAnimation
        currentAvatar = clone
        currentAnimation = idleAnimation
        avatarModel:set(clone)
        animation:set(idleAnimation)
        if oldAvatar then
            oldAvatar:Destroy()
        end
        if oldAnimation then
            oldAnimation:Destroy()
        end
    end

    local function schedulePreview()
        if pendingClone then
            task.cancel(pendingClone)
        end
        pendingClone = task.delay(0.2, replacePreview)
    end

    local function onPreviewDescendantChanged(descendant: Instance)
        local character = player.Character
        if not character then
            return
        end
        local top = descendant
        while top.Parent and top.Parent ~= character do
            top = top.Parent
        end
        -- Native body/accessory changes can replace the base. Unit cosmetics, mount/emote
        -- props and player-cosmetic containers are reconciled by slot.
        if
            top:IsA("Accessory")
            or top:IsA("Shirt")
            or top:IsA("Pants")
            or top:IsA("BodyColors")
            or top:IsA("CharacterMesh")
        then
            schedulePreview()
        elseif
            top:IsA("BasePart")
            and (
                top.Name == "HumanoidRootPart"
                or top.Name == "Head"
                or top.Name:find("Torso")
                or top.Name:find("Arm")
                or top.Name:find("Leg")
                or top.Name:find("Hand")
                or top.Name:find("Foot")
            )
        then
            if descendant == top or descendant:IsA("DataModelMesh") or descendant:IsA("Decal") then
                schedulePreview()
            end
        end
    end

    local function watchCharacter(character: Model)
        for _, connection in characterConnections do
            connection:Disconnect()
        end
        table.clear(characterConnections)
        if character then
            table.insert(characterConnections, character.DescendantAdded:Connect(onPreviewDescendantChanged))
            table.insert(characterConnections, character.DescendantRemoving:Connect(onPreviewDescendantChanged))
        end
        schedulePreview()
    end

    table.insert(scope, player.CharacterAdded:Connect(watchCharacter))
    table.insert(scope, player.CharacterAppearanceLoaded:Connect(schedulePreview))
    watchCharacter(player.Character)

    -- Replication confirmation controls the pending state; no optimistic equipment.
    scope:Observer(equipped):onChange(function()
        local request = pendingAction
        if request and peek(equipped)[request.SlotId] == request.ItemId then
            pendingAction = nil
            busy:set(false)
            status:set(request.ItemId and "Equipped" or "Removed")
            if pendingTimeout then
                task.cancel(pendingTimeout)
                pendingTimeout = nil
            end
        end
    end)

    local function beginAction(slotId: string, itemId: string?, callback: () -> ())
        if peek(busy) then
            return
        end
        local request = { SlotId = slotId, ItemId = itemId }
        pendingAction = request
        busy:set(true)
        status:set("Updating appearance…")
        local success, message = pcall(callback)
        if not success then
            pendingAction = nil
            busy:set(false)
            status:set("Could not update this slot. Please try again.")
            warn(message)
            return
        end
        pendingTimeout = task.delay(5, function()
            pendingTimeout = nil
            if destroyed or pendingAction ~= request then
                return
            end
            pendingAction = nil
            busy:set(false)
            status:set("The slot has not updated. Please try again.")
        end)
    end

    -- Native equipment actions preserve ownership, availability, and server rules.
    local function equip(slotId: string, itemId: string)
        local slot = slotLookup[slotId]
        local item = peek(inventory)[itemId]
        if not slot or not item or not item.SlotIds[slotId] then
            return
        end
        if peek(equipped)[slotId] == itemId then
            return
        end

        beginAction(slotId, itemId, function()
            if slot.CosmeticType then
                Actions.EquipUnitCosmetic(item.NativeId, slot.CosmeticType)
            elseif slot.AccessorySubType then
                Actions.FireNode("ACCESSORY_EQUIP_PLAYER", "FireServer", item.NativeId)
            elseif slot.MountIndex then
                Actions.EquipMount(item.NativeId, slot.MountIndex)
            elseif slot.EmoteIndex then
                Actions.EquipEmote(item.Asset, slot.EmoteIndex)
            elseif slot.AssetType == "Title" then
                Actions.ProfileEquipTitle(item.NativeId)
            end
        end)
    end

    local function unequip(slotId: string)
        local slot = slotLookup[slotId]
        local itemId = peek(equipped)[slotId]
        local item = itemId and peek(inventory)[itemId]
        if not slot or not item then
            return
        end

        beginAction(slotId, nil, function()
            if slot.CosmeticType then
                Actions.UnequipUnitCosmetic(item.NativeId, slot.CosmeticType)
            elseif slot.AccessorySubType then
                Actions.FireNode("ACCESSORY_UNEQUIP_PLAYER", "FireServer", item.NativeId)
            elseif slot.MountIndex then
                Actions.UnequipMountFromSlotIndex(slot.MountIndex)
            elseif slot.EmoteIndex then
                Actions.UnequipEmoteFromSlotIndex(slot.EmoteIndex)
            elseif slot.AssetType == "Title" then
                Actions.ProfileUnequipTitle()
            end
        end)
    end

    table.insert(scope, function()
        destroyed = true
        if pendingClone then
            task.cancel(pendingClone)
        end
        if pendingTimeout then
            task.cancel(pendingTimeout)
        end
        for _, connection in characterConnections do
            connection:Disconnect()
        end
        if currentAvatar then
            currentAvatar:Destroy()
        end
        if currentAnimation then
            currentAnimation:Destroy()
        end
    end)

    -- Match the local player's native overhead, including animated title metadata.
    local nativeOverhead = scope:KeyOf(Dependencies.PlayerOverheadData, player)
    local overheadData = scope:Computed(function(use)
        local data = table.clone(use(nativeOverhead) or {})
        data.TitleData = use(titleStates.Data)
        return data
    end)
    local displayName =
        scope:Fallback(scope:AttributeOf(player, "MorphDisplayName"), scope:PropertyOf(player, "DisplayName"))

    return scope:AvatarEditor({
        Slots = slots,
        Inventory = inventory,
        Equipped = equipped,
        AvatarModel = avatarModel,
        Animation = animation,
        EmoteExtraData = scope:Computed(function(use)
            local data = use(Dependencies.PlayerData) or {}
            return { OwnerStats = data.Stats or {} }
        end),
        SceneryModel = props.SceneryModel,
        PlayerName = displayName,
        Username = player.Name,
        PreviewPlayer = player,
        OverheadData = overheadData,
        Busy = busy,
        Status = status,
        OnEquip = equip,
        OnUnequip = unequip,
        OnClose = props.OnClose
    })
end
