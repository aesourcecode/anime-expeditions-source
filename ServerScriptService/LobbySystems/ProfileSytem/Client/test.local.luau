local nodes = require(game.ReplicatedStorage.Nodes)
local uis = game:GetService("UserInputService")

uis.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.F then
        local signalRequest = nodes.FETCH_PROFILE:Request("Cadaful")
        signalRequest:Timeout(5)
        warn(signalRequest:Wait())
    end
end)
