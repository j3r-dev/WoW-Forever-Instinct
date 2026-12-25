-- Instinct tests, outside the game, with a simulated WoW API (wowmock.lua).
-- Usage, from any folder: lua5.1 tests/test_instinct.lua [path/to/Instinct]
assert(_VERSION == "Lua 5.1", "the tests need Lua 5.1, the version of WoW")
local TEST_DIR = arg[0]:match("^(.*)[/\\]") or "."
local ADDON_DIR = arg[1] or TEST_DIR .. "/../Instinct"

local M = dofile(TEST_DIR .. "/wowmock.lua")
M.ADDON_DIR = ADDON_DIR
local VERSION = M.tocField(ADDON_DIR, "Version")

local passed, failed = 0, 0
local function check(cond, msg)
    if cond then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. msg) end
end
local function eq(actual, expected, msg)
    check(actual == expected, ("%s\n    expected: %s\n    actual:   %s"):format(msg, tostring(expected), tostring(actual)))
end
local function near(actual, expected, msg)
    check(type(actual) == "number" and math.abs(actual - expected) < 1e-6,
        ("%s (expected %s, actual %s)"):format(msg, tostring(expected), tostring(actual)))
end
local function contains(list, needle, msg)
    for _, line in ipairs(list) do if line:find(needle, 1, true) then passed = passed + 1; return end end
    failed = failed + 1
    print("FAIL: " .. msg .. "\n    looked for: " .. needle .. "\n    in:         " .. table.concat(list, " | "))
end
local function lacks(list, needle, msg)
    for _, line in ipairs(list) do
        if line:find(needle, 1, true) then failed = failed + 1; print("FAIL: " .. msg .. "\n    found: " .. line); return end
    end
    passed = passed + 1
end
-- A color { r, g, b } (StatusBar) or { r, g, b, a } (texture).
local function rgb(c, r, g, b, msg)
    check(type(c) == "table" and math.abs(c[1] - r) < 0.01 and math.abs(c[2] - g) < 0.01 and math.abs(c[3] - b) < 0.01,
        ("%s (expected %s %s %s, actual %s)"):format(msg, r, g, b,
            type(c) == "table" and table.concat({ tostring(c[1]), tostring(c[2]), tostring(c[3]) }, " ") or "nothing"))
end
-- Nothing went wrong in the game: no Lua error, nothing blocked in combat.
local function clean(W, msg)
    check(#W.errors == 0, msg .. ": no Lua error\n    " .. table.concat(W.errors, "\n    "))
    check(#W.blocked == 0, msg .. ": nothing blocked by the game\n    " .. table.concat(W.blocked, "\n    "))
end
local function size(region) return ("%gx%g"):format(region.width, region.height) end
-- An anchor as text: "POINT relativeTo RELATIVEPOINT x y", relativeTo named by the caller.
local function anchor(region, point, names)
    local a = region:anchor(point)
    if not a then return "none" end
    return ("%s %s %s %g %g"):format(a[1], names[a[2]] or "?", a[3], a[4], a[5])
end
-- The opacity of the health, power and mana bars.
local function alphas(b) return ("%g %g %g"):format(b.health.alpha, b.power.alpha, b.mana.alpha) end
-- The combo points: "o" lit (full), "." drawing nothing (empty).
local function comboPoints(b)
    local out = ""
    for i = 1, 5 do
        local point = b.combo[i]
        out = out .. (point.value >= point.max and "o" or point.value <= point.min and "." or "?")
    end
    return out
end
-- A frame's texture of that layer.
local function texture(frame, layer)
    for _, region in ipairs(frame.regions) do
        if region.objectType == "Texture" and region.layer == layer then return region end
    end
end

-- 1. Login, as a druid in caster form ------------------------------------------------
local W = M.newWorld()
W.login()
clean(W, "login")
local b = W.bars()
local names = { [W.UIParent] = "UIParent", [b.frame] = "bars", [b.health] = "health", [b.power] = "power",
                [b.target] = "target" }
eq(W.env.InstinctDB.width, 260, "login: default width saved")
eq(W.env.InstinctDB.idleDelay, 30, "login: default delay saved")
eq(anchor(b.frame, "CENTER", names), "CENTER UIParent CENTER 0 -120", "login: bars at their default place")
eq(size(b.frame), "260x40", "login: the frame holds the health and power bars")
eq(size(b.health), "260x18", "login: bar size")
eq(anchor(b.power, "TOP", names), "TOP health BOTTOM 0 -4", "login: power bar under the health bar")
check(b.health.shown and b.power.shown, "login: health and power bars shown")
check(not b.mana.shown, "login: no mana bar while the power is mana")
check(not b.target.shown, "login: no target bar without a target")
check(not b.combo.shown, "login: no combo points out of cat form")
eq(b.health.value, 800, "login: health")
eq(b.health.max, 1000, "login: max health")
eq(b.health.interpolation, W.env.Enum.StatusBarInterpolation.ExponentialEaseOut, "login: bars glide to their value")
eq(b.health.leftText.text, "80%", "login: health percentage on the left")
eq(b.health.rightText.text, "800", "login: health value on the right")
rgb(b.health.color, 0, 0.8, 0, "login: health green, like Blizzard's")
eq(b.power.leftText.text, "60%", "login: mana percentage")
eq(b.power.rightText.text, "600", "login: mana value")
rgb(b.power.color, 0.1, 0.25, 1, "login: mana blue")
check(not b.highlight.shown and not b.frame.mouse, "login: bars locked")
-- The texts: Liberation Sans Bold, size 13, no outline, a thin black shadow.
local fontFile, fontSize, fontFlags = b.health.leftText:GetFont()
eq(fontFile, "Interface\\AddOns\\Instinct\\Fonts\\LiberationSans-Bold.ttf", "font: Liberation Sans Bold of the addon")
eq(fontSize, 13, "font: size 13")
eq(fontFlags, nil, "font: no outline")
eq(table.concat(b.health.leftText.shadowOffset, " "), "1 -1", "font: shadow offset")
eq(table.concat(b.health.leftText.shadowColor, " "), "0 0 0 1", "font: black shadow")
-- Blizzard's personal resource display is turned off, in its option and in Edit Mode.
eq(W.cvars.nameplateShowSelf, "0", "login: Blizzard's display turned off")
eq(W.editMode[W.PRD_SETTING], 0, "login: Blizzard's display out of Edit Mode")
eq(W.editMode[3], 1, "login: other Edit Mode settings untouched")
eq(#W.printed, 2, "login: two messages")
contains(W.printed, "|cffff7d0aInstinct|r: Instinct's bars replace Blizzard's: \"Personal Resource Display\" was turned off",
    "login: says Blizzard's option was turned off")
contains(W.printed, "Edit Mode now shows Instinct's bars only", "login: says Edit Mode changed")

-- Next session: nothing left to turn off; the settings are kept.
W.env.InstinctDB.width = 300
local R = W.reload()
R.login()
clean(R, "reload")
eq(#R.printed, 0, "reload: no message once Blizzard's display is off")
eq(R.bars().health.width, 300, "reload: settings kept")
-- Saved variables of an older version: the missing settings get their default.
local Old = M.newWorld({ db = { width = 200, sound = false } })
Old.login()
eq(Old.env.InstinctDB.width, 200, "old settings: kept")
eq(Old.env.InstinctDB.sound, false, "old settings: kept, even false")
eq(Old.env.InstinctDB.barHeight, 18, "old settings: new ones by default")
eq(Old.env.InstinctDB.position.y, -120, "old settings: default place")

-- 2. Forms: cat (energy), bear (rage), and the mana bar ----------------------------------
W.shift(3)
rgb(b.power.color, 0.8, 0.65, 0, "cat: energy dark gold")
eq(b.power.leftText.text, "", "cat: no percentage for energy, like Blizzard's")
eq(b.power.rightText.text, "100", "cat: energy")
check(b.mana.shown, "cat: mana bar shown")
eq(anchor(b.mana, "TOP", names), "TOP power BOTTOM 0 -4", "cat: mana bar under the power bar")
eq(b.mana.leftText.text, "60%", "cat: mana percentage")
eq(b.mana.rightText.text, "600", "cat: mana value")
rgb(b.mana.color, 0.1, 0.25, 1, "cat: mana bar blue")
check(b.combo.shown, "cat: combo points' row shown")
W.setPower(3, 40)
eq(b.power.rightText.text, "40", "cat: energy follows")
W.setPower(0, 550)
eq(b.mana.rightText.text, "550", "cat: mana bar follows")
W.shift(1)
rgb(b.power.color, 1, 0, 0, "bear: the game's rage color")
eq(b.power.rightText.text, "0", "bear: rage")
check(b.mana.shown, "bear: mana bar shown")
check(not b.combo.shown, "bear: no combo points")
W.shift(0)
check(not b.mana.shown, "caster: no mana bar")
eq(b.power.leftText.text, "55%", "caster: mana on the power bar")
clean(W, "forms")
-- Other classes have no mana bar, whatever their power.
local Warrior = M.newWorld({ class = "WARRIOR" })
Warrior.player.powerType = 1
Warrior.login()
clean(Warrior, "warrior")
check(not Warrior.bars().mana.shown, "warrior: no mana bar")

-- 3. The target's health -------------------------------------------------------------------
local T = M.newWorld()
T.login()
local tb = T.bars()
local tnames = { [tb.health] = "health", [tb.target] = "target" }
T.setTarget({ health = 300, healthMax = 1200, reaction = 2 })
check(tb.target.shown, "target: bar shown")
eq(tb.target.value, 300, "target: health")
eq(tb.target.max, 1200, "target: max health")
eq(tb.target.leftText.text, "25%", "target: percentage")
eq(tb.target.rightText.text, "300", "target: value")
rgb(tb.target.color, 0.8, 0.3, 0.22, "target: hostile, red")
eq(anchor(tb.target, "BOTTOM", tnames), "BOTTOM health TOP 0 12", "target: 12 px above the health bar")
eq(size(tb.target), "260x24", "target: 6 px higher than the other bars")
eq(tb.portrait.texture.portrait, "target", "portrait: the target's")
eq(tb.portrait.texture.masked, false, "portrait: square, without the round mask")
eq(size(tb.portrait), "48x48", "portrait: twice as high as the target's bar")
eq(anchor(tb.portrait, "BOTTOMRIGHT", tnames), "BOTTOMRIGHT target BOTTOMLEFT -8 0",
    "portrait: left of the target's bar, rising from its bottom edge")
for _, case in ipairs({ { 4, 0.9, 0.7, 0, "neutral, gold" }, { 5, 0, 0.6, 0.1, "friendly, green" },
                        { 8, 0, 0.6, 0.1, "exalted, green" }, { nil, 0.9, 0.7, 0, "no reaction, gold" } }) do
    T.target.reaction = case[1]
    T.fire("UNIT_FACTION", "target")
    rgb(tb.target.color, case[2], case[3], case[4], "target: " .. case[5])
end
T.target.reaction, T.target.tapDenied = 2, true
T.fire("UNIT_FACTION", "target")
rgb(tb.target.color, 0.5, 0.5, 0.5, "target: tapped by someone else, grey")
T.target.tapDenied = false
T.target.health, T.target.dead = 0, true
T.fire("UNIT_HEALTH", "target")
rgb(tb.target.color, 0.5, 0.5, 0.5, "target: dead, grey")
eq(tb.target.rightText.text, "0", "target: dead, no health")
T.target.health, T.target.dead = 600, false
T.fire("UNIT_HEALTH", "target")
eq(tb.target.leftText.text, "50%", "target: health follows")
rgb(tb.target.color, 0.8, 0.3, 0.22, "target: alive again, red")
T.target.healthMax = 2400
T.fire("UNIT_MAXHEALTH", "target")
eq(tb.target.leftText.text, "25%", "target: max health follows")
tb.portrait.texture.portrait = nil
T.fire("UNIT_PORTRAIT_UPDATE", "target")
eq(tb.portrait.texture.portrait, "target", "target: portrait updated when its look changes")
eq(b.health.value, 800, "target: the player's health untouched")
T.setTarget(nil)
check(not tb.target.shown, "target: hidden without a target")
clean(T, "target")

-- 4. Combo points, on the target's bar, in cat form ---------------------------------------
T.shift(3)
T.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
eq(comboPoints(tb), ".....", "combo: nothing drawn without points")
T.setComboPoints(3)
eq(comboPoints(tb), "ooo..", "combo: three points lit")
for i = 1, 5 do
    eq(tb.combo[i].outline.value, 3, "combo: point " .. i .. "'s border given the same number")
    eq(("%g-%g"):format(tb.combo[i].min, tb.combo[i].max), ("%d-%d"):format(i - 1, i), "combo: point " .. i .. " from i - 1 to i")
end
rgb(tb.combo[1].color, 1, 0.1, 0.1, "combo: bright red")
rgb(tb.combo[1].outline.color, 0, 0, 0, "combo: black border")
near(tb.combo[1].outline.width, (260 - 2 - 4 * 4) / 5 + 2, "combo: width of a point and its border")
eq(tb.combo[1].outline.height, 6, "combo: 4 px high, with its border")
near(tb.combo[3].outline:anchor("LEFT")[4], 2 * ((260 - 2 - 16) / 5 + 4) - 1, "combo: place of the third point")
eq(anchor(tb.combo, "BOTTOMLEFT", tnames), "BOTTOMLEFT target BOTTOMLEFT 1 1", "combo: along the bottom of the target's bar")
T.player.comboPoints = 5
T.fire("COMBO_TARGET_CHANGED")
eq(comboPoints(tb), "ooooo", "combo: moved to a new target")
T.setTarget(nil)
eq(comboPoints(tb), ".....", "combo: none without a target")
T.player.comboPoints = 2
T.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
eq(comboPoints(tb), "oo...", "combo: back with the target")
T.shift(0)
check(not tb.combo.shown, "combo: hidden out of cat form")
clean(T, "combo points")

-- 5. Secret values: health, powers and combo points hidden from the addon -----------------
local S = M.newWorld({ secret = true })
S.player.power[3] = 100
S.login()
local sb = S.bars()
eq(sb.health.value, 800, "secret: health given to the bar")
eq(sb.health.leftText.text, "80%", "secret: percentage through the game's curve")
check(sb.health.leftText.textSecret, "secret: the text itself is secret")
eq(sb.power.rightText.text, "600", "secret: mana value")
S.shift(3)
S.setTarget({ health = 300, healthMax = 1200, reaction = 2 })
S.setComboPoints(4)
eq(sb.target.leftText.text, "25%", "secret: target percentage")
eq(comboPoints(sb), "oooo.", "secret: combo points lit by the game")
S.advance(30)
eq(alphas(sb), "1 0 1", "secret: full energy hides through the game's curve")
S.setPower(3, 50)
eq(alphas(sb), "1 1 1", "secret: energy spent, the bar shows")
S.enterCombat()
S.setHealth(500)
S.setPower(0, 100)
near(S.env.InstinctInnervate.alpha, 1, "secret: Innervate vivid under 15% mana")
S.leaveCombat()
S.slash("/inst diag")
contains(S.printed, "combo points on the target: secret", "secret: diag says the points are secret")
clean(S, "secret values")

-- 6. Hiding the bars at rest, out of combat --------------------------------------------------
local H = M.newWorld()
H.player.power[0] = 1000
H.login()
local hb = H.bars()
eq(alphas(hb), "1 1 1", "hiding: all shown at login")
H.advance(29)
eq(alphas(hb), "1 1 1", "hiding: not before 30 s")
H.advance(1)
eq(alphas(hb), "1 0 0", "hiding: after 30 s, full bars hide, health at 80% stays")
H.setHealth(1000)
eq(alphas(hb), "0 0 0", "hiding: full health hides")
H.setHealth(999)
eq(alphas(hb), "1 0 0", "hiding: one point missing shows the bar")
H.setHealth(1000)
H.enterCombat()
eq(alphas(hb), "1 1 1", "hiding: all shown in combat")
H.leaveCombat()
eq(alphas(hb), "1 1 1", "hiding: still shown right after combat")
H.advance(30)
eq(alphas(hb), "0 0 0", "hiding: hidden again 30 s after combat")
H.shift(1)
eq(alphas(hb), "0 0 0", "hiding: empty rage hides")
H.setPower(1, 10)
eq(alphas(hb), "0 1 0", "hiding: rage shows")
H.shift(0)
H.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
eq(hb.target.alpha, 1, "hiding: the target's bar stays")
H.trigger("EditMode.Enter")
eq(alphas(hb), "1 1 1", "hiding: all shown in Edit Mode")
H.trigger("EditMode.Exit")
eq(alphas(hb), "0 0 0", "hiding: hidden again after Edit Mode")
H.settings.hideWhenIdle:SetValue(false)
eq(alphas(hb), "1 1 1", "hiding: option off, the bars stay")
H.settings.hideWhenIdle:SetValue(true)
eq(alphas(hb), "0 0 0", "hiding: option on again, hidden at once")
H.settings.idleDelay:SetValue(60)
H.enterCombat()
H.leaveCombat()
H.advance(30)
eq(alphas(hb), "1 1 1", "hiding: 60 s delay, still shown after 30 s")
H.advance(30)
eq(alphas(hb), "0 0 0", "hiding: 60 s delay, hidden after 60 s")
H.enterCombat()
H.leaveCombat()
H.advance(50)
H.enterCombat()
H.advance(20)
eq(alphas(hb), "1 1 1", "hiding: a new fight before the delay ends cancels it")
H.leaveCombat()
clean(H, "hiding")

-- 7. Options (Options > AddOns > Instinct) --------------------------------------------------
local O = M.newWorld()
O.login()
local ob = O.bars()
eq(O.category.name, "Instinct", "options: the addon's page")
check(O.registeredCategory == O.category, "options: page registered")
local layout = {}
for _, initializer in ipairs(O.category.initializers) do
    layout[#layout + 1] = initializer.kind == "header" and initializer.text or initializer.setting.key
end
eq(table.concat(layout, ", "), "Bars, width, barHeight, fontSize, showPercent, showValue, "
    .. "Out of combat, hideWhenIdle, idleDelay", "options: their order")
eq(O.settings.width.variable, "Instinct_width", "options: variable names")
eq(O.settings.width.name, "Bar width", "options: width's name")
eq(O.settings.idleDelay.name, "Delay after combat", "options: delay's name")
eq(O.settings.width.default, 260, "options: defaults")
local function range(key)
    local options = O.settings[key].initializer.options
    return ("%d-%d/%d"):format(options.min, options.max, options.step)
end
eq(range("width"), "120-400/10", "options: width range")
eq(range("barHeight"), "8-32/1", "options: height range")
eq(range("fontSize"), "8-20/1", "options: text size range")
eq(range("idleDelay"), "5-120/5", "options: delay range")
local delay = O.settings.idleDelay.initializer
eq(delay.options.formatters[O.env.MinimalSliderWithSteppersMixin.Label.Right](45), "45 s", "options: delay in seconds")
check(delay.parent == O.settings.hideWhenIdle.initializer, "options: delay under the hiding checkbox")
O.env.InstinctDB.hideWhenIdle = false
eq(delay.modifier(), false, "options: delay greyed out when hiding is off")
O.env.InstinctDB.hideWhenIdle = true
O.settings.width:SetValue(300)
eq(ob.health.width, 300, "options: width applied at once")
eq(ob.frame.width, 300, "options: the frame follows")
eq(ob.target.width, 300, "options: the target's bar follows")
near(ob.combo[1].outline.width, (300 - 2 - 16) / 5 + 2, "options: combo points follow")
O.settings.barHeight:SetValue(24)
eq(ob.health.height, 24, "options: height applied at once")
eq(ob.frame.height, 52, "options: the frame follows the height")
eq(ob.target.height, 30, "options: the target's bar stays 6 px higher")
eq(size(ob.portrait), "60x60", "options: the portrait follows")
eq(size(O.env.InstinctClearcasting), "52x52", "options: Clearcasting's icon follows")
eq(size(O.env.InstinctBarkskin), "24x24", "options: Barkskin's button follows")
eq(size(O.env.InstinctInnervate), "24x24", "options: Innervate's button follows")
O.settings.fontSize:SetValue(15)
eq(select(2, ob.power.rightText:GetFont()), 15, "options: text size applied at once")
eq(select(2, ob.target.leftText:GetFont()), 15, "options: text size of the target's bar")
O.settings.showPercent:SetValue(false)
check(not ob.health.leftText.shown and ob.health.rightText.shown, "options: percentage hidden")
O.settings.showValue:SetValue(false)
check(not ob.health.rightText.shown, "options: value hidden")
O.slash("/inst")
eq(O.openedCategory, 77, "options: /inst opens them")
O.openedCategory = nil
O.slash("/inst options")
eq(O.openedCategory, 77, "options: /inst options opens them")
O.openedCategory = nil
O.enterCombat()
O.slash("/inst")
eq(O.openedCategory, nil, "options: not in combat")
contains(O.printed, "the options open out of combat only.", "options: says why in combat")
O.leaveCombat()
clean(O, "options")
-- Closing the options after a change shows the bars again for the delay.
local P = M.newWorld()
P.player.health, P.player.power[0] = 1000, 1000
P.login()
local pb = P.bars()
P.advance(30)
eq(alphas(pb), "0 0 0", "closing options: bars hidden before")
P.trigger("SettingsPanel.OnHide")
eq(alphas(pb), "0 0 0", "closing options without a change: still hidden")
P.settings.fontSize:SetValue(14)
P.trigger("SettingsPanel.OnHide")
eq(alphas(pb), "1 1 1", "closing options after a change: shown again")
P.advance(30)
eq(alphas(pb), "0 0 0", "closing options: hidden again after the delay")
P.trigger("SettingsPanel.OnHide")
eq(alphas(pb), "0 0 0", "closing options again: the change counts once")
clean(P, "closing options")

-- 8. Moving the bars --------------------------------------------------------------------------
local D = M.newWorld()
D.login()
local db = D.bars()
check(db.frame.anchoredBySecure, "moving: the spell buttons hang on the bars")
D.slash("/inst unlock")
check(db.highlight.shown and db.frame.mouse, "unlock: highlighted, the mouse drags them")
contains(D.printed, "bars unlocked", "unlock: says so")
D.drag(db.frame, "TOPLEFT", 100, -50)
local position = D.env.InstinctDB.position
eq(("%s %s %g %g"):format(position.point, position.relativePoint, position.x, position.y), "TOPLEFT TOPLEFT 100 -50",
    "drag: new place saved")
D.slash("/inst lock")
check(not db.highlight.shown and not db.frame.mouse, "lock: no highlight, no mouse")
D.slash("/inst reset")
position = D.env.InstinctDB.position
eq(("%s %g %g"):format(position.point, position.x, position.y), "CENTER 0 -120", "reset: default place saved")
eq(anchor(db.frame, "CENTER", { [D.UIParent] = "UIParent" }), "CENTER UIParent CENTER 0 -120", "reset: bars moved back")
D.slash("/inst unlock")
D.drag(db.frame, "CENTER", 10, 20)
D.slash("/inst lock")
local D2 = D.reload()
D2.login()
eq(anchor(D2.bars().frame, "CENTER", { [D2.UIParent] = "UIParent" }), "CENTER UIParent CENTER 10 20",
    "reload: place kept")
D.printed = {}
D.enterCombat()
D.slash("/inst unlock")
check(not db.highlight.shown, "combat: unlock refused")
contains(D.printed, "the bars can be unlocked, locked or reset out of combat only.", "combat: says why")
D.leaveCombat()
D.slash("/inst unlock")
D.enterCombat()
D.drag(db.frame, "CENTER", 300, 300)
eq(D.env.InstinctDB.position.x, 10, "combat: dragging refused")
D.slash("/inst lock")
check(db.highlight.shown, "combat: lock refused")
D.slash("/inst reset")
eq(D.env.InstinctDB.position.x, 10, "combat: reset refused")
D.leaveCombat()
D.slash("/inst lock")
D.trigger("EditMode.Enter")
check(db.highlight.shown and db.frame.mouse, "Edit Mode: bars unlocked")
D.trigger("EditMode.Exit")
check(not db.highlight.shown and not db.frame.mouse, "Edit Mode closed: bars locked")
clean(D, "moving")

-- 9. Commands -----------------------------------------------------------------------------------
local C = M.newWorld()
C.login()
C.printed = {}
C.slash("/inst help")
contains(C.printed, "commands: /inst (options)", "help: the commands")
contains(C.printed, "/inst diag (diagnostics)", "help: diag")
C.printed = {}
C.slash("/inst whatever")
contains(C.printed, "commands: /inst (options)", "unknown command: the commands")
C.slash("/inst sound")
eq(C.env.InstinctDB.sound, false, "sound: off")
contains(C.printed, "sound off.", "sound: says off")
C.slash("/instinct  SOUND ")
eq(C.env.InstinctDB.sound, true, "sound: /instinct, any case")
C.printed = {}
C.slash("/inst diag")
contains(C.printed, "diagnostics on (version " .. VERSION .. ")", "diag: the addon's version, from the .toc")
contains(C.printed, "power secrecy (0 never, 1 always, 2 depending on the situation): Mana 1, Energy 1, Rage 1, ComboPoints 1",
    "diag: power secrecy")
contains(C.printed, "combo points on the target: 0", "diag: combo points")
contains(C.printed, "hiding: on: yes, 30 s out of combat: no, locked: yes, no Clearcasting: yes", "diag: hiding")
contains(C.printed, "Omen of Clarity (16864): learned", "diag: Omen of Clarity")
contains(C.printed, "Healing Touch (5185) cost: 50 (0 while the buff is up)", "diag: Clearcasting's probe")
contains(C.printed, "Barkskin (22812): known, button shown", "diag: Barkskin")
contains(C.printed, "Innervate (29166): known, button shown", "diag: Innervate")
C.slash("/inst diag")
contains(C.printed, "diagnostics off.", "diag: off again")
clean(C, "commands")
-- Before login, commands do nothing.
local Early = M.newWorld()
Early.load()
Early.slash("/inst diag")
eq(#Early.printed, 0, "before login: nothing")
clean(Early, "before login")
-- Other classes: no druid feature.
Warrior.printed = {}
Warrior.slash("/inst test")
contains(Warrior.printed, "this command is for druids.", "warrior: no Clearcasting test")
Warrior.slash("/inst sound")
eq(Warrior.env.InstinctDB.sound, true, "warrior: no sound command")
eq(Warrior.env.InstinctClearcasting, nil, "warrior: no Clearcasting icon")
eq(Warrior.env.InstinctBarkskin, nil, "warrior: no spell button")
Warrior.slash("/inst diag")
contains(Warrior.printed, "diagnostics on (version " .. VERSION .. ")", "warrior: diag")
lacks(Warrior.printed, "Omen of Clarity", "warrior: diag without druid spells")
clean(Warrior, "warrior commands")

-- 10. Clearcasting (druids) ------------------------------------------------------------------------
local K = M.newWorld()
K.login()
local kb = K.bars()
local icon = K.env.InstinctClearcasting
check(icon.parent == kb.frame, "Clearcasting: icon on the bars")
check(not icon.shown, "Clearcasting: hidden at login")
eq(size(icon), "40x40", "Clearcasting: as high as both bars")
eq(anchor(icon, "RIGHT", { [kb.frame] = "bars" }), "RIGHT bars LEFT -8 0", "Clearcasting: left of the bars")
eq(texture(icon, "ARTWORK").texture, "clearcasting.blp", "Clearcasting: the buff's icon")
local cooldown = icon.children[1]
K.spells[5185].cost = 0
K.advance(0.1)
check(icon.shown, "proc: icon shown when Healing Touch costs nothing")
eq(cooldown.cooldown[2], 15, "proc: 15 s countdown")
near(cooldown.cooldown[1], K.now, "proc: countdown from now")
check(cooldown.reverse, "proc: countdown empties")
eq(icon.pulse.plays, 1, "proc: the icon pulses")
rgb(kb.power.color, 0.45, 0.85, 1, "proc: power bar light blue")
eq(table.concat(K.sounds, " "), "12889", "proc: a sound")
K.advance(1)
eq(icon.pulse.plays, 1, "proc: no new pulse while the buff stays")
eq(#K.sounds, 1, "proc: no new sound while the buff stays")
K.shift(3)
rgb(kb.power.color, 0.45, 0.85, 1, "proc: still light blue after a shapeshift")
K.spells[5185].cost = 50
K.advance(0.1)
check(not icon.shown, "buff gone: icon hidden")
rgb(kb.power.color, 0.8, 0.65, 0, "buff gone: energy color back")
K.slash("/inst sound")
K.spells[5185].cost = 0
K.advance(0.1)
eq(icon.pulse.plays, 2, "second proc: pulses again")
eq(#K.sounds, 1, "second proc: no sound when turned off")
K.spells[5185].cost = 50
K.advance(0.1)
K.slash("/inst test")
check(icon.shown, "test: fake proc shown")
K.advance(14.9)
check(icon.shown, "test: shown for 15 s")
K.advance(0.2)
check(not icon.shown, "test: gone after 15 s")
K.slash("/inst diag")
K.printed = {}
K.spells[5185].cost = 0
K.advance(0.1)
contains(K.printed, "Healing Touch cost: 0", "diag: the probe's cost is logged")
contains(K.printed, "proc", "diag: procs are logged")
K.spells[5185].cost = 50
K.advance(0.1)
K.slash("/inst diag")
K.printed = {}
K.spells[5185].cost = 0
K.advance(0.1)
eq(#K.printed, 0, "diag off: nothing logged")
clean(K, "Clearcasting")
-- While the buff is up, the bars stay shown, even at rest.
local KH = M.newWorld()
KH.player.health, KH.player.power[0] = 1000, 1000
KH.login()
local khb = KH.bars()
KH.advance(30)
eq(alphas(khb), "0 0 0", "Clearcasting at rest: hidden before")
KH.spells[5185].cost = 0
KH.advance(0.1)
eq(alphas(khb), "1 1 1", "Clearcasting at rest: shown while the buff is up")
KH.spells[5185].cost = 50
KH.advance(0.1)
eq(alphas(khb), "0 0 0", "Clearcasting at rest: hidden again when it's gone")
clean(KH, "Clearcasting at rest")
-- Healing Touch not known: Rejuvenation is the probe.
local KP = M.newWorld()
KP.spells[5185].known = false
KP.login()
KP.spells[5185].cost = 0
KP.advance(0.1)
check(not KP.env.InstinctClearcasting.shown, "probe: an unknown spell's cost isn't watched")
KP.spells[774].cost = 0
KP.advance(0.1)
check(KP.env.InstinctClearcasting.shown, "probe: Rejuvenation when Healing Touch isn't known")
clean(KP, "probe")
-- A cost the addon can't read is no proc.
local KU = M.newWorld()
KU.login()
KU.secretCosts = true
KU.spells[5185].cost = 0
KU.advance(0.1)
check(not KU.env.InstinctClearcasting.shown, "secret cost: no proc")
KU.secretCosts = false
KU.spells[5185].cost = nil
KU.advance(0.1)
check(not KU.env.InstinctClearcasting.shown, "no cost at all: no proc")
clean(KU, "unreadable cost")

-- 11. Barkskin and Innervate buttons (druids) ---------------------------------------------------------
local B = M.newWorld()
B.login()
local bb = B.bars()
local bark, innervate = B.env.InstinctBarkskin, B.env.InstinctInnervate
for _, case in ipairs({ { bark, 22812, "Barkskin", "barkskin.blp" }, { innervate, 29166, "Innervate", "innervate.blp" } }) do
    local button, id, name = case[1], case[2], case[3]
    check(button.parent == B.UIParent, name .. ": not a child of the bars, which stay free in combat")
    eq(button.template, "SecureActionButtonTemplate", name .. ": a secure button")
    check(button.shown, name .. ": shown once known")
    eq(size(button), "18x18", name .. ": as high as a bar")
    eq(button:GetAttribute("type"), "spell", name .. ": casts a spell")
    eq(button:GetAttribute("spell"), id, name .. ": its spell")
    eq(button:GetAttribute("unit"), "player", name .. ": on oneself")
    eq(table.concat(button.clicks, " "), "LeftButtonUp", name .. ": left click")
    eq(button.highlight[1], "Interface\\Buttons\\ButtonHilight-Square", name .. ": highlighted under the mouse")
    eq(texture(button, "ARTWORK").texture, case[4], name .. ": the spell's icon")
end
eq(anchor(bark, "TOPLEFT", { [bb.frame] = "bars" }), "TOPLEFT bars TOPRIGHT 8 0", "Barkskin: next to the health bar")
eq(anchor(innervate, "BOTTOMLEFT", { [bb.frame] = "bars" }), "BOTTOMLEFT bars BOTTOMRIGHT 8 0",
    "Innervate: next to the power bar")
check(not bb.frame.protected, "buttons: the bars' frame stays free to change in combat")
near(innervate.alpha, 0.25, "Innervate: pale at 60% mana")
eq(bark.alpha, 1, "Barkskin: never pale")
B.setPower(0, 100)
near(innervate.alpha, 1, "Innervate: vivid at 10% mana")
B.setPower(0, 150)
near(innervate.alpha, 0.25, "Innervate: pale at 15% mana")
B.setPower(0, 149)
near(innervate.alpha, 1, "Innervate: vivid under 15% mana")
B.player.powerMax[0] = 500
B.fire("UNIT_MAXPOWER", "player", "MANA")
near(innervate.alpha, 0.25, "Innervate: max mana follows")
B.enterCombat()
B.shift(3)
B.setPower(0, 50)
near(innervate.alpha, 1, "Innervate: follows mana in combat, in cat form")
local barkIcon, innervateIcon = texture(bark, "ARTWORK"), texture(innervate, "ARTWORK")
B.spells[22812].cooldown = { isActive = true, isOnGCD = false }
B.spells[29166].cooldown = { isActive = true, isOnGCD = true }
B.fire("SPELL_UPDATE_COOLDOWN")
check(barkIcon:IsDesaturated(), "cooldown: grey while on cooldown")
check(not innervateIcon:IsDesaturated(), "cooldown: not grey for the global cooldown alone")
B.spells[22812].cooldown = nil
B.fire("SPELL_UPDATE_COOLDOWN")
check(not barkIcon:IsDesaturated(), "cooldown: back in color when ready")
B.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
B.setComboPoints(2)
B.leaveCombat()
clean(B, "spell buttons")
-- A spell learned later: its button shows then; in combat, once combat ends.
local LS = M.newWorld()
LS.spells[22812].known, LS.spells[29166].known = false, false
LS.login()
check(not LS.env.InstinctBarkskin.shown and not LS.env.InstinctInnervate.shown, "not known: hidden")
LS.spells[29166].known = true
LS.fire("SPELLS_CHANGED")
check(LS.env.InstinctInnervate.shown, "learned: shown")
LS.enterCombat()
LS.spells[22812].known = true
LS.fire("SPELLS_CHANGED")
check(not LS.env.InstinctBarkskin.shown, "learned in combat: not yet")
LS.leaveCombat()
check(LS.env.InstinctBarkskin.shown, "learned in combat: shown when combat ends")
LS.enterCombat()
LS.settings.barHeight:SetValue(22)
eq(LS.env.InstinctBarkskin.height, 18, "height changed in combat: buttons wait")
LS.leaveCombat()
eq(LS.env.InstinctBarkskin.height, 22, "height changed in combat: buttons follow after it")
clean(LS, "spells learned")
-- Logged in (or /reload) in combat: the buttons come at the end of combat.
local IC = M.newWorld({ inCombat = true })
IC.login()
eq(IC.env.InstinctBarkskin, nil, "logged in in combat: no button yet")
eq(IC.cvars.nameplateShowSelf, "1", "logged in in combat: Blizzard's option left alone")
check(IC.bars().health.shown, "logged in in combat: bars shown")
IC.leaveCombat()
check(IC.env.InstinctBarkskin and IC.env.InstinctBarkskin.shown, "logged in in combat: Barkskin after combat")
check(IC.env.InstinctInnervate and IC.env.InstinctInnervate.shown, "logged in in combat: Innervate after combat")
clean(IC, "logged in in combat")

-- 12. French client ---------------------------------------------------------------------------------------
local F = M.newWorld({ locale = "frFR" })
F.login()
contains(F.printed, "|cffff7d0aInstinct|r : les barres d'Instinct remplacent celles de Blizzard : "
    .. "« Personal Resource Display » a été désactivé (Options > Combat).", "frFR: login message")
eq(F.settings.width.name, "Largeur des barres", "frFR: options")
eq(F.category.initializers[1].text, "Barres", "frFR: options' sections")
F.slash("/inst diag")
contains(F.printed, "diagnostic activé (version " .. VERSION .. ")", "frFR: diag")
clean(F, "frFR")
-- Translations: same keys and same placeholders as English.
local function loadLocale(file, locale, base)
    local env = setmetatable({ GetLocale = function() return locale end }, { __index = _G })
    local ns = { L = base }
    M.loadAddonFile(ADDON_DIR .. "/Locales/" .. file, env, ns)
    return ns.L
end
local function placeholders(text)
    local out = {}
    for spec in text:gmatch("%%[-%d.]*[%a%%]") do
        if spec ~= "%%" then out[#out + 1] = spec end
    end
    return table.concat(out, " ")
end
local en = loadLocale("enUS.lua", "enUS")
local fr = loadLocale("frFR.lua", "frFR", {})
for key, text in pairs(en) do
    if fr[key] == nil then
        check(false, "frFR: missing key " .. key)
    else
        eq(placeholders(fr[key]), placeholders(text), "frFR: same placeholders for " .. key)
    end
end
for key in pairs(fr) do
    check(en[key] ~= nil, "frFR: key unknown in English " .. key)
end

-- 13. The addon's files ------------------------------------------------------------------------------------
eq(M.tocField(ADDON_DIR, "Interface"), "16001", "toc: WoW Forever's interface number")
check(VERSION ~= nil and VERSION:match("^%d+%.%d+%.%d+$") ~= nil, "toc: version x.y.z")
eq(M.tocField(ADDON_DIR, "X-License"), "MIT", "toc: license")
eq(M.tocField(ADDON_DIR, "SavedVariablesPerCharacter"), "InstinctDB", "toc: settings per character")
-- Icon of the AddOns list (## IconTexture): a TGA of the addon folder.
local iconPath = M.tocField(ADDON_DIR, "IconTexture")
iconPath = iconPath and iconPath:match("^Interface\\AddOns\\Instinct\\(.+)$")
check(iconPath ~= nil, "icon: ## IconTexture in the addon folder")
local iconFile = iconPath and io.open(ADDON_DIR .. "/" .. iconPath:gsub("\\", "/") .. ".tga", "rb")
check(iconFile ~= nil, "icon: TGA file present")
if iconFile then
    local header = iconFile:read(18)
    iconFile:close()
    eq(header:byte(3), 2, "icon: uncompressed true-color TGA")
    eq(("%dx%d"):format(header:byte(13) + header:byte(14) * 256, header:byte(15) + header:byte(16) * 256),
        "64x64", "icon: 64 x 64")
    eq(header:byte(17), 32, "icon: 32 bits, with transparency")
end
-- The font: a TrueType file of the addon, with its license.
local fontPath = ADDON_DIR .. "/Fonts/LiberationSans-Bold.ttf"
local font = io.open(fontPath, "rb")
check(font ~= nil, "font: Liberation Sans Bold present")
if font then
    eq(font:read(4), "\0\1\0\0", "font: a TrueType file")
    font:close()
end
local license = io.open(ADDON_DIR .. "/Fonts/LiberationSans-LICENSE.txt", "rb")
check(license ~= nil and license:read("*a"):find("SIL Open Font License", 1, true) ~= nil, "font: its license present")
if license then license:close() end
-- The game sees a new file only after a restart: its own font until then.
local NF = M.newWorld({ missingFiles = { ["Interface\\AddOns\\Instinct\\Fonts\\LiberationSans-Bold.ttf"] = true } })
NF.login()
local nfFile, nfSize = NF.bars().health.leftText:GetFont()
eq(nfFile, "Fonts\\ARIALN.TTF", "font: the game's number font until a restart")
eq(nfSize, 13, "font: its size from the options")
clean(NF, "font not seen yet")

print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
