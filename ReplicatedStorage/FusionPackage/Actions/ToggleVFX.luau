type AcceptableEffect = ParticleEmitter | Beam

return function(
    ancestor: Instance,
    isEnabled: boolean,
    toggled: { [AcceptableEffect]: any }?,
    whitelist: { AcceptableEffect }?,
    blacklist: { AcceptableEffect }?
)
    local toggled = toggled or {}

    if not next(toggled) then
        for _, descendant: ParticleEmitter | Beam in ancestor:QueryDescendants("ParticleEmitter, Beam") do
            if blacklist then
                local isBlacklisted
                for _, blacklisted in blacklist do
                    if descendant == blacklisted or descendant:IsDescendantOf(blacklisted) then
                        isBlacklisted = true
                        break
                    end
                end
                if isBlacklisted then
                    continue
                end
            end
            if whitelist then
                local isAllowed
                for _, whitelisted in whitelist do
                    if descendant == whitelisted or descendant:IsDescendantOf(whitelisted) then
                        isAllowed = true
                        break
                    end
                end
                if not isAllowed then
                    continue
                end
            end

            if descendant.Enabled then
                toggled[descendant] = true
            end
        end
    end
    for toToggle in toggled do
        toToggle.Enabled = isEnabled
    end
    return toggled
end
