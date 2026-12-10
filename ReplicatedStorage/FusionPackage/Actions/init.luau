--[[
    Functions are accessed and stored here as components get mounted.
    Acts as intermediary storage in order for nested components to access external actions,
    or for unrelated components to be able interact with one another.
]]
local RunService = game:GetService("RunService")
if not RunService:IsStudio() and not game:IsLoaded() then
    game.Loaded:Wait()
end

local shouldWarn = script:GetAttribute("Warn")
local actions = {}
local metatable = {
    __index = function(self, index: any)
        return function(...: any)
            -- Check if function has been provided
            local action = rawget(self, index)
            if not action then
                local moduleScript = script:FindFirstChild(index, true)
                if moduleScript then
                    local success, result = pcall(require, moduleScript)
                    if success then
                        rawset(self, index, result)
                        return result(...)
                    end
                end

                local types = {}
                for index, arg in { ... } do
                    types[index] = typeof(arg)
                end

                if shouldWarn then
                    warn(`Action '{index}' not found. ({unpack(types)})`)
                end
            else
                return action(...)
            end
        end
    end
}

return setmetatable(actions, metatable)
