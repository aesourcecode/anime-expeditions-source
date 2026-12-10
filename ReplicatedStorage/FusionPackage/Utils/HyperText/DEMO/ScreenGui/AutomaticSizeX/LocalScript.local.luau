local HyperText = require("../../..")

local container = script.Parent

local markup = HyperText.newMarkup()
markup.font = "rbxasset://fonts/families/JosefinSans.json"
markup.weight = Enum.FontWeight.Bold
markup.size = container.AbsoluteSize.Y
markup.interval = 0.02
markup.anim = "transparent"

-- required to get automatic size for the x axis on the container to work
markup.sizeConstraint = Enum.SizeConstraint.RelativeYY
markup.scaleDimension = "Y"

local attrs = HyperText.newAttributes()
attrs.anim.dur = 0.125

local demoText = "This text renders inside a container with AutomaticSize set to X!"

local obj = HyperText.new(container, markup, attrs)

while true do
    obj:Clear()
    obj:Render(demoText, true, false)

    task.wait(5)
end
