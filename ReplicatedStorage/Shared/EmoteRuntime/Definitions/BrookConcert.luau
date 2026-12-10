local Types = require(script.Parent.Parent.Types)
local ConcertRig = require(script.Parent.Parent.ConcertRig)

local LOOP_DURATION = 1.7

local function attachAnimatedProp(context: Types.Context, actor: Model, role: number)
    local arm = actor:FindFirstChild("Right Arm")
    assert(arm and arm:IsA("BasePart"), "Concert requires an R6 right arm")
    local prop = context:Clone(context:Model("Props/Player" .. role))
    prop:SetAttribute("EmotePresentation", true)
    prop:ScaleTo(prop:GetScale() * context.Character:GetScale())
    local handle = prop.PrimaryPart
    assert(handle, "Concert instrument is missing its Handle")
    local template = context:Asset("Joints/Player" .. role)
    assert(template:IsA("Motor6D"), "Concert instrument is missing its joint")
    local joint = template:Clone()
    joint.Name = template:GetAttribute("JointName") or "Handle"
    joint.Part0 = arm
    joint.Part1 = handle
    joint.C0 = context:Offset(template.C0)
    joint.C1 = context:Offset(template.C1)
    prop:PivotTo(arm.CFrame * joint.C0 * joint.C1:Inverse() * handle.PivotOffset)
    prop.Parent = actor
    joint.Parent = arm
    context:Add(joint)
end

local function prepareGuest(context: Types.Context)
    local actor = context.Character
    local template = context:Model("Companions/Player" .. context.Role)
    -- These clips were authored around the animator's posed R6 joint bases. Restore the
    -- avatar's own bases when it leaves the performance.
    for _, source in template.Torso:GetChildren() do
        if source:IsA("Motor6D") then
            local joint = actor.Torso:FindFirstChild(source.Name)
            assert(joint and joint:IsA("Motor6D"), "Concert requires matching R6 joints")
            local c0, c1 = joint.C0, joint.C1
            joint.C0 = context:Offset(source.C0)
            joint.C1 = context:Offset(source.C1)
            context:Add(function()
                if joint.Parent then
                    joint.C0 = c0
                    joint.C1 = c1
                end
            end)
        end
    end
    local sourceGrip = template["Left Arm"].ConcertInstrument
    local instrument = context:Clone(sourceGrip.Part1.Parent)
    assert(instrument:IsA("Model") and instrument.PrimaryPart, "Missing Concert instrument")
    instrument:SetAttribute("EmotePresentation", true)
    instrument:ScaleTo(instrument:GetScale() * actor:GetScale())
    local arm = actor["Left Arm"]
    local primary = instrument.PrimaryPart
    local grip = sourceGrip:Clone()
    grip.Part0 = arm
    grip.Part1 = primary
    grip.C0 = context:Offset(sourceGrip.C0)
    grip.C1 = context:Offset(sourceGrip.C1)
    instrument:PivotTo(arm.CFrame * grip.C0 * grip.C1:Inverse() * primary.PivotOffset)
    instrument.Parent = actor
    grip.Parent = arm
    context:Add(grip)
end

local Emote: Types.Definition = {
    Information = {
        Grounded = true,
        MovementCancel = true,
        IgnoreFollowers = true,
        MultiplePlayersRequired = 4,
        IndividualExit = true,
        GhostCompanions = true
    },
    Play = function(context: Types.Context)
        if
            not ConcertRig.Wait(context.Character, function()
                return context:IsAlive()
            end, context.ExtraData.ConcertSession == true)
        then
            return
        end
        -- Keep input enabled for MovementCancel; freezing holds the formation in place.
        if not context.ExtraData.ConcertSession then
            context:Freeze()
        end

        -- Inventory previews still show the full band. Live sessions own each slot
        -- independently.
        local actors = {}
        if context.ExtraData.ConcertSession then
            actors[context.Role] = context.Character
            if context.Role > 1 and not context.Character:GetAttribute("ConcertGhost") then
                prepareGuest(context)
            end
        else
            actors[1] = context.Character
        end
        for role = 2, if context.ExtraData.ConcertSession then 1 else 4 do
            local offset = context:Asset("Formation/Player" .. role)
            assert(offset:IsA("CFrameValue"), "Concert is missing a formation offset")
            local companion = context:Clone(context:Model("Companions/Player" .. role))
            companion.Name = "ConcertCompanion" .. role
            context:Attach(companion, context.Root, offset.Value, true)
            actors[role] = companion
        end

        local tracks: { AnimationTrack } = {}
        for role, actor in actors do
            if
                not ConcertRig.Wait(actor, function()
                    return context:IsAlive()
                end, context.ExtraData.ConcertSession == true)
            then
                return
            end
            attachAnimatedProp(context, actor, role)
            table.insert(
                tracks,
                context:PlayAnimation(actor, context:Animation("Animations/Player" .. role), {
                    Looped = true,
                    LoadOnly = true
                })
            )
        end
        context:PlayTogether(tracks)
        if not context:IsAlive() then
            return
        end

        local startTime = context.ExtraData.StartTime or context:GetTime()
        for _, track in tracks do
            track:AdjustSpeed(track.Length / LOOP_DURATION)
            track.TimePosition = ((context:GetTime() - startTime) % LOOP_DURATION) / LOOP_DURATION * track.Length
        end
        -- Only the host owns the music; guests and ghosts never start another copy.
        if context.Role == 1 then
            local sound = context:PlaySound(context:Sound("Sounds/Sound"), true)
            if sound then
                local function synchronizeSound()
                    if context:IsAlive() and sound.Parent and sound.TimeLength > 0 then
                        sound.TimePosition = math.max(0, context:GetTime() - startTime) % sound.TimeLength
                    end
                end
                context:Connect(sound.Loaded, synchronizeSound)
                synchronizeSound()
            end
        end
        context:Spawn(function()
            while context:IsAlive() do
                task.wait(0.5)
                if context:IsAlive() then
                    local phase = ((context:GetTime() - startTime) % LOOP_DURATION) / LOOP_DURATION
                    for _, track in tracks do
                        track.TimePosition = phase * track.Length
                    end
                end
            end
        end)
    end
}

return Emote
