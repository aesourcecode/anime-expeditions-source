return {
    Dialogue = function()
        local dialogue = {
            "Whoa, this place is huge! There’s so much to build, collect, and explore. Come on, I’ll show you around!",
            "You’re new here, right? Perfect! Let’s check out this Expedition place together.",
            "Every good adventure needs a strong base. Let’s start by seeing what this place can do!",
            "Gold, gear, training, quests... there’s a lot here! Let’s go figure it out step by step.",
            "This is where your crew gets stronger between battles. Come on, let’s take a look around!",
            "If we’re going on an Expedition, we’ll need supplies, upgrades, and a good plan. Follow me!",
            "Looks like there’s a bunch of stuff to do here. Let’s start with the basics!",
            "Building things, finding treasure, training allies... this place sounds awesome!",
            "A strong crew needs more than just fighting. Let’s learn how everything here works.",
            "Adventure starts here! Let’s explore this place and see what we can use."
        }
        return dialogue[math.random(1, #dialogue)]
    end,

    Choices = {
        {
            Choice = "View Quests",
            Actions = {
                {
                    Action = "ViewSingleEvent",
                    Arguments = { "ExpeditionGuideEvent" }
                }
            }
        }
    }
}
