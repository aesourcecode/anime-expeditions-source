local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

return function(toWhitelist: { string })
    return Nodes.WHITELIST_INPUT_BINDINGS:InvokeSelf(toWhitelist)
end
