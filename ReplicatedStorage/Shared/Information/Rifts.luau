local RunService = game:GetService("RunService")

local _isClient = RunService:IsClient()

local Rifts = {}
Rifts.List = {} :: { [string]: {} }

-- Lobby destinations for obtainment links; these do not enter a rift.
Rifts.ObtainmentGamemodes = {
    KaijuEventRift = "KaijuEvent"
}

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        local success, result = pcall(require, child)
        if success and result then
            result.Object = child
            Rifts.List[child.Name] = result
        else
            warn(child.Name, result)
        end
    else
        Rifts.List[child.Name] = child
    end
end
for _, child in script:GetChildren() do
    loadChild(child)
end
script.ChildAdded:Connect(loadChild)

return Rifts
