--[[

PaymentMessageLog

Builds application-owned payment message logs and connects them to ProfileStore attempts.
Transport is injected. Production dispatch prefixes a Roblox Secrets Store endpoint path
with an explicitly configured HTTPS origin. Secrets never become printable strings.

--]]

const t = require("@packages/t")
const CONTEXT_CHECK = t.interface({
    JobId = t.string,
    Players = t.array(t.interface({ Name = t.string, UserId = t.number }))
})
const PaymentMessageLog = {}

export type Context = {
    JobId: string,
    Players: { { Name: string, UserId: number } }
}

-- Pure selection and payload construction. Does not mutate the message or context.
function PaymentMessageLog.build(profileKey: string, message: any, context: Context): (any?, string?)
    assert(t.string(profileKey))
    assert(t.table(message))
    assert(CONTEXT_CHECK(context))

    if message.Type ~= "StoreProduct" and message.Type ~= "GamePayment" then
        return nil, nil
    end

    const suspects = {}
    for _, player in context.Players do
        table.insert(suspects, `{player.Name} ({player.UserId})`)
    end
    const suspectText = if #suspects > 0 then table.concat(suspects, ", ") else "None"
    const jobId = if context.JobId ~= "" then context.JobId else "Studio"
    const detail = message.ProductKey or message.GamePayment
    const warning =
        `[OfflineGrantLog] type={message.Type} target={profileKey} detail={tostring(detail)} jobId={jobId} suspects={suspectText}`

    return {
        username = "Anime Expeditions",
        embeds = {
            {
                title = "Offline Grant Sent",
                color = 0xFF3B30,
                fields = {
                    { name = "Type", value = tostring(message.Type), inline = true },
                    { name = "Target UserId", value = tostring(profileKey), inline = true },
                    { name = "Detail", value = tostring(detail), inline = true },
                    { name = "Server JobId", value = jobId, inline = false },
                    { name = "Players In Server (suspects)", value = suspectText, inline = false }
                }
            }
        }
    },
        warning
end

-- The package schedules this listener with its existing yield-safe signal runner.
function PaymentMessageLog.attach(
    signal: any,
    getContext: () -> Context,
    dispatch: (any) -> (),
    writeWarning: (string) -> ()
)
    assert(t.interface({ Connect = t.callback })(signal))
    assert(t.callback(getContext))
    assert(t.callback(dispatch))
    assert(t.callback(writeWarning))

    return signal:Connect(function(_storeName: string, profileKey: string, message: any)
        -- Avoid capturing players or invoking transport for unrelated messages.
        if message.Type ~= "StoreProduct" and message.Type ~= "GamePayment" then
            return
        end
        const payload, warning = PaymentMessageLog.build(profileKey, message, getContext())
        writeWarning(warning :: string)
        dispatch(payload)
    end)
end

-- Resolve the secret when creating a dispatch, not when loading ProfileStore. Raw engine
-- errors and response bodies are deliberately not emitted, since they can contain
-- endpoint or request details. This does not suppress signal callback errors.
function PaymentMessageLog.createSecretDispatch(httpService: any, origin: string, secretName: string): (any) -> ()
    assert(
        t.union(t.Instance, t.interface({ GetSecret = t.callback, JSONEncode = t.callback, RequestAsync = t.callback }))(
            httpService
        )
    )
    assert(t.string(origin))
    assert(t.string(secretName))
    assert(
        string.match(origin, "^https://[%w%.%-]+/?$") and string.sub(origin, -1) == "/",
        "Payment logging requires an explicit HTTPS origin ending in a slash, without a path, query, or credentials."
    )
    assert(secretName ~= "", "Payment logging requires a nonempty endpoint Secret Store name.")

    const found, endpoint = pcall(function()
        return httpService:GetSecret(secretName):AddPrefix(origin)
    end)
    assert(
        found,
        "Payment logging endpoint secret is unavailable. Configure its value and allowed domain in Roblox Secrets Store."
    )

    return function(payload: any)
        assert(t.table(payload))
        const body = httpService:JSONEncode(payload)
        const success, response = pcall(function()
            return httpService:RequestAsync({
                Url = endpoint,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = body
            })
        end)
        assert(success, "Payment logging request failed. Check HTTP access and the endpoint secret's allowed domain.")
        assert(response.Success, `Payment logging endpoint rejected the request with status {response.StatusCode}.`)
    end
end

return PaymentMessageLog
