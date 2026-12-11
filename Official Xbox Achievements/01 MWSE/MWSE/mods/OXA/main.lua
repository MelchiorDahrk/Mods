local framework = include("sb_achievements.interop")
if not framework then return end

local catalog = require("OXA.catalog")
local tracking = require("OXA.tracking")
local checks = {}
local progress, departure, previous, results
local accumulator = 0

local function global(id)
    return tes3.getGlobal(id) or 0
end

local function setFlag(id, value)
    if global(id) < value then tes3.setGlobal(id, value) end
end

local state = {
    journal = function(id) return tes3.getJournalIndex({id = id}) or 0 end,
    rank = function(id)
        local faction = tes3.getFaction(id)
        return faction and faction.playerJoined and faction.playerRank + 1 or 0
    end,
    global = global,
    level = function() return tes3.player.object.level end,
    maxSkill = function()
        local maximum = 0
        for skill = 0, 26 do
            maximum = math.max(maximum, tes3.mobilePlayer:getSkillStatistic(skill).base)
        end
        return maximum
    end,
}

local function checkKhuulProximity()
    if global("oxa_khuul") > 0 then return end
    local position = tes3.player.position
    for _, cell in ipairs(tes3.getActiveCells()) do
        for reference in cell:iterateReferences(tes3.objectType.npc, false) do
            if reference.baseObject.id:lower() == "basks_in_the_sun" and position:distance(reference.position) <= 512 then
                setFlag("oxa_khuul", 1)
                return
            end
        end
    end
end

local function evaluate()
    checkKhuulProximity()
    local stored = tes3.player.data.achievements
    for id, check in pairs(checks) do
        if stored[id] ~= true and not results[id] then
            results[id] = check(state)
        end
    end
end

event.register("initialized", function()
    local category = framework.registerCategory("Official")
    for _, entry in ipairs(catalog) do
        local key, title, desc, _, hidden, check = unpack(entry)
        local id = "oxa_" .. key
        checks[id] = check
        local icon = "Icons\\OXA\\q\\" .. key .. ".dds"
        framework.registerAchievement({
            id = id, category = category, title = title, desc = desc, icon = icon, colour = framework.colours.gold,
            configDesc = hidden and (framework.configDesc.groupHidden or framework.configDesc.hideDesc) or framework.configDesc.showDesc,
            lockedDesc = hidden and framework.lockedMessage.xboxSecret or nil,
            condition = function() return results and results[id] == true end,
        })
    end
end, {priority = framework.priority + 1})

event.register("loaded", function()
    progress, departure, previous, results = nil, nil, nil, nil
    accumulator = 0
    if tes3.getGlobal("oxa_racers") == nil then return end
    local data = tes3.player.data
    data.oxa = data.oxa or {}
    data.achievements = data.achievements or {}
    for id in pairs(checks) do
        if data.achievements[id] == nil then data.achievements[id] = false end
    end
    progress, results = data.oxa, {}
    evaluate()
end, {priority = framework.priority + 1})

event.register("damaged", function(e)
    if progress and global("oxa_racers") == 0 and e.killingBlow and e.attackerReference == tes3.player
        and tracking.isRacer(e.reference.object.id:lower()) then
        tracking.recordRacer(progress, setFlag)
    end
end)

event.register("magicCasted", function(e)
    if progress and e.caster == tes3.player and global("oxa_flight") == 0
        and e.source.id:lower() == "sc_icarianflight_en" then
        tracking.castFlight(progress)
    end
end)

local travelMenu = "MenuServiceTravel"

local function goldCount()
    return tes3.getItemCount({reference = tes3.player, item = "gold_001"})
end

local function beginDeparture(reference)
    local provider = reference and reference.object.id:lower()
    if not progress or not provider or not tracking.ports[provider] or global("oxa_caravan") >= 9 then
        return
    end
    return {
        provider = provider, gold = goldCount(), origin = tes3.player.position:copy(),
        markers = {}, elapsed = 0,
    }
end

-- The menu is fully built here. The price hook can fire before it exists,
-- so do not rely on that hook as the only way to start observing a trip.
event.register("uiActivated", function()
    local actor = tes3ui.getServiceActor()
    local reference = actor and actor.reference
    departure = beginDeparture(reference)
    if not departure then return end

    local config = reference.object.aiConfig
    for _, destination in ipairs(config and config.travelDestinations or {}) do
        local marker = destination.marker
        if marker then
            departure.markers[#departure.markers + 1] = marker.position:copy()
        end
    end
end, {filter = travelMenu})

event.register("calcTravelPrice", function(e)
    if not progress or not e.destination or not e.reference then return end
    local actor = tes3ui.getServiceActor()
    if not tes3ui.findMenu(travelMenu) and not (actor and actor.reference == e.reference) then return end
    local provider = e.reference.object.id:lower()
    if not departure or departure.provider ~= provider then
        departure = beginDeparture(e.reference)
    end
    if departure then
        local position = e.destination.position
        for _, marker in ipairs(departure.markers) do
            if tracking.distanceSquared(marker, position) < 1 then return end
        end
        departure.markers[#departure.markers + 1] = position:copy()
    end
end, {priority = 1000})

event.register("simulate", function(e)
    if not progress then return end
    local player, actor = tes3.player, tes3.mobilePlayer
    local current, cell = player.position, player.cell
    if not cell then return end
    local alive = actor.health.current > 0
    local jumped = previous and tracking.distanceSquared(previous, current) > 1024^2
    if departure then
        local provider = departure.provider
        local arrived = false
        if not cell.isInterior and goldCount() < departure.gold
            and tracking.distanceSquared(departure.origin, current) > 1024^2 then
            for _, marker in ipairs(departure.markers) do
                if tracking.distanceSquared(marker, current) < 96^2 then
                    tracking.recordTrip(progress, provider, setFlag)
                    jumped, arrived = true, true
                    break
                end
            end
        end
        if arrived then
            departure = nil
        elseif not tes3ui.findMenu(travelMenu) then
            -- Payment, cell and position can become observable on different frames.
            departure.elapsed = departure.elapsed + e.delta
            if departure.elapsed > 2 then departure = nil end
        end
    end

    progress.clock = (progress.clock or 0) + e.delta
    if global("oxa_flight") == 0 then
        local grounded = actor.lastGroundZ < -10000 and not actor.isFlying and not actor.isSwimming
        tracking.updateFlight(progress, grounded, not alive or jumped or actor.isSwimming or actor.isFlying, current.z, setFlag)
    end
    if global("oxa_courier") == 0 then
        local boots = tes3.getEquippedItem({actor = player, slot = tes3.armorSlot.boots})
        local valid = alive and not cell.isInterior and not actor.isFlying and not actor.isSwimming
            and boots and tracking.isBoots(boots.object.id:lower())
        tracking.updateCourier(progress, current, valid, jumped, setFlag)
    end
    previous = current:copy()

    accumulator = accumulator + e.delta
    if accumulator >= 0.5 then
        accumulator = 0
        if global("oxa_werewolf") == 0 and global("pcwerewolf") > 0
            and tracking.isSolstheim(cell.region and cell.region.id, cell.name) then
            setFlag("oxa_werewolf", 1)
        end
        evaluate()
    end
end)
