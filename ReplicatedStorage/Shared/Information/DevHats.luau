local Players = game:GetService("Players")

local DevHats = {}

DevHats.List = {
    [2446781379] = "BryanHatAccessory",
    [3574345462] = "GooseHatAccessory",
    [1148018991] = "RickyHatAccessory",
    [616318543] = "SnejHatAccessory",
    [111573009] = "MrBeeHatAccessory",
    [2613564521] = "SitezHatAccessory",
    [2480376652] = "MattHatAccessory",
    [2551617403] = "RightyHatAccessory",
    [4065074381] = "StrangeHatAccessory",
    [107453277] = "AinHatAccessory",
    [5054253580] = "DoorBoyHatAccessory",
    [5624903669] = "NaraHatAccessory",
    [876458196] = "MauwHatAccessory",
    [10722970] = "JaceHatAccessory",
    [3702583256] = "SoullessHatAccessory",
    [389402588] = "AuricHatAccessory",
    [8324820468] = "FantaHatAccessory",
    [1439756155] = "TravisHatAccessory",
    [622467932] = "RukuHatAccessory",
    [1330751390] = "MyronHatAccessory",
    [94829677] = "DamuHatAccessory",
    [2332187425] = "IskoHatAccessory",
    [203702224] = "CoopHatAccessory",
    [1502865070] = "FiveTwoHatAccessory",

    -- Wiki
    [1767434453] = "WikiHatAccessory",
    [16149503] = "WikiHatAccessory",
    [933127471] = "WikiHatAccessory",
    [1626417015] = "WikiHatAccessory",
    [2860087918] = "WikiHatAccessory",
    [164130195] = "WikiHatAccessory"
}

function DevHats:GetHatAssetName(player: Player?): string?
    local player: Player? = player or Players.LocalPlayer
    if not player then
        return
    end

    local userId = player.UserId
    return DevHats.List[userId]
end

function DevHats:HasHat(player: Player?): boolean
    return DevHats:GetHatAssetName(player) ~= nil
end

return DevHats
