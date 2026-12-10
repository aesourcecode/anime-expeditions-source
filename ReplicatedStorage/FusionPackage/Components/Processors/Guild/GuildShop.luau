local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {}

type Properties = {
    GuildStates: GuildProcessor.State,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    local products = Dependencies.Information.GuildInfo.Products
    local productCount = scope:Length(products)

    return {
        Products = products,
        ProductCount = productCount
    }
end

export type State = typeof(processor())
return processor
