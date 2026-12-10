local CarouselController = {}
CarouselController.__index = CarouselController

function CarouselController.new(interval)
    return setmetatable({
        Interval = math.max(interval or 5, 1),
        Selected = nil,
        NextAdvance = nil,
        Paused = false
    }, CarouselController)
end

function CarouselController:Update(keys, now, paused)
    local index = table.find(keys, self.Selected)
    if #keys == 0 then
        self.Selected = nil
        self.NextAdvance = nil
        self.Paused = paused
        return nil
    end
    if not index then
        self.Selected = keys[1]
        self.NextAdvance = now + self.Interval
        index = 1
    end
    if paused or self.Paused or #keys == 1 then
        self.NextAdvance = now + self.Interval
    elseif self.NextAdvance and now >= self.NextAdvance then
        self.Selected = keys[index % #keys + 1]
        self.NextAdvance = now + self.Interval
    end
    self.Paused = paused
    return self.Selected
end

function CarouselController:Select(keys, key, now)
    if table.find(keys, key) then
        self.Selected = key
        self.NextAdvance = now + self.Interval
    end
    return self.Selected
end

function CarouselController:Move(keys, direction, now)
    if #keys == 0 then
        return nil
    end
    local index = table.find(keys, self.Selected) or 1
    return self:Select(keys, keys[(index - 1 + direction) % #keys + 1], now)
end

return CarouselController
