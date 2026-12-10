return {
    Name = "AddExpeditionStatAnvil",
    Aliases = { "AddExpeditionStatAnvil" },
    Description = "Grant an expedition stat anvil",
    Group = "Custom",
    Args = {
        {
            Type = "expeditionAnvilStat",
            Name = "Stat Name"
        },
        {
            Type = "expeditionAnvilStatRarity",
            Name = "Anvil Rarity"
        },
        {
            Type = "expeditionAnvilStatRange",
            Name = "Value Range",
            Optional = true
        },
        {
            Type = "boolean",
            Name = "Is rainbow",
            Optional = true
        }
    }
}
