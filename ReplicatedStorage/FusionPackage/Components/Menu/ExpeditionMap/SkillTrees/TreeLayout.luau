--!strict
--[[

TreeLayout

Places a skill tree's nodes in a fan under the mode emblem: each branch takes a slice of
the arc and each depth sits on its own ring. Trees with more branches than a half fan can
hold wrap into a full circle.

--]]

const Rules = require("@game/ReplicatedStorage/Shared/Information/SkillTrees/Rules")

export type NodeState = "Owned" | "Disabled" | "Available" | "Unaffordable" | "Locked"

export type Label = {
    Name: string,
    Angle: number,
    Radius: number,
    HalfWidth: number,
    Position: Vector2
}

export type Geometry = {
    Tree: Rules.Tree,
    Centers: { [string]: Vector2 },
    Depths: { [string]: number },
    Labels: { Label },
    Center: Vector2,
    Hub: string?,
    Rings: { [number]: number },
    Stretch: number,
    Circle: boolean,
    Width: number,
    Height: number
}

-- Room a node needs, and the emblem's size it reserves around the centre
const SLOT = 72
const EMBLEM_HEIGHT = 86

const BASE_RADIUS = 150
const CIRCLE_BASE_RADIUS = 170
const RING_STEP = 96
const MIN_GAP = SLOT + 20
const STRETCH_X = 1.35
const CIRCLE_STRETCH_X = 1.15
const ARC_START = 192
const ARC_END = 348
const CIRCLE_AFTER = 5
const MARGIN = 24
const LABEL_CHAR_WIDTH = 17
const LABEL_HALF_HEIGHT = 22
const LABEL_GAP = 58

const TreeLayout = {}

TreeLayout.Slot = SLOT
TreeLayout.EmblemHeight = EMBLEM_HEIGHT
TreeLayout.Margin = MARGIN

const function minVector(a: Vector2, b: Vector2): Vector2
    return Vector2.new(math.min(a.X, b.X), math.min(a.Y, b.Y))
end

const function maxVector(a: Vector2, b: Vector2): Vector2
    return Vector2.new(math.max(a.X, b.X), math.max(a.Y, b.Y))
end

-- Longest parent chain from a root, across branches
function TreeLayout.getDepths(tree: Rules.Tree): { [string]: number }
    const depthOf: { [string]: number } = {}
    local function depth(nodeId: string): number
        const known = depthOf[nodeId]
        if known then
            return known
        end
        local best = 0
        for _, parentId in tree.Nodes[nodeId].Parents do
            best = math.max(best, depth(parentId) + 1)
        end
        depthOf[nodeId] = best
        return best
    end
    for nodeId in tree.Nodes do
        depth(nodeId)
    end
    return depthOf
end

-- Branches by Order, each listing its nodes by depth within the branch, then cost
const function getBranches(tree: Rules.Tree): { { Name: string, Nodes: { string } } }
    const localDepth: { [string]: number } = {}
    local function depth(nodeId: string): number
        const known = localDepth[nodeId]
        if known then
            return known
        end
        const node = tree.Nodes[nodeId]
        local best = 0
        for _, parentId in node.Parents do
            if tree.Nodes[parentId].Branch == node.Branch then
                best = math.max(best, depth(parentId) + 1)
            end
        end
        localDepth[nodeId] = best
        return best
    end

    const branchIds = {}
    for branchId in tree.Branches do
        table.insert(branchIds, branchId)
    end
    table.sort(branchIds, function(a: string, b: string): boolean
        return tree.Branches[a].Order < tree.Branches[b].Order
    end)

    const branches = {}
    for _, branchId in branchIds do
        const nodeIds = {}
        for nodeId, node in tree.Nodes do
            if node.Branch == branchId then
                depth(nodeId)
                table.insert(nodeIds, nodeId)
            end
        end
        table.sort(nodeIds, function(a: string, b: string): boolean
            if localDepth[a] ~= localDepth[b] then
                return localDepth[a] < localDepth[b]
            end
            const costA = tree.Nodes[a].Levels[1].Cost
            const costB = tree.Nodes[b].Levels[1].Cost
            if costA ~= costB then
                return costA < costB
            end
            if #a ~= #b then
                return #a < #b
            end
            return a < b
        end)
        table.insert(branches, { Name = tree.Branches[branchId].Name, Nodes = nodeIds })
    end
    return branches
end

function TreeLayout.getNodeState(tree: Rules.Tree, state: Rules.TreeState, nodeId: string): NodeState
    const level = Rules.getLevel(state, nodeId)
    const cost = Rules.getNextCost(tree, state, nodeId)
    const canAfford = cost ~= nil and state.Exp >= cost
    if level > 0 then
        if state.Disabled or state.DisabledNodes[nodeId] then
            return "Disabled"
        end
        return if canAfford then "Available" else "Owned"
    end
    if not Rules.isUnlocked(tree, state, nodeId) or Rules.getChosenNode(tree, state, nodeId) then
        return "Locked"
    end
    return if canAfford then "Available" else "Unaffordable"
end

function TreeLayout.isChoiceNode(tree: Rules.Tree, nodeId: string): boolean
    for _, nodeIds in tree.Choices or {} do
        if table.find(nodeIds, nodeId) then
            return true
        end
    end
    return false
end

-- Whether anything in the tree can be bought right now
function TreeLayout.canAffordAny(tree: Rules.Tree, state: Rules.TreeState): boolean
    if state.Disabled then
        return false
    end
    for nodeId in tree.Nodes do
        if Rules.canPurchase(tree, state, nodeId) then
            return true
        end
    end
    return false
end

function TreeLayout.build(tree: Rules.Tree): Geometry
    const branches = getBranches(tree)
    const depthOf = TreeLayout.getDepths(tree)

    -- A single root sits below the emblem, or in the middle of a circle
    local hub: string? = nil
    local roots = 0
    for nodeId, node in tree.Nodes do
        if #node.Parents == 0 then
            hub = nodeId
            roots += 1
        end
    end
    if roots ~= 1 then
        hub = nil
    end

    local maxDepth = 0
    local branchCount = 0
    const weights: { number } = {}
    local total = 0
    const rings: { { [number]: { string } } } = {}
    for index, branch in branches do
        const byDepth: { [number]: { string } } = {}
        local widest = 1
        for _, nodeId in branch.Nodes do
            if nodeId == hub then
                continue
            end
            const d = depthOf[nodeId]
            byDepth[d] = byDepth[d] or {}
            table.insert(byDepth[d], nodeId)
            widest = math.max(widest, #byDepth[d])
            maxDepth = math.max(maxDepth, d)
        end
        rings[index] = byDepth
        weights[index] = if next(byDepth) then widest else 0
        total += weights[index]
        if next(byDepth) then
            branchCount += 1
        end
    end

    const circle = branchCount > CIRCLE_AFTER
    const span = if circle then 360 else ARC_END - ARC_START
    const stretch = if circle then CIRCLE_STRETCH_X else STRETCH_X
    const base = if circle then CIRCLE_BASE_RADIUS else BASE_RADIUS
    const hubInMiddle = circle and hub ~= nil

    const sectors: { number } = {}
    const starts: { number } = {}
    local firstSector = 0
    for index in branches do
        sectors[index] = if total > 0 then span * weights[index] / total else 0
        if firstSector == 0 then
            firstSector = sectors[index]
        end
    end
    local angle = if circle then 270 - firstSector / 2 else ARC_START
    for index in branches do
        starts[index] = angle
        angle += sectors[index]
    end

    -- Each ring sits one step past the last, and further out when its nodes would crowd
    const radius: { [number]: number } = {}
    for d = 0, maxDepth do
        local r = base + d * RING_STEP
        if d > 0 then
            r = math.max(r, radius[d - 1] + RING_STEP)
        end
        local tightest = math.huge
        for index in branches do
            const ids = rings[index][d]
            if ids and sectors[index] > 0 then
                tightest = math.min(tightest, sectors[index] / #ids)
            end
        end
        if tightest < math.huge then
            r = math.max(r, MIN_GAP / math.rad(tightest))
        end
        radius[d] = r
    end

    -- Angles run clockwise from the right, mirrored so the tree grows down from the
    -- emblem
    const function at(r: number, degrees: number): Vector2
        const rad = math.rad(degrees)
        return Vector2.new(math.cos(rad) * r * stretch, -math.sin(rad) * r)
    end

    const centers: { [string]: Vector2 } = {}
    const labels: { Label } = {}
    if hub then
        centers[hub] = if hubInMiddle then Vector2.zero else at(radius[0], 270)
    end
    const angleOf: { [string]: number } = {}
    for index, branch in branches do
        const sector = sectors[index]
        if sector == 0 then
            continue
        end
        local deepest = 0
        for d = 0, maxDepth do
            const ids = rings[index][d]
            if not ids then
                continue
            end
            -- Order each ring by where its parents sit, so links fan out instead of
            -- crossing
            const pull: { [string]: number } = {}
            for i, nodeId in ids do
                local sum, count = 0, 0
                for _, parentId in tree.Nodes[nodeId].Parents do
                    const parentAngle = angleOf[parentId]
                    if parentAngle then
                        sum += parentAngle
                        count += 1
                    end
                end
                pull[nodeId] = if count > 0 then sum / count else starts[index] + sector * i / #ids
            end
            table.sort(ids, function(a: string, b: string): boolean
                return pull[a] < pull[b]
            end)
            for i, nodeId in ids do
                angleOf[nodeId] = starts[index] + sector * (i - 0.5) / #ids
                centers[nodeId] = at(radius[d], angleOf[nodeId])
            end
            deepest = math.max(deepest, d)
        end
        const labelAngle = starts[index] + sector / 2
        table.insert(labels, {
            Name = branch.Name,
            Angle = labelAngle,
            Radius = radius[deepest],
            HalfWidth = #branch.Name * LABEL_CHAR_WIDTH / 2,
            Position = at(radius[deepest] + LABEL_GAP, labelAngle)
        })
    end

    -- Each label sits just past its branch's last ring, pushed out until it clears every
    -- node
    for _, label in labels do
        local push = LABEL_GAP
        while push < LABEL_GAP * 6 do
            local clear = true
            for _, point in centers do
                const away = point - label.Position
                if
                    math.abs(away.X) < label.HalfWidth + SLOT / 2
                    and math.abs(away.Y) < LABEL_HALF_HEIGHT + SLOT / 2
                then
                    clear = false
                    break
                end
            end
            if clear then
                break
            end
            push += 12
            label.Position = at(label.Radius + push, label.Angle)
        end
    end

    -- Bounds of everything drawn, so the canvas is exactly as big as the tree
    local low = Vector2.new(-170, -EMBLEM_HEIGHT * 0.75 - 76)
    local high = Vector2.new(170, EMBLEM_HEIGHT * 0.75 + 40)
    for _, point in centers do
        low = minVector(low, point - Vector2.one * (SLOT / 2 + 12))
        high = maxVector(high, point + Vector2.one * (SLOT / 2 + 12))
    end
    for _, label in labels do
        low = minVector(low, label.Position - Vector2.new(label.HalfWidth, LABEL_HALF_HEIGHT))
        high = maxVector(high, label.Position + Vector2.new(label.HalfWidth, LABEL_HALF_HEIGHT))
    end
    const offset = Vector2.one * MARGIN - low
    for nodeId, point in centers do
        centers[nodeId] = point + offset
    end
    for _, label in labels do
        label.Position += offset
    end
    const size = high - low + Vector2.one * MARGIN * 2

    return {
        Tree = tree,
        Centers = centers,
        Depths = depthOf,
        Labels = labels,
        Center = offset,
        Hub = if hubInMiddle then hub else nil,
        Rings = radius,
        Stretch = stretch,
        Circle = circle,
        Width = size.X,
        Height = size.Y
    }
end

return table.freeze(TreeLayout)
