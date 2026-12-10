local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Types = require(script.Parent.Types)

type HiddenEntry = Types.HiddenEntry

local CharacterHide = {}

function CharacterHide.RestoreCharacter(hiddenEntries: { HiddenEntry })
    for _, entry in hiddenEntries do
        local instance = entry.Instance
        if not instance.Parent then
            continue
        end
        if instance:IsA("BasePart") or instance:IsA("Decal") then
            instance.LocalTransparencyModifier = entry.Value
        elseif
            instance:IsA("ParticleEmitter")
            or instance:IsA("Beam")
            or instance:IsA("Trail")
            or instance:IsA("BillboardGui")
            or instance:IsA("SurfaceGui")
        then
            instance.Enabled = entry.Value
        end
    end
    table.clear(hiddenEntries)
end

local function HideInstance(instance: Instance, hiddenEntries: { HiddenEntry }, hiddenSet: { [Instance]: boolean })
    if hiddenSet[instance] then
        return
    end
    hiddenSet[instance] = true

    if instance:IsA("BasePart") or instance:IsA("Decal") then
        table.insert(hiddenEntries, {
            Instance = instance,
            Value = instance.LocalTransparencyModifier
        })
        instance.LocalTransparencyModifier = 1
    elseif
        instance:IsA("ParticleEmitter")
        or instance:IsA("Beam")
        or instance:IsA("Trail")
        or instance:IsA("BillboardGui")
        or instance:IsA("SurfaceGui")
    then
        table.insert(hiddenEntries, {
            Instance = instance,
            Value = instance.Enabled
        })
        instance.Enabled = false
    end
end

local function HidePartAndAttachments(
    part: BasePart,
    hiddenEntries: { HiddenEntry },
    hiddenSet: { [Instance]: boolean }
)
    HideInstance(part, hiddenEntries, hiddenSet)
    for _, descendant in part:GetDescendants() do
        if
            descendant:IsA("Decal")
            or descendant:IsA("ParticleEmitter")
            or descendant:IsA("Beam")
            or descendant:IsA("Trail")
            or descendant:IsA("BillboardGui")
            or descendant:IsA("SurfaceGui")
        then
            HideInstance(descendant, hiddenEntries, hiddenSet)
        end
    end
end

local function HidePartAndConnectedAccessories(
    part: BasePart,
    character: Model,
    hiddenEntries: { HiddenEntry },
    hiddenSet: { [Instance]: boolean }
)
    HidePartAndAttachments(part, hiddenEntries, hiddenSet)

    for _, descendant in character:GetDescendants() do
        local otherPart: BasePart? = nil
        if descendant:IsA("Weld") or descendant:IsA("Motor6D") then
            if descendant.Part0 == part then
                otherPart = descendant.Part1
            elseif descendant.Part1 == part then
                otherPart = descendant.Part0
            end
        elseif descendant:IsA("WeldConstraint") then
            if descendant.Part0 == part then
                otherPart = descendant.Part1
            elseif descendant.Part1 == part then
                otherPart = descendant.Part0
            end
        end

        if otherPart and otherPart:IsA("BasePart") and otherPart ~= part and otherPart:IsDescendantOf(character) then
            if not hiddenSet[otherPart] then
                HidePartAndAttachments(otherPart, hiddenEntries, hiddenSet)
            end
        end
    end
end

function CharacterHide.HideEntireCharacter(character: Model, hiddenEntries: { HiddenEntry })
    local hiddenSet: { [Instance]: boolean } = {}
    for _, entry in hiddenEntries do
        hiddenSet[entry.Instance] = true
    end

    for _, descendant in character:GetDescendants() do
        if descendant:IsA("BasePart") and not hiddenSet[descendant] then
            HidePartAndConnectedAccessories(descendant, character, hiddenEntries, hiddenSet)
        elseif
            (
                descendant:IsA("Decal")
                or descendant:IsA("ParticleEmitter")
                or descendant:IsA("Beam")
                or descendant:IsA("Trail")
                or descendant:IsA("BillboardGui")
                or descendant:IsA("SurfaceGui")
            ) and not hiddenSet[descendant]
        then
            HideInstance(descendant, hiddenEntries, hiddenSet)
        end
    end
end

function CharacterHide.StartInvisibleTouchHide(
    character: Model,
    doorModel: Model,
    hiddenEntries: { HiddenEntry }
): RBXScriptConnection?
    local touchPart = doorModel:FindFirstChild("InvisibleTouchPart", true)
    if not touchPart or not touchPart:IsA("BasePart") then
        warn(`HalloweenDoors door is missing InvisibleTouchPart`)
        return nil
    end

    touchPart.CanQuery = true

    local hiddenSet: { [Instance]: boolean } = {}
    for _, entry in hiddenEntries do
        hiddenSet[entry.Instance] = true
    end

    local overlapParams = OverlapParams.new()
    overlapParams.FilterType = Enum.RaycastFilterType.Include
    overlapParams.FilterDescendantsInstances = { character }

    return RunService.Heartbeat:Connect(function()
        if not character.Parent or not touchPart.Parent then
            return
        end

        for _, part in Workspace:GetPartsInPart(touchPart, overlapParams) do
            if part:IsA("BasePart") and not hiddenSet[part] then
                HidePartAndConnectedAccessories(part, character, hiddenEntries, hiddenSet)
            end
        end
    end)
end

return CharacterHide
