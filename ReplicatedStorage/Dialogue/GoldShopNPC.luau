return {
    Dialogue = function()
        local list = {
            "Welcome in! Got some Gold to spare? I’ve got plenty worth spending it on.",
            "Pull up a seat! A good bowl costs Gold, but it’s worth every coin.",
            "You look hungry after all that fighting. Want to see what your Gold can get you?",
            "Fresh ramen, fair prices, no shortcuts. Ready to order?",
            "Gold’s only useful if you spend it well. Care to take a look?",
            "Come on in! I’ll make sure every bit of Gold you spend is worth it.",
            "Nothing like a hot meal before heading back out. Want to place an order?",
            "If you’ve got Gold, I’ve got something warm waiting for you."
        }
        return list[math.random(#list)]
    end,

    Choices = {
        {
            Choice = "Gold Shop",
            Actions = {
                {
                    Action = "ViewShop",
                    Arguments = { { DataKey = "GoldShop" }, true }
                }
            }
        },
        {
            Choice = "Event Shop",
            Actions = {
                {
                    Action = "ViewShop",
                    Arguments = { { DataKey = "EventShop", ShopKey = "EventCoin" }, true }
                }
            }
        }
    }
}
