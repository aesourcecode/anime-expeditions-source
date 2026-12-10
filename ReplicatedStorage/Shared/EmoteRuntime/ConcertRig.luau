-- Concert clips require a complete R6 skeleton before Animator binds their tracks.
local ConcertRig = {}
local PARTS = { "HumanoidRootPart", "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local JOINTS = {
    { "HumanoidRootPart", "RootJoint", "Torso" },
    { "Torso", "Neck", "Head" },
    { "Torso", "Right Shoulder", "Right Arm" },
    { "Torso", "Left Shoulder", "Left Arm" },
    { "Torso", "Right Hip", "Right Leg" },
    { "Torso", "Left Hip", "Left Leg" }
}

function ConcertRig.IsReady(model: Model, requireAnimator: boolean?): (boolean, string?)
    for _, name in PARTS do
        local part = model:FindFirstChild(name)
        if not part or not part:IsA("BasePart") then
            return false, name
        end
    end
    for _, description in JOINTS do
        local parent = model:FindFirstChild(description[1])
        local joint = parent and parent:FindFirstChild(description[2])
        if
            not joint
            or not joint:IsA("Motor6D")
            or joint.Part0 ~= parent
            or joint.Part1 ~= model:FindFirstChild(description[3])
        then
            return false, description[2]
        end
    end
    local controller = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
    if not controller or (requireAnimator ~= false and not controller:FindFirstChildOfClass("Animator")) then
        return false, "Animator"
    end
    return true
end

function ConcertRig.Wait(model: Model, isAlive: () -> boolean, requireAnimator: boolean?): boolean
    local deadline = os.clock() + 15
    while isAlive() and model.Parent do
        local ready, missing = ConcertRig.IsReady(model, requireAnimator)
        if ready then
            return true
        end
        assert(os.clock() < deadline, "Concert rig did not finish loading: " .. (missing or model.Name))
        task.wait()
    end
    return false
end

return ConcertRig
