return {
    Dialogue = function()
        local list = {
            "Hehe… winners get prizes, and losers get forgotten. Want to see what your Crowns can buy?",
            "You did pretty well out there. I guess that means you deserve a reward… maybe.",
            "Tournament prizes are waiting, but don’t touch anything unless you can pay for it.",
            "You brought Crowns? Good. Pick something nice before I get bored.",
            "Strong players get special toys. Want to see what I saved for you?",
            "Hmm… you survived the tournament? Fine, I’ll let you look at the prizes.",
            "Don’t stare too long. The best rewards disappear fast around here.",
            "Welcome to my little prize shop. Spend your Crowns wisely, okay?"
        }
        return list[math.random(#list)]
    end,

    Choices = {
        {
            Choice = "View Shop",
            Actions = {
                {
                    Action = "ViewShop",
                    Arguments = { { DataKey = "TournamentShop", ShopKey = "TournamentShop" }, true }
                }
            }
        }
    }
}
