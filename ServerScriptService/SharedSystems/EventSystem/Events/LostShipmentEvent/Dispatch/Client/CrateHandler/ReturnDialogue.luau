local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
return {
    Dialogue = "Ah, you found it! Let me take that off your hands.",
    Choices = {
        {
            Choice = "Here you go!",
            Actions = {
                function()
                    local requestSignal = Nodes.LOST_SHIPMENT_RETURN_CRATE:Request()
                    requestSignal:Timeout(5)
                    requestSignal:Wait()
                end
            }
        }
    }
}
