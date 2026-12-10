local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Mounts = Assets:WaitForChild("Mounts")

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
for _, child in Mounts:GetChildren() do
    loadChild(child)
end
Mounts.ChildAdded:Connect(loadChild)

return output
