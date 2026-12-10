local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticAnimations = require(script.Parent.CosmeticAnimations)

local Appearance = {}

function Appearance.AssetKey(item): string?
    if not item then
        return nil
    end
    return table.concat({ item.Asset, tostring(item.Shiny == true), tostring(item.Skin), tostring(item.Owner) }, "|")
end

function Appearance.ClearEquipped(character: Model)
    for _, child in character:GetChildren() do
        if
            child.Name == "COSMETIC_MODEL"
            or child.Name == "COSMETIC_VFX"
            or child.Name == "_PlayerAccessories"
            or child.Name:match("^PreviewCosmetic")
            or child.Name:match("^PreviewAccessories:")
            or child.Name:match("^Mount_")
        then
            child:Destroy()
        end
    end
end

local function removeTags(model: Model)
    for _, instance in { model, table.unpack(model:GetDescendants()) } do
        for _, tag in instance:GetTags() do
            instance:RemoveTag(tag)
        end
    end
end
local MODEL_EFFECTS = {
    ParticleEmitter = true,
    Beam = true,
    Trail = true,
    PointLight = true,
    SpotLight = true
}

local function isScript(instance: Instance): boolean
    return instance:IsA("LuaSourceContainer")
end

local function preparePart(part: BasePart)
    part.Anchored = false
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.Massless = true
end

local function weldToCharacter(character: Model, model: Model)
    for _, part in model:GetChildren() do
        if not part:IsA("BasePart") then
            continue
        end
        local characterPart = character:FindFirstChild(part.Name)
        if not characterPart or not characterPart:IsA("BasePart") then
            continue
        end
        if model:HasTag("COSMETIC_IGNORE_WELD") then
            continue
        end

        local weld = Instance.new("Weld")
        weld.Part0 = characterPart
        weld.Part1 = part
        weld.Parent = part
    end
end

-- Match ClientCosmeticSystem: WeldConstraint trails on cosmetic props (e.g. Benimaru
-- broom).
local function hardenCosmeticPropWelds(model: Model)
    for _, constraint in model:GetDescendants() do
        if not constraint:IsA("WeldConstraint") then
            continue
        end

        local part0 = constraint.Part0
        local part1 = constraint.Part1
        if not part0 or not part1 then
            continue
        end

        local touchesCosmetic = false
        for _, part in { part0, part1 } do
            local current: Instance? = part
            while current and current ~= model do
                if current:HasTag("COSMETIC_MODEL") then
                    touchesCosmetic = true
                    break
                end
                current = current.Parent
            end
            if touchesCosmetic then
                break
            end
        end
        if not touchesCosmetic then
            continue
        end

        local weld = Instance.new("Weld")
        weld.Name = "CosmeticPropWeld"
        weld.Part0 = part0
        weld.Part1 = part1
        weld.C0 = part0.CFrame:ToObjectSpace(part1.CFrame)
        weld.C1 = CFrame.new()
        weld.Parent = constraint.Parent
        constraint:Destroy()
    end
end

function Appearance.AttachCosmetic(character: Model, source: Model, cosmeticType: string, sameUnit: boolean)
    local model = source:Clone()
    local animationRigs = CosmeticAnimations.Prepare(model)
    model:PivotTo(character:GetPivot())

    -- These are the same model/VFX tag rules as ClientCosmeticSystem. Only the preview
    -- clone is changed; no player or replica is modified.
    for _, root in model:GetChildren() do
        local objects = root:GetDescendants()
        table.insert(objects, 1, root)
        for _, descendant in objects do
            if isScript(descendant) or descendant:IsA("Humanoid") then
                descendant:Destroy()
                continue
            end

            local hasAppearance = if cosmeticType == "Model"
                then root:HasTag("COSMETIC_MODEL") or descendant:HasTag("COSMETIC_MODEL")
                else root:HasTag("COSMETIC_VFX")
            if (descendant:IsA("BasePart") or descendant:IsA("Decal")) and not hasAppearance then
                descendant.Transparency = 1
            end
            if descendant:IsA("BasePart") then
                preparePart(descendant)
            end

            if cosmeticType == "Aura" then
                if descendant:HasTag("IGNORE_MODEL_VFX") then
                    descendant:Destroy()
                elseif descendant ~= root and root:HasTag("COSMETIC_MODEL") and not sameUnit then
                    descendant:Destroy()
                end
            elseif MODEL_EFFECTS[descendant.ClassName] and not (root:HasTag("COSMETIC_MODEL") and sameUnit) then
                descendant:Destroy()
            end
        end
    end

    -- Body proxies follow the player's rig through the cosmetic welds. Keeping the unit's
    -- original body motors would create a second, conflicting skeleton.
    for _, joint in model:GetDescendants() do
        if
            joint:IsA("Motor6D")
            and joint.Part0
            and joint.Part1
            and joint.Part0.Parent == model
            and joint.Part1.Parent == model
            and character:FindFirstChild(joint.Part0.Name)
            and character:FindFirstChild(joint.Part1.Name)
        then
            joint:Destroy()
        end
    end
    weldToCharacter(character, model)
    hardenCosmeticPropWelds(model)
    model.Name = "PreviewCosmetic" .. cosmeticType
    removeTags(model)
    model.Parent = character
    CosmeticAnimations.Play(model, animationRigs)
    return model
end

function Appearance.AttachAccessory(character: Model, source: Model, slotId: string)
    local model = source:Clone()
    local animationRigs = CosmeticAnimations.Prepare(model)
    model:PivotTo(character:GetPivot())
    model:ScaleTo(character:GetScale())

    for _, descendant in model:GetDescendants() do
        if isScript(descendant) then
            descendant:Destroy()
        elseif descendant:IsA("BasePart") then
            preparePart(descendant)
        end
    end
    for _, part in model:GetChildren() do
        if not part:IsA("BasePart") then
            continue
        end
        local characterPart = character:FindFirstChild(part.Name)
        if not characterPart or not characterPart:IsA("BasePart") then
            part:Destroy()
            continue
        end
        part.CFrame = characterPart.CFrame
    end
    weldToCharacter(character, model)
    model.Name = "Preview" .. slotId
    removeTags(model)
    model.Parent = character
    CosmeticAnimations.Play(model, animationRigs)
    return model
end

function Appearance.GetDefaultAnimation(): Animation?
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local animations = assets and assets:FindFirstChild("Animations")
    local placeholders = animations and animations:FindFirstChild("Placeholders")
    local idle = placeholders and placeholders:FindFirstChild("Idle")
    return if idle and idle:IsA("Animation") then idle else nil
end

function Appearance.CloneCharacter(source: Model): Model?
    -- Roblox characters may be non-archivable. Restore this flag immediately; all
    -- appearance and cosmetic changes below affect only the returned clone.
    local wasArchivable = source.Archivable
    source.Archivable = true
    local success, character = pcall(function()
        return source:Clone()
    end)
    source.Archivable = wasArchivable
    return if success then character else nil
end

function Appearance.AlignAttachedParts(character: Model)
    -- Unparented avatar handles can retain their marketplace positions until physics
    -- evaluates the welds. Resolve outward from the already-positioned body so the scene
    -- can measure correct bounds before inserting its clone.
    local connections = {}
    for _, descendant in character:GetDescendants() do
        if not descendant:IsA("JointInstance") then
            continue
        end
        local part0 = descendant.Part0
        local part1 = descendant.Part1
        if not part0 or not part1 or not part0:IsDescendantOf(character) or not part1:IsDescendantOf(character) then
            continue
        end

        local transform = if descendant:IsA("Motor6D") then descendant.Transform else CFrame.identity
        local offset = descendant.C0 * transform * descendant.C1:Inverse()
        connections[part0] = connections[part0] or {}
        connections[part1] = connections[part1] or {}
        table.insert(connections[part0], { Part = part1, Offset = offset })
        table.insert(connections[part1], { Part = part0, Offset = offset:Inverse() })
    end

    local resolved = {}
    local queue = {}
    for _, child in character:GetChildren() do
        if child:IsA("BasePart") then
            resolved[child] = true
            table.insert(queue, child)
        end
    end

    local index = 1
    while index <= #queue do
        local parentPart = queue[index]
        for _, connection in connections[parentPart] or {} do
            local attachedPart = connection.Part
            if not resolved[attachedPart] then
                attachedPart.CFrame = parentPart.CFrame * connection.Offset
                resolved[attachedPart] = true
                table.insert(queue, attachedPart)
            end
        end
        index += 1
    end
end

function Appearance.GetCosmeticIdle(source: Model?): Animation?
    if source and not source:HasTag("IGNORE_ANIMATION_COSMETIC") then
        local animations = source:FindFirstChild("Animations")
        for _, name in { "CosmeticIdle", "Idle" } do
            local idle = animations and animations:FindFirstChild(name)
            if idle and idle:IsA("Animation") and not idle:HasTag("IGNORE_ANIMATION_COSMETIC") then
                return idle
            end
        end
    end
    return Appearance.GetDefaultAnimation()
end

return Appearance
