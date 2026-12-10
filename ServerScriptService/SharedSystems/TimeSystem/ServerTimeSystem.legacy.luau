local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Dir = ReplicatedStorage.SyncedTime

local function UpdateTime()
    Dir.ServerTime.Value = os.time()
    Dir.ServerDayOfWeek.Value = os.date("*t").wday
end

while true do
    UpdateTime()
    task.wait(0.1)
end
