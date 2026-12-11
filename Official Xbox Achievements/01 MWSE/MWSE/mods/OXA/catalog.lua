local function journal(id, stage)
    return function(state)
        return state.journal(id) >= stage
    end
end

local function exact(id, stage)
    return function(state)
        return state.journal(id) == stage
    end
end

local function faction(id, rank)
    return function(state)
        return state.rank(id) >= (rank or 1)
    end
end

local function global(id, minimum)
    return function(state)
        return state.global(id) >= (minimum or 1)
    end
end

local function level(value)
    return function(state)
        return state.level() >= value
    end
end

local function any(...)
    local checks = {...}
    return function(state)
        for _, check in ipairs(checks) do
            if check(state) then return true end
        end
        return false
    end
end

local function all(...)
    local checks = {...}
    return function(state)
        for _, check in ipairs(checks) do
            if not check(state) then return false end
        end
        return true
    end
end

return {
    {"blades", "On Caius's Business", "Join the Blades", 10, false, any(faction("blades"), journal("a1_1_findspymaster", 14))},
    {"fighters", "Guild Oath", "Join the Fighters Guild", 10, false, faction("fighters guild")},
    {"mages", "Apprentice of the Arcane", "Join the Mages Guild", 10, false, faction("mages guild")},
    {"thieves", "A Thief's Welcome", "Join the Thieves Guild", 10, false, faction("thieves guild")},
    {"tong", "Seal of Mephala", "Join the Morag Tong", 10, false, faction("morag tong")},
    {"cult", "Cult Oath", "Join the Imperial Cult", 10, false, faction("imperial cult")},
    {"sleepers", "Sleepers Awake", "Discover any Sixth House base", 15, true, any(global("oxa_sleepers"), journal("a2_2_6thhouse", 50))},
    {"corprus", "Cure Beyond Cure", "Receive the Corprus Cure", 25, true, journal("a2_3_corpruscure", 50)},
    {"incarnate", "Path of the Incarnate", "Complete the Path of the Incarnate", 20, true, journal("a2_6_incarnate", 50)},
    {"hortator", "Counsel of the Great Houses", "Become Hortator of House Hlaalu, House Redoran, and House Telvanni", 25, true,
        all(journal("b5_redoranhort", 50), journal("b6_hlaaluhort", 50), journal("b7_telvannihort", 50))},
    {"nerevarine", "Voice of the Ashkhan", "Be named Nerevarine by all four Ashlander tribes", 25, true,
        all(journal("b1_unifyurshilaku", 50), journal("b2_ahemmusasafe", 50),
            journal("b3_zainabbride", 50), journal("b4_killwarlovers", 50))},
    {"wraithguard", "The Warrior-Poet", "Meet Vivec and receive Wraithguard", 25, true, journal("b8_meetvivec", 50)},
    {"clean_hands", "Clean Hands", "Complete \"Remove Sjoring's Supporters\" for Percius Mercius", 20, true, journal("fg_killcronies", 100)},
    {"fighters_master", "Master of the Fighters", "Become Master of the Fighters Guild", 20, true, faction("fighters guild", 10)},
    {"spy", "Telvanni Counterplot", "Expose the Telvanni spy within the Mages Guild", 20, true, exact("mg_spycatch", 100)},
    {"archmage", "Trebonius Deposed", "Become Arch-Mage of the Mages Guild", 20, true, faction("mages guild", 10)},
    {"bal_molagmer", "Bal Molagmer's Charge", "Complete your first Bal Molagmer duty", 15, true, exact("tg_ss_greedyslaver", 100)},
    {"master_thief", "King of the Thieves", "Become Master Thief of the Thieves Guild", 20, true, faction("thieves guild", 10)},
    {"threads", "Threads of the Webspinner", "Give Eno Hlaalu all 26 Sanguine items", 20, true, global("threadswebspinner", 26)},
    {"writs", "Mephala's Final Word", "Complete the Morag Tong Grandmaster writs", 20, true,
        all(journal("mt_writbaladas", 100), journal("mt_writbero", 100), journal("mt_writtherana", 100), journal("mt_writvarro", 100))},
    {"apostle", "Apostle's Gift", "Earn the Boots of the Apostle from the Imperial Cult", 15, true,
        any(exact("ic26_amanin", 50), exact("ic26_amanin", 60))},
    {"graces", "Seven Graces", "Complete the Seven Graces Pilgrimage", 20, true, journal("tt_sevengraces", 100)},
    {"house", "Sworn to a House", "Join House Hlaalu, House Redoran, or House Telvanni", 15, false,
        any(faction("hlaalu"), faction("redoran"), faction("telvanni"))},
    {"stronghold", "Hearth and Hall", "Build your Great House stronghold to its final stage", 20, true,
        any(journal("hh_stronghold", 300), journal("hr_stronghold", 300), journal("ht_stronghold", 300))},
    {"talos", "Talos Conspiracy", "Uncover the Talos Cult Conspiracy in the Imperial Legion", 20, true, journal("il_talostreason", 50)},
    {"mail", "Lord's Mail", "Earn the Lord's Mail from the Imperial Legion", 20, true, journal("il_knightshield", 50)},
    {"level10", "Outlander No More", "Reach level 10", 15, false, level(10)},
    {"level25", "Champion of Vvardenfell", "Reach level 25", 20, false, level(25)},
    {"caravan", "Caravan Circuit", "Use a silt strider at all 9 ports in Vvardenfell", 15, false, global("oxa_caravan", 9)},
    {"vampire", "Blood of the Clan", "Become a vampire of one of Vvardenfell's three clans", 15, true,
        any(global("vampclan"), journal("ms_vampirecure", 50))},
    {"mournhold", "Midnight in Mournhold", "Reach Mournhold after the Dark Brotherhood attack", 20, true, journal("tr_dbattack", 60)},
    {"sotha_sil", "Clockwork Witness", "Find Sotha Sil's corpse in the Clockwork City", 20, true, journal("tr_sothasil", 50)},
    {"khuul", "North of Khuul", "Travel to Solstheim from Khuul", 15, false, global("oxa_khuul")},
    {"werewolf", "Moonlit Curse", "Become a werewolf on Solstheim", 20, true,
        any(global("oxa_werewolf"), exact("bm_skaalattack", 95), journal("bm_wolfgiver", 120))},
    {"factor", "Factor's Fortune", "Become Factor of the East Empire Company in Raven Rock", 20, true,
        any(faction("east empire company", 9), journal("co_13", 70), journal("co_13a", 60))},
    {"heart", "Fire on Red Mountain", "Defeat Dagoth Ur and destroy the Heart of Lorkhan", 90, true, journal("c3_destroydagoth", 20)},
    {"patriarch", "Temple Patriarch", "Complete the Tribunal Temple questline", 30, true, journal("tt_assarnibibi", 110)},
    {"council", "Council Ascendant", "Become the head of your Great House", 30, true,
        any(faction("hlaalu", 10), faction("redoran", 10), faction("telvanni", 10))},
    {"shrines", "Favors of Oblivion", "Complete all 7 Daedric shrine quests in Vvardenfell", 30, true,
        all(exact("da_azura", 30), journal("da_boethiah", 70), journal("da_malacath", 70), journal("da_mehrunes", 40),
            journal("da_mephala", 60), journal("da_molagbal", 30), journal("da_sheogorath", 70))},
    {"almalexia", "Tribunal's End", "Defeat Almalexia and complete the Tribunal main quest", 50, true, journal("tr_sothasil", 110)},
    {"hircine", "Hircine's Game", "Complete the Bloodmoon main quest", 50, true, journal("bm_wildhunt", 100)},
    {"level50", "Ashkhan of Deeds", "Reach level 50", 15, false, level(50)},
    {"propylon", "Propylon Scholar", "Collect all 10 propylon indices", 10, false, global("oxa_propylon")},
    {"skill", "Mastery of the Craft", "Raise any skill to 100", 10, false, function(state) return state.maxSkill() >= 100 end},
    {"racers", "Feathers in the Ash", "Kill 10 cliff racers within 5 minutes", 10, false, global("oxa_racers")},
    {"flight", "Wizardfall", "Use one Scroll of Icarian Flight and survive the landing", 10, false, global("oxa_flight")},
    {"courier", "Blind Courier", "On foot, no fast travel: Caldera to Ald'ruhn in the Boots of Blinding Speed", 10, false, global("oxa_courier")},
    {"karstaag", "King of Castle Karstaag", "Defeat Karstaag", 15, true, journal("bm_wildhunt", 82)},
    {"gaenor", "Gold No Shelter", "Defeat Gaenor", 10, true, journal("ms_natural", 40)},
    {"vivec", "The Other Prophecy", "Kill Vivec", 10, true, global("oxa_vivec")},
}
