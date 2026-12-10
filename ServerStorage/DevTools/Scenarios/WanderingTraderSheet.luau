-- Read-only: reports whether Wandering Trader tuning came from the sheet, and any parser
-- warnings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tuning = require(ReplicatedStorage.Shared.Information.Events.WanderingTrader.Tuning) :: any

return function(H: any)
    local deadline = os.clock() + 90
    while Tuning.Source ~= "Sheet" and os.clock() < deadline do
        task.wait(1)
    end
    local warnings = {}
    for _, entry in H.GetLogs(0, "WanderingTrader sheet") do
        table.insert(warnings, entry.Message)
    end
    H.Check("tuning loaded from the sheet", Tuning.Source == "Sheet")
    H.Check("no parser warnings", #warnings == 0)
    H.Check("15 units", #Tuning.Units == 15)
    H.Check("20 items", #Tuning.Items == 20)
    H.Check("7 resources", #Tuning.Resources == 7)
    H.Check("no enabled cosmetics", #Tuning.Cosmetics == 0)
    return {
        Summary = H.Summary(),
        Source = Tuning.Source,
        Warnings = warnings,
        Config = Tuning.Config,
        FirstUnit = Tuning.Units[1]
    }
end
