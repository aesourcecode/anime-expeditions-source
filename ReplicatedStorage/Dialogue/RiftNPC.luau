return {
    Dialogue = function()
        local list = {
            "Oh, you're back from the Rifts? Must've been tiring. Wanna see what I've got?",
            "Those Rifts seem like a lot of trouble... At least the rewards are worth something. Take a look.",
            "Hmm? Looking for something? I've got a few things from the Rifts you might like.",
            "Fighting through Rifts all day sounds exhausting. Why not take a break and see what I've got?",
            "More Rifts keep appearing... What a pain. Anyway, wanna take a look at my goods?",
            "You're pretty serious about those Rifts, huh? Guess I can show you what I've collected.",
            "All that fighting just for some treasure... Well, I guess everyone needs something to keep them going.",
            "I'd rather be sleeping, but someone's gotta handle these things. See anything you like?",
            "Surviving those Rifts isn't easy. Might as well spend what you've earned.",
            "Ah, it's you again. Come to trade? Just don't make me get up..."
        }
        return list[math.random(#list)]
    end,

    Choices = {
        {
            Choice = "Rift Shop",
            Actions = {
                {
                    Action = "ViewShop",
                    Arguments = { { DataKey = "RiftShop" }, true }
                }
            }
        }
    }
}
