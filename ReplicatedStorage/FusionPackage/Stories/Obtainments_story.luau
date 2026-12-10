local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    ObtainmentsPrompt = require(Package.Components.Prompts.Obtainments)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local s =
        [[{"Type":"EnemyDrop","EnemyName":"Vergo (Boss)","MapName":"Dressrosa","Gamemode":"Story","ActName":"Act 5","Difficulty":"Hard"},{"Type":"Evolution","UnitName":"Sabo"},{"Type":"GameDrop","Difficulty":"Normal","Gamemode":"Story","MapName":"SchoolGrounds","ActName":"Act 1","Amount":75,"Chance":100},{"Type":"GameDrop","Difficulty":"Hard","Gamemode":"Story","Amount":100,"Chance":100},{"Type":"GameDrop","Gamemode":"Mastery","Amount":125,"Chance":100},{"Type":"GameDrop","Gamemode":"Raid","Amount":125,"Chance":100},{"Type":"GameDrop","Gamemode":"Challenge","Amount":250,"Chance":100,"ChallengeType":"Regular"},{"Type":"GameDrop","Gamemode":"Challenge","Amount":1000,"Chance":100,"ChallengeType":"Daily"},{"Type":"GameDrop","Gamemode":"Challenge","Amount":5000,"Chance":100,"ChallengeType":"Weekly"},{"Type":"Index"},{"Price":100,"Type":"Shop","Currency":"EventCoin","Shop":"EventShop"}]]

    scope:BindAction("GetObtainments", function()
        local result = game:GetService("HttpService"):JSONDecode(`[{s}]`)
        return result
    end)
    scope:BindAction("PromptObtainments", function(asset: string)
        scope:ObtainmentsPrompt({
            Asset = asset,
            Data = {}
        })
    end)

    local function createPrompt()
        scope:ObtainmentsPrompt({
            Asset = "SaboEVO",
            Data = {}
        })
    end
    task.spawn(createPrompt)

    scope:TooltipController({})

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
                Text = "Test",

                [OnEvent("Activated")] = function()
                    task.spawn(createPrompt)
                end
            })
        }
    }

    return function()
        scope:doCleanup()
    end
end
