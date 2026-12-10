local HyperText = require("../../..")

local container = script.Parent:WaitForChild("Container")

local markup = HyperText.newMarkup()
markup.font = "rbxasset://fonts/families/JosefinSans.json"
markup.weight = Enum.FontWeight.Bold
markup.size = container.AbsoluteSize.X / 5
markup.anim = "slide"
markup.yalign = Enum.VerticalAlignment.Center
markup.xalign = Enum.HorizontalAlignment.Center
markup.underline = true
markup.emitimg = 6319951708

task.wait(1)

local obj = HyperText.new(container, markup)
obj:Render("Hello  <IMG=6319951708 ASPECTRATIO=10>")
