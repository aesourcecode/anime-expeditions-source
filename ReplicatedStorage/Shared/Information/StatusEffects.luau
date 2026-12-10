local StatusEffects = {}
StatusEffects.Effects = {}

function StatusEffects:GetStatusEffects(tags: { string }, update: number?)
    if tags then
        local effects = {}
        for effectName, info in StatusEffects.Effects do
            if not info.Tags then
                continue
            end
            if update and update < (StatusEffects.Update or 0) then
                continue
            end

            local hasTags = true
            for _, tagName in tags do
                if not table.find(info.Tags, tagName) then
                    hasTags = false
                    break
                end
            end

            if hasTags then
                table.insert(effects, effectName)
            end
        end
        return effects
    end

    return StatusEffects.Effects
end

function StatusEffects:HasTag(effectName: string, tagName: string): boolean
    local info = StatusEffects.Effects[effectName]
    if not info or not info.Tags then
        return false
    end
    return table.find(info.Tags, tagName) ~= nil
end

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        local success, result = pcall(require, child)
        if success and result then
            result.Object = child
            StatusEffects.Effects[child.Name] = result
        else
            warn(child.Name, result)
        end
    else
        StatusEffects.Effects[child.Name] = child
    end
end
for _, child in script:GetChildren() do
    loadChild(child)
end
script.ChildAdded:Connect(loadChild)

return StatusEffects
