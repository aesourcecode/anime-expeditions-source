return {
    Dialogue = function()
        local dialogue = {
            "The tide is rising, and treasure waits beneath the waves. Cast your line, build your defenses, and face the siege head-on!",
            "A true adventurer never fears the sea. Fish up what you can, strengthen your team, and prepare for the next wave.",
            "The ocean offers both fortune and danger. Are you ready to see what the tide brings?",
            "Enemies are closing in from both sides, but every great journey begins with a bold step. Shall we enter the siege?",
            "The deeper you go, the greater the rewards. Keep fishing, keep fighting, and make the sea remember your name!",
            "The waves won’t wait for anyone. Gather your catches, raise your rank, and stand strong against the horde.",
            "Some treasures are caught by line, others are earned in battle. Ready to brave the Tidal Siege?",
            "The sea is calling, my friend. Fish, defend, and push as far as your courage takes you.",
            "A storm of enemies approaches, but fortune favors those who sail forward. Shall we begin?",
            "Every catch could change your fate. Cast your line and prepare for battle!"
        }
        return dialogue[math.random(1, #dialogue)]
    end,

    Choices = {
        {
            Choice = "View Event",
            Actions = {
                {
                    Action = "ViewEvent",
                    Arguments = { "Summer2026Event" }
                }
            }
        }
    }
}
