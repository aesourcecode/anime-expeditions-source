local functions = {}

for i, v in script:GetChildren() do
    if v:IsA("ModuleScript") then
        local callback = require(v)
        functions[v.Name] = typeof(callback) ~= "table" and { callback } or callback
    end
end

return functions
