local core = require("openmw.core")
local self = require("openmw.self")
local types = require("openmw.types")
local combat = require("openmw.interfaces").Combat
local Actor = types.Actor
local reported
local hitBy, hitTime, spellCaster

local damage = {}
for _, name in ipairs({"DamageHealth", "DrainHealth", "AbsorbHealth", "FireDamage", "FrostDamage", "ShockDamage", "Poison", "SunDamage"}) do
    local effect = core.magic.EFFECT_TYPE[name]
    if effect then damage[effect] = true end
end

combat.addOnHitHandler(function(attack)
    if attack.successful and attack.damage and (attack.damage.health or 0) > 0 then
        hitBy, hitTime = attack.attacker, core.getSimulationTime()
    end
end)

local function damagingCaster()
    local caster
    for _, spell in pairs(Actor.activeSpells(self)) do
        for _, effect in ipairs(spell.effects) do
            if damage[effect.id] and effect.magnitudeThisFrame > 0 then
                if caster and caster ~= spell.caster then return nil end
                caster = spell.caster
                break
            end
        end
    end
    return caster
end

return {
    engineHandlers = {
        onActive = function() reported = Actor.isDead(self) end,
        onUpdate = function()
            if reported then return end
            if Actor.isDead(self) then
                reported = true
                local time = core.getSimulationTime()
                local killer = hitTime and time - hitTime < 0.15 and hitBy or damagingCaster() or spellCaster
                if killer and killer:isValid() and types.Player.objectIsInstance(killer) then
                    core.sendGlobalEvent("OXA_RacerKilled", {player = killer})
                end
            else
                spellCaster = damagingCaster()
            end
        end,
    },
}
