local M = {}

M.ports = {
    ["navam veran"] = "Ald-ruhn",
    ["selvil sareloth"] = "Balmora",
    ["punibi yahaz"] = "Gnisis",
    ["seldus nerendus"] = "Khuul",
    ["daras aryon"] = "Maar Gan",
    ["dilami androm"] = "Molag Mar",
    ["darvame hleran"] = "Seyda Neen",
    ["folsi thendas"] = "Suran",
    ["adondasi sadalvel"] = "Vivec",
}

local solstheimRegions = {
    ["felsaad coast region"] = true, ["moesring mountains region"] = true,
    ["isinfier plains region"] = true, ["hirstaang forest region"] = true, ["brodir grove region"] = true,
}

function M.isSolstheim(region, cellName)
    if region and solstheimRegions[region:lower()] then return true end
    local name = (cellName or ""):lower()
    for _, prefix in ipairs({"solstheim,", "fort frostmoth", "raven rock", "skaal village",
                              "thirsk", "castle karstaag", "mortrag glacier"}) do
        if name:sub(1, #prefix) == prefix then return true end
    end
    return false
end

function M.isRacer(id)
    return id == "cliff racer" or id == "cliff racer_diseased" or id == "cliff racer_blighted"
end

function M.isBoots(id)
    return id == "boots of blinding speed[unique]" or id == "boots of blinding speed_x"
end

function M.distanceSquared(a, b)
    return (a.x - b.x)^2 + (a.y - b.y)^2
end

function M.recordTrip(data, provider, setFlag)
    if provider == "s'virr" then
        setFlag("oxa_khuul", 1)
    elseif M.ports[provider] then
        data.ports = data.ports or {}
        data.ports[M.ports[provider]] = true
        local count = 0
        for _ in pairs(data.ports) do count = count + 1 end
        setFlag("oxa_caravan", count)
    end
end

function M.recordRacer(data, setFlag)
    local clock = data.clock or 0
    local window = {}
    for _, time in ipairs(data.kills or {}) do
        if clock - time <= 300 then window[#window + 1] = time end
    end
    window[#window + 1] = clock
    if #window >= 10 then
        setFlag("oxa_racers", 1)
        data.kills = nil
    else
        data.kills = window
    end
end

-- Both towns have named exterior cells in the base game. Use their grid
-- coordinates as well so a translated or renamed exterior still works.
function M.updateCourier(data, current, valid, teleported, setFlag)
    local x, y = math.floor(current.x / 8192), math.floor(current.y / 8192)
    if teleported or not valid then
        data.walk = nil
        return
    end
    if x == -2 and y == 2 then
        data.walk = true
    elseif data.walk and ((x == -2 and (y == 6 or y == 7)) or (x == -3 and y == 6)) then
        setFlag("oxa_courier", 1)
        data.walk = nil
    end
end

function M.castFlight(data)
    data.flight = { deadline = (data.clock or 0) + 7 }
end

function M.updateFlight(data, grounded, invalid, z, setFlag)
    local flight = data.flight
    if not flight then return end
    if invalid then
        data.flight = nil
    elseif flight.airborne and grounded then
        if flight.climbed then setFlag("oxa_flight", 1) end
        data.flight = nil
    elseif not flight.airborne and (data.clock or 0) > flight.deadline then
        data.flight = nil
    elseif not grounded then
        flight.airborne = true
        flight.start = flight.start or z
        if z >= flight.start + 48 then flight.climbed = true end
    end
end

return M
