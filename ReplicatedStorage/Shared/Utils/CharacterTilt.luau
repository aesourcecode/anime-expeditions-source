local MAXIMUM_DEGREES = 6

local CharacterTilt = {}
CharacterTilt.__index = CharacterTilt

function CharacterTilt.new(Character: Model)
    local self = setmetatable({}, CharacterTilt)

    self.Character = Character
    self.Humanoid = Character:WaitForChild("Humanoid")
    self.HRP = Character:WaitForChild("HumanoidRootPart")
    self.Waist = Character:WaitForChild("UpperTorso"):WaitForChild("Waist")
    self.Root = Character:WaitForChild("LowerTorso"):WaitForChild("Root")
    self.WaistC0 = self.Waist.C0
    self.RootC0 = self.Root.C0

    return self
end

function CharacterTilt:Update(dt)
    local position = (self.HRP.CFrame * CFrame.new(0, -2, 0)).Position
    local normal = Vector3.new()
    local cross = Vector3.new(0, 1, 0):Cross(normal)
    local angle = math.asin(cross.Magnitude)

    local desiredCF = CFrame.new(position)
        * CFrame.fromAxisAngle(cross.Magnitude == 0 and Vector3.new(1, 0, 0) or cross.Unit, angle)
        * CFrame.new(Vector3.new(), self.Humanoid.MoveDirection)
    local turnThing = desiredCF.LookVector:Dot(self.HRP.CFrame.rightVector)
    local turnVal = 0.125 * self.HRP.Velocity.Magnitude
    if math.abs(turnThing) > 0.5 then
        local deg = math.rad(math.clamp(math.deg(turnThing * -turnVal), -MAXIMUM_DEGREES, MAXIMUM_DEGREES))
        self.Root.C0 = self.Root.C0:Lerp(self.RootC0 * CFrame.Angles(0, 0, deg), 0.0125)
        self.Waist.C0 = self.Waist.C0:Lerp(self.WaistC0 * CFrame.Angles(0, 0, deg), 0.0125)
    else
        self.Root.C0 = self.Root.C0:Lerp(self.RootC0, 0.125)
        self.Waist.C0 = self.Waist.C0:Lerp(self.WaistC0, 0.125)
    end
end

return CharacterTilt
