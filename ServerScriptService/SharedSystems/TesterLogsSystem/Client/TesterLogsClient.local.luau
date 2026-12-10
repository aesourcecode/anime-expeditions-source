local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local tag = "[TesterLogsClient]"

local function getTime()
    return os.date("%H:%M:%S")
end

local logCounter = 0

local function log(message: string, trace: string)
    logCounter += 1

    local logId = tostring(logCounter)
    warn(("%s ID:%s Message: %s"):format(tag, logId, tostring(message)))
    warn(("%s ID:%s Trace: %s"):format(tag, logId, tostring(trace)))
end

Nodes.LOG_SCRIPT_ERROR:Connect(log)
