local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Titles = Assets:WaitForChild("Titles")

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
for _, child in Titles:GetChildren() do
    loadChild(child)
end
Titles.ChildAdded:Connect(loadChild)

return output
