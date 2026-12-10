local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)

return {
    Dialogue = function()
        Actions.AttemptPromptEventNotification()

        local list = {
            "Want to stay up to date with new updates, or redeem a code?",
            "Looking for rewards? I can help you enable notifications or redeem a code.",
            "Need something? You can turn on notifications or redeem a code for rewards."
        }
        return list[math.random(#list)]
    end,

    Choices = {
        {
            Choice = "Redeem Codes",
            Actions = {
                {
                    Action = "ToggleMenu",
                    Arguments = { "Codes" }
                }
            }
        },

        {
            Choice = "Notifications",
            Actions = {
                {
                    Action = "PromptEventNotification",
                    Arguments = {}
                }
            }
        }
    }
}
