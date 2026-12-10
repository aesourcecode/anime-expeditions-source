return {
    Dialogue = function()
        local dialogue = {
            "If you’re new here, then don’t waste this chance. There are tasks prepared to sharpen your skills.",
            "Every beginner needs discipline. Complete these trials, and you’ll grow stronger faster.",
            "You still have much to learn. Start with these quests, and prove you can follow through.",
            "These beginner assignments will guide your first steps. Take them seriously.",
            "Strength is built through steady effort. Shall we review the tasks prepared for you?",
            "If you intend to survive harder battles, begin with the basics. Your quests are ready.",
            "Don’t rush ahead blindly. Complete these steps first, then face what comes next.",
            "A proper foundation matters more than pride. Let’s see what tasks are waiting for you."
        }
        return dialogue[math.random(1, #dialogue)]
    end,

    Choices = {
        {
            Choice = "View Event",
            Actions = {
                {
                    Action = "ViewEvent",
                    Arguments = { "NewPlayerEvent" }
                }
            }
        }
    }
}
