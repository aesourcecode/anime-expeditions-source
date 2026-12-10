local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(inputName: string)
    return Nodes.GET_INPUT_STATE:InvokeSelf(inputName)
end
