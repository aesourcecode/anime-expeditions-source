local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {}

type Properties = {
    GuildStates: GuildProcessor.State?,
    MemberStates: Fusion.UsedAs<{ [string]: GuildProcessor.MemberState }>?,
    Sorter: Fusion.UsedAs<"Role" | "Name" | "Gold">,
    Reversed: Fusion.UsedAs<boolean>?,
    [any]: any
}

local function getSorters()
    local Information = Dependencies.Information or {}
    local GuildInfo = Information.GuildInfo or {}
    local orderedRoles = GuildInfo.Roles

    return {
        Role = function(use, a: string, b: string, memberStates: { [string]: GuildProcessor.MemberState })
            local statesA, statesB = memberStates[a], memberStates[b]
            local roleA = use(statesA.Role) or orderedRoles[1]
            local roleB = use(statesB.Role) or orderedRoles[1]

            local indexA = table.find(orderedRoles, roleA) or 1
            local indexB = table.find(orderedRoles, roleB) or 1
            if indexA ~= indexB then
                return indexA > indexB
            end
            if roleA ~= roleB then
                return roleA < roleB
            end
        end,
        Name = function(use, a: string, b: string, memberStates: { [string]: GuildProcessor.MemberState })
            local statesA, statesB = memberStates[a], memberStates[b]
            local displayNameA = use(statesA.DisplayName) or a
            local displayNameB = use(statesB.DisplayName) or b
            local lowerDisplayA = string.lower(displayNameA)
            local lowerDisplayB = string.lower(displayNameB)

            if lowerDisplayA ~= lowerDisplayB then
                return lowerDisplayA < lowerDisplayB
            end

            local usernameA = use(statesA.Username) or a
            local usernameB = use(statesB.Username) or b
            local lowerUserA = string.lower(usernameA)
            local lowerUserB = string.lower(usernameB)

            if lowerUserA ~= lowerUserB then
                return lowerUserA < lowerUserB
            end
        end,
        Gold = function(use, a: string, b: string, memberStates: { [string]: GuildProcessor.MemberState })
            local statesA, statesB = memberStates[a], memberStates[b]
            local goldA = use(statesA.Gold) or 0
            local goldB = use(statesB.Gold) or 0

            if goldA ~= goldB then
                return goldA > goldB
            end
        end
    }
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates
    local memberStates = props.MemberStates or guildStates.MemberStates
    local sorters = getSorters()

    return scope:Computed(function(use, scope: typeof(scope))
        local memberStates = use(memberStates)
        local sorter = use(props.Sorter) or "Role"
        local reversed = use(props.Reversed) or false
        local sortFunction = sorters[sorter] or sorters.Role
        local output = {}

        for userId in memberStates do
            table.insert(output, userId)
        end
        table.sort(output, function(a, b)
            local sortResult = sortFunction(use, a, b, memberStates)
            if sortResult == nil then
                for _, fallbackSorter in { "Role", "Name", "Gold" } do
                    if fallbackSorter == sorter then
                        continue
                    end
                    if sortResult ~= nil then
                        break
                    end

                    sortResult = sorters[fallbackSorter](use, a, b, memberStates)
                end
                if sortResult == nil then
                    sortResult = a < b
                end
            end
            return if reversed then not sortResult else sortResult
        end)
        return output
    end)
end
