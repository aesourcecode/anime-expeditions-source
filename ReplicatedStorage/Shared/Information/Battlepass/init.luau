local Config = require(script.Parent.Config)

local Battlepass = {}

-- Select once per server/session; existing season progress is kept under its own key.
Battlepass.CurrentSeason = if (tonumber(Config.Values.Update) or 0) >= 4 then "Season3" else "Season2"
Battlepass.DefaultExpPerLevel = 2000
Battlepass.Battlepasses = {}

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        local success, result = pcall(require, child)
        if success and result then
            result.Object = child
            Battlepass.Battlepasses[child.Name] = result
        else
            warn(result)
        end
    else
        Battlepass.Battlepasses[child.Name] = child
    end
end
for _, child in script:GetChildren() do
    loadChild(child)
end
script.ChildAdded:Connect(loadChild)

return Battlepass
