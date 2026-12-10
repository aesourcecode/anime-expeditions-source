local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local Nodes = require(ReplicatedStorage.Nodes)
local Utils = require(Shared:WaitForChild("Utils"))

local TIME_BETWEEN_JUMPS = 0.2
local JUMP_POWER = 60
local DOUBLE_JUMP_POWER = JUMP_POWER * 3.5

return function(Config)
    local humanoid = Config.Character:WaitForChild("Humanoid")

    local DoubleJumpAnimation = Instance.new("Animation")
    local DoubleJumpAnimTrack
    Config.Maid.DoubleJumpAnimation = DoubleJumpAnimation

    local CanDoubleJump = false
    local JumpStarted = false
    local HasDoubleJumped = false
    local LastLanded = 0
    local FreefallStart = 0

    Config.Maid.StateChanged = humanoid.StateChanged:Connect(function(old, new)
        if new == Enum.HumanoidStateType.Freefall then
            FreefallStart = tick()
        end
        if new == Enum.HumanoidStateType.Landed then
            if old == Enum.HumanoidStateType.Freefall then
                -- play land animation no matter what if you fall from high height, or
                -- play if you land but on a cooldown
                if
                    (tick() - FreefallStart) > 1
                    or ((tick() - LastLanded) > 1 and humanoid.MoveDirection.Magnitude <= 0)
                then
                    Config.Animations["DoubleJumpLand"]:Play()
                end
            end

            CanDoubleJump = false
            HasDoubleJumped = false
            JumpStarted = false
            LastLanded = tick()
        end
    end)

    Config.Maid.JumpRequest = UserInputService.JumpRequest:Connect(function()
        if
            not Config.Character
            or not Config.Character.Parent
            or not humanoid
            or humanoid:GetState() == Enum.HumanoidStateType.Dead
            or not Config.Character.PrimaryPart
        then
            return
        end

        if Config.Character and Config.Character:GetAttribute("Dashing") then
            return
        end

        local isRidingMount = Nodes.IS_RIDING_MOUNT:InvokeSelf()
        if isRidingMount == true then
            return
        end

        JumpStarted = true
        if
            CanDoubleJump
            and not HasDoubleJumped
            and not Config.Player:GetAttribute("DisableDoubleJump")
            and not Config.Player:GetAttribute("IsDashing")
        then
            HasDoubleJumped = true
            humanoid.JumpHeight = DOUBLE_JUMP_POWER
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)

            local playerJumpAnimationId = Config.Player:GetAttribute("DoubleJumpAnimation")
                or Config.AnimationFolder.DoubleJump.AnimationId
            if DoubleJumpAnimation.AnimationId ~= playerJumpAnimationId then
                DoubleJumpAnimation.AnimationId = playerJumpAnimationId
                DoubleJumpAnimTrack = humanoid:LoadAnimation(DoubleJumpAnimation)
                Config.Maid.DoubleJumpAnimTrack = DoubleJumpAnimTrack
            end
            if DoubleJumpAnimTrack then
                DoubleJumpAnimTrack:Play()
            end

            Utils.Effects:PlaySoundEffectInPosition("DoubleJump", humanoid.RootPart.Position)

            task.wait()
            humanoid.JumpHeight = JUMP_POWER
        end

        if not CanDoubleJump then
            task.wait(TIME_BETWEEN_JUMPS)
            CanDoubleJump = true
        end
    end)
end
