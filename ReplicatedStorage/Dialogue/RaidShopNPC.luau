return {
    Dialogue = function()
        local list = {
            "You made it back from the raid? Good. Spend your rewards carefully before heading out again.",
            "Raid rewards aren’t handed out lightly. Show me what you earned, and I’ll show you what you can claim.",
            "Don’t get reckless just because you survived one raid. Prepare properly before the next one.",
            "You’ve earned some supplies. Take what you need, but don’t waste anything.",
            "Raids are dangerous, so make sure you’re fully prepared. Want to see what’s available?",
            "Good work out there. I have useful items ready for anyone strong enough to earn them.",
            "You’re taking raids seriously, right? Then you’ll want to spend your rewards wisely.",
            "I’ll help you prepare, but the next raid is still on you. Take a look at the shop."
        }
        return list[math.random(#list)]
    end,

    Choices = {
        {
            Choice = "Raid Shop",
            Actions = {
                {
                    Action = "ViewShop",
                    Arguments = { { DataKey = "RaidShop" }, true }
                }
            }
        },
        {
            Choice = "Boss Rush Shop",
            Actions = {
                {
                    Action = "ViewShop",
                    Arguments = { { DataKey = "BossRushShop" }, true }
                }
            }
        }
    }
}
