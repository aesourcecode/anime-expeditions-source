local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GamePayments =
    require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("GamePayments"))
return function(registry)
    local output = {}
    for paymentName, _ in GamePayments do
        table.insert(output, paymentName)
    end
    registry:RegisterType("gamePayment", registry.Cmdr.Util.MakeEnumType("gamePayment", output))
end
