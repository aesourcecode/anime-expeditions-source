local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Player = Players.LocalPlayer

return function(Config)
    local MOMENTUM_FACTOR = 0.009
    local MIN_MOMENTUM = 0
    local MAX_MOMENTUM = math.huge

    local humanoid = Config.Character:WaitForChild("Humanoid")
    local rootPart = Config.Character:WaitForChild("HumanoidRootPart")
    local joint = rootPart:WaitForChild("RootJoint")
    local C0 = joint.C0

    Config.Maid.Tilt = RunService.RenderStepped:Connect(function(delta)
        if
            not Config.Character
            or not Config.Character.PrimaryPart
            or not humanoid
            or not Config.Character.PrimaryPart:FindFirstChild("RootJoint")
        then
            return
        end

        if Config.Character:GetAttribute("Dashing") then
            return
        end

        local minFactor = Player:GetAttribute("Momentum_Lean_Factor") or MOMENTUM_FACTOR
        local direction = rootPart.CFrame:VectorToObjectSpace(humanoid.MoveDirection)
        local momentum = rootPart.CFrame:VectorToObjectSpace(rootPart.Velocity) * minFactor
        local sideMomentum = math.clamp(math.abs(momentum.X), MIN_MOMENTUM, MAX_MOMENTUM)
        local x = direction.X * sideMomentum

        local pitch = 0
        local maxPitch = Player:GetAttribute("PitchLean")
        if maxPitch then
            local forwardMomentum = math.clamp(math.abs(momentum.Z), MIN_MOMENTUM, MAX_MOMENTUM)
            pitch = math.clamp(direction.Z * forwardMomentum, -maxPitch, maxPitch)
        end

        local rollOverride = Player:GetAttribute("Momentum_Roll_Factor")
        local yaw = rollOverride or x

        local joint = Config.Character.PrimaryPart.RootJoint
        joint.C0 = joint.C0:Lerp(C0 * CFrame.Angles(-pitch, -yaw, 0), math.clamp(delta * 15, 0, 1))
    end)
end
