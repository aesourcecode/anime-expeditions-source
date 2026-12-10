local StatusEffects = script.Parent:WaitForChild("StatusEffects")
local keyDict = {}

local DamageTypes = {}

DamageTypes.OrderedKeys = {}
DamageTypes.UnsortedKeys = {
    Crit = {
        Gradient = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 112, 29)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 165, 75))
        }),
        Suffix = "!",
        DisplayName = "Critical!"
    },
    Reg = {
        Gradient = ColorSequence.new(Color3.fromRGB(90, 153, 27), Color3.fromRGB(150, 255, 46)),
        Prefix = "+",
        DisplayName = "Regen"
    },
    Shld = {
        Gradient = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 213, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 213, 255))
        }),
        DisplayName = "Shield"
    },
    Ovrh = {
        Gradient = ColorSequence.new(Color3.fromRGB(255, 216, 73), Color3.fromRGB(255, 175, 46)),
        DisplayName = "Overhealth"
    },
    TrueDamage = {
        Gradient = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(191, 191, 191))
        }),
        DisplayName = "True Damage"
    }
}

function DamageTypes:GetKeyFromStatusEffect(effectName: string?)
    return "StatusEffect" .. (effectName or "")
end

function DamageTypes:GetCharFromStatusEffect(effectName: string?)
    local key = DamageTypes:GetKeyFromStatusEffect(effectName)
    return string.char(table.find(DamageTypes.OrderedKeys, key) or 0)
end

function DamageTypes:GetTypeInfo(key: any)
    return keyDict[key]
end

function DamageTypes:GetTypeInfoFromChar(char: any)
    local index = char and string.byte(char)
    local key = DamageTypes.OrderedKeys[index]
    return DamageTypes.UnsortedKeys[char] or keyDict[key]
end

function DamageTypes:GetTypeInfoFromStatusEffect(effectName: string?)
    local key = DamageTypes:GetKeyFromStatusEffect(effectName)
    return DamageTypes:GetTypeInfo(key)
end

local function updateTypes()
    table.clear(DamageTypes.OrderedKeys)

    for damageType in keyDict do
        table.insert(DamageTypes.OrderedKeys, damageType)
    end
    table.sort(DamageTypes.OrderedKeys)
end

local function addStatusEffect(module: ModuleScript)
    if not module:IsA("ModuleScript") then
        return
    end

    local success, result = pcall(require, module)
    if success then
        local effectName = module.Name
        local key = DamageTypes:GetKeyFromStatusEffect(effectName)
        keyDict[key] = result
    else
        warn(result)
    end
    updateTypes()
end
for _, child in StatusEffects:GetChildren() do
    addStatusEffect(child)
end
StatusEffects.ChildAdded:Connect(addStatusEffect)

return DamageTypes
