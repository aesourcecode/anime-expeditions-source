return {
    Dialogue = function()
        local list = {
            "You showed up with the right crew. Go ahead and claim what’s yours.",
            "Being part of a strong crew has its perks. Your reward is waiting.",
            "You’re one of us, right? Then don’t leave without taking your reward.",
            "A loyal crew member deserves something for the road. Ready to claim it?",
            "You found your way here, so that’s good enough for me. Take your group reward.",
            "Crews look after their own. If you’re with us, your reward is ready.",
            "Don’t just stand there. If you’re part of the group, claim your prize.",
            "A swordsman never turns down useful supplies. Your reward’s waiting."
        }
        return list[math.random(#list)]
    end,

    Choices = {
        {
            Choice = "Claim Rewards",
            Actions = {
                {
                    Action = "ClaimGroupRewards",
                    Arguments = {}
                }
            }
        }
    }
}
