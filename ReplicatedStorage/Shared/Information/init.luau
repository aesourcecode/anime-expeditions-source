--[[

Information

Initializes the Information aggregate behind a protected lifecycle boundary before sharing
its completed identity with the independent child implementations.

--]]

const Resolver = require("@self/Internal/Resolver")

Resolver.beginInitialization()
const succeeded, problem = pcall(function()
    Resolver.installFallback(Resolver.awaitInitialization)
    const aggregate = require("@self/Internal/Aggregate")
    Resolver.bind(aggregate :: Resolver.Information)
end)
if not succeeded then
    Resolver.failInitialization(problem)
    error(problem, 0)
end

-- The cached require retains the aggregate's exact exported type namespace.
const Information = require("@self/Internal/Aggregate")

export type EnemyTag = Information.EnemyTag
export type GroupRole = Information.GroupRole
export type UnitSkillInfo = Information.UnitSkillInfo

return Information
