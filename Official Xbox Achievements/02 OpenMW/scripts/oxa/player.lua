local core = require("openmw.core")
local I = require("openmw.interfaces")
local player = require("openmw.self")
local Actor = require("openmw.types").Actor
local tracking = require("scripts.oxa.tracking")
local routes = require("scripts.oxa.routes")
local enabled = core.contentFiles.has("Official Xbox Achievements.ESP")
local done, progress = {}, {}
local trip
local activeFlight, wasTeleported = false, false

local function setFlag(id, value)
    core.sendGlobalEvent("OXA_Flag", {id = id, value = value})
end

local function gold()
    return Actor.inventory(player):countOf("gold_001")
end

local function uiModeChanged(event)
    if not enabled then return end
    if event.newMode == "Travel" then
        trip = nil
        local merchant = event.arg
        local provider = merchant and merchant.recordId
        if provider and routes[provider] then
            trip = {provider = provider, gold = gold()}
        end
    end
end

local function onTeleported()
    wasTeleported = true
    if not trip then return end
    if player.cell and player.cell.isExterior and gold() < trip.gold then
        for _, marker in ipairs(routes[trip.provider]) do
            if tracking.distanceSquared(marker, player.position) < 96^2 then
                tracking.recordTrip(progress, trip.provider, setFlag)
                break
            end
        end
    end
    trip = nil
end

local function onUpdate(dt)
    if not enabled or not player.cell then return end
    if trip and I.UI.getMode() ~= "Travel" then
        trip.afterMenu = (trip.afterMenu or 0) + dt
        if trip.afterMenu > 0.25 then trip = nil end
    end
    progress.clock = (progress.clock or 0) + dt
    local alive = Actor.stats.dynamic.health(player).current > 0
    local swimming = Actor.isSwimming(player)
    local levitating = Actor.activeEffects(player):getEffect(core.magic.EFFECT_TYPE.Levitate).magnitude > 0
    if not done.oxa_flight then
        local flight = Actor.activeSpells(player):isSpellActive("sc_icarianflight")
        if flight and not activeFlight then tracking.castFlight(progress) end
        tracking.updateFlight(progress, Actor.isOnGround(player), not alive or swimming or levitating or wasTeleported,
            player.position.z, setFlag)
        activeFlight = flight
    end
    if not done.oxa_courier then
        local boots = Actor.getEquipment(player, Actor.EQUIPMENT_SLOT.Boots)
        local valid = alive and player.cell.isExterior and not swimming and not levitating
            and boots and tracking.isBoots(boots.recordId)
        tracking.updateCourier(progress, player.position, valid, wasTeleported, setFlag)
    end
    wasTeleported = false
end

local function claim(data)
    if not I.storageUtils then return end
    done[data.id] = true
    player:sendEvent("gettingAchievement", data)
end

return {
    engineHandlers = {
        onUpdate = onUpdate,
        onTeleported = onTeleported,
        onSave = function() return progress end,
        onLoad = function(data)
            progress, done, trip = data or {}, {}, nil
            activeFlight, wasTeleported = false, false
        end,
    },
    eventHandlers = { UiModeChanged = uiModeChanged, OXA_Claim = claim },
}
