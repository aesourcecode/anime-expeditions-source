local OfferState = {}

function OfferState.IsFinite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function OfferState.Availability(startsAt, endsAt, now)
    if OfferState.IsFinite(startsAt) and now < startsAt then
        return "Upcoming"
    end
    if OfferState.IsFinite(endsAt) and now >= endsAt then
        return "Ended"
    end
    return "Active"
end

function OfferState.FormatRemaining(seconds)
    local total = math.max(math.ceil(seconds), 0)
    local days = math.floor(total / 86400)
    local hours = math.floor(total / 3600) % 24
    local minutes = math.floor(total / 60) % 60
    local remainder = total % 60
    local clock = string.format("%02d:%02d:%02d", hours, minutes, remainder)
    return if days > 0 then `{days}d {clock}` else clock
end

function OfferState.TimerText(startsAt, endsAt, now)
    local availability = OfferState.Availability(startsAt, endsAt, now)
    if availability == "Upcoming" then
        return "Starts in " .. OfferState.FormatRemaining(startsAt - now)
    elseif availability == "Ended" then
        return "Offer Ended"
    elseif OfferState.IsFinite(endsAt) then
        return "Ends in " .. OfferState.FormatRemaining(endsAt - now)
    end
    return nil
end

function OfferState.CanPurchase(available, purchasable, eligible, price, productId, busy)
    return available == "Active"
        and purchasable == true
        and eligible == true
        and OfferState.IsFinite(price)
        and price >= 0
        and OfferState.IsFinite(productId)
        and productId > 0
        and not busy
end

return OfferState
