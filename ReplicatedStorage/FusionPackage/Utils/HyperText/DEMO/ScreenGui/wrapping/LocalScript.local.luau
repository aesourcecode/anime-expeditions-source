local HyperText = require("../../..")

local container = script.Parent:WaitForChild("Container")

local markup = HyperText.newMarkup()
markup.font = "rbxasset://fonts/families/JosefinSans.json"
markup.weight = Enum.FontWeight.Bold
markup.size = container.AbsoluteSize.X / 12.5
markup.interval = 0.02
markup.anim = "transparent"

local attrs = HyperText.newAttributes()
attrs.anim.dur = 0.125

local demoText = "When you render text that should wrap inside its container,"
    .. " and a word doesn't fit on a line, it won't split the word."
    .. " Unless it's a really looooooooooooooooooooooooooooooooooo<color=red>ooooooooooooooooooooooooo</color><color=blue>hi oooooooooooo</color>oooooooooooooooooooooo"
    .. "oooooooong word which takes up a majority of the line."

local obj = HyperText.new(container, markup, attrs)
obj:Render(demoText)
