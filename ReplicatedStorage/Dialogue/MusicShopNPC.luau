return {
    Dialogue = function()
        local list = {
            "Step closer and listen. The right song can change the whole mood.",
            "Every record has a feeling hidden in it. Want to hear one?",
            "The needle’s ready. Pick a tune, and let the music speak.",
            "I’ve got a few tracks waiting here. Care to choose the next sound?",
            "Good music doesn’t need to be loud. It just needs to feel right.",
            "This old machine still has plenty of life in it. Want to hear what it can play?",
            "Take your time. The best songs are the ones that stay with you.",
            "Drop the needle, turn the crank, and let the next song begin."
        }
        return list[math.random(#list)]
    end,

    Choices = {
        {
            Choice = "View Shop",
            Actions = {
                {
                    Action = "ToggleMenu",
                    Arguments = { "LobbyMusic" }
                }
            }
        }
    }
}
