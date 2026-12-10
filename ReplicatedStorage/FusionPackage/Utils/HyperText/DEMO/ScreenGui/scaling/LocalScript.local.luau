local HyperText = require("../../..")
local TweenService = game:GetService("TweenService")

local container = script.Parent:WaitForChild("Container")
local uiScale = script.Parent:WaitForChild("UIScale")

local markup = HyperText.newMarkup()
markup.font = "rbxasset://fonts/families/JosefinSans.json"
markup.weight = Enum.FontWeight.Bold
markup.yalign = Enum.VerticalAlignment.Center
markup.xalign = Enum.HorizontalAlignment.Center
markup.anim = "slide"
markup.interval = 0.015
markup.shiny = true

local attrs = HyperText.newAttributes()
attrs.slide.dir = "down"

local obj = HyperText.new(container, markup, attrs)

local demoText = "This RichText module provides full support for containers that dynamically change size!"

task.wait(3)

uiScale.Scale = 0.75

while true do
    for i = 0, 1 do
        -- updating the size proportionally with the container's size
        markup.size = container.AbsoluteSize.Y / 2.5
        obj:UpdateDefaultMarkup(markup)

        -- render text
        obj:Render(demoText)

        local tween =
            TweenService:Create(uiScale, TweenInfo.new(4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
                Scale = (i == 0 and 1.5 or 0.75)
            })
        tween:Play()
        tween.Completed:Wait()
    end
end
