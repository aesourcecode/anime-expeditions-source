local HyperText = require("../../..")

local container = script.Parent:WaitForChild("Container")

local markup = HyperText.newMarkup()
markup.font = "rbxasset://fonts/families/JosefinSans.json"
markup.weight = Enum.FontWeight.Bold
markup.size = 25
markup.interval = 0.02
markup.anim = "transparent"

-- required to get automatic size for the y axis on the container to work
markup.sizeConstraint = Enum.SizeConstraint.RelativeXX
markup.scaleDimension = "X"

local attrs = HyperText.newAttributes()
attrs.anim.dur = 0.125

local demoText =
    "This module allows for containers to have AutomaticSize set to either X or Y by using the sizeConstraint and scaleDimension markup!"

local obj = HyperText.new(container, markup, attrs)

while true do
    obj:Clear()
    obj:Render(demoText, true)

    task.wait(5)
end
