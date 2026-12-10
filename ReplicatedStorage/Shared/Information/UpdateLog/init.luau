local UpdateLog = {}

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        if not UpdateLog[child.Name] then
            local data = require(child)
            UpdateLog[tonumber(child.Name)] = data
        end
    end
end
for _, child in script:GetChildren() do
    loadChild(child)
end
script.ChildAdded:Connect(loadChild)

return UpdateLog
