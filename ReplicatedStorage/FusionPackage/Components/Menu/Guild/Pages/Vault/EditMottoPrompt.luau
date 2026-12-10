local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    TextPrompt = require(Package.Components.Prompts.Text),
    ShopItemProcessor = require(Package.Components.Processors.Guild.GuildShopItem)
}

type Properties = {
    GuildStates: GuildProcessor.State?,
    ProductId: Fusion.UsedAs<string>?,
    StackOrder: Fusion.UsedAs<number>?,
    OnConfirm: (text: string) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    -- States
    local guildMotto = peek(guildStates and guildStates.Motto) or ""
    local shopItemStates = scope:ShopItemProcessor(props)
    local isProduct = scope:IsValid(props.ProductId)

    local textInput = scope:Value(guildMotto)
    local textLength = scope:Length(textInput)
    local isInitial = scope:IsEqual(textInput, guildMotto)

    local charactersLeft = scope:Computed(function(use, scope: typeof(scope))
        local maxLength = use(guildStates.MaximumMottoLength)
        local textLength = use(textLength)
        return maxLength - textLength
    end)
    local isLengthAllowed = scope:Computed(function(use, scope: typeof(scope))
        local charactersLeft = use(charactersLeft)
        return charactersLeft >= 0
    end)
    local isEmpty = scope:Computed(function(use, scope: typeof(scope))
        local textInput = use(textInput) or ""
        local toCheck = string.gsub(textInput, " ", "")
        return toCheck == ""
    end)

    scope:TextPrompt({
        Input = textInput,
        Price = scope:Switch(isProduct)({
            [true] = shopItemStates.Price
        }),
        Currency = scope:Switch(isProduct)({
            [true] = shopItemStates.Currency
        }),
        CurrencyAmount = guildStates.VaultGold,

        Title = "Edit Guild Motto",
        Icon = Images.Icons_26px.Edit,
        Text = "What would you like to set your guild motto to?",
        SubText = scope:Switch(isLengthAllowed)({
            [true] = scope:Computed(function(use, scope: typeof(scope))
                local charactersLeft = use(charactersLeft)
                local suffix = if charactersLeft ~= 1 then "s" else ""
                return `{charactersLeft} Character{suffix} Left`
            end),
            [false] = Utils.transparency(Utils.color("Exceeding Character Limit", Colors.Red), 0)
        }),
        PlaceholderText = "Guild Motto...",
        Tag = "Motto",
        AutoFocus = true,

        Disabled = scope:Or(isInitial, isEmpty, scope:Not(isLengthAllowed)),
        StackOrder = props.StackOrder,
        OnAccept = function()
            props.OnConfirm(peek(textInput))
        end,
        OnCancel = function() end
    })
    return scope
end
