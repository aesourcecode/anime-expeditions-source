return {
    Dialogue = function()
        local dialogue = {
            "The Soul Furnace hungers. Hold back the waves and feed it every soul you can.",
            "Souls burn bright tonight. Collect enough and the forge will reward you.",
            "Candy Corn for the brave, nightmares for the rest. Ready to face the furnace?",
            "Every soul you gather stokes the flames. How long can you keep it burning?"
        }
        return dialogue[math.random(1, #dialogue)]
    end,

    Choices = {
        {
            Choice = "View Event",
            Actions = {
                {
                    Action = "ViewEvent",
                    Arguments = { "HalloweenEvent" }
                }
            }
        }
    }
}
