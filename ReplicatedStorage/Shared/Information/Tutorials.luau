local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage.FusionPackage
local richTextColor = require(FusionPackage.Utils.RichText.color)

local Tutorials = {}

-- Gameplay
Tutorials.FirstGame = {
    {
        Image = "rbxassetid://132659728258205",
        Text = `{richTextColor("Select a unit in your hotbar", Color3.fromRGB(102, 255, 92))} to place them on the field!`
    },
    {
        Image = "rbxassetid://134839580999884",
        Text = "Think about where to place your unit before placing, it is recommended to place near the path the enemies travel on!"
    },
    {
        Image = "rbxassetid://133481397142589",
        Text = `After placing, {richTextColor("click on your placed unit.", Color3.fromRGB(102, 255, 92))} You can manage and upgrade them to be more powerful as you gain Yen from defeating enemies`
    },
    {
        Image = "rbxassetid://122745279124268",
        Text = "Enemies will spawn and travel on the path. Try your hardest to keep them from reaching the end of the path with your units!"
    },
    {
        Image = "rbxassetid://119430683133707",
        Text = "By clearing every wave of enemies, you will win & receive rewards! Use these rewards to make yourself stronger. Good luck!"
    }
}

Tutorials.GeneralFishing = {
    {
        Image = "rbxassetid://76288649302829",
        Text = "Head over to a fishable water spot, and click on the water to start fishing!"
    },
    {
        Image = "rbxassetid://120529290223929",
        Text = "Hold click to move the blue bar forwards, and try to keep it centered on the fish that is moving!"
    }
}

Tutorials.Summer2026Event = {
    {
        Image = "rbxassetid://83599760069062",
        Text = "You can fish here by clicking the fishing rod on the bottom left & fish up trait tomes, equipment tomes, and other curious things.."
    },
    -- { Image = "rbxassetid://132156698038169", Text = "This is the random unit button!
    -- Upon buying it, you'll receive a random unit!", },
    {
        Image = "rbxassetid://86456293357918",
        Text = "You can drag slots that you don't want over to this trash can to delete it!"
    }
}

Tutorials.BossRush = {
    {
        Image = "rbxassetid://126768924827287",
        Text = `{richTextColor("Enter these gates to battle!", Color3.fromRGB(255, 103, 76))} Every gate you clear gives you rewards and a card to power up your team. Clear {richTextColor(
            "at least 2",
            Color3.fromRGB(255, 103, 76)
        )} to unlock the Boss!`
    },
    {
        Image = "rbxassetid://86337776644676",
        Text = `{richTextColor("After 2 gates", Color3.fromRGB(255, 103, 76))}, you can fight the Boss or keep clearing gates. {richTextColor(
            "More gates = more cards and rewards",
            Color3.fromRGB(255, 103, 76)
        )}! The Boss has TONS of health and tricky attacks, so be ready!`
    }
}

Tutorials.KaijuEvent = {
    {
        Image = "rbxassetid://107289624222901",
        Text = `{richTextColor("Watch the crossing!", Color3.fromRGB(255, 103, 76))} Enemies from opposing sides can {richTextColor(
            "combine into stronger monsters",
            Color3.fromRGB(255, 103, 76)
        )}. Defeat them to earn extra rewards and {richTextColor(
            "increase your Rift chance",
            Color3.fromRGB(255, 103, 76)
        )}.`
    },
    {
        Image = "rbxassetid://77322840948591",
        Text = `Keep an eye on your team! Jealousy can sneak in as {richTextColor(
            "a copy of a placed unit",
            Color3.fromRGB(255, 103, 76)
        )}. {richTextColor("Click on the fake before time runs out", Color3.fromRGB(255, 103, 76))} to stop him from spawning & attacking your base.`
    },
    {
        Image = "rbxassetid://92393022303796",
        Text = `Hear those rotors? A helicopter can {richTextColor(
            "arrive after you win",
            Color3.fromRGB(255, 103, 76)
        )} if you're lucky! {richTextColor("Wait for it to land", Color3.fromRGB(255, 103, 76))}, then have your {richTextColor(
            "host interact with it",
            Color3.fromRGB(255, 103, 76)
        )} to take the team into the rift.`
    }
}

-- Lobby Systems
Tutorials.Evolution = {
    {
        Image = "",
        Text = "Upon selecting a unit of yours that has an evolution, you'll see materials you need to be able to obtain its evolution!"
    }
}
Tutorials.TraitReroll = {
    {
        Image = "",
        Text = "Choose any unit to roll its trait. Traits provide different buffs to your unit, which you can read in the Trait Index. You will need $TraitReroll to be able to roll!"
    }
}
Tutorials.StatPotential = {
    {
        Image = "",
        Text = "Choose any unit to roll its stat grades which improves its respective stat. You will need $StatReroll to be able to roll!"
    }
}
Tutorials.Equipment = {
    {
        Image = "",
        Text = "You can put equipment onto a unit to drastically improve the unit! The equipment's stats determines the rarity of the equipment as well."
    },
    {
        Image = "",
        Text = "Standard Equipment can be equipped to any unit, but there are specific Unit-Equipment that can only be equipped to that specific unit."
    }
}
Tutorials.Crafting = {
    {
        Image = "",
        Text = "You can craft any item that has a crafting recipe as long as you have the materials it needs!"
    }
}
Tutorials.Ascension = {
    {
        Image = "",
        Text = "Ascensions only apply to mythic and non-shiny units. By sacrificing duplicates of that unit, you can ascend and increase its stats!"
    }
}

-- Expeditions
Tutorials.Teleport_Expedition = {
    {
        Image = "rbxassetid://111545612844035",
        Text = "Welcome to Expeditions! Construct & Manage different buildings, and play the unique Payload gamemode!"
    },
    {
        Image = "rbxassetid://94918479660007",
        Text = "Go ahead and construct your first building, the Expedition Center!"
    }
}

Tutorials.Expedition = {
    {
        Image = "rbxassetid://107650116532189",
        Text = "Place your units on the Payload and protect it as you move through enemy territory!"
    },
    {
        Image = "rbxassetid://111165770548185",
        Text = "Reach various different checkpoints throughout your expedition, which each do different things!"
    },
    {
        Image = "rbxassetid://107650116532189",
        Text = "Don't let the Payload's HP drop to zero, or it's all over!"
    }
}

Tutorials.ExpeditionCheckpoint = {
    {
        Image = "rbxassetid://133062750881357",
        Text = "You've arrived to your first checkpoint! This is your only safe area, and a place to help you through your expedition!"
    },
    {
        Image = "rbxassetid://139037313188988",
        Text = "You're able to repair your Payload's health, buy Stat Anvils for buffs, or even hire great random units!"
    },
    {
        Image = "rbxassetid://135567156666038",
        Text = "View the map by clicking the map button on the right, to choose a route to progress and see the rewards!"
    }
}

Tutorials.ExpeditionDefense = {
    {
        Image = "rbxassetid://135189252483463",
        Text = "You've arrived to a Defense checkpoint! Defend against your traditional wave defense to continue on your expedition!"
    }
}

return Tutorials
