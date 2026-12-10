local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Payloads = Assets:WaitForChild("Payloads")

local output = {}

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        local success, result = pcall(require, child)
        if success and result then
            result.Object = child
            output[child.Name] = result
        end
    else
        output[child.Name] = child
    end
end
for _, child in Payloads:GetChildren() do
    loadChild(child)
end
Payloads.ChildAdded:Connect(loadChild)

return output
