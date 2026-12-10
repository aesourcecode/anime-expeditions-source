return {
    Dialogue = function()
        local dialogue = {
            "Hey! The fish are biting all over the place. Cast your line and see what you can reel in!",
            "I found some awesome fishing spots! Every catch is worth something, so let’s get started!",
            "Whoa, that one looks huge! Catch fish, check their size and quality, and earn some Sand Dollars!",
            "Fishing’s kinda like training. The more you do it, the better your catches get!",
            "Ready to fish? Every catch is different, so you never know what you’ll pull up!",
            "Nice timing! The water’s full of fish, and each one can turn into Sand Dollars.",
            "Come on, let’s cast a line! Big fish, rare fish, shiny-looking fish... I wanna catch them all!",
            "The stronger the catch, the better the reward. Let’s see what kind of fish you can reel in!",
            "I’ve been waiting for someone to fish with! Find a good spot, cast your line, and let’s go!",
            "Every fish has its own type, weight, and quality. Sounds exciting, right? Let’s see what you catch!"
        }
        return dialogue[math.random(1, #dialogue)]
    end,

    Choices = {
        {
            Choice = "View Event",
            Actions = {
                {
                    Action = "ViewEvent",
                    Arguments = { "SummerFishingEvent" }
                }
            }
        }
    }
}
