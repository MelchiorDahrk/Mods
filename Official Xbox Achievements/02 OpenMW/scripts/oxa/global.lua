local core = require("openmw.core")
local world = require("openmw.world")
local types = require("openmw.types")
local tracking = require("scripts.oxa.tracking")
local catalog = require("scripts.oxa.catalog")

local racerScript = "scripts/oxa/racer.lua"
local enabled = core.contentFiles.has("Official Xbox Achievements.ESP")
local elapsed = 0
local progress, sent = {}, {}
local achievements

local function globals(player)
    return world.mwscript.getGlobalVariables(player)
end

local function read(values, id)
    return values[id] or 0
end

local function write(values, id, value)
    if value > read(values, id) then values[id] = value end
end

local function setFlag(data)
    local player = world.players[1]
    if enabled and player then write(globals(player), data.id, data.value) end
end

local function onActorActive(actor)
    local player = world.players[1]
    if enabled and player and tracking.isRacer(actor.recordId) and not types.Actor.isDead(actor)
        and read(globals(player), "oxa_racers") == 0 and not actor:hasScript(racerScript) then
        actor:addScript(racerScript)
    end
end

local function racerKilled(data)
    local player = world.players[1]
    if not enabled or not player or player ~= data.player then return end
    local values = globals(player)
    if read(values, "oxa_racers") == 0 then
        tracking.recordRacer(progress, function(id, value) write(values, id, value) end)
    end
end

local function evaluate(player, values)
    -- Use the same registration data that OMW Achievements displays.
    achievements = achievements or require("scripts.omw_achievements.achievements.oxa")
    local quests = types.Player.quests(player)
    local state = {
        global = function(id) return read(values, id) end,
        journal = function(id)
            local quest = quests[id]
            return quest and quest.stage or 0
        end,
        rank = function(id) return types.NPC.getFactionRank(player, id) end,
        level = function() return types.Actor.stats.level(player).current end,
        maxSkill = function()
            local maximum = 0
            for _, skill in ipairs(core.stats.Skill.records) do
                maximum = math.max(maximum, types.NPC.stats.skills[skill.id](player).base)
            end
            return maximum
        end,
    }
    for index, row in ipairs(catalog) do
        local claim = achievements[index]
        if not sent[claim.id] and row[6](state) then
            sent[claim.id] = true
            player:sendEvent("OXA_Claim", claim)
        end
    end
end

local function onUpdate(dt)
    local player = world.players[1]
    if not enabled or not player then return end
    progress.clock = (progress.clock or 0) + dt
    elapsed = elapsed + dt
    if elapsed < 0.5 then return end
    elapsed = 0
    local values = globals(player)
    local cell = player.cell
    if read(values, "oxa_werewolf") == 0 and read(values, "pcwerewolf") > 0 and cell
        and tracking.isSolstheim(cell.region, cell.name) then
        write(values, "oxa_werewolf", 1)
    end
    evaluate(player, values)
end

return {
    engineHandlers = {
        onActorActive = onActorActive,
        onUpdate = onUpdate,
        onSave = function() return progress end,
        onLoad = function(data) progress, sent, elapsed = data or {}, {}, 0 end,
    },
    eventHandlers = { OXA_Flag = setFlag, OXA_RacerKilled = racerKilled },
}
