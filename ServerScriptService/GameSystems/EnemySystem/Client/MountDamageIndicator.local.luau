local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GeneralUtils = require(Shared:WaitForChild("Utils"))
local Information = require(Shared:WaitForChild("Information"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Colors = require(FusionPackage.Colors)
local Constants = require(FusionPackage.Constants)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Utils = require(FusionPackage.Utils)
local scoped = Fusion.scoped

local Components = {
    DamageIndicator = require(FusionPackage.Components.Game.DamageIndicator)
}

local scope = scoped(Fusion, State, Components)
local isDamageEnabled = true
local isBuffEnabled = true

-- Ordinary hits on one enemy share a single live number: hits within MERGE_WINDOW of the
-- first add up on it (the DamageIndicator default life), then a new number starts.
local ORDINARY_DAMAGE_TYPE = string.char(0)
local MERGE_WINDOW = 0.7
-- A multi-hit attack's tick (EnemyClass): always starts a new number, which later hits
-- can merge into
local SEPARATE_HIT_DAMAGE_TYPE = string.char(0, 1)

-- Status and buff labels use a calm rise instead of the damage launch.
local TEXT_INDICATOR_OFFSET = Vector3.new(0, 0.75, 0)
local STATUS_INDICATOR_PARAMS = table.freeze({
    ShowIcon = true,
    Velocity = Vector3.new(0, 1.25, 0),
    Accel = Vector3.new(0, -0.6, 0),
    Life = 1.05,
    TextStartScale = 1,
    RotateMaxDeg = 0,
    TextBaseSize = 28,
    Wobble = 0,
    LateralKick = 0,
    VerticalKick = 0
})
local BUFF_INDICATOR_PARAMS = table.freeze({
    Velocity = Vector3.new(0, 1.25, 0),
    Accel = Vector3.new(0, -0.6, 0),
    Life = 1.10,
    TextStartScale = 1,
    RotateMaxDeg = 0,
    TextBaseSize = 26,
    Wobble = 0,
    LateralKick = 0,
    VerticalKick = 0
})

Nodes.BIND_SETTING:InvokeSelf("DamageIndicatorsEnabled", function(newValue)
    isDamageEnabled = newValue
end)
Nodes.BIND_SETTING:InvokeSelf("BuffIndicatorsEnabled", function(newValue)
    isBuffEnabled = newValue
end)

scope:DamageIndicator({
    MaxIndicators = 96,
    PrewarmCount = 32,
    MaxDistance = 60
})

local function sendStatusEffectIndicator(effectName: string, position: Vector3)
    local effectInfo = Information.StatusEffects.Effects[effectName] or {}
    local ticks = effectInfo.Ticks or 0

    if ticks <= 1 then
        local damageInfo = Information.DamageTypes:GetTypeInfoFromStatusEffect(effectName)
        local displayName = effectInfo.DisplayName or effectName

        Actions.SendDamageIndicator(displayName, position + TEXT_INDICATOR_OFFSET, damageInfo, STATUS_INDICATOR_PARAMS)
    end
end

local function sendBuffIndicator(buffReplica: ReplicaClient.Replica, position: Vector3)
    local buffData = buffReplica.Data
    if buffData.HideIndicator then
        return
    end

    local value = buffData.Value
    if value == 0 then
        return
    end

    local stat = buffData.Stat
    if Information.Traits.TraitData[stat] then
        stat = "Damage"
    end

    local buffType = buffData.Type
    local indicatorText = tostring(value)
    local statDisplayName = Constants.StatDisplayNames[stat] or stat
    local prefix = if value < 0 then "" else "+"
    local isReversed = stat == "SPA" or stat == "Cost"

    if buffType == "Multiply" then
        local displayValue = math.round(value * 100 * 1000) / 1000
        indicatorText = `{prefix}{GeneralUtils:TrimNumber(displayValue, 3)}% {statDisplayName}`
    elseif buffType == "Add" then
        local suffix = Constants.StatSuffixes[stat] or ""
        indicatorText = `{prefix}{GeneralUtils:TrimNumber(value, 2)}{suffix} {statDisplayName}`
    end

    local buffGradient = Colors.Gradients[stat .. "Stat"] or Colors.Gradients.Green
    local debuffGradient = Colors.Gradients.Red
    local isBuff = if isReversed then value <= 0 else value >= 0
    local gradientToUse = if isBuff then buffGradient else debuffGradient

    Actions.SendDamageIndicator(
        indicatorText,
        position + TEXT_INDICATOR_OFFSET,
        { Gradient = gradientToUse },
        BUFF_INDICATOR_PARAMS
    )
end

local function sendDamageIndicatorFromChar(value: any, position: Vector3, char: string, mergeKey: any?)
    local damageInfo = Information.DamageTypes:GetTypeInfoFromChar(char)
    Actions.SendDamageIndicator(value, position, damageInfo, nil, mergeKey)
end

-- Indicators
Nodes.SEND_DAMAGE_INDICATOR:Connect(function(...)
    if not isDamageEnabled then
        return
    end
    sendDamageIndicatorFromChar(...)
end)

Nodes.CLIENT_ENEMY_MODEL_LOADED:Connect(function(enemyModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local mergedAmount, mergedUntil, mergeKey = 0, 0, {}

    local onClientEvent = replica.OnClientEvent:Connect(function(eventName, damageType, encodedDamage)
        if isDamageEnabled and eventName == "di" then
            -- The enemy stream sends numbers; Replica remotes still send Base62 strings.
            local takenDamage = if type(encodedDamage) == "number"
                then encodedDamage
                else GeneralUtils:decodeBase62(encodedDamage)
            if damageType == ORDINARY_DAMAGE_TYPE or damageType == SEPARATE_HIT_DAMAGE_TYPE then
                local now = os.clock()
                if damageType == ORDINARY_DAMAGE_TYPE and now < mergedUntil then
                    mergedAmount += takenDamage
                else
                    mergedAmount = takenDamage
                    mergedUntil = now + MERGE_WINDOW
                    -- A fresh key per window, so a number from the last window that is
                    -- still fading keeps its total.
                    mergeKey = {}
                end
                sendDamageIndicatorFromChar(
                    Utils.formatNumber(mergedAmount),
                    enemyModel:GetPivot().Position,
                    ORDINARY_DAMAGE_TYPE,
                    mergeKey
                )
            else
                sendDamageIndicatorFromChar(Utils.formatNumber(takenDamage), enemyModel:GetPivot().Position, damageType)
            end
        end
    end)

    local onChanged = replica:OnChange(function(_, path: { any }, newValue)
        if isDamageEnabled and path[1] == "StatusEffects" then
            if not newValue or newValue <= 0 then
                return
            end

            local statusEffectName = path[2]
            sendStatusEffectIndicator(statusEffectName, enemyModel:GetPivot().Position)
        end
    end)

    enemyModel.Destroying:Once(function()
        if onClientEvent then
            onClientEvent:Disconnect()
            onClientEvent = nil
        end
        if onChanged then
            onChanged:Disconnect()
            onChanged = nil
        end
    end)
end)

Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaId = tostring(replica.Id)
    local replicaData = replica.Data
    local lastBuffs = {}

    local connection = Nodes.BUFF_REPLICA_RECEIVED:Connect(
        function(buffReplica: ReplicaClient.Replica, parentId: string)
            if parentId ~= replicaId then
                return
            end
            if not isBuffEnabled then
                return
            end
            if buffReplica.Data.HideValueChanges then
                return
            end

            sendBuffIndicator(buffReplica, unitModel:GetPivot().Position)

            buffReplica:OnSet({ "Value" }, function()
                sendBuffIndicator(buffReplica, unitModel:GetPivot().Position)
            end)
        end
    )
    replica.Maid:Add(connection)
end)
