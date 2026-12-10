local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local ProfileBanners = Assets:WaitForChild("ProfileBanners")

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
for _, child in ProfileBanners:GetChildren() do
    loadChild(child)
end
ProfileBanners.ChildAdded:Connect(loadChild)

return output
