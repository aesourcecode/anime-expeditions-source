-- 5.0 Halloween shop (Shop Data rows, EventShop/Halloween, currency CandyCorn) on Ricky's
-- player. Waits for the live sheet sync, buys one item with test CandyCorn, then restores
-- Ricky's data.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes) :: any
local Information = require(ReplicatedStorage.Shared.Information) :: any

return function(H: any)
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()
    local report: any = {}

    local ok, err = pcall(function()
        local deadline = os.clock() + 90
        while not workspace:GetAttribute("1stSynced") and os.clock() < deadline do
            task.wait(1)
        end
        H.Check("sheet synced", workspace:GetAttribute("1stSynced") == true)

        local candyInfo = Information.Assets.CandyCorn
        H.Check("CandyCorn asset loaded", candyInfo ~= nil and candyInfo.Type == "Item")
        report.CandyDescription = candyInfo and candyInfo.Description
        H.Check("CandyCorn in AllowedEconomyItems", table.find(Information.AllowedEconomyItems, "CandyCorn") ~= nil)

        local info = Information.Shops.EventShop and Information.Shops.EventShop.Halloween
        H.Check("Information.Shops.EventShop.Halloween exists", info ~= nil)
        H.Check(
            "Halloween shop uses CandyCorn",
            info ~= nil and info.Currency == "CandyCorn",
            tostring(info and info.Currency)
        )

        local eventShop = Nodes.SHOP_GET:InvokeSelf("EventShop")
        local liveInfo = eventShop and eventShop:GetShopInfo("Halloween")
        report.InBootShops = liveInfo ~= nil
        if not liveInfo and eventShop and info then
            -- ShopHandler builds shops once from the cached SheetDumps; new rows need a
            -- dump refresh. Register the synced sub-shop in this test server only, and
            -- remove it again below.
            eventShop:SetShop("Halloween", info)
            report.AddedForTest = eventShop
            liveInfo = eventShop:GetShopInfo("Halloween")
        end
        H.Check("EventShop can serve the Halloween sub-shop", liveInfo ~= nil)
        if not liveInfo then
            return
        end
        report.Items = {}
        for index, item in liveInfo.Items do
            table.insert(
                report.Items,
                `{index}: {item.Name} x{item.Amount or 1} @ {item.Price} stock {tostring(item.Stock)}`
            )
        end

        local player = H.GetPlayer()
        local item = liveInfo.Items[1]
        H.GiveItem("CandyCorn", item.Price * 2)
        local candyBefore = H.GetItemAmount("CandyCorn")
        local ownedBefore = H.GetItemAmount(item.Name)
        local bought = eventShop:PurchaseItem(player, "Halloween", 1, 1)
        H.Check("CandyCorn purchase succeeds", bought == true)
        H.Check("CandyCorn charged", H.GetItemAmount("CandyCorn") == candyBefore - item.Price)
        H.Check(`{item.Name} granted`, H.GetItemAmount(item.Name) == ownedBefore + (item.Amount or 1))
        H.Check(
            "history recorded under EventShop/Halloween",
            (H.GetData({ "ShopData", "PurchaseHistory", "EventShop", "Halloween", item.Name }) or 0) >= 1
        )
    end)
    if not ok then
        H.Check(`scenario ran without throwing: {tostring(err)}`, false)
    end

    if report.AddedForTest then
        report.AddedForTest:SetShop("Halloween", nil)
        report.AddedForTest = true
    end
    H.StopCapture()
    local restored = H.RestoreData(snapshot)
    local remaining = H.DiffData(snapshot)
    H.Check("data restored to the snapshot", #remaining == 0, table.concat(remaining, ", "))
    local errors = {}
    for _, entry in H.GetErrors(mark) do
        table.insert(errors, entry.Message)
    end
    report.Summary = H.Summary()
    report.Restored = restored
    report.Errors = errors
    return report
end
