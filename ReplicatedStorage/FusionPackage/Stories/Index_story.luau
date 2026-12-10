local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Index = require(Package.Components.Menu.Index),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    BottomHUD = require(Package.Components.HUD.BottomHUD)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local isEnabled = scope:Value(true)

    local units = Dependencies.Information.Units
    local playerData = peek(Dependencies.PlayerData)

    Dependencies.IndexRewards = {}
    playerData.Index = {
        Unit = {},
        Equipment = {}
    }

    Actions.IsEvolvedUnit = function()
        return math.random() > 0.5
    end

    for _, indexType in { "Unit", "Equipment", "Enemy" } do
        for _, assetType in
            {
                "Rare",
                "Epic",
                "Legendary",
                "Mythic",
                "Secret",
                "Exclusive",
                "Unit",
                "Standard",
                "Boss",
                "Elite",
                "Basic"
            }
        do
            for _, isShiny in { "false", "true" } do
                for _, isEvolved in { "false", "true" } do
                    local current = Dependencies.IndexRewards

                    for _, key in { indexType, assetType, isShiny, isEvolved } do
                        if not current[key] then
                            current[key] = {}
                        end
                        current = current[key]
                    end

                    table.insert(current, { Asset = "Gem", Amount = 100 })
                end
            end
        end
    end

    for unit, unitInfo in units do
        -- if math.random() < 0.5 then
        playerData.Index.Unit[unit] = {
            Obtained = true,
            Claimed = false
        }

        -- if math.random() < 0.5 then playerData.Index.Unit[unit].Claimed = true end end
        -- if math.random() < 0.5 then
        playerData.Index.Unit[unit .. "_Shiny"] = {
            Obtained = true,
            Claimed = false
        }

        -- if math.random() < 0.5 then playerData.Index.Unit[unit.."_Shiny"].Claimed =
        -- true end end
    end

    scope:New "Frame" {
        Size = UDim2.fromScale(0, 1),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.new(0, 16, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:New "UIListLayout" {
                Padding = UDim.new(0, 4),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:PrimaryButton({
                Size = UDim2.fromOffset(160, 48),
                Text = "Toggle",

                [OnEvent("Activated")] = function()
                    isEnabled:set(not peek(isEnabled))
                end
            })
        }
    }
    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            -- scope:Computed(function(use, scope: typeof(scope)) if use(isEnabled) then
            -- return scope:Slot { Parameters = { Asset = "Hinata", } } end end),
            scope:Computed(function(use, scope: typeof(scope))
                if use(isEnabled) then
                    return scope:Index({})
                end
            end)
        }
    }

    scope:TooltipController({})

    scope:BindAction("UnitIndexClaimAll", function()
        for _, data in playerData.Index.Units do
            if data.Claimed == false then
                data.Claimed = true
            end
        end
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
