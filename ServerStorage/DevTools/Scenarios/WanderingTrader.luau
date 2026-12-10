-- 5.0 Wandering Trader on Ricky's player: sheet parser, stock roller,
-- open/purchase/shards, old quest cleanup. Forces the trader open in this server only
-- (Tuning.Config.OpenHours) and restores it and Ricky's data afterwards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local Nodes = require(ReplicatedStorage.Nodes) :: any
local Tuning = require(ReplicatedStorage.Shared.Information.Events.WanderingTrader.Tuning) :: any
local Parser = require(ReplicatedStorage.SheetSyncedModules.WanderingTrader.Parser) :: any
local Stock = require(ServerScriptService.SharedSystems.EventSystem.Events.WanderingTrader.Stock) :: any

local function rollFor(userId: number, rotation: number, secretMiss: number?)
    return Stock.Roll({
        Tuning = Tuning,
        UserId = userId,
        Rotation = rotation,
        RotationStart = 0,
        SecretMiss = secretMiss or 0,
        IsValidAsset = function()
            return true
        end,
        GetGrantedUnit = function(unit: string)
            return unit .. "EVO"
        end
    })
end

local function checkParser(H: any)
    local parsed = Parser({
        { Section = "Config", Name = "PeriodDays", Value = 7, Enabled = true },
        { Section = "Config", Name = "UnitCountWeights", Value = { "35", "45", "20" }, Enabled = true },
        { Section = "Config", Name = "ItemCountOptions", Value = "3, 5" },
        { Section = "Config", Name = "NotAKey", Value = 1, Enabled = true },
        {
            Section = "Unit",
            Name = "Grimmjow",
            Rarity = "Mythic",
            ["Shard Options"] = { "1", "2" },
            ["Shard Chances"] = { "75", "25" },
            Price = 5000,
            Enabled = true
        },
        {
            Section = "Unit",
            Name = "Sugar",
            Rarity = "Exclusive",
            ["Shard Options"] = 1,
            ["Shard Chances"] = 100,
            Price = 5000,
            Enabled = true
        },
        {
            Section = "Unit",
            Name = "Broken",
            Rarity = "Mythic",
            ["Shard Options"] = { "1", "2" },
            ["Shard Chances"] = 100,
            Price = 5000,
            Enabled = true
        },
        { Section = "Unit", Name = "Off", Rarity = "Mythic", Price = 5000, Enabled = false },
        {
            Section = "Item",
            Name = "GrimmjowEquipment",
            Rarity = "Secret",
            Kind = "Equipment",
            Price = 7500,
            Enabled = true
        },
        { Section = "Resource", Name = "TraitReroll", Quantity = 50, Price = 50, Enabled = true },
        {
            Section = "Cosmetic",
            Name = "SomeSkin",
            Quantity = 1,
            Price = 10000,
            ["Week Start (UTC)"] = "2026-11-01",
            Enabled = true
        },
        {
            Section = "Cosmetic",
            Name = "BadDate",
            Quantity = 1,
            Price = 10000,
            ["Week Start (UTC)"] = "next week",
            Enabled = true
        },
        { Section = "Mystery", Name = "X", Enabled = true },
        { Enabled = false },
        {}
    })
    H.Check("parser: number config", parsed.Config.PeriodDays == 7)
    H.Check(
        "parser: list config from array",
        parsed.Config.UnitCountWeights and parsed.Config.UnitCountWeights[2] == 45
    )
    H.Check(
        "parser: list config from string",
        parsed.Config.ItemCountOptions and parsed.Config.ItemCountOptions[2] == 5
    )
    H.Check("parser: unknown config key ignored", parsed.Config.NotAKey == nil)
    H.Check("parser: units kept (2 valid of 4)", #parsed.Units == 2, `got {#parsed.Units}`)
    H.Check("parser: single shard option normalised", parsed.Units[2] and parsed.Units[2].ShardOptions[1] == 1)
    H.Check("parser: item kept", #parsed.Items == 1)
    H.Check("parser: resource kept", #parsed.Resources == 1 and parsed.Resources[1].Quantity == 50)
    H.Check(
        "parser: cosmetic with good date kept, bad date skipped",
        #parsed.Cosmetics == 1 and parsed.Cosmetics[1].WeekStart == 1793491200,
        `got {#parsed.Cosmetics}`
    )
end

local function checkRoller(H: any)
    local a = HttpService:JSONEncode(rollFor(1148018991, 3000))
    local b = HttpService:JSONEncode(rollFor(1148018991, 3000))
    H.Check("roller: same player and week gives the same shop", a == b)
    H.Check("roller: next week differs", a ~= HttpService:JSONEncode(rollFor(1148018991, 3001)))

    local unitCounts, itemCounts, secretWithPity = { 0, 0, 0, 0 }, {} :: { [number]: number }, 0
    local duplicates, trials = 0, 3000
    for userId = 1, trials do
        local shop = rollFor(userId * 7, 3000)
        unitCounts[#shop.Units + 1] += 1
        itemCounts[#shop.Items] = (itemCounts[#shop.Items] or 0) + 1
        local seen = {}
        for _, entry in shop.Items do
            if seen[entry.Name] then
                duplicates += 1
            end
            seen[entry.Name] = true
        end
        local pityShop = rollFor(userId * 7, 3000, 99)
        Tuning.Config.SecretPityAfter = 0
        for _, entry in pityShop.Units do
            if entry.Rarity == "Secret" then
                secretWithPity += 1
                break
            end
        end
    end
    local oneShare, twoShare, threeShare = unitCounts[2] / trials, unitCounts[3] / trials, unitCounts[4] / trials
    H.Check(
        "roller: 1/2/3 units near 35/45/20%",
        math.abs(oneShare - 0.35) < 0.04 and math.abs(twoShare - 0.45) < 0.04 and math.abs(threeShare - 0.20) < 0.04,
        string.format("%.3f %.3f %.3f", oneShare, twoShare, threeShare)
    )
    local fiveShare = (itemCounts[5] or 0) / trials
    H.Check(
        "roller: 3/5 items near 65/35%",
        (itemCounts[3] or 0) + (itemCounts[5] or 0) == trials and math.abs(fiveShare - 0.35) < 0.04,
        string.format("5-item share %.3f", fiveShare)
    )
    H.Check("roller: no duplicate items", duplicates == 0)
    H.Check("roller: resources are the fixed list", #rollFor(1, 1).Resources == #Tuning.Resources)

    Tuning.Config.SecretPityAfter = 4
    local forced = 0
    for userId = 1, 200 do
        local shop = rollFor(userId, 3000, 4)
        if shop.Units[1] and shop.Units[1].Rarity == "Secret" then
            forced += 1
        end
    end
    Tuning.Config.SecretPityAfter = 0
    H.Check("roller: pity forces a Secret first slot", forced == 200, `forced {forced}/200`)
    H.Check("roller: pity off by default", secretWithPity < trials)
end

local function findUnitIds(H: any, name: string): { string }
    local output = {}
    for id, unitData in H.GetData({ "UnitData" }) or {} do
        if type(unitData) == "table" and unitData.Asset == name then
            table.insert(output, id)
        end
    end
    return output
end

local function checkEvent(H: any)
    local player = H.GetPlayer()
    local event = Nodes.EVENT_GET:InvokeSelf("WanderingTrader")
    H.Check("event exists and is active", event ~= nil and event:GetActive() == true)
    if not event then
        return
    end

    local now = os.time()
    if not Tuning.IsOpen(now) then
        H.Check("closed outside the Sunday window", event:Request_OpenShop(player) == false)
    end

    -- Force open in this server only
    local openHours = Tuning.Config.OpenHours
    Tuning.Config.OpenHours = 24 * 7
    local ok, err = pcall(function()
        H.SetData({ "EventData", "WanderingTrader" }, nil)
        H.SetData({ "ShopData", "PurchaseHistory", "WanderingTrader" }, nil)
        H.Check("open shop when open", event:Request_OpenShop(player) == true)

        local data = H.GetData({ "EventData", "WanderingTrader" })
        local rotation = Tuning.GetRotation(os.time())
        H.Check("stock saved for this rotation", data and data.Rotation == rotation and data.Stock ~= nil)
        local stock = data.Stock
        H.Check("1-3 unit slots", #stock.Units >= 1 and #stock.Units <= 3, `got {#stock.Units}`)
        H.Check("3 or 5 item slots", #stock.Items == 3 or #stock.Items == 5, `got {#stock.Items}`)
        H.Check("7 resources", #stock.Resources == 7, `got {#stock.Resources}`)
        local stockJson = HttpService:JSONEncode(stock)
        event:Request_OpenShop(player)
        H.Check(
            "reopening keeps the same stock",
            HttpService:JSONEncode(H.GetData({ "EventData", "WanderingTrader", "Stock" })) == stockJson
        )

        -- Resource purchase
        local gemsBefore = H.GetItemAmount("Gem")
        H.GiveItem("Gem", 100000)
        local gems = H.GetItemAmount("Gem")
        local resourceIndex, resource = 1, stock.Resources[1]
        local ownedBefore = H.GetItemAmount(resource.Name)
        task.wait(0.3)
        local bought = event:Request_PurchaseItem(player, "Resources", resourceIndex, 2)
        H.Check("resource purchase succeeds", bought == true)
        H.Check(
            "gems charged",
            H.GetItemAmount("Gem") == gems - resource.Price * 2,
            `{gems} -> {H.GetItemAmount("Gem")}`
        )
        H.Check("resource granted", H.GetItemAmount(resource.Name) == ownedBefore + 2)
        H.Check(
            "history recorded",
            H.GetData({ "ShopData", "PurchaseHistory", "WanderingTrader", "Resources", resource.Name }) == 2
        )
        H.Check(
            "over-stock refused",
            event:Request_PurchaseItem(player, "Resources", resourceIndex, resource.Stock) == false
        )

        -- Bad input
        H.Check("bad section refused", event:Request_PurchaseItem(player, "Bogus", 1, 1) == false)
        H.Check("bad index refused", event:Request_PurchaseItem(player, "Resources", 0, 1) == false)
        H.Check("fractional amount refused", event:Request_PurchaseItem(player, "Resources", 1, 1.5) == false)

        -- Shards: one short of a set, then buy one
        local unitEntry = stock.Units[1]
        H.SetData({ "EventData", "WanderingTrader", "Shards" }, { [unitEntry.Unit] = unitEntry.ShardsNeeded - 1 })
        local before = #findUnitIds(H, unitEntry.Name)
        local gemsBeforeShard = H.GetItemAmount("Gem")
        local success, completed = event:Request_PurchaseItem(player, "Units", 1, 1)
        H.Check("shard purchase succeeds", success == true)
        H.Check("shard charged per shard", H.GetItemAmount("Gem") == gemsBeforeShard - unitEntry.Price)
        H.Check(
            "completed set reported",
            type(completed) == "table" and completed[1] ~= nil and completed[1].Asset == unitEntry.Name
        )
        local after = findUnitIds(H, unitEntry.Name)
        H.Check(`unit {unitEntry.Name} granted`, #after == before + 1, `{before} -> {#after}`)
        local newest = nil
        for _, id in after do
            local unitData = H.GetData({ "UnitData", id })
            if not newest or (unitData.ObtainedAt or 0) >= (newest.ObtainedAt or 0) then
                newest = unitData
            end
        end
        H.Check(
            "granted unit is not shiny",
            newest ~= nil and not newest.Shiny,
            `source {tostring(newest and newest.Source)}`
        )
        H.Check(
            "shards reset after the set",
            H.GetData({ "EventData", "WanderingTrader", "Shards", unitEntry.Unit }) == nil
        )

        -- Not enough gems
        H.SetData({ "ItemData", "Gem" }, { Amount = 1 })
        local itemBefore = stock.Items[1] and H.GetItemAmount(stock.Items[1].Name)
        if stock.Items[1] then
            H.Check("refused without gems", event:Request_PurchaseItem(player, "Items", 1, 1) == false)
            H.Check("nothing granted without gems", H.GetItemAmount(stock.Items[1].Name) == itemBefore)
        end
        H.Check("gems untouched on refusal", H.GetItemAmount("Gem") == 1)
        local _ = gemsBefore

        -- Old quest data cleanup
        H.SetData({ "QuestData", "WanderingTrader" }, { Quests = { Quest1 = { Completed = true, Claimed = false } } })
        event:ClearOldQuestData(H.GetPlayerClass())
        H.Check("old trader quest data cleared", H.GetData({ "QuestData", "WanderingTrader" }) == nil)
    end)
    Tuning.Config.OpenHours = openHours
    if not ok then
        H.Check(`event checks ran without throwing: {tostring(err)}`, false, tostring(err))
    end
end

return function(H: any)
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()

    local ok, err = pcall(function()
        checkParser(H)
        checkRoller(H)
        checkEvent(H)
    end)
    if not ok then
        H.Check(`scenario ran without throwing: {tostring(err)}`, false, tostring(err))
    end

    H.StopCapture()
    local restored = H.RestoreData(snapshot)
    local remaining = H.DiffData(snapshot)
    H.Check("data restored to the snapshot", #remaining == 0, `still different: {table.concat(remaining, ", ")}`)

    local errors = {}
    for index, entry in H.GetErrors(mark) do
        if index > 20 then
            break
        end
        table.insert(errors, `{entry.Type}: {entry.Message}`)
    end
    local notifications = {}
    for _, note in H.GetNotifications(mark) do
        table.insert(notifications, tostring(note.Message or note.Text or note[1]))
    end
    return {
        Summary = H.Summary(),
        Restored = restored,
        Errors = errors,
        Notifications = notifications
    }
end
