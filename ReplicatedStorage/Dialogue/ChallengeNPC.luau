return {
    Dialogue = function()
        local list = {
            "Hey, you look strong! Wanna jump into a Challenge and see how far you can go?",
            "I can feel some tough enemies waiting in there. Sounds exciting, right?",
            "Challenges are the best way to get stronger. Ready to give this one a shot?",
            "Don’t worry if it looks tough. Just push past your limits and keep fighting!",
            "This Challenge might be dangerous, but that’s what makes it fun. Ready to go?",
            "I’ve been waiting for a good fight. How about we take on this Challenge?",
            "You’ll never know how strong you are unless you test yourself. Wanna enter?",
            "Alright, let’s see what you’ve got! Ready to start the Challenge?"
        }
        return list[math.random(#list)]
    end,

    Choices = {
        {
            Choice = "View Challenges",
            Actions = {
                {
                    Action = "ViewGamemode",
                    Arguments = { "Challenge" }
                }
            }
        }
    }
}
