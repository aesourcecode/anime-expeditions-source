local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    Shops = require(Package.Components.Menu.Shops),
    ShopDirectory = require(Package.Components.Processors.ShopDirectory)
}

local scope = Fusion.scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local favoriteRequests = {}

Nodes.REGISTER_MENU:InvokeSelf("Shops", isEnabled)
table.insert(
    scope,
    Actions.AddTopBarDropdownAction("ToggleAllShops", function()
        Actions.ToggleMenu("Shops", true)
    end)
)

-- Actions
local function openShop(entry)
    if not peek(entry.Available) then
        return
    end

    -- Close the directory before opening the prompt; menu toggles also close existing
    -- prompts.
    Actions.ToggleMenu("Shops", false)
    Actions.ViewShop({
        DataKey = entry.DataKey,
        ShopKey = entry.ShopKey,
        AllowShopSelection = true
    })
end

local function favoriteShop(entry)
    if favoriteRequests[entry.Id] then
        return
    end
    favoriteRequests[entry.Id] = true
    local success, result = pcall(function()
        local request = Nodes.FAVORITE_SHOP:Request(entry.DataKey, entry.ShopKey, not peek(entry.Favorited))
        request:Timeout(5)
        return request:Wait()
    end)
    favoriteRequests[entry.Id] = nil
    if not success or result ~= true then
        Actions.SendNotification("Couldn't update this favorite. Please try again.", "Warning")
    end
end

scope:ScreenGui({
    Name = "Shops",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Shops({
                Entries = scope:ShopDirectory({}),
                OnOpen = openShop,
                OnFavorite = favoriteShop,
                OnClose = function()
                    Actions.ToggleMenu("Shops", false)
                end
            })
        end
    end)
})
