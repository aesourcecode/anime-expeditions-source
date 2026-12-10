local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Accessories = Assets:WaitForChild("Accessories")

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
for _, child in Accessories:GetChildren() do
    loadChild(child)
end
Accessories.ChildAdded:Connect(loadChild)

return output
