local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Access = require(ReplicatedStorage.FirstMatchGuidePlaytest.Access)
local Service = require(script.Parent.Service)

Service.Init()

-- The production guide does not depend on the disposable Studio demo.
local demo
if Access.IsEnabled() then
    demo = require(script.Parent.PlaytestDemo)
    demo.Init()
end

script.Destroying:Connect(function()
    Service.Destroy()
    if demo then
        demo.Destroy()
    end
end)
