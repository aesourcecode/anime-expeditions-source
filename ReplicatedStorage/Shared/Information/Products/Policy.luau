local Policy = {}

function Policy.GetChecks(productKey: string, productInfo: {}): { string }
    local checks = {}
    local configured = productInfo.PolicyChecks
    if typeof(configured) == "string" then
        configured = { configured }
    elseif configured ~= nil and typeof(configured) ~= "table" then
        return { "InvalidPolicyConfiguration" }
    end

    for _, policyName in (configured or {}) do
        if not table.find(checks, policyName) then
            table.insert(checks, policyName)
        end
    end
    return checks
end

function Policy.Evaluate(policyInfo: {}?, checks: { string }, desiredRules: {}): (boolean, string?)
    if #checks == 0 then
        return true
    end
    if typeof(policyInfo) ~= "table" then
        return false, "Unable to verify purchase eligibility. Please try again."
    end

    for _, policyName in checks do
        local desiredValue = desiredRules[policyName]
        local actualValue = policyInfo[policyName]
        if typeof(desiredValue) ~= "boolean" or typeof(actualValue) ~= "boolean" then
            return false, "Unable to verify purchase eligibility. Please try again."
        end
        if actualValue ~= desiredValue then
            return false, "This product is unavailable for your account."
        end
    end
    return true
end

return Policy
