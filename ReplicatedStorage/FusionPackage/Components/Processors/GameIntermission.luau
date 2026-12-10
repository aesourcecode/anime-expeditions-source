local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}
local TWEEN_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

local function processor(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local timeLeft = scope:KeyOf(Dependencies.GameState, "Intermission")
    local waveIncome = scope:KeyOf(Dependencies.GameState, "WaveIncome")
    local farmIncomeEnabled = scope:KeyOf(Dependencies.GameState, "FarmIncomeEnabled")
    local waveIncomeEnabled = scope:KeyOf(Dependencies.GameState, "WaveIncomeEnabled")
    local wave = scope:KeyOf(Dependencies.GameState, "Wave")
    local isIntermission = scope:IsGreaterThan(timeLeft, 0)
    local hasStarted = scope:Not(isIntermission)

    local player = Players.LocalPlayer
    local farmIncome = scope:Computed(function(use, scope: typeof(scope))
        local gameUnits = use(Dependencies.GameUnits) or {}
        local output = 0

        for _, gameUnitData in gameUnits do
            local gameUnitData = use(gameUnitData) or {}
            if use(gameUnitData.IsPhantom) then
                continue
            end

            local owner = use(gameUnitData.Owner)
            if owner ~= player then
                continue
            end

            local currentStats = use(gameUnitData.CurrentStats) or {}
            local yen = currentStats.Farm or 0
            output += yen
        end
        return output
    end)
    local totalIncome = scope:Tween(
        scope:Computed(function(use, scope: typeof(scope))
            if use(isIntermission) then
                local waveIncome = use(waveIncomeEnabled) and use(waveIncome) or 0
                local farmIncome = use(farmIncomeEnabled) and use(farmIncome) or 0
                return waveIncome + farmIncome
            end
            return 0
        end),
        TWEEN_INFO
    )
    local text = scope:Switch(hasStarted)({
        [true] = scope:Computed(function(use, scope: typeof(scope))
            local wave = use(wave) or 0
            return `Wave {wave} Started`
        end),
        [false] = scope:Computed(function(use, scope: typeof(scope))
            local wave = use(wave) or 0
            return `Wave {wave + 1}`
        end)
    })

    return {
        TimeLeft = timeLeft,
        IsIntermission = isIntermission,
        HasIntermissionEnded = hasStarted,
        YenIncome = totalIncome,
        Text = text
    }
end

export type State = typeof(processor())
return processor
