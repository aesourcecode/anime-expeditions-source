local AnimatedMount = require(script.Parent.Parent.SetupAnimatedMount)
local FlightMovement = require(script.Parent.Parent.FlightMovement)

local CthulhuMount = {}
CthulhuMount.__index = CthulhuMount
setmetatable(CthulhuMount, AnimatedMount)

function CthulhuMount.new(mountName: string, mountId: string, mountData: {}, params: {})
    local self = setmetatable(AnimatedMount.new(mountName, mountId, mountData, params), CthulhuMount)
    return self
end

function CthulhuMount.ApplyLocalEffects(self)
    AnimatedMount.ApplyLocalEffects(self)
    if not self.Active or not self.Humanoid then
        return
    end

    local character = self.Humanoid.Parent
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    FlightMovement.Setup(self.EquipMaid, self.Humanoid, root, self.MountInfo)
end

return CthulhuMount
