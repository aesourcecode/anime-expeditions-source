local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Settings = require(Package.Components.Menu.Settings),
    SettingProcessor = require(Package.Components.Processors.Setting),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:Settings({
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Layout = Dependencies.Information.Settings.Layout,
                DefaultValues = Dependencies.Information.Settings.Default
            })
        }
    }

    scope:TooltipController({})

    scope:BindAction("ChangeSetting", function(setting: string, value: any)
        local playerData = peek(Dependencies.PlayerData)
        playerData.Settings = playerData.Settings or {}
        playerData.Settings[setting] = value
        Dependencies.PlayerData:set(playerData)
    end)
    scope:BindAction("PreviewSetting", function(setting: string, value: any)
        local playerData = peek(Dependencies.PlayerData)
        playerData.Settings = playerData.Settings or {}
        playerData.Settings[setting] = value
        Dependencies.PlayerData:set(playerData)
    end)

    local uiScaleStates = scope:SettingProcessor("UIScale")
    scope:Observer(uiScaleStates.Value):onBind(function()
        local uiScale = peek(uiScaleStates.Value) or 1
        workspace:SetAttribute("UIScale", uiScale)
    end)

    table.insert(scope, function()
        workspace:SetAttribute("UIScale", 1)
    end)

    return function()
        scope:doCleanup()
    end
end
