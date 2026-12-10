local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)

local dialogue = function()
    local list

    if Information.GuildDisabled then
        list = {
            "Guilds are currently disabled while we fix an issue. Sorry for the inconvenience!"
        }
    elseif Nodes.IS_IN_GUILD:InvokeSelf() then
        list = {
            "Your companions are waiting. Shall we see how your Guild is doing?",
            "A hero should never forget the people walking beside them. Ready to check in with your Guild?",
            "Every Guild leaves behind a story. Let’s see what chapter yours is on.",
            "The bonds you’ve made are worth looking after. Shall we visit your Guild?",
            "Your allies may need you. Let’s see what your Guild is up to.",
            "A Guild grows stronger when its members stand together. Ready to return to yours?",
            "Even heroes need to look back at the party they’ve built. Shall we see your Guild?",
            "Your Guild’s journey is still being written. Let’s see where it leads next."
        }
    else
        list = {
            "Every great party begins with a first step. Shall we find where yours begins?",
            "You’re traveling alone for now, but that can change. Want to look at your invitations?",
            "A hero’s name carries farther when others stand beside them. Shall we find you a Guild?",
            "There may already be people hoping you’ll join them. Would you like to see who’s reached out?",
            "If no Guild has called to you yet, perhaps it’s time to create one worth remembering.",
            "Companions can turn a long journey into a treasured memory. Shall we find some?",
            "You have the chance to join others, or start something of your own. Ready to begin?",
            "A Guild is more than a banner. It’s the people who choose to walk forward together."
        }
    end
    return list[math.random(#list)]
end

local function getChoices()
    if Information.GuildDisabled then
        return {}
    end

    return {
        {
            Choice = "Yes!",
            Actions = {
                {
                    Action = "ToggleMenu",
                    Arguments = { "Guild" }
                }
            }
        }
    }
end

return {
    Dialogue = dialogue,
    Choices = getChoices()
}
