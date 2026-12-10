local Maid = require("@packages/Maid")

-- Observe retained state and streamed instances without a polling task or timeout.
-- startRide returns a cleanup that owns only the controller it created.
return function(replica, startRide)
    local player = replica.Tags.Player
    if not player then
        return
    end
    local maid = Maid.new()
    local characterMaid = Maid.new()
    local candidateMaid = Maid.new()
    maid:GiveTasks(characterMaid, candidateMaid)
    local alive = true
    local character, candidate, activeModel, activeRide
    local releaseRide
    local revision = 0
    local pending

    local function stop()
        revision += 1
        activeModel, activeRide = nil, nil
        local release = releaseRide
        releaseRide = nil
        if release then
            release()
        end
    end

    local refresh
    local function schedule()
        if not alive or pending then
            return
        end
        pending = task.defer(function()
            pending = nil
            if alive then
                refresh()
            end
        end)
    end

    refresh = function()
        local ride = replica.Data.CosmeticRide
        local model = ride and character and character:FindFirstChild("Mount_" .. ride.Id)
        if model ~= candidate then
            candidateMaid:DoCleaning()
            candidate = model
            if model then
                candidateMaid:GiveTask(model:GetAttributeChangedSignal("RideStartTime"):Connect(schedule))
                candidateMaid:GiveTask(model:GetPropertyChangedSignal("PrimaryPart"):Connect(schedule))
            end
        end
        if activeRide ~= ride or activeModel ~= model then
            stop()
        end
        if not ride or not model or not player.Parent or player.Character ~= character then
            return
        end
        if activeRide == ride and activeModel == model then
            return
        end
        -- The old and replacement models may temporarily share a name in replication.
        if model:GetAttribute("RideStartTime") ~= ride.Parameters.StartTime then
            return
        end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local animations = model:FindFirstChild("Animations")
        if not humanoid or humanoid.Health <= 0 or not model.PrimaryPart or not animations then
            return
        end
        for _, name in { "Idle", "Walk", "Run", "PlayerIdle", "PlayerWalk", "PlayerRun" } do
            if not animations:FindFirstChild(name) then
                return
            end
        end
        activeRide, activeModel = ride, model
        local token = revision
        local release = startRide(player, ride, model)
        if not alive or token ~= revision then
            if release then
                release()
            end
        else
            releaseRide = release
        end
    end

    local function bindCharacter()
        stop()
        characterMaid:DoCleaning()
        candidateMaid:DoCleaning()
        candidate = nil
        character = player.Character
        if character then
            characterMaid:GiveTask(character.DescendantAdded:Connect(schedule))
            characterMaid:GiveTask(character.ChildAdded:Connect(schedule))
            characterMaid:GiveTask(character.ChildRemoved:Connect(schedule))
        end
        schedule()
    end

    maid:GiveTask(replica:OnChange(function(_, path)
        if path[1] == "CosmeticRide" then
            schedule()
        end
    end))
    maid:GiveTask(player.CharacterAdded:Connect(bindCharacter))
    replica.Maid:Add(function()
        alive = false
        if pending then
            pcall(task.cancel, pending)
            pending = nil
        end
        stop()
        maid:Destroy()
    end)
    bindCharacter()
end
