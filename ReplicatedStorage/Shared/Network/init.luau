--[[

Network

Returns the completed canonical network aggregate. Registry is supplied by the public
composition root rather than imported by Bootstrap.

--]]

script:WaitForChild("Bootstrap")
const Bootstrap = require("@self/Bootstrap")

return Bootstrap.load(function()
    script:WaitForChild("Registry")
    return require("@self/Registry")
end)
