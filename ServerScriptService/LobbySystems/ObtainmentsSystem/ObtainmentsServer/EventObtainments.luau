local Obtainments = {
    CthulhuMount = {
        { Type = "EventReward", Event = "CthulhuEvent" }
    },
    Sparkle = {
        { Type = "EventReward", Event = "BingoEvent" }
    },
    SparkleBingoStamp = {
        { Type = "EventReward", Event = "BingoEvent" }
    },
    Harribel = {
        { Type = "EventReward", Event = "Summer2026Event" },
        {
            Type = "Text",
            Text = "You must defeat Sharkfang after spawning her with a $SummerSharktoothConch",
            Event = "Summer2026Event"
        }
    },
    SummerSharktoothConch = {
        {
            Type = "Text",
            Event = "Summer2026Event",
            Text = "Rare chance to be fished in $Event_Summer2026Event"
        }
    },
    HarribelEVO = {
        { Type = "EventReward", Event = "Summer2026Event" }
    },
    ShenronDragon = {
        { Type = "EventReward", Event = "ShenronEvent" }
    },

    WhoAmIReward = {
        { Type = "EventReward", Event = "WhoAmIEvent" }
    },
    GoldenHourReward = {
        { Type = "EventReward", Event = "GoldenHourEvent" }
    },
    LostShipmentReward = {
        { Type = "EventReward", Event = "LostShipmentEvent" }
    },
    RiftCoin = {
        {
            Type = "Text",
            Event = "StarrkRift",
            Text = "Drops from $Event_StarrkRift"
        }
    },
    StarrkRiftCoin = {
        {
            Type = "Text",
            Event = "StarrkRift",
            Text = "Drops from $Event_StarrkRift"
        }
    },
    Starrk = {
        {
            Type = "Text",
            Event = "StarrkRift",
            Text = "Drops from $Event_StarrkRift"
        }
    },
    StarrkEquipment = {
        {
            Type = "Text",
            Event = "StarrkRift",
            Text = "Drops from $Event_StarrkRift"
        }
    },
    PeronaEquipment = {
        {
            Type = "Text",
            Event = "HalloweenEvent",
            Text = "Bought from the $Gamemode_SoulFurnace shop"
        }
    },
    BrookEquipment = {
        {
            Type = "Text",
            Event = "HalloweenEvent",
            Text = "Bought from the $Gamemode_SoulFurnace shop"
        }
    },
    UnohanaEquipment = {
        {
            Type = "Text",
            Event = "HalloweenEvent",
            Text = "Bought from the $Gamemode_SoulFurnace shop"
        }
    },
    CidEquipment = {
        {
            Type = "Text",
            Event = "HalloweenEvent",
            Text = "Bought from the $Gamemode_SoulFurnace shop"
        }
    },
    AlucardEquipment = {
        {
            Type = "Text",
            Event = "HalloweenEvent",
            Text = "Bought from the $Gamemode_SoulFurnace shop"
        }
    }
}

return Obtainments
