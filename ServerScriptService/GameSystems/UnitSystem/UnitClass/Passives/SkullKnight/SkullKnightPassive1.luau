local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)
local Maid = require("@packages/Maid")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local UnitAttachments = require(ServerScriptService.GameSystems.UnitSystem.UnitAttachments)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When placing a unit (excluding $Farms), this unit is placed alongside them. The other unit
placed will be $SkullKnightSelected.

If a stage has a $Resistance $Debuff that matches the $SkullKnightSelected's $Archetype or
$Element:
- Reduce the $Resistance by {1}% ($GlobalCap: {2}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local resistanceReduction = parameters[1] or 10
    local globalResistanceCap = parameters[2] or resistanceReduction
    local followOffset = CFrame.new(4, 0, 0)

    if not unit.GameStartPassive then
        return
    end

    local gameClass = unit.GameClass
    local gamePlayer = unit.GamePlayerClass
    if not gamePlayer or not gameClass then
        return
    end

    local unitData = unit:GetUnitData()
    local unitName = unitData.Asset
    local placedConnection = nil
    local activeResistanceReductions = gameClass.__SkullKnightActiveResistanceReductions or {}
    gameClass.__SkullKnightActiveResistanceReductions = activeResistanceReductions

    local isActive = true
    maid:Add(function()
        isActive = false
    end)

    -- movingUnit is an already placed SkullKnight moving onto selectedUnit after its host
    -- was replaced: it doesn't need this passive to still be active, the host's tag is
    -- already reserved for it, and it mustn't block its own placement
    local function findInitialPlacement(selectedUnit: UnitClass.Class, movingUnit: UnitClass.Class?)
        local mapClass = gameClass.MapClass
        local map = mapClass and mapClass:GetMap()
        if not map then
            return
        end

        local isExpedition = gameClass:GetGamemode() == "Expedition"
        local payload = isExpedition and mapClass:GetPayload() or nil
        local gameIdentity = gameClass.GameID
        local gameIncrement = gameClass.GameIncrement
        local selectedCFrame = selectedUnit:GetCFrame()
        local selectedName = selectedUnit:GetUnitName()
        local gameId = selectedUnit:GetGameID()
        local mapId = selectedUnit:GetMapID()
        local player = selectedUnit:GetOwner()

        local function isContextCurrent(): boolean
            if not movingUnit and not isActive then
                return false
            end
            if not next(selectedUnit) or selectedUnit.IsDestroying then
                return false
            end
            if selectedUnit.GameClass ~= gameClass or gamePlayer.GameClass ~= gameClass then
                return false
            end
            if selectedUnit.GamePlayerClass ~= gamePlayer or selectedUnit:GetOwner() ~= player then
                return false
            end
            if selectedUnit:GetUnitName() ~= selectedName then
                return false
            end
            if selectedUnit:IsClone() or selectedUnit:IsSubUnit() or selectedUnit:IsFarm() then
                return false
            end
            if selectedUnit.Replica.Data.Hidden or selectedUnit.Replica.Data.HiddenUnitManager then
                return false
            end
            if gameClass.GameID ~= gameIdentity or gameClass.GameIncrement ~= gameIncrement then
                return false
            end
            if gameClass.MapClass ~= mapClass or not next(mapClass) or mapClass:GetMap() ~= map then
                return false
            end
            if isExpedition and mapClass:GetPayload() ~= payload then
                return false
            end
            if selectedUnit:GetGameID() ~= gameId or selectedUnit:GetMapID() ~= mapId then
                return false
            end
            if gamePlayer:GetGameID() ~= gameId or gamePlayer.MapID ~= mapId then
                return false
            end
            if selectedUnit:GetCFrame() ~= selectedCFrame then
                return false
            end
            if not movingUnit and selectedUnit:HasTag("SkullKnightAttached") then
                return false
            end
            return true
        end

        local boundingBox = UnitUtils:GetUnitBoundingBoxSize(unitName)
        local selectedSize = UnitUtils:GetUnitBoundingBoxSize(selectedName)
        if not isContextCurrent() then
            return
        end

        local rayParams = RaycastParams.new()
        rayParams.ExcludeInstances = UnitUtils:GetPlacementIgnoreList()
        local function getSupport(cframe: CFrame, size: Vector3)
            local halfY = size.Y / 2
            return workspace:Blockcast(
                cframe + Vector3.new(0, halfY, 0),
                size,
                Vector3.new(0, -(halfY + 1), 0),
                rayParams
            )
        end

        local placementRoot = map
        local excludedRoot = nil
        if isExpedition then
            local parentSupport = getSupport(selectedCFrame, selectedSize)
            if not parentSupport or not parentSupport.Instance:IsDescendantOf(map) then
                return
            end
            if payload and parentSupport.Instance:IsDescendantOf(payload) then
                placementRoot = payload
            else
                excludedRoot = payload
            end
        end

        local function tryOffset(offset: CFrame): CFrame?
            local candidate = selectedCFrame * offset
            if excludedRoot then
                local support = getSupport(candidate, boundingBox)
                if not support or support.Instance:IsDescendantOf(excludedRoot) then
                    return
                end
            end
            if
                not UnitUtils:IsPlacementAllowed(unitName, candidate, {
                    Player = player,
                    GameID = gameId,
                    MapID = mapId,
                    PlacementRoot = placementRoot,
                    IgnoreUnit = movingUnit
                })
            then
                return
            end
            return candidate
        end

        -- Every spot aligns its bottom with the parent's bottom, so a shorter unit
        -- doesn't float beside a taller one
        local heightOffset = (boundingBox.Y - selectedSize.Y) / 2

        local preferred = tryOffset(CFrame.new(0, heightOffset, 0) * followOffset)
        if preferred then
            return preferred, isContextCurrent
        end

        -- Keep alternatives nearby
        local radius =
            math.max(4, (math.max(selectedSize.X, selectedSize.Z) + math.max(boundingBox.X, boundingBox.Z)) / 2 + 0.25)
        local diagonal = radius / math.sqrt(2)
        for _, offset in
            {
                CFrame.new(radius, heightOffset, 0),
                CFrame.new(-radius, heightOffset, 0),
                CFrame.new(0, heightOffset, radius),
                CFrame.new(0, heightOffset, -radius),
                CFrame.new(diagonal, heightOffset, diagonal),
                CFrame.new(-diagonal, heightOffset, diagonal),
                CFrame.new(diagonal, heightOffset, -diagonal),
                CFrame.new(-diagonal, heightOffset, -diagonal)
            }
        do
            local candidate = tryOffset(offset)
            if candidate then
                return candidate, isContextCurrent
            end
        end
    end

    local function placeSkullKnight(selectedUnit: UnitClass.Class)
        if not isActive then
            return
        end
        if not selectedUnit or not next(selectedUnit) or selectedUnit.IsDestroying then
            return
        end
        if selectedUnit == unit then
            return
        end
        if selectedUnit:IsClone() or selectedUnit:IsSubUnit() or selectedUnit:IsFarm() then
            return
        end
        if selectedUnit:GetUnitName() == unitName then
            return
        end
        if selectedUnit.Replica.Data.Hidden or selectedUnit.Replica.Data.HiddenUnitManager then
            return
        end
        if selectedUnit:HasTag("SkullKnightAttached") then
            return
        end

        local placementCFrame, isContextCurrent = findInitialPlacement(selectedUnit)
        if not placementCFrame or not isContextCurrent() then
            return
        end

        local currentUnitData = unitData
        if unit:GetUnitID() and gamePlayer.PlayerClass:IsUnitManagementAllowed() then
            currentUnitData = gamePlayer.HotbarClass:GetAssetDataFromAssetID(unit:GetUnitID())
            if not currentUnitData or currentUnitData.Asset ~= unitName then
                return
            end
        end
        local skullKnightData = table.clone(currentUnitData)
        skullKnightData.Asset = unitName
        -- Preserve passive-only Unplaceable admission, caps and modifiers after geometry
        -- succeeds.
        if not gamePlayer:CanPlaceUnit(skullKnightData, unit:GetUnitID(), placementCFrame, true) then
            return
        end
        if not isContextCurrent() then
            return
        end
        local chosenOffset = selectedUnit:GetCFrame():ToObjectSpace(placementCFrame)

        local skullKnight: UnitClass.Class =
            gamePlayer:CreateUnit(skullKnightData, unit:GetUnitID(), placementCFrame, true, {
                SelectedOnPlacement = false,
                CanRelocate = false,
                CanNeverRelocate = false,
                IsSubUnit = true
            })
        if not skullKnight then
            return
        end

        -- Read by SkullKnightPassive2/3 when they start inside AddGameUnit, so set it
        -- first
        local selectionState = skullKnight :: { SkullKnightSelected: UnitClass.Class? }
        selectionState.SkullKnightSelected = selectedUnit

        local bindResistances: (host: UnitClass.Class) -> ()

        -- Follows selectedUnit, dies with it, and moves onto its replacement if it's
        -- replaced (e.g. by Aizen's Everpresent Deception)
        UnitAttachments:Attach(skullKnight, selectedUnit, {
            Tag = "SkullKnightAttached",
            Offset = chosenOffset,
            FindPlacement = function(newHost)
                return (findInitialPlacement(newHost, skullKnight))
            end,
            OnHostChanged = function(newHost)
                selectionState.SkullKnightSelected = newHost
                bindResistances(newHost);
                (skullKnight:GetSignal("SkullKnightSelectedChanged") :: UnitClass.Signal<UnitClass.Class>):Fire(newHost)
            end
        })

        local slotData = nil
        local maxUpgrade = nil
        if gamePlayer:IsAutoPlayEnabled() then
            local slotIndex = gamePlayer.HotbarClass:GetIndexFromAssetID(unit:GetUnitID())
            local preset = gamePlayer:GetAutoPlayPreset()
            if slotIndex and preset then
                slotData = preset.Slots[tostring(slotIndex)] or AutoPlayUtils:GetDefaultSlot(slotIndex)
                maxUpgrade = gamePlayer:GetAutoPlaySlotMaxUpgrade(unitData, slotData)
            end
        end

        local _, consumedHotbarItem = gamePlayer:AddGameUnit(skullKnight, {
            Init = true,
            ConsumeHotbarItem = true
        })
        if consumedHotbarItem then
            isActive = false
        end

        if slotData then
            gamePlayer:ApplyAutoPlaySlotSettings(skullKnight, slotData)

            if slotData.AutoUpgrade then
                if maxUpgrade then
                    gamePlayer.AutoUpgradeLimits[skullKnight.ID] = maxUpgrade
                end
                gamePlayer:ChangeUnitAutoUpgradePriority(skullKnight.ID, slotData.AutoUpgradePriority)
            end
        end

        if consumedHotbarItem and placedConnection then
            placedConnection:Disconnect()
        end
        skullKnight:SetSellable(false)

        maid:Add(function()
            if skullKnight and next(skullKnight) then
                skullKnight:Destroy()
            end
        end)

        local resistanceMaid = Maid.new()
        skullKnight.Maid:Add(resistanceMaid)

        -- The reduced types come from the $SkullKnightSelected unit, so they're rebuilt
        -- when it changes
        function bindResistances(host: UnitClass.Class)
            resistanceMaid:DoCleaning()

            local resistanceTypes = {}
            local element = host:GetElement()
            local archetype = host:GetArchetype()
            if element then
                table.insert(resistanceTypes, element)
            end
            if archetype and archetype ~= element then
                table.insert(resistanceTypes, archetype)
            end
            if #resistanceTypes <= 0 then
                return
            end

            local appliedReductions = {}
            local watchedEnemies = {}

            local function clearResistanceReduction(enemy, resistanceType: string)
                local enemyReductions = appliedReductions[enemy]
                local taskId = enemyReductions and enemyReductions[resistanceType]
                if not taskId then
                    return
                end

                enemyReductions[resistanceType] = nil
                if not next(enemyReductions) then
                    appliedReductions[enemy] = nil
                end
                resistanceMaid[taskId] = nil
            end

            local function applyResistanceReduction(enemy, resistanceType: string)
                if not table.find(resistanceTypes, resistanceType) then
                    return
                end

                local currentResistance = enemy:GetResistance(resistanceType)
                if currentResistance <= 0 then
                    return
                end

                local enemyReductions = appliedReductions[enemy]
                if enemyReductions and enemyReductions[resistanceType] then
                    return
                end

                local currentReduction = activeResistanceReductions[enemy] or 0
                local reduction =
                    math.min(resistanceReduction, globalResistanceCap - currentReduction, currentResistance)
                if reduction <= 0 then
                    return
                end

                activeResistanceReductions[enemy] = currentReduction + reduction

                if not enemyReductions then
                    enemyReductions = {}
                    appliedReductions[enemy] = enemyReductions
                end

                enemyReductions[resistanceType] = true

                local cleanup = enemy:AddResistance(resistanceType, -reduction)
                local taskId = resistanceMaid:GiveTask(function()
                    local remainingReduction = (activeResistanceReductions[enemy] or 0) - reduction
                    if remainingReduction > 0 then
                        activeResistanceReductions[enemy] = remainingReduction
                    else
                        activeResistanceReductions[enemy] = nil
                    end

                    if cleanup then
                        cleanup()
                    end
                end)
                enemyReductions[resistanceType] = taskId
            end

            local function applyToEnemy(enemy)
                if not enemy or not next(enemy) then
                    return
                end
                if enemy:IsClone() then
                    return
                end

                for _, resistanceType in resistanceTypes do
                    applyResistanceReduction(enemy, resistanceType)
                end
                if watchedEnemies[enemy] then
                    return
                end

                watchedEnemies[enemy] = true
                resistanceMaid:Add(enemy.ResistanceAdded:Connect(function(resistanceType)
                    applyResistanceReduction(enemy, resistanceType)
                end))
                resistanceMaid:Add(enemy.ResistanceRemoved:Connect(function(resistanceType)
                    if not table.find(resistanceTypes, resistanceType) then
                        return
                    end
                    if enemy:GetResistance(resistanceType) > 0 then
                        return
                    end

                    clearResistanceReduction(enemy, resistanceType)
                end))
                resistanceMaid:Add(enemy.Destroyed:Once(function()
                    for _, resistanceType in resistanceTypes do
                        clearResistanceReduction(enemy, resistanceType)
                    end
                    watchedEnemies[enemy] = nil
                end))
            end

            for _, enemy in gameClass.Enemies do
                applyToEnemy(enemy)
            end

            resistanceMaid:Add(gameClass.EnemyAdded:Connect(applyToEnemy))
            resistanceMaid:Add(function()
                table.clear(appliedReductions)
                table.clear(watchedEnemies)
            end)
        end

        bindResistances(selectedUnit)
    end

    placedConnection = gamePlayer.UnitPlaced:Connect(placeSkullKnight)
    maid:Add(placedConnection)
end
