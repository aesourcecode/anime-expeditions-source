local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local RewardIdentity = require(ReplicatedStorage.Shared.SessionRewards)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local peek = Fusion.peek

local Components = {
    SessionRewards = require(Package.Components.Menu.SessionRewards),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Fixture state belongs to the story; production player data is never changed.
    local keys = scope:Value({})
    local entries = scope:Value({})
    local isOpen = scope:Value(true)
    local canvasSize = scope:Value(Vector2.new(1280, 780))
    local scale = scope:Computed(function(use)
        local size = use(canvasSize)
        return math.min(size.X / 1120, size.Y / 740, 1)
    end)
    local samples = {
        { Asset = "Gold", Amount = 325000 },
        { Asset = "Gem", Amount = 2450 },
        { Asset = "PlayerEXP", Amount = 18000 },
        { Asset = "UnitEXP", Amount = 48000 },
        { Asset = "TraitReroll", Amount = 38 },
        { Asset = "StatReroll", Amount = 12 },
        { Asset = "SummerCurrency", Amount = 3500 },
        { Asset = "SummerCapsule", Amount = 65 },
        { Asset = "Luffy", Amount = 8 },
        { Asset = "Luffy", Amount = 2, Shiny = true }
    }

    -- Actions
    local function populate(empty: boolean)
        local nextKeys, nextEntries = {}, {}
        if not empty then
            for _, entry in samples do
                if not Dependencies.Information:GetAsset(entry.Asset) then
                    continue
                end
                local key = RewardIdentity.Key(entry.Asset, entry.Shiny)
                nextKeys[key] = key
                nextEntries[key] = table.clone(entry)
            end
        end
        entries:set(nextEntries)
        keys:set(nextKeys)
        isOpen:set(true)
    end

    local function addRewards()
        local nextEntries = {}
        for key, entry in peek(entries) do
            local copy = table.clone(entry)
            copy.Amount += 10
            nextEntries[key] = copy
        end
        entries:set(nextEntries)
    end
    populate(false)

    local data = {
        Keys = keys,
        ReadReward = function(rowScope, key)
            local entry = rowScope:KeyOf(entries, key)
            return {
                Asset = rowScope:KeyOf(entry, "Asset"),
                Amount = rowScope:KeyOf(entry, "Amount"),
                Shiny = rowScope:KeyOf(entry, "Shiny")
            }
        end
    }
    local controls = {}
    local actions = {
        {
            "Sample",
            function()
                populate(false)
            end
        },
        {
            "Empty",
            function()
                populate(true)
            end
        },
        { "Add Rewards", addRewards },
        {
            "Reopen",
            function()
                isOpen:set(true)
            end
        }
    }
    for index, action in actions do
        controls[index] = scope:PrimaryButton({
            Name = action[1],
            Size = UDim2.fromOffset(145, 38),
            Text = action[1],
            TextSize = 18,
            Color = Colors.Gray,
            LayoutOrder = index,

            [OnEvent("Activated")] = action[2]
        })
    end

    scope:Block({
        Name = "SessionRewardsStory",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = target,

        [Children] = {
            scope:Block({
                Size = UDim2.new(1, 0, 0, 48),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = controls
            }),
            scope:New "Frame" {
                Name = "Canvas",
                Size = UDim2.new(1, 0, 1, -48),
                BackgroundTransparency = 1,
                LayoutOrder = 1,
                [Out("AbsoluteSize")] = canvasSize,

                [Children] = scope:Computed(function(use, menuScope: typeof(scope))
                    if not use(isOpen) then
                        return nil
                    end
                    return menuScope:SessionRewards({
                        Data = data,
                        DeviceScale = scale,
                        OnClose = function()
                            isOpen:set(false)
                        end
                    })
                end)
            }
        }
    })

    return function()
        scope:doCleanup()
    end
end
