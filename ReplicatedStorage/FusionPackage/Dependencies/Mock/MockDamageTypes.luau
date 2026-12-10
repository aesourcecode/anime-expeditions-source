local keyDict = {}

local mockEffects = {
    Fire = {
        DisplayName = "Fire",
        Icon = "rbxassetid://16216078282",
        Gradient = ColorSequence.new(Color3.fromHex("#FFE100"), Color3.fromHex("#FF3800")),

        Scaling = 0.50,
        Duration = 4,
        Ticks = 4
    }
}

local DamageTypes = {}

DamageTypes.OrderedKeys = {}

for effectName, effectInfo in mockEffects do
    keyDict["StatusEffect" .. effectName] = {
        Gradient = effectInfo.Gradient
    }
end

for damageType in keyDict do
    table.insert(DamageTypes.OrderedKeys, damageType)
end
table.sort(DamageTypes.OrderedKeys)

function DamageTypes:GetCharFromStatusEffect(effectName: string)
    local key = "StatusEffect" .. effectName
    return string.char(table.find(DamageTypes.OrderedKeys, key) or 0)
end

function DamageTypes:GetTypeInfo(typeId: any)
    return keyDict[typeId]
end

function DamageTypes:GetTypeInfoFromChar(char: any)
    local key = DamageTypes.OrderedKeys[string.byte(char)]
    return keyDict[key]
end

return DamageTypes
