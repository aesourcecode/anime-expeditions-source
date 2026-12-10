--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Actions/TransformAs  -  the TransformSelectionAs<Type> actions, built from one handler and
    merged into the Actions table by Actions/init.luau. Container and Force also take Attachments.
    TransformSelectionAsReactor takes Models too, and puts several selected items into ONE Reactor.
    Each action's appliesTo(ctx) says whether the selection holds anything it would transform;
    ToolWiring shows only those rows of the "Transform as ..." menu.

    The Is<Type> attribute is set BEFORE Transform so Transform finds the type, and removed again
    when Transform bails so the part is not left half-stamped.
]]

local Log = require(script.Parent.Parent.Part.Log)

-- Untransformed BaseParts, and Attachments for a type that takes them.
local function eligibleItems(ctx, takesAttachments)
    local eligible = {}
    for _, item in ipairs(ctx.currentParts or {}) do
        local isHolder = (item:IsA("BasePart") and not item:IsA("Terrain"))
            or (takesAttachments == true and item:IsA("Attachment"))
        if isHolder and not item:GetAttribute("Transformed") then
            table.insert(eligible, item)
        end
    end
    return eligible
end

local function makeTransformAs(attrName, shortName, label, description, takesAttachments)
    return {
        displayName = label,
        description = description,
        category = "Edit",
        implemented = true,
        appliesTo = function(ctx)
            return #eligibleItems(ctx, takesAttachments) > 0
        end,
        handler = function(ctx)
            if not ctx or not ctx.Part or not ctx.ChangeHistoryService then
                return
            end
            if not ctx.currentParts or #ctx.currentParts == 0 then
                return
            end
            local eligible = eligibleItems(ctx, takesAttachments)
            if #eligible == 0 then
                Log.warn(
                    "[Part-Icles] "
                        .. shortName
                        .. ": select untransformed "
                        .. (takesAttachments and "Part(s) or Attachment(s)" or "BasePart(s)")
                )
                return
            end
            ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Before Transform " .. shortName)
            local completionConn
            if ctx.Part.TransformCompleted and ctx.connectPartEnabled and ctx.connectRenderTemplateSync then
                completionConn = ctx.Part.TransformCompleted.Event:Connect(function(transformedItem)
                    ctx.connectPartEnabled(transformedItem)
                    ctx.connectRenderTemplateSync(transformedItem)
                end)
            end
            for _, v in ipairs(eligible) do
                v:SetAttribute(attrName, true)
                ctx.Part:Transform(v)
                if not v:GetAttribute("Transformed") then
                    v:SetAttribute(attrName, nil)
                end
            end
            if completionConn then
                task.defer(function()
                    completionConn:Disconnect()
                end)
            end
            ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Transform " .. shortName)
            if ctx.Selection then
                ctx.Selection:Set(eligible)
                -- Selection:Set with the same items may not fire SelectionChanged;
                -- refresh by hand.
                if ctx.SelectionHandler then
                    task.defer(function()
                        ctx.SelectionHandler(ctx.Selection:Get())
                    end)
                end
            end
        end
    }
end

-- The selected items that can become a Reactor: untransformed Models and BaseParts that
-- are not inside another selected one (that one brings them along).
local function reactorCandidates(ctx)
    local found = {}
    for _, item in ipairs(ctx.currentParts or {}) do
        local isHolder = item:IsA("Model") or (item:IsA("BasePart") and not item:IsA("Terrain"))
        if isHolder and not item:GetAttribute("Transformed") then
            table.insert(found, item)
        end
    end
    local outermost = {}
    for _, item in ipairs(found) do
        local inside = false
        for _, other in ipairs(found) do
            if other ~= item and other:IsAncestorOf(item) then
                inside = true
                break
            end
        end
        if not inside then
            table.insert(outermost, item)
        end
    end
    return outermost
end

-- Mutates LIVE user content when several items are selected: they are moved into a new
-- Model named "Reactor" beside the first of them. One undo step puts them back.
local function transformAsReactor(ctx)
    if not ctx or not ctx.Part or not ctx.ChangeHistoryService then
        return
    end
    local candidates = reactorCandidates(ctx)
    if #candidates == 0 then
        Log.warn("[Part-Icles] Reactor: select untransformed Part(s) or Model(s)")
        return
    end
    ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Before Transform Reactor")
    local reactor = candidates[1]
    if #candidates > 1 then
        reactor = Instance.new("Model")
        reactor.Name = "Reactor"
        reactor.Parent = candidates[1].Parent
        for _, item in ipairs(candidates) do
            item.Parent = reactor
        end
    end
    reactor:SetAttribute("IsReactor", true)
    ctx.Part:Transform(reactor)
    if not reactor:GetAttribute("Transformed") then
        reactor:SetAttribute("IsReactor", nil)
    end
    ctx.ChangeHistoryService:SetWaypoint("Part-Icles: Transform Reactor")
    if ctx.Selection then
        ctx.Selection:Set({ reactor })
        -- Selection:Set with the same items may not fire SelectionChanged; refresh by
        -- hand.
        if ctx.SelectionHandler then
            task.defer(function()
                ctx.SelectionHandler(ctx.Selection:Get())
            end)
        end
    end
end

return function(Actions)
    Actions.TransformSelectionAsLightning = makeTransformAs(
        "IsLightning",
        "Lightning",
        "Transform as Lightning",
        "Transform selected BasePart(s) into procedural lightning emitters"
    )
    Actions.TransformSelectionAsCameraShake = makeTransformAs(
        "IsCameraShake",
        "Camera Shake",
        "Transform as Camera Shake",
        "Transform selected BasePart(s) into positional camera-shake emitters"
    )
    Actions.TransformSelectionAsRocks = makeTransformAs(
        "IsRocks",
        "Rocks",
        "Transform as Rocks",
        "Transform selected BasePart(s) into debris-burst emitters with ground collision"
    )
    Actions.TransformSelectionAsRope = makeTransformAs(
        "IsRope",
        "Rope",
        "Transform as Rope",
        "Transform selected BasePart(s) into verlet-chain rope emitters"
    )
    Actions.TransformSelectionAsDistortion = makeTransformAs(
        "IsDistortion",
        "Distortion",
        "Transform as Distortion",
        "Transform selected BasePart(s) into screen-distortion emitters"
    )
    Actions.TransformSelectionAsContainer = makeTransformAs(
        "IsContainer",
        "Container",
        "Transform as Container",
        "Transform selected Part(s) or Attachment(s) into containers that drive the ParticleEmitters they hold",
        true
    )
    Actions.TransformSelectionAsMatte = makeTransformAs(
        "IsMatte",
        "Matte",
        "Transform as Matte",
        "Transform selected Part(s) into mattes: the meshes nested in one show as windows onto its picture"
    )
    Actions.TransformSelectionAsForce = makeTransformAs(
        "IsForce",
        "Force",
        "Transform as Force",
        "Transform selected Part(s) or Attachment(s) into forces that push Reactor pieces",
        true
    )
    Actions.TransformSelectionAsReactor = {
        displayName = "Transform as Reactor",
        description = "Turn the selected Part(s) or Model(s) into one Reactor: its parts react to Forces",
        category = "Edit",
        implemented = true,
        appliesTo = function(ctx)
            return #reactorCandidates(ctx) > 0
        end,
        handler = transformAsReactor
    }
end
