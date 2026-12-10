local ContentProvider = game:GetService("ContentProvider")
local Appearance = require(script.Parent.Appearance)
local EmotePreview = require(script.Parent.EmotePreview)
local Fusion = require("@packages/Fusion")
local MountPreview = require(script.Parent.MountPreview)
local peek = Fusion.peek

export type Properties = {
    Model: Model,
    Appearance: Fusion.UsedAs<{ [string]: any }?>,
    Ready: Fusion.UsedAs<boolean>,
    Animation: Fusion.UsedAs<Animation?>?,
    Mount: Fusion.UsedAs<{ [string]: any }?>?,
    MountSource: Fusion.UsedAs<Model?>?,
    Emote: Fusion.UsedAs<{ [string]: any }?>?,
    EmoteAssets: Fusion.UsedAs<Instance?>?,
    EmoteReplay: Fusion.UsedAs<number>?,
    EmoteExtraData: Fusion.UsedAs<{ [string]: any }>?,
    GuiParent: Instance,
    GuiScale: () -> number,
    OnChanged: (any) -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion)
    local model = props.Model
    local controller = model:FindFirstChildOfClass("Humanoid")
    local animator = controller and controller:FindFirstChildOfClass("Animator")
    local attachments = {}
    local mountScope, emoteScope
    local mountKey, emoteKey, idleId, idleTrack
    local pending, preparedTrack
    local revision = 0
    local lastPresentation
    local appliedSignature

    -- Loading is separate from the displayed actor. A superseded request never removes
    -- the current outfit or resets its animation while waiting for assets.
    local request = scope:Computed(function(use)
        local appearance = use(props.Appearance)
        if not use(props.Ready) or not appearance then
            return nil
        end
        local mount = use(props.Mount)
        local mountSource = mount and use(props.MountSource)
        local hasCosmeticMount = false
        for _, entry in appearance do
            hasCosmeticMount = hasCosmeticMount or entry.Mount ~= nil
        end
        local emote = if hasCosmeticMount then nil else use(props.Emote)
        local emoteAssets = emote and use(props.EmoteAssets)
        if mount and not mountSource then
            return nil
        end
        if emote and (not emoteAssets or emoteAssets.Name ~= emote.Asset) then
            return nil
        end
        local animation = use(props.Animation)
        if mountSource then
            local animations = mountSource:FindFirstChild("Animations")
            animation = animations
                    and (animations:FindFirstChild("PlayerIdle") or (mount.Asset == "NimbusCloud" and animations:FindFirstChild(
                        "Idle"
                    )))
                or animation
        end
        local keys = {}
        for slotId, entry in appearance do
            table.insert(keys, slotId .. "=" .. (entry.Key or ""))
        end
        table.sort(keys)
        local nextMountKey = Appearance.AssetKey(mount)
        local nextEmoteKey = emote and emote.Asset
        local nextIdleId = if not emote and animation then animation.AnimationId else nil
        table.insert(keys, "Mount=" .. (nextMountKey or ""))
        table.insert(keys, "Emote=" .. (nextEmoteKey or ""))
        table.insert(keys, "Idle=" .. (nextIdleId or ""))
        return {
            Signature = table.concat(keys, ";"),
            Appearance = appearance,
            Mount = mount,
            MountSource = mountSource,
            MountKey = nextMountKey,
            Emote = emote,
            EmoteAssets = emoteAssets,
            EmoteKey = nextEmoteKey,
            Animation = animation,
            IdleId = nextIdleId
        }
    end)
    local signature = scope:Computed(function(use)
        local current = use(request)
        return current and current.Signature
    end)

    -- Only this preview owns these resources; shared gameplay animation helpers and other
    -- menus retain their existing behavior.
    local function cancelPending()
        revision += 1
        if pending then
            pcall(task.cancel, pending)
            pending = nil
        end
        if preparedTrack then
            preparedTrack:Destroy()
            preparedTrack = nil
        end
    end
    local function stopEmote()
        if emoteScope then
            emoteScope:doCleanup()
            emoteScope = nil
            EmotePreview.Detach(model)
        end
    end
    local function stopMount()
        if mountScope then
            mountScope:doCleanup()
            mountScope = nil
        end
        for _, name in { "PreviewMount", "PreviewRiderIdle" } do
            local instance = model:FindFirstChild(name)
            if instance then
                instance:Destroy()
            end
        end
    end
    local function updateAppearance(nextAppearance)
        local changed = false
        local modelItem, auraItem
        for _, entry in nextAppearance do
            if entry.Slot.CosmeticType == "Model" and not entry.Mount then
                modelItem = entry.Item
            elseif entry.Slot.CosmeticType == "VFX" then
                auraItem = entry.Item
            end
        end
        local sameUnit = modelItem ~= nil and auraItem ~= nil and modelItem.Asset == auraItem.Asset
        for slotId, previous in attachments do
            if not nextAppearance[slotId] then
                if previous.Model then
                    previous.Model:Destroy()
                    changed = true
                end
                attachments[slotId] = nil
            end
        end
        for slotId, entry in nextAppearance do
            local paired = entry.Slot.CosmeticType ~= nil and sameUnit
            local previous = attachments[slotId]
            if previous and previous.Key == entry.Key and previous.Paired == paired then
                continue
            end
            local attached
            if entry.Source and not entry.Mount then
                if entry.Slot.AssetType == "Accessory" then
                    attached = Appearance.AttachAccessory(model, entry.Source, slotId)
                else
                    local kind = if entry.Slot.CosmeticType == "VFX" then "Aura" else "Model"
                    attached = Appearance.AttachCosmetic(model, entry.Source, kind, paired)
                end
            end
            if previous and previous.Model then
                previous.Model:Destroy()
            end
            changed = changed or attached ~= nil or (previous and previous.Model ~= nil)
            attachments[slotId] = { Key = entry.Key, Paired = paired, Model = attached }
        end
        if changed then
            Appearance.AlignAttachedParts(model)
        end
    end
    local function sync()
        cancelPending()
        local current = peek(request)
        if current and current.Signature == appliedSignature then
            props.OnChanged(lastPresentation)
            return
        end
        props.OnChanged(nil)
        if not current then
            return
        end
        local token = revision
        pending = task.defer(function()
            local animations = {}
            if current.EmoteAssets and current.EmoteKey ~= emoteKey then
                for _, instance in current.EmoteAssets:GetDescendants() do
                    if instance:IsA("Animation") then
                        table.insert(animations, instance)
                    end
                end
            elseif current.IdleId ~= idleId and current.Animation then
                table.insert(animations, current.Animation)
            end
            local success, message = pcall(function()
                if #animations > 0 then
                    ContentProvider:PreloadAsync(animations)
                end
                if token ~= revision then
                    return
                end
                if animator and current.IdleId and current.IdleId ~= idleId then
                    preparedTrack = animator:LoadAnimation(current.Animation)
                    local deadline = os.clock() + 15
                    while preparedTrack.Length <= 0 and os.clock() < deadline do
                        task.wait()
                    end
                    assert(preparedTrack.Length > 0, "Preview idle failed to load")
                end
            end)
            if token ~= revision then
                return
            end
            pending = nil
            if not success then
                if preparedTrack then
                    preparedTrack:Destroy()
                    preparedTrack = nil
                end
                warn(message)
                return
            end

            local emoteChanged = current.EmoteKey ~= emoteKey
            if emoteChanged then
                stopEmote()
            end
            if current.MountKey ~= mountKey then
                stopMount()
                if current.Mount then
                    MountPreview.Attach(model, current.MountSource, current.Mount)
                    mountScope = Fusion.scoped(Fusion)
                    MountPreview.Animate(mountScope, model, current.Mount)
                end
                mountKey = current.MountKey
            end
            updateAppearance(current.Appearance)
            if current.IdleId ~= idleId then
                local previous = idleTrack
                idleTrack = preparedTrack
                preparedTrack = nil
                idleId = current.IdleId
                if idleTrack then
                    idleTrack.Looped = true
                    idleTrack.Priority = Enum.AnimationPriority.Action
                    idleTrack:Play(0.12)
                end
                if previous then
                    previous:Stop(if current.Emote then 0 else 0.12)
                    table.insert(
                        scope,
                        task.delay(0.15, function()
                            previous:Destroy()
                        end)
                    )
                end
            end
            appliedSignature = current.Signature
            emoteKey = current.EmoteKey
            lastPresentation = nil
            local function changed()
                if appliedSignature == current.Signature and peek(signature) == current.Signature then
                    lastPresentation = {
                        Source = model,
                        Model = model,
                        Emote = current.Emote,
                        Mount = current.Mount
                    }
                    props.OnChanged(lastPresentation)
                end
            end
            if emoteChanged and current.Emote then
                EmotePreview.Attach(model, current.EmoteAssets, current.Emote)
                emoteScope = Fusion.scoped(Fusion)
                EmotePreview.Animate(
                    emoteScope,
                    model,
                    props.EmoteReplay,
                    props.GuiParent,
                    changed,
                    peek(props.EmoteExtraData),
                    props.GuiScale
                )
            else
                changed()
            end
        end)
    end
    table.insert(scope, function()
        cancelPending()
        stopEmote()
        stopMount()
        if idleTrack then
            idleTrack:Stop(0)
            idleTrack:Destroy()
        end
    end)
    scope:Observer(signature):onBind(sync)
end
