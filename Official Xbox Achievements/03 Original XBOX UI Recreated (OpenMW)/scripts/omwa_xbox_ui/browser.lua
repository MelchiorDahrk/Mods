local core = require('openmw.core')
local I = require('openmw.interfaces')
local input = require('openmw.input')
local storage = require('openmw.storage')
local ui = require('openmw.ui')
local util = require('openmw.util')
local vfs = require('openmw.vfs')

if not core.contentFiles.has('omw-achievements.omwscripts') then
    return {}
end

local achievements = require('scripts.omw_achievements.achievements.achievements')
local progressBar = require('scripts.omw_achievements.ui.createProgressBar')
local settings = storage.playerSection('Settings/OmwAchievements/Options')
local l10n = core.l10n('OmwAchievements')
local button = input.CONTROLLER_BUTTON
local v2 = util.vector2
local filters = {'button_all_text', 'button_unlocked_text', 'button_locked_text'}
local mode = I.UI.MODE.Interface
local panel
local screen
local refresh = false
local filter, page, pages = 1, 1, 1

local function displayProgress(achievement, unlocked)
    local status = l10n(unlocked and filters[2] or filters[3])
    if achievement.type == 'unique' and achievement.id:sub(1, 4) == 'oxa_' then
        return status
    end
    local fraction = settings:get('progress_format') == 'fraction'
    local getProgress = fraction and progressBar.getFraction or progressBar.getPercentage
    local ok, value = pcall(getProgress, achievement.type, achievement.id)
    if not ok or value == nil then return status end
    return status .. '  ' .. tostring(value):gsub('\n', '') .. (fraction and '' or '%')
end

local function text(caption, x, y, width, height, size, header, wrap)
    local templates = I.MWUI.templates
    return {
        type = ui.TYPE.Text,
        template = header and templates.textHeader or templates.textNormal,
        props = {
            position = v2(x, y),
            size = v2(width, height),
            text = caption,
            textSize = size,
            autoSize = false,
            multiline = wrap == true,
            wordWrap = wrap == true,
        },
    }
end

local function render()
    refresh = false
    screen = ui.screenSize()
    local settingsScale = settings:get('ui_scaling_factor') or 1
    local scale = math.min(screen.y / 480 * util.clamp(settingsScale, 0.65, 1.4), screen.x / 620)
    local width = math.floor(math.min(screen.x * 0.92, 780 * scale))
    local inset = math.ceil(16 * scale)
    local headerHeight = math.ceil(56 * scale)
    local rowHeight = math.ceil(80 * scale)
    local footerHeight = math.ceil(54 * scale)
    local rowsPerPage = math.max(1, math.floor((screen.y * 0.92 - headerHeight - footerHeight) / rowHeight))
    local height = headerHeight + rowHeight * rowsPerPage + footerHeight

    local saved = I.storageUtils.getStorage('achievements')
    local showHidden = settings:get('show_hidden')
    local unlocked, locked, hiddenCount = {}, {}, 0
    for _, achievement in ipairs(achievements) do
        if saved:get(achievement.id) == true then
            unlocked[#unlocked + 1] = achievement
        elseif achievement.hidden and not showHidden then
            hiddenCount = hiddenCount + 1
        else
            locked[#locked + 1] = achievement
        end
    end

    local unlockedCount = #unlocked
    local rows = filter == 3 and locked or unlocked
    if filter == 1 then
        for _, achievement in ipairs(locked) do
            rows[#rows + 1] = achievement
        end
    end
    pages = math.max(1, math.ceil(#rows / rowsPerPage))
    page = math.min(page, pages)

    local font = math.max(10, math.floor(15 * scale))
    local titleFont = math.max(font, math.floor(19 * scale))
    local innerWidth = width - 2 * inset
    local heading = string.format('%s  %d/%d', l10n('header_text'), unlockedCount, #achievements)
    local children = {
        text(heading, inset, inset / 2, innerWidth, titleFont + 4, titleFont, true),
        text(l10n(filters[filter]) .. string.format('  (%d/%d)', page, pages),
            inset, inset / 2 + titleFont + 5, innerWidth, font + 4, font),
    }

    local first = (page - 1) * rowsPerPage + 1
    local iconSize = math.floor(40 * scale)
    local labelLeft = inset + iconSize + inset
    local labelWidth = width - inset - labelLeft
    for i = first, math.min(first + rowsPerPage - 1, #rows) do
        local achievement = rows[i]
        local top = headerHeight + (i - first) * rowHeight
        if achievement.icon and vfs.fileExists(achievement.icon) then
            children[#children + 1] = {
                type = ui.TYPE.Image,
                props = {
                    position = v2(inset, top + 2),
                    size = v2(iconSize, iconSize),
                    resource = ui.texture {path = achievement.icon},
                },
            }
        end
        local status = displayProgress(achievement, saved:get(achievement.id) == true)
        children[#children + 1] = text(achievement.name .. '  (' .. status .. ')',
            labelLeft, top, labelWidth, font + 5, font, true)
        children[#children + 1] = text(achievement.description,
            labelLeft, top + font + 5, labelWidth, rowHeight - font - 7, font, false, true)
    end

    if #rows == 0 then
        children[#children + 1] = text(l10n('thereis_empty_text'),
            inset, headerHeight, innerWidth, font + 4, font)
    end
    local footer = height - footerHeight
    if filter ~= 2 and hiddenCount > 0 then
        children[#children + 1] = text(l10n('hidden_achievements_count') .. hiddenCount,
            inset, footer, innerWidth, font + 4, font)
    end
    children[#children + 1] = text('D-pad Left / Right: Page    X: Filter    B: Close',
        inset, footer + footerHeight / 2, innerWidth, font + 4, font)

    local layout = {
        type = ui.TYPE.Container,
        layer = 'Windows',
        template = I.MWUI.templates.boxTransparentThick,
        props = {
            size = v2(width, height),
            relativePosition = v2(0.5, 0.5),
            anchor = v2(0.5, 0.5),
        },
        content = ui.content(children),
    }
    if panel then
        panel.layout = layout
        panel:update()
    else
        panel = ui.create(layout)
    end
end

local function dismiss()
    panel:destroy()
    panel = nil
end

local function close()
    dismiss()
    I.UI.removeMode(mode)
end

local function onControllerButtonPress(id)
    if not panel then
        if id == button.RightStick and I.UI.getMode() == nil and I.storageUtils then
            filter, page = 1, 1
            core.sendGlobalEvent('getGlobalVariableProgress')
            render()
            I.UI.addMode(mode, {windows = {}})
        end
        return
    end

    if id == button.B or id == button.RightStick then
        close()
    elseif id == button.X then
        filter, page = filter % #filters + 1, 1
        render()
    elseif id == button.DPadLeft and page > 1 then
        page = page - 1
        render()
    elseif id == button.DPadRight and page < pages then
        page = page + 1
        render()
    end
end

local function requestRefresh()
    refresh = panel ~= nil
end

return {
    engineHandlers = {
        onControllerButtonPress = onControllerButtonPress,
        onKeyPress = function(key)
            if not panel then return end
            if key.code == settings:get('toggle_omwa') then
                -- The stock browser handles its own hotkey and takes over Interface mode.
                dismiss()
            elseif key.code == input.KEY.Escape then
                close()
            end
        end,
        onFrame = function()
            if panel and (refresh or ui.screenSize() ~= screen) then render() end
        end,
    },
    eventHandlers = {
        UiModeChanged = function(event)
            if panel and event.newMode ~= mode then close() end
        end,
        updateGlobalVariables = requestRefresh,
        gettingAchievement = requestRefresh,
    },
}
