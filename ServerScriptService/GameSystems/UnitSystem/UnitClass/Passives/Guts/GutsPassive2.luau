local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
When an enemy that have been inflicted with $Bleed at least {1} time dies:
- Leave 1 $GutsSpill (Capacity: {2}) on the ground for {3} seconds

$GutsSpill will apply {4} stack of $Bleed every {5} seconds.

When an enemy that have been inflicted with $Bleed at least {1} time dies:
- Leave 1 $GutsSpill on the ground for {3} seconds

$GutsSpill will apply {4} stack of $Bleed every {5} seconds. Only {6} non-permanent
$GutsSpill may exist at a time.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local bleedRequirement = parameters[1] or 1
    local spillCapacity = parameters[6] or 3
    local spillDuration = parameters[3] or 5
    local bleedStacks = parameters[4] or 1
    local bleedInterval = parameters[5] or 1
    local gameClass = unit.GameClass
    -- Spills sit in the world and their DespawnTime is extended by other units, so all on
    -- match time
    local matchTimeManager = unit.MatchTimeManager
    local activeSpills = unit.GutsSpills or {}

    local enemyBleedCounts = {}
    local enemyConnections = {}
    unit.GutsSpills = activeSpills

    local countBleed: (enemy: UnitClass.Enemy) -> ()

    local function getNormalSpillCount(): number
        local count = 0

        for _, spillData in activeSpills do
            if spillData.Zone and next(spillData.Zone) and not spillData.Permanent then
                count += 1
            end
        end

        return count
    end

    local function createSpill(cframe: CFrame)
        if getNormalSpillCount() >= (unit.GutsNonPermanentSpillCapacity or spillCapacity) then
            return
        end

        -- Also a Bleed $PathTrap (see PassiveUtils:AddPathTrap), which $AlucardPassive2
        -- takes over and enhances
        local spillMaid = Maid.new()
        local spillData = {
            Maid = spillMaid,
            Zone = nil,
            DespawnTime = matchTimeManager.Time + spillDuration,
            Permanent = false,
            OverlapCount = 0,

            Owner = unit,
            Source = unit,
            StatusEffect = "Bleed",
            DamageMultiplier = 1
        }

        table.insert(activeSpills, spillData)
        maid:Add(spillMaid)

        spillMaid:Add(function()
            local index = table.find(activeSpills, spillData)
            if index then
                table.remove(activeSpills, index)
            end
        end)

        local spillZone = ZoneClass.New({
            Owner = unit,
            CFrame = cframe,
            Size = 5,
            Name = "GutsSpill",
            Color = Color3.fromRGB(125, 0, 0)
        })
        spillZone:ConnectTargets(gameClass)
        spillData.Zone = spillZone
        spillMaid:Add(spillZone)
        PassiveUtils:AddPathTrap(gameClass, spillData, spillMaid)

        spillMaid:Add(PassiveUtils:RunInterval(unit, bleedInterval, function()
            for _, enemy in table.clone(spillZone.Inside) do
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end

                for _ = 1, bleedStacks do
                    local statusEffect = PassiveUtils:ApplyPathTrapEffect(spillData, enemy, "Bleed", {
                        CooldownId = HttpService:GenerateGUID(false)
                    })
                    -- A taken-over spill's Bleed isn't this unit's, but still counts
                    -- toward leaving the next spill
                    if statusEffect and statusEffect.Unit ~= unit then
                        countBleed(enemy)
                    end
                end
            end
        end, matchTimeManager))

        spillMaid:Add(PassiveUtils:RunInterval(unit, 0.25, function()
            if spillData.Permanent then
                return
            end
            if matchTimeManager.Time < spillData.DespawnTime then
                return
            end
            spillMaid:Destroy()
        end, matchTimeManager));
        (unit:GetSignal("GutsSpillCreated") :: UnitClass.Signal<typeof(spillData)>):Fire(spillData)
        return spillData
    end

    local function trackEnemy(enemy)
        if enemyConnections[enemy] then
            return
        end

        enemyConnections[enemy] = enemy.Died:Once(function()
            enemyConnections[enemy] = nil

            if (enemyBleedCounts[enemy] or 0) < bleedRequirement then
                enemyBleedCounts[enemy] = nil
                return
            end

            local enemyCFrame = enemy:GetCFrame()
            enemyBleedCounts[enemy] = nil

            if enemyCFrame then
                createSpill(enemyCFrame)
            end
        end)

        maid:Add(enemyConnections[enemy])
    end

    function countBleed(enemy)
        enemyBleedCounts[enemy] = (enemyBleedCounts[enemy] or 0) + 1
        trackEnemy(enemy)
    end

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect)
        if statusEffect.EffectName ~= "Bleed" then
            return
        end
        countBleed(enemy)
    end))

    maid:Add(function()
        for enemy, connection in enemyConnections do
            if connection then
                connection:Disconnect()
            end
            enemyConnections[enemy] = nil
        end

        table.clear(enemyBleedCounts)
    end)
end
