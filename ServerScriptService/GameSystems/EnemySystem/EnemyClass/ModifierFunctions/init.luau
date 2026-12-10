local functions = {}

for i, v in script:GetChildren() do
    if v:IsA("ModuleScript") then
        functions[v.Name] = require(v)
    end
end

return functions
