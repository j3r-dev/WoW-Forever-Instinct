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
-- The four edges of a colored outline: "layer r g b a side|top or bottom", sorted.
local function outlineEdges(outline)
    local edges = {}
    for _, region in ipairs(outline.regions) do
        edges[#edges + 1] = ("%s %s %s"):format(region.layer, table.concat(region.color or {}, " "),
            region.width == 2 and "side" or region.height == 2 and "top or bottom" or "?")
    end
    table.sort(edges)
    return table.concat(edges, ", ")
end
-- The opacity of the health, power and mana bars.
local function alphas(b) return ("%g %g %g"):format(b.health.alpha, b.power.alpha, b.mana.alpha) end
-- The opacity of Barkskin's and Innervate's icons, shown while their buff is up.
local function activeAlphas(W)
    return ("%g %g"):format(W.env.InstinctBarkskinActive.alpha, W.env.InstinctInnervateActive.alpha)
end
-- The combo points' gold, at 5: "g" lit, "." drawing nothing.
local function goldPoints(b)
    local out = ""
    for i = 1, 5 do
        local full = b.combo[i].full or {}
        local value = full.value or -1 -- never given: neither lit nor empty
        out = out .. (full.max and value >= full.max and "g" or full.min and value <= full.min and value >= 0 and "." or "?")
    end
    return out
end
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
-- A thin border's edges, as text: "color, sublevel: left top right bottom" of
-- each, from the frame's sides (l, t, r, b), in the order of their creation.
local function borderEdges(frame, subLevel)
    local edges = {}
    for _, region in ipairs(frame.regions) do
        if region.layer == "BACKGROUND" and region.subLevel == subLevel then
            local from, to = region:anchor("TOPLEFT") or {}, region:anchor("BOTTOMRIGHT") or {}
            edges[#edges + 1] = ("%s %s %g %g %s %g %g%s"):format(table.concat(region.color, " "), tostring(from[3]),
                from[4] or 0, from[5] or 0, tostring(to[3]), to[4] or 0, to[5] or 0,
                from[2] == frame and to[2] == frame and "" or " of another frame")
        end
    end
    return table.concat(edges, ", ")
end
-- The four edges of a 1 px border, of that color.
local function thinBorder(color)
    return (("C TOPLEFT -1 1 TOPRIGHT 1 0, C BOTTOMLEFT -1 0 BOTTOMRIGHT 1 -1, "
        .. "C TOPLEFT -1 0 BOTTOMLEFT 0 0, C TOPRIGHT 0 0 BOTTOMRIGHT 1 0"):gsub("C", color))
end
-- The frame an aura container fills: its icon's place, which the game doesn't
-- size (it sizes the container to its groups' icons, 1 px without any).
local function placeOf(container)
    local point = (container.points or {})[1] or {}
    return point[1] == "ALL" and point[2] or { points = {}, width = 0, height = 0, anchor = function() end }
end

-- 1. Login, as a druid in caster form ------------------------------------------------
local W = M.newWorld()
W.login()
clean(W, "login")
local b = W.bars()
eq(("%g/%g"):format(b.power.value, b.power.max), ("%g/%g"):format(W.env.UnitPower("player", 0), W.env.UnitPowerMax("player", 0)), "login: the mana on its bar")
local names = { [W.UIParent] = "UIParent", [b.frame] = "bars", [b.health] = "health", [b.power] = "power",
                [b.mana] = "mana", [b.target] = "target" }
eq(W.env.InstinctDB.width, 260, "login: default width saved")
eq(W.env.InstinctDB.idleDelay, 20, "login: default delay saved")
eq(anchor(b.frame, "TOP", names), "TOP UIParent CENTER 0 -98", "login: bars at their default place, under the character")
eq(anchor(b.target, "BOTTOM", names), "BOTTOM UIParent TOP 0 -201.5",
    "login: the target's bar centered, under the room of its auras")
eq(size(b.frame), "260x48", "login: the frame holds the health and power bars")
eq(size(b.health), "260x20", "login: bar size")
eq(anchor(b.power, "TOP", names), "TOP health BOTTOM 0 -8", "login: power bar under the health bar")
check(b.health.shown and b.power.shown, "login: health and power bars shown")
check(not b.mana.shown, "login: no mana bar while the power is mana")
check(not b.target.shown, "login: no target bar without a target")
check(not b.combo.shown, "login: no combo points out of cat form")
eq(b.health.value, 800, "login: health")
eq(b.health.max, 1000, "login: max health")
eq(b.health.interpolation, W.env.Enum.StatusBarInterpolation.ExponentialEaseOut, "login: bars glide to their value")
eq(b.health.leftText.text, "80%", "login: health percentage on the left")
eq(b.health.rightText.text, "800", "login: health value on the right")
-- Under 30% health, a red outline 1 px out of the bar's black border.
local lowOutline = b.health.lowOutline or { regions = {}, anchor = function() end }
eq(anchor(lowOutline, "TOPLEFT", names) .. ", " .. anchor(lowOutline, "BOTTOMRIGHT", names),
    "TOPLEFT health TOPLEFT -3 3, BOTTOMRIGHT health BOTTOMRIGHT 3 -3", "low health: around the health bar")
eq(outlineEdges(lowOutline), "OVERLAY 1 0.1 0.1 1 side, OVERLAY 1 0.1 0.1 1 side, "
    .. "OVERLAY 1 0.1 0.1 1 top or bottom, OVERLAY 1 0.1 0.1 1 top or bottom", "low health: four red edges, 2 px")
-- Its edge and Innervate's border, each 3 px out of its bar, stay apart between the rows.
local rowGap, outlineOut = -((b.power:anchor("TOP") or {})[5] or 0), (lowOutline:anchor("BOTTOMRIGHT") or {})[4] or 0
eq(rowGap - 2 * outlineOut, 2, "low health: 2 px between its outline and Innervate's border")
near(lowOutline.alpha, 0, "low health: invisible at 80%")
W.setHealth(299)
near(lowOutline.alpha, 1, "low health: shown under 30%")
W.setHealth(300)
near(lowOutline.alpha, 0, "low health: invisible at 30%")
W.setHealth(100)
near(lowOutline.alpha, 1, "low health: shown at 10%")
W.setHealth(800)
near(lowOutline.alpha, 0, "low health: gone once healed")
rgb(b.health.color, 0, 0.8, 0, "login: health green, like Blizzard's")
-- Nothing under the fill, which would show through a transparent bar: the
-- border is four edges, and the empty part starts at the end of the fill.
for _, name in ipairs({ "target", "health", "power", "mana" }) do
    local bar = b[name]
    eq(borderEdges(bar, -8), thinBorder("0 0 0 1"), name .. " bar: a thin black border, outside it")
    local empty
    for _, region in ipairs(bar.regions) do
        if region.layer == "BACKGROUND" and not region.subLevel then empty = region end
    end
    eq(anchor(empty, "TOPLEFT", { [bar:GetStatusBarTexture()] = "fill" }) .. ", "
        .. anchor(empty, "BOTTOMRIGHT", { [bar] = "bar" }), "TOPLEFT fill TOPRIGHT 0 0, BOTTOMRIGHT bar BOTTOMRIGHT 0 0",
        name .. " bar: its empty part from the end of its fill")
end
eq(anchor(b.health, "TOP", names), "TOP bars TOP 0 0", "login: the health bar at the top of the bars")
eq(b.power.leftText.text, "60%", "login: mana percentage")
eq(b.power.rightText.text, "600", "login: mana value")
rgb(b.power.color, 0.1, 0.25, 1, "login: mana blue")
check(not b.highlight.shown and not b.frame.mouse, "login: bars locked")
-- The texts: Liberation Sans Bold, size 14, no outline, a thin black shadow.
local fontFile, fontSize, fontFlags = b.health.leftText:GetFont()
eq(fontFile, "Interface\\AddOns\\Instinct\\Fonts\\LiberationSans-Bold.ttf", "font: Liberation Sans Bold of the addon")
eq(fontSize, 14, "font: size 14")
eq(fontFlags, nil, "font: no outline")
eq(table.concat(b.health.leftText.shadowOffset, " "), "1 -1", "font: shadow offset")
eq(table.concat(b.health.leftText.shadowColor, " "), "0 0 0 1", "font: black shadow")
-- Blizzard's personal resource display is turned off, in its option and in Edit Mode.
eq(W.cvars.nameplateShowSelf, "0", "login: Blizzard's display turned off")
eq(W.editMode[W.PRD_SETTING], 0, "login: Blizzard's display out of Edit Mode")
eq(W.editMode[3], 1, "login: other Edit Mode settings untouched")
eq(#W.printed, 3, "login: three messages, the nameplates off screen included")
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
eq(Old.env.InstinctDB.barHeight, 20, "old settings: new ones by default")
eq(Old.env.InstinctDB.position.y .. " " .. tostring(Old.env.InstinctDB.targetPlace), "-98 nil",
    "old settings: default places, the bars' and the target's")
-- 1.0.0 saved the target's default place too, just above the player's bars.
Old = M.newWorld({ db = { targetPosition = { point = "BOTTOM", relativePoint = "CENTER", x = 0, y = -86 } } })
Old.login()
eq(Old.bars().target.points[1][5] .. " " .. tostring(Old.env.InstinctDB.targetPosition), "-201.5 nil", "old settings: the target's bar in its new place")

-- 2. Forms: cat (energy), bear (rage), and the mana bar ----------------------------------
-- In forms, the mana bar takes the power bar's row, next to Innervate's button
-- (section 11), and the power bar goes below it.
W.shift(3)
rgb(b.power.color, 0.8, 0.65, 0, "cat: energy dark gold")
eq(b.power.leftText.text, "", "cat: no percentage for energy, like Blizzard's")
eq(b.power.rightText.text, "100", "cat: energy")
check(b.mana.shown, "cat: mana bar shown")
eq(anchor(b.mana, "TOP", names), "TOP health BOTTOM 0 -8", "cat: mana bar under the health bar")
eq(anchor(b.power, "TOP", names), "TOP mana BOTTOM 0 -8", "cat: energy under the mana bar")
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
eq(anchor(b.mana, "TOP", names), "TOP health BOTTOM 0 -8", "bear: mana bar under the health bar")
eq(anchor(b.power, "TOP", names), "TOP mana BOTTOM 0 -8", "bear: rage under the mana bar")
check(not b.combo.shown, "bear: no combo points")
W.shift(0)
check(not b.mana.shown, "caster: no mana bar")
eq(anchor(b.power, "TOP", names), "TOP health BOTTOM 0 -8", "caster: power bar back under the health bar")
eq(b.power.leftText.text, "55%", "caster: mana on the power bar")
clean(W, "forms")
-- Other classes have no mana bar, whatever their power.
local Warrior = M.newWorld({ class = "WARRIOR" })
Warrior.player.powerType = 1
Warrior.login()
clean(Warrior, "warrior")
check(not Warrior.bars().mana.shown, "warrior: no mana bar")
check(not Warrior.env.InstinctManaClick.shown and not Warrior.env.InstinctHealthClick.shown,
    "warrior: no click on the bars by default")
eq(Warrior.env.InstinctInnervateReady or Warrior.env.InstinctBarkskinActive, nil,
    "warrior: no Innervate border, nor Barkskin's icon")
eq(Warrior.settings.sound or Warrior.settings.innervateMana, nil, "warrior: no druid options")
check(Warrior.settings.lowHealth and Warrior.settings.targetWidth, "warrior: the bars' and the target's options")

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
eq(size(tb.target), "390x26", "target: wider than the other bars (x1.5), 6 px higher")
-- Just above it, on the left: its level, bigger, colored by its difficulty as Blizzard's target frame colors
-- it, then its name.
local levelText = tb.target.levelText or { font = {}, anchor = function() end }
local nameText = tb.target.nameText or { font = {}, anchor = function() end }
tnames[levelText] = "level"
local function level() return levelText.text .. " " .. table.concat(levelText.textColor or {}, " ") end
eq(level(), "10 1 0.82 0", "target level: a fair fight, yellow")
eq(nameText.text, "Wolf", "target name: after its level")
eq(anchor(levelText, "BOTTOMLEFT", tnames), "BOTTOMLEFT target TOPLEFT 11 5",
    "target level: just above the bar, portrait side, in line with its percentage")
eq(levelText.font[2], tb.target.rightText.font[2] + 4, "target level: bigger than the bar's texts")
eq(anchor(nameText, "BOTTOMLEFT", tnames), "BOTTOMLEFT level BOTTOMRIGHT 4 0", "target name: right after its level")
eq(anchor(nameText, "BOTTOMRIGHT", tnames), "BOTTOMRIGHT target TOPRIGHT -6 5", "target name: up to the bar's value")
eq(nameText.justifyH, "LEFT", "target name: aligned left")
eq(nameText.wordWrap, false, "target name: on one line, cut short when too long")
eq(nameText.font[2], tb.target.rightText.font[2], "target name: the bar's text size")
for _, case in ipairs({ { 0, "0.5 0.5 0.5", "trivial, grey" }, { 1, "0.25 0.75 0.25", "easy, green" },
                        { 3, "1 0.5 0.25", "difficult, orange" }, { 4, "1 0.1 0.1", "impossible, red" } }) do
    T.target.difficulty = case[1]
    T.fire("UNIT_LEVEL", "target")
    eq(level(), "10 " .. case[2], "target level: " .. case[3])
end
T.target.level = -1
T.fire("UNIT_LEVEL", "target")
eq(level(), "?? 1 0.1 0.1", "target level: ?? when too high to tell")
T.target.level, T.target.difficulty = 10, 2
T.player.level = 41
T.target.difficulty = 1
T.fire("UNIT_LEVEL", "player")
eq(level(), "10 0.25 0.75 0.25", "target level: its difficulty follows the player's level")
T.target.reaction = 5
T.fire("UNIT_FACTION", "target")
eq(level(), "10 1 0.82 0", "target level: gold when it can't be attacked, like Blizzard's")
T.target.reaction, T.target.difficulty = 2, 2
T.target.name = "Old Wolf"
T.fire("UNIT_NAME_UPDATE", "target")
eq(nameText.text, "Old Wolf", "target name: follows its name")
T.target.name = nil
T.fire("UNIT_NAME_UPDATE", "target")
eq(tb.portrait.texture.portrait, "target", "portrait: the target's")
eq(tb.portrait.texture.masked, false, "portrait: square, without the round mask")
eq(table.concat(tb.portrait.texture.texCoord or {}, " "), "0.1 0.9 0.1 0.9", "portrait: closer to its face")
eq(size(tb.portrait), "52x52", "portrait: twice as high as the target's bar")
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
-- Its health changes often: its portrait isn't drawn again for it.
local draws = tb.portrait.texture.draws
T.target.health = 590
T.fire("UNIT_HEALTH", "target")
T.target.health = 600
T.fire("UNIT_HEALTH", "target")
eq(tb.portrait.texture.draws, draws, "target: its portrait not drawn again as its health changes")
T.target.healthMax = 2400
T.fire("UNIT_MAXHEALTH", "target")
eq(tb.target.leftText.text, "25%", "target: max health follows")
-- Under the mouse: its health out of its total while it isn't full.
local total = tb.target.totalText or { font = {}, anchor = function() end }
check(tb.target.mouseMotion and not tb.target.mouse and not tb.target.mouseClick, "target: hovered, without catching the clicks")
check(not total.shown, "target total: hidden without the mouse")
T.hover(tb.target, true)
check(total.shown, "target total: shown under the mouse")
eq(total.text, "600/2400", "target total: health out of total")
eq(total.alpha .. " " .. tb.target.rightText.alpha, "1 0", "target total: in place of the value")
eq(anchor(total, "RIGHT", {}), "RIGHT ? RIGHT -6 0", "target total: where the value is")
eq(total.font[2], tb.target.rightText.font[2], "target total: the value's size")
T.target.health = 900
T.fire("UNIT_HEALTH", "target")
eq(total.text, "900/2400", "target total: follows the health")
T.target.health = 2400
T.fire("UNIT_HEALTH", "target")
eq(total.alpha .. " " .. tb.target.rightText.alpha, "0 1", "target total: the value alone when full")
T.target.health = 600
T.fire("UNIT_HEALTH", "target")
T.hover(tb.target, false)
check(not total.shown, "target total: hidden once the mouse leaves")
eq(tb.target.rightText.alpha, 1, "target total: the value back")
tb.portrait.texture.portrait = nil
T.fire("UNIT_PORTRAIT_UPDATE", "target")
eq(tb.portrait.texture.portrait, "target", "target: portrait updated when its look changes")
-- Its rank: Blizzard's dragon over a round portrait, placed as Blizzard's
-- target frame places it on this client, scaled to our portrait (Blizzard's is 58 px).
local dragon, face = tb.portrait.dragon, tb.portrait.texture
local function shownEdges(border)
    local count = 0
    for _, edge in ipairs(border) do count = count + (edge.shown and 1 or 0) end
    return count
end
local function squarePortrait(msg)
    check(not dragon.shown, msg .. ": no dragon")
    eq(face.masked, false, msg .. ": square portrait")
    eq(table.concat(face.texCoord or {}, " "), "0.1 0.9 0.1 0.9", msg .. ": cropped closer to its face")
    eq(shownEdges(tb.portrait.border), 4, msg .. ": black border")
end
squarePortrait("rank: a normal target")
eq(dragon.layer .. " " .. tb.portrait.texture.layer, "OVERLAY ARTWORK", "dragon: over the portrait")
local GOLD, WINGED, SILVER = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold",
    "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged", "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver-Winged"
local scale = 52 / 58
for _, case in ipairs({
    { { classification = "elite" }, GOLD, 99, 96, 26, 20, "elite, gold" },
    { { classification = "elite", boss = true }, WINGED, 120, 100, 37, 15, "dungeon's boss, gold and winged" },
    { { classification = "worldboss" }, WINGED, 120, 100, 37, 15, "world boss, gold and winged" },
    { { classification = "rare" }, SILVER, 110, 98, 34, 12, "rare, silver" },
    { { classification = "rareelite" }, SILVER, 110, 98, 34, 12, "rare elite, silver" },
}) do
    local msg = "dragon: " .. case[7]
    local unitData = { health = 1000, healthMax = 1000, reaction = 2 }
    for key, value in pairs(case[1]) do unitData[key] = value end
    T.setTarget(unitData)
    check(dragon.shown, msg .. ", shown")
    eq(dragon.atlas, case[2], msg .. ": Blizzard's atlas, as Blizzard draws it")
    near(dragon.width, case[3] * scale, msg .. ": width, scaled")
    near(dragon.height, case[4] * scale, msg .. ": height, scaled")
    local a = dragon:anchor("TOPRIGHT") or {}
    eq(a[2] == tb.portrait and a[3], "TOPRIGHT", msg .. ": from the portrait's top right corner")
    near(a[4], case[5] * scale, msg .. ": as far right as Blizzard's")
    near(a[5], case[6] * scale, msg .. ": as high as Blizzard's")
    eq(face.masked, true, msg .. ": round portrait")
    eq(table.concat(face.texCoord or {}, " "), "0 1 0 1", msg .. ": whole round portrait")
    eq(shownEdges(tb.portrait.border), 0, msg .. ": no black border")
end
for _, classification in ipairs({ "normal", "trivial", "minus" }) do
    T.setTarget({ health = 1000, healthMax = 1000, reaction = 2, classification = classification })
    squarePortrait("rank: a " .. classification .. " target")
end
T.target.classification = "elite"
T.fire("UNIT_CLASSIFICATION_CHANGED", "target")
check(dragon.shown, "dragon: follows a change of classification")
T.settings.barHeight:SetValue(24)
near(dragon.width, 99 * 60 / 58, "dragon: scaled with the portrait (options)")
T.settings.barHeight:SetValue(20)
T.target.classification = M.secret("elite")
T.fire("UNIT_CLASSIFICATION_CHANGED", "target")
squarePortrait("rank: hidden by the game")
local getAtlasInfo = T.env.C_Texture.GetAtlasInfo
T.env.C_Texture.GetAtlasInfo = function() return nil end
T.target.classification = "elite"
T.fire("UNIT_CLASSIFICATION_CHANGED", "target")
squarePortrait("rank: an atlas missing from the game")
T.env.C_Texture.GetAtlasInfo = getAtlasInfo
eq(b.health.value, 800, "target: the player's health untouched")
-- Its raid target marker, left of its portrait, clear of the dragon's wing.
-- The game never tells addons which one it is, only whether there is one.
local marker = tb.portrait.marker or { points = {}, anchor = function() end }
T.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
check(not marker.shown, "marker: none, nothing")
T.setMarker("target", 8)
check(marker.shown, "marker: shown once set on the target")
eq((marker.texture or "") .. " " .. (marker.cell or ""), "Interface\\TargetingFrame\\UI-RaidTargetingIcons 8 of 4x4",
    "marker: the skull, the game's image")
eq(marker.layer .. " " .. size(marker), "OVERLAY 26x26", "marker: as high as the target's bar")
eq(anchor(marker, "RIGHT", { [tb.portrait] = "portrait" }), "RIGHT portrait LEFT -4 0", "marker: left of the portrait")
T.setMarker("target", 7)
eq(marker.cell, "7 of 4x4", "marker: follows a change, the cross")
T.enterCombat()
T.setTarget({ health = 1000, healthMax = 1000, reaction = 2, marker = 1 })
check(marker.shown and marker.cell == "1 of 4x4", "marker: with a new target, in combat too")
T.setMarker("target", nil)
check(not marker.shown, "marker: gone once taken away, in combat too")
T.leaveCombat()
for _, case in ipairs({ { "elite", 99, 26 }, { "worldboss", 120, 37 }, { "rare", 110, 34 } }) do
    T.setTarget({ health = 1000, healthMax = 1000, reaction = 2, classification = case[1], marker = 8 })
    near((marker:anchor("RIGHT") or {})[4], -4 - (case[2] - case[3] - 58) * scale, "marker: clear of the dragon, " .. case[1])
    near((marker:anchor("RIGHT") or {})[4], dragon:anchor("TOPRIGHT")[4] - dragon.width + 52 - 4,
        "marker: 4 px left of the dragon, " .. case[1])
end
T.setTarget({ health = 1000, healthMax = 1000, reaction = 2, marker = 8 })
eq(anchor(marker, "RIGHT", { [tb.portrait] = "portrait" }), "RIGHT portrait LEFT -4 0", "marker: back against a portrait without a dragon")
T.settings.barHeight:SetValue(24)
eq(size(marker), "30x30", "marker: follows the bars' height")
T.settings.barHeight:SetValue(20)
T.setTarget(nil)
T.fire("RAID_TARGET_UPDATE")
check(not marker:IsVisible(), "marker: nothing without a target")
T.slash("/inst unlock")
check(not marker:IsVisible(), "marker: nothing without a target while unlocked")
T.slash("/inst lock")
-- Its target, right of its bar and under it: an arrow, its square portrait, its health bar and its name.
local tot = tb.targetOfTarget or { points = {}, anchor = function() end, portrait = { texture = {} }, nameText = {} }
T.setTarget({ health = 500, healthMax = 1000, reaction = 2, name = "Wolf" })
check(not tot.shown, "target's target: none, nothing")
T.setTargetOfTarget({ name = "Tank" })
check(tot.shown, "target's target: shown when it targets someone")
eq(anchor(tot, "TOPLEFT", { [tb.target] = "target" }), "TOPLEFT target BOTTOMRIGHT 8 -16.25",
    "target's target: right of the target's bar, under it")
eq((tot.arrow or {}).text, "»", "target's target: an arrow, whose target it is")
eq(anchor(tot.portrait, "LEFT", { [tot.arrow] = "arrow" }), "LEFT arrow RIGHT 4 0", "target's target: its portrait after it")
eq(size(tot.portrait) .. " " .. tot.height, "39x39 39", "target's target: its portrait 1.5 times as high as the target's bar")
eq(tot.portrait.texture.portrait .. " " .. tostring(tot.portrait.texture.masked), "targettarget false",
    "target's target: its portrait, square")
eq(table.concat(tot.portrait.texture.texCoord or {}, " "), "0.1 0.9 0.1 0.9", "target's target: closer to its face")
eq(table.concat((texture(tot.portrait, "BACKGROUND") or {}).color or {}, " "), "0 0 0 1",
    "target's target: a thin black border")
tot.bar = tot.bar or { points = {}, anchor = function() end }
eq(anchor(tot.bar, "LEFT", { [tot.portrait] = "portrait" }), "LEFT portrait RIGHT 4 0", "target's target: its health bar after it")
eq(size(tot.bar), "130x20", "target's target: its bar half as wide as the player's, as high")
eq(anchor(tot.nameText, "LEFT", { [tot.bar.texts] = "bar" }) .. ", " .. anchor(tot.nameText, "RIGHT", { [tot.bar.texts] = "bar" }),
    "LEFT bar LEFT 6 0, RIGHT bar RIGHT -6 0", "target's target: its name in its bar, cut short")
check(tot.bar.texts.level > tot.bar.level, "target's target: its name over its bar")
eq(tot.nameText.text, "Tank", "target's target: its name")
eq(tot.nameText.font[2] .. " " .. tot.arrow.font[2], "14 18", "target's target: its name as big as the bars' texts")
check(tot.nameText.wordWrap == false, "target's target: one line")
T.setTargetOfTarget({ name = "Healer" })
eq(tot.nameText.text, "Healer", "target's target: follows the target's new target")
-- Its health, which has no event of its own, and its color, by its reaction.
do
    local attacked = { name = "Healer", health = 300, healthMax = 400, reaction = 5 }
    T.setTargetOfTarget(attacked)
    eq(tot.bar.value .. "/" .. tot.bar.max, "300/400", "target's target's health: at once")
    rgb(tot.bar.color, 0, 0.6, 0.1, "target's target's health: friendly, green")
    eq(tot.bar.interpolation, T.env.Enum.StatusBarInterpolation.ExponentialEaseOut, "target's target's health: glides as the others")
    attacked.health = 100
    T.advance(0.2)
    eq(tot.bar.value, 100, "target's target's health: followed")
    T.enterCombat()
    attacked.health, attacked.dead = 0, true
    T.advance(0.2)
    eq(tot.bar.value, 0, "target's target's health: in combat too")
    rgb(tot.bar.color, 0.5, 0.5, 0.5, "target's target's health: dead, grey")
    T.leaveCombat()
    T.setTargetOfTarget({ name = "Wolf", health = 10, healthMax = 10, reaction = 2 })
    rgb(tot.bar.color, 0.8, 0.3, 0.22, "target's target's health: hostile, red")
end
T.setTargetOfTarget(T.player)
check(tot.shown and tot.nameText.text == "Me", "target's target: oneself, when the target attacks you")
T.setTargetOfTarget(nil)
check(not tot.shown, "target's target: gone when the target has none")
T.setTarget({ health = 500, healthMax = 1000, reaction = 5, target = { name = "Bob" } })
eq(tot.shown and tot.nameText.text, "Bob", "target's target: with a new target")
T.target = T.player
T.player.target = { name = "Wolf" }
T.fire("PLAYER_TARGET_CHANGED")
check(not tot.shown, "target's target: not while targeting oneself (one's own target, then)")
T.player.target = nil
T.setTarget({ health = 500, healthMax = 1000, reaction = 2, target = { name = "Tank" } })
-- Its raid target marker, after its name.
local totMarker = tot.marker or { points = {}, anchor = function() end }
check(not totMarker.shown, "target's target's marker: none, nothing")
T.setMarker("targettarget", 6)
check(totMarker.shown and not marker.shown, "target's target's marker: its own, not the target's")
eq((totMarker.texture or "") .. " " .. (totMarker.cell or ""), "Interface\\TargetingFrame\\UI-RaidTargetingIcons 6 of 4x4",
    "target's target's marker: the square, the game's image")
eq(anchor(totMarker, "LEFT", { [tot.bar] = "bar" }), "LEFT bar RIGHT 4 0", "target's target's marker: right of its bar")
eq(size(totMarker), "26x26", "target's target's marker: as high as the target's")
T.setTargetOfTarget({ name = "Healer" })
check(not totMarker.shown, "target's target's marker: gone with a new target without one")
T.setTargetOfTarget({ name = "Tank", marker = 2 })
check(totMarker.shown and totMarker.cell == "2 of 4x4", "target's target's marker: with a new target")
T.setTargetOfTarget(nil)
check(not totMarker:IsVisible(), "target's target's marker: gone when the target has none")
T.setTargetOfTarget({ name = "Tank" })
T.settings.fontSize:SetValue(15)
eq(("%s %d %d"):format(size(tot.portrait), tot.nameText.font[2], tot.arrow.font[2]), "39x39 15 19",
    "target's target: its name follows the text size")
T.settings.fontSize:SetValue(14)
T.settings.barHeight:SetValue(24)
eq(size(tot.portrait) .. " " .. tot.height, "45x45 45", "target's target: its portrait follows the bars' height")
eq(size(tot.bar) .. " " .. size(totMarker), "130x24 30x30", "target's target: its bar and its marker too")
T.settings.barHeight:SetValue(20)
T.settings.width:SetValue(300)
eq(tot.bar.width, 150, "target's target: its bar follows the bars' width")
eq(T.env.InstinctTargetOfTarget.width, 14 + 39 + 4 + 150, "target's target's click: up to the end of its bar")
T.settings.width:SetValue(260)
T.settings.showTargetOfTarget:SetValue(false)
check(not tot.shown, "target's target: off in the options")
T.settings.showTargetOfTarget:SetValue(true)
check(tot.shown, "target's target: on again")
-- A click on it targets it: a secure button over it, which the game shows while the unit exists.
local totButton = T.env.InstinctTargetOfTarget or { attributes = {}, points = {}, regions = {}, anchor = function() end }
check(totButton.template == "SecureActionButtonTemplate" and totButton.parent == T.UIParent,
    "target's target's click: a secure button, not on the target's bar (hidden in combat)")
-- It hangs on a frame in the target's bar's place, not on the bar, which the
-- game would then forbid showing and hiding in combat. Its place and size, and
-- the button's place from it: the same as the bar's and the line's.
local totPlace = (totButton.points[1] or {})[2] or { points = {}, width = 0, height = 0, anchor = function() end }
local function spot(frame) return anchor(frame, "BOTTOM", { [T.UIParent] = "UIParent" }) .. " " .. size(frame) end
eq(anchor(totButton, "TOPLEFT", { [totPlace] = "bar" }), anchor(tot, "TOPLEFT", { [tb.target] = "bar" }),
    "target's target's click: over it, from its arrow")
eq(spot(totPlace), spot(tb.target), "target's target's click: hung in the target's bar's place")
check(totPlace.clamped, "target's target's click: kept on the screen as the target's bar")
for name, frame in pairs({ ["the target's bar"] = tb.target, ["its portrait"] = tb.portrait,
                           ["the target's target"] = tot, ["its portrait too"] = tot.portrait }) do
    check(not T.isProtected(frame), "target's target's click: " .. name .. " free in combat")
end
eq(size(totButton), "187x39", "target's target's click: its portrait and its health bar")
check(totButton.level and tot.portrait.level and totButton.level > tot.portrait.level, "target's target's click: over its portrait")
eq((totButton.attributes.type or "") .. " " .. (totButton.attributes.unit or ""), "target targettarget",
    "target's target's click: targets the target's target")
eq(table.concat(totButton.clicks or {}, " "), "LeftButtonDown LeftButtonUp", "target's target's click: press and release")
eq(table.concat(totButton.passThrough or {}, " "), "RightButton", "target's target's click: right clicks go to the world")
local totLight = tot.portrait.light or { points = {} }
check((totLight.points[1] or {})[1] == "ALL" and (totLight.points[1] or {})[2] == tot.portrait and not totLight.shown
    and table.concat(totLight.color or {}, " ") == "1 1 1 0.25", "target's target's click: a light over its portrait")
T.hover(totButton, true)
check(totLight.shown, "target's target's click: its portrait lit under the mouse")
T.hover(totButton, false)
check(not totLight.shown, "target's target's click: no longer lit without the mouse")
check(totButton.unitWatch and totButton.shown, "target's target's click: shown by the game while the unit exists")
T.targeted = {}
totButton:click()
eq(table.concat(T.targeted, " "), "targettarget", "target's target's click: targets it, once")
T.setTargetOfTarget(nil)
check(not totButton.shown, "target's target's click: gone with the unit")
T.enterCombat()
T.setTargetOfTarget({ name = "Healer" })
check(totButton.shown, "target's target's click: shown by the game in combat too")
T.setTarget(nil)
check(not totButton.shown and not tb.target.shown, "target's target's click: gone with the target, in combat too")
T.setTarget({ health = 500, healthMax = 1000, reaction = 2, target = { name = "Tank" } })
check(tb.target.shown and tb.portrait.shown and tot.shown and totButton.shown, "target: a new one in combat shows")
T.leaveCombat()
T.setTarget({ health = 500, healthMax = 1000, reaction = 2, target = { name = "Tank" } })
T.settings.targetWidth:SetValue(200)
T.settings.barHeight:SetValue(24)
eq(spot(totPlace), spot(tb.target), "target's target's click: follows the size of the target's bar")
eq(size(totButton), "193x45", "target's target's click: follows the size of its portrait")
T.settings.targetWidth:SetValue(150)
T.settings.barHeight:SetValue(20)
T.settings.showTargetOfTarget:SetValue(false)
check(not totButton.shown and not totButton.unitWatch, "target's target's click: off with it in the options")
T.settings.showTargetOfTarget:SetValue(true)
check(totButton.shown and totButton.unitWatch, "target's target's click: on again")
eq(T.settings.showTargetOfTarget.name, "Show the target's target", "target's target: its option")
-- A right click on the target opens the game's menu for it: a secure button
-- over its portrait, its name and its bar, in combat too.
local menu = T.env.InstinctTargetMenu or { attributes = {}, points = {}, anchor = function() end, click = function() end }
check(menu.template == "SecureUnitButtonTemplate" and menu.parent == T.UIParent, "target's menu: a secure unit button")
eq(anchor(menu, "BOTTOMRIGHT", { [totPlace] = "place" }), "BOTTOMRIGHT place BOTTOMRIGHT 0 0",
    "target's menu: hung in the target's bar's place")
eq(size(menu), "450x52", "target's menu: over the portrait (52), the gap (8) and the bar (390), and over the name")
check(menu.level and menu.level > tb.target.level, "target's menu: over the bar")
check(menu.unitWatch and menu.shown, "target's menu: shown by the game while there is a target")
T.targeted, T.menus = {}, {}
menu:click("RightButton")
eq(table.concat(T.menus, " "), "target", "target's menu: opened by a right click, once")
menu:click("LeftButton")
eq(#T.menus + #T.targeted, 1, "target's menu: not by a left click")
eq(table.concat(menu.passThrough or {}, " "), "LeftButton MiddleButton Button4 Button5",
    "target's menu: the other clicks go to the world")
eq(menu.attributes["*type2"], "togglemenu", "target's menu: with a modifier key too, as Blizzard's")
T.hover(menu, true)
check(tb.target.totalText.shown, "target's menu: the target's total under the mouse")
T.hover(menu, false)
check(not tb.target.totalText.shown, "target's menu: no total without the mouse")
T.enterCombat()
T.setTarget(nil)
check(not menu.shown, "target's menu: gone with the target, in combat too")
T.setTarget({ health = 500, healthMax = 1000, reaction = 2 })
menu:click("RightButton")
eq(#T.menus, 2, "target's menu: for a new target in combat")
T.leaveCombat()
T.settings.barHeight:SetValue(24)
eq(size(menu), "458x60", "target's menu: follows the size of the target's bar")
T.settings.barHeight:SetValue(20)
T.slash("/inst unlock")
check(not menu.shown and not menu.unitWatch, "target's menu: off while unlocked, the bar is dragged")
T.slash("/inst lock")
check(menu.shown and menu.unitWatch, "target's menu: on again once locked")
T.setTarget(nil)
check(not tb.target.shown and not tot.shown, "target: hidden without a target, its target too")
T.slash("/inst unlock")
check(tb.target.shown and not tot.shown, "target: its place while unlocked, without a target's target")
T.slash("/inst lock")
clean(T, "target")
-- Its name can be secret: it goes as it is to its text.
local TS = M.newWorld({ secret = true })
TS.login()
TS.setTarget({ health = 500, healthMax = 1000, reaction = 2, target = { name = "Tank" } })
local tsTot = TS.bars().targetOfTarget
check(tsTot.shown and tsTot.nameText.text == "Tank" and tsTot.nameText.textSecret, "target's target: its secret name shown")
TS.player.target = { name = "Wolf" }
TS.target = TS.player
TS.fire("PLAYER_TARGET_CHANGED")
check(tsTot.shown, "target's target: targeting oneself, when the game hides it, shown")
TS.setTarget({ health = 500, healthMax = 1000, reaction = 2, marker = 8, target = { name = "Tank", marker = 6 } })
eq(TS.bars().portrait.marker.cell .. ", " .. tsTot.marker.cell, "8 of 4x4, 6 of 4x4", "markers: shown with the other secrets")
clean(TS, "target's target, secret")

-- 4. Combo points, on the target's bar, in cat form ---------------------------------------
T.shift(3)
T.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
eq(comboPoints(tb), ".....", "combo: nothing drawn without points")
T.setComboPoints(3)
eq(comboPoints(tb), "ooo..", "combo: three points lit")
eq(goldPoints(tb), ".....", "combo: no gold under 5 points")
for i = 1, 5 do
    local full = tb.combo[i].full or { points = {} }
    eq(("%g-%g"):format(full.min or -1, full.max or -1), "4-5", "combo: point " .. i .. "'s gold from 4 to 5")
    check(full.parent == tb.combo[i] and (full.points[1] or {})[1] == "ALL", "combo: point " .. i .. "'s gold over it")
end
rgb((tb.combo[1].full or {}).color or {}, 1, 0.82, 0, "combo: gold at 5")
for i = 1, 5 do
    eq(tb.combo[i].outline.value, 3, "combo: point " .. i .. "'s border given the same number")
    eq(("%g-%g"):format(tb.combo[i].min, tb.combo[i].max), ("%d-%d"):format(i - 1, i), "combo: point " .. i .. " from i - 1 to i")
end
rgb(tb.combo[1].color, 1, 0.1, 0.1, "combo: bright red")
rgb(tb.combo[1].outline.color, 0, 0, 0, "combo: black border")
near(tb.combo[1].outline.width, (390 - 2 - 4 * 4) / 5 + 2, "combo: width of a point and its border")
eq(tb.combo[1].outline.height, 6, "combo: 4 px high, with its border")
near(tb.combo[3].outline:anchor("LEFT")[4], 2 * ((390 - 2 - 16) / 5 + 4) - 1, "combo: place of the third point")
eq(anchor(tb.combo, "BOTTOMLEFT", tnames), "BOTTOMLEFT target BOTTOMLEFT 1 1", "combo: along the bottom of the target's bar")
T.setComboPoints(4)
eq(goldPoints(tb), ".....", "combo: no gold at 4 points")
T.player.comboPoints = 5
T.fire("COMBO_TARGET_CHANGED")
eq(comboPoints(tb), "ooooo", "combo: moved to a new target")
eq(goldPoints(tb), "ggggg", "combo: all gold at 5 points")
T.setTarget(nil)
eq(comboPoints(tb), ".....", "combo: none without a target")
T.player.comboPoints = 2
T.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
eq(comboPoints(tb), "oo...", "combo: back with the target")
eq(goldPoints(tb), ".....", "combo: gold gone with the points spent")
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
eq(sb.target.nameText.text, "Wolf", "secret: target name given to its text")
check(sb.target.nameText.textSecret, "secret: the target's name stays secret")
eq(sb.target.levelText.text, "10", "secret: target level")
S.hover(sb.target, true)
eq(sb.target.totalText.text, "300/1200", "secret: target total through string.format")
eq(sb.target.totalText.alpha .. " " .. sb.target.rightText.alpha, "1 0", "secret: target total through the game's curves")
S.hover(sb.target, false)
eq(comboPoints(sb), "oooo.", "secret: combo points lit by the game")
S.setComboPoints(5)
eq(goldPoints(sb), "ggggg", "secret: gold at 5 points, lit by the game")
S.advance(30)
eq(alphas(sb), "1 0 1", "secret: full energy hides through the game's curve")
S.setPower(3, 50)
eq(alphas(sb), "1 1 1", "secret: energy spent, the bar shows")
S.enterCombat()
S.setHealth(200)
near(sb.health.lowOutline.alpha, 1, "secret: low health outline through the game's curve")
S.setHealth(500)
S.setPower(0, 100)
near(S.env.InstinctInnervateReady.alpha, 1, "secret: Innervate's border under 15% mana, through the game's curve")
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
H.advance(19)
eq(alphas(hb), "1 1 1", "hiding: not before 20 s")
H.advance(1)
eq(alphas(hb), "1 0 0", "hiding: after 20 s, full bars hide, health at 80% stays")
eq(activeAlphas(H), "1 0", "hiding: Barkskin's and Innervate's buff icons, with their time left, hide with their bars")
H.setHealth(1000)
eq(alphas(hb), "0 0 0", "hiding: full health hides")
eq(activeAlphas(H), "0 0", "hiding: Barkskin's buff icon hides with the health bar")
H.setHealth(999)
eq(alphas(hb), "1 0 0", "hiding: one point missing shows the bar")
H.setHealth(1000)
H.enterCombat()
eq(alphas(hb), "1 1 1", "hiding: all shown in combat")
eq(activeAlphas(H), "1 1", "hiding: the buff icons shown in combat")
H.leaveCombat()
eq(alphas(hb), "1 1 1", "hiding: still shown right after combat")
H.advance(20)
eq(alphas(hb), "0 0 0", "hiding: hidden again 20 s after combat")
H.shift(1)
eq(alphas(hb), "0 0 0", "hiding: empty rage hides")
H.setPower(1, 10)
eq(alphas(hb), "0 1 0", "hiding: rage shows")
eq(activeAlphas(H), "0 0", "hiding: in bear form, Innervate's buff icon hides with the mana bar, not the rage")
H.shift(3)
H.setPower(0, 500)
eq(activeAlphas(H), "0 1", "hiding: in cat form, Innervate's buff icon shows with the mana bar")
H.setPower(0, 1000)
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

-- The bars' opacity, each its own (the options): it adds to the hiding at rest.
local OP = M.newWorld()
OP.player.power[0] = 1000
OP.login()
local opb = OP.bars()
OP.setTarget({ health = 500, healthMax = 1000, reaction = 2 })
-- The opacity seen of the health, power, mana and target's bars.
local function seen(world)
    local all = world.bars()
    return ("%g %g %g %g"):format(all.health:seenAlpha(), all.power:seenAlpha(), all.mana:seenAlpha(),
        all.target:seenAlpha())
end
eq(seen(OP), "0.9 0.9 0.9 0.9", "opacity: 90% by default")
OP.settings.healthOpacity:SetValue(80)
OP.settings.manaOpacity:SetValue(60)
OP.settings.powerOpacity:SetValue(40)
OP.settings.targetOpacity:SetValue(20)
eq(seen(OP), "0.8 0.6 0.6 0.2", "opacity: each bar its own, at once; in caster form, the power bar shows the mana")
OP.shift(3)
eq(seen(OP), "0.8 0.4 0.6 0.2", "opacity: in cat form, the energy's and the mana's")
OP.shift(1)
eq(seen(OP), "0.8 0.4 0.6 0.2", "opacity: in bear form, the rage's and the mana's")
OP.shift(0)
eq(seen(OP), "0.8 0.6 0.6 0.2", "opacity: back in caster form")
-- What warns stays bright: the low health border, the icons and Innervate's border.
OP.setHealth(200)
near(opb.health.lowOutline:seenAlpha(), 1, "opacity: the low health border stays bright")
near(OP.env.InstinctBarkskinActive:seenAlpha(), 1, "opacity: Barkskin's icon stays bright")
near(OP.env.InstinctInnervateActive:seenAlpha(), 1, "opacity: Innervate's icon stays bright")
near(OP.env.InstinctClearcasting:seenAlpha(), 1, "opacity: Clearcasting's icon stays bright")
OP.setPower(0, 100)
near(OP.env.InstinctInnervateReady:seenAlpha(), 1, "opacity: Innervate's border stays bright")
OP.setPower(0, 1000)
-- What is on the target's bar takes its opacity.
near(opb.portrait:seenAlpha(), 0.2, "opacity: the target's portrait with its bar")
near(OP.env.InstinctTargetAuras:seenAlpha(), 0.2, "opacity: the target's auras with its bar")
OP.trigger("EditMode.Enter")
eq(seen(OP), "1 1 1 1", "opacity: opaque in Edit Mode, to be moved")
OP.trigger("EditMode.Exit")
eq(seen(OP), "0.8 0.6 0.6 0.2", "opacity: back after Edit Mode")
OP.advance(30)
eq(seen(OP), "0.8 0 0 0.2", "opacity: at rest, a full bar hides, the others keep theirs")
OP.enterCombat()
eq(seen(OP), "0.8 0.6 0.6 0.2", "opacity: the options' in combat, not more")
OP.shift(3)
eq(seen(OP), "0.8 0.4 0.6 0.2", "opacity: follows the form in combat")
OP.leaveCombat()
clean(OP, "opacity")
local OP2 = OP.reload()
OP2.login()
OP2.setTarget({ health = 500, healthMax = 1000, reaction = 2 })
eq(OP2.bars().health:seenAlpha() .. " " .. OP2.bars().target:seenAlpha(), "0.8 0.2", "opacity: kept after a reload")
-- With secret values too: the game multiplies the opacities.
local OPS = M.newWorld({ secret = true, db = { healthOpacity = 50, manaOpacity = 50 } })
OPS.player.health, OPS.player.power[0] = 1000, 1000
OPS.login()
OPS.advance(30)
eq(OPS.bars().health:seenAlpha() .. " " .. OPS.bars().power:seenAlpha(), "0 0", "opacity, secret: hidden at rest")
OPS.setHealth(900)
eq(OPS.bars().health:seenAlpha(), 0.5, "opacity, secret: the options' once hurt")
clean(OPS, "opacity, secret")
-- Another class has one power bar, whatever its power.
local OPW = M.newWorld({ class = "WARRIOR", db = { powerOpacity = 30, manaOpacity = 70 } })
OPW.login()
eq(OPW.bars().power:seenAlpha(), 0.3, "opacity: a warrior's power bar, its own")
eq(OPW.settings.powerOpacity.name, "Power bar", "opacity: a warrior's power bar, in the options")
eq(OPW.settings.manaOpacity, nil, "opacity: no mana bar in a warrior's options")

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
eq(table.concat(layout, ", "), "Bars, width, barHeight, fontSize, showPercent, showValue, lowHealth, "
    .. "Opacity of the bars, healthOpacity, manaOpacity, powerOpacity, targetOpacity, "
    .. "Out of combat, hideWhenIdle, idleDelay, Left click on the bars, healthClick, manaClick, Target, targetWidth, onlyMyDebuffs, aurasUp, showTargetOfTarget, targetCast, hideBlizzardTarget, "
    .. "Enemies, enemyBars, enemyTargets, enemyAuras, Group and raid, groupFrames, ownGroupWidth, cellHeight, raidCellWidth, raidLines, button1Left, button1Right, button1When, button2Left, button2Right, button2When, button3Left, button3Right, button3When, button4Left, button4Right, button4When, button5Left, button5Right, button5When, button6Left, button6Right, button6When, partySwiftmend, missingBuffs, "
    .. "Druid, sound, clearcasting, eclipse, innervateMana", "options: their order")
eq(O.settings.width.variable, "Instinct_width", "options: variable names")
eq(O.settings.width.name, "Bar width", "options: width's name")
eq(O.settings.idleDelay.name, "Delay after combat", "options: delay's name")
eq(O.settings.onlyMyDebuffs.name, "Show only my debuffs", "options: debuffs' name")
eq(O.settings.onlyMyDebuffs.initializer.tooltip,
    "On the target, hides the debuffs you didn't put on it. Its buffs all still show.", "options: debuffs' description")
eq(O.settings.onlyMyDebuffs.default, false, "options: all debuffs by default")
eq(O.settings.width.default, 260, "options: defaults")
local function range(key)
    local options = O.settings[key].initializer.options
    return ("%d-%d/%d"):format(options.min, options.max, options.step)
end
eq(range("width"), "120-400/10", "options: width range")
eq(range("barHeight"), "8-32/1", "options: height range")
eq(range("fontSize"), "8-20/1", "options: text size range")
eq(range("idleDelay"), "5-120/5", "options: delay range")
eq(range("lowHealth"), "10-50/5", "options: low health range")
eq(range("targetWidth"), "100-200/5", "options: target's width range")
eq(range("innervateMana"), "5-50/5", "options: Innervate's border range")
eq(range("ownGroupWidth") .. " " .. range("cellHeight") .. " " .. range("raidCellWidth"), "120-300/10 44-56/2 60-160/5", "options: the group's ranges")
for key, name in pairs({ healthOpacity = "Health bar", manaOpacity = "Mana bar", powerOpacity = "Energy or rage bar",
                         targetOpacity = "Target's bar" }) do
    eq(O.settings[key].name, name, "options: " .. key .. "'s name")
    eq(range(key), "10-100/5", "options: " .. key .. "'s range, never invisible")
    eq(O.settings[key].default, 90, "options: " .. key .. ", 90% by default")
end
local function shown(key, value)
    return O.settings[key].initializer.options.formatters[O.env.MinimalSliderWithSteppersMixin.Label.Right](value)
end
eq(shown("lowHealth", 30) .. " " .. shown("targetWidth", 130) .. " " .. shown("innervateMana", 15) .. " "
    .. shown("healthOpacity", 80), "30% 130% 15% 80%", "options: thresholds, width and opacity in percent")
eq(O.settings.targetOpacity.initializer.tooltip, "With its portrait, its name, its buffs and debuffs, and its target.",
    "options: what takes the target's opacity")
for key, default in pairs({ lowHealth = 30, targetWidth = 150, sound = true, clearcasting = true, eclipse = true,
                            healthClick = "spell:22812", manaClick = "spell:29166", innervateMana = 15,
                            enemyBars = true, enemyTargets = true, groupFrames = true, raidLines = false, button1Left = "spell:2893", button1Right = "spell:2782", button2Left = "spell:774",
                            button2Right = "spell:8936", button3Left = "spell:5185", button3Right = "none", button1When = "auto", button6When = "auto", partySwiftmend = true, missingBuffs = true }) do
    eq(O.settings[key].default, default, "options: " .. key .. "'s default")
    check(type(O.settings[key].initializer.tooltip) == "string", "options: " .. key .. "'s description")
end
local delay = O.settings.idleDelay.initializer
eq(delay.options.formatters[O.env.MinimalSliderWithSteppersMixin.Label.Right](45), "45 s", "options: delay in seconds")
check(delay.parent == O.settings.hideWhenIdle.initializer, "options: delay under the hiding checkbox")
O.env.InstinctDB.hideWhenIdle = false
eq(delay.modifier(), false, "options: delay greyed out when hiding is off")
O.env.InstinctDB.hideWhenIdle = true
O.settings.width:SetValue(300)
eq(ob.health.width, 300, "options: width applied at once")
eq(ob.frame.width, 300, "options: the frame follows")
eq(ob.target.width, 450, "options: the target's bar follows, still wider")
near(ob.combo[1].outline.width, (450 - 2 - 16) / 5 + 2, "options: combo points follow")
O.settings.barHeight:SetValue(24)
eq(ob.health.height, 24, "options: height applied at once")
eq(ob.frame.height, 56, "options: the frame follows the height")
eq(ob.target.height, 30, "options: the target's bar stays 6 px higher")
eq(size(ob.portrait), "60x60", "options: the portrait follows")
eq(size(O.env.InstinctClearcasting), "56x56", "options: Clearcasting's icon follows")
eq(O.env.InstinctHealthClick.height .. " " .. O.env.InstinctManaClick.height, "24 24",
    "options: the bar clicks follow")
O.settings.fontSize:SetValue(15)
eq(select(2, ob.power.rightText:GetFont()), 15, "options: text size applied at once")
eq(select(2, ob.target.leftText:GetFont()), 15, "options: text size of the target's bar")
eq(select(2, ob.target.nameText:GetFont()), 15, "options: text size of the target's name")
eq(select(2, ob.target.levelText:GetFont()), 19, "options: the target's level still bigger")
O.settings.showPercent:SetValue(false)
check(not ob.health.leftText.shown and ob.health.rightText.shown, "options: percentage hidden")
O.settings.showValue:SetValue(false)
check(not ob.health.rightText.shown, "options: value hidden")
-- The target's bar width, in percent of the other bars'.
O.settings.targetWidth:SetValue(100)
eq(ob.target.width, 300, "options: the target's bar as wide as the others")
O.settings.targetWidth:SetValue(150)
eq(ob.target.width, 450, "options: the target's bar half as wide again")
near(ob.combo[1].outline.width, (450 - 2 - 16) / 5 + 2, "options: combo points follow the target's width")
O.settings.targetWidth:SetValue(130)
-- The low health border's threshold.
O.setHealth(400)
near(ob.health.lowOutline.alpha, 0, "options: no low health border at 40%, over 30%")
O.settings.lowHealth:SetValue(50)
near(ob.health.lowOutline.alpha, 1, "options: low health border at 40%, under 50%")
O.settings.lowHealth:SetValue(30)
near(ob.health.lowOutline.alpha, 0, "options: back to 30%")
O.setHealth(800)
-- Innervate's border's threshold.
local readyBorder = O.env.InstinctInnervateReady
O.setPower(0, 200)
check(readyBorder.shown, "options: Innervate ready")
near(readyBorder.alpha, 0, "options: no Innervate border at 20% mana, over 15%")
O.settings.innervateMana:SetValue(30)
near(readyBorder.alpha, 1, "options: Innervate border at 20% mana, under 30%")
O.settings.innervateMana:SetValue(15)
near(readyBorder.alpha, 0, "options: back to 15%")
O.setPower(0, 600)
-- The clicks on the bars.
local barkskin, innervate = O.env.InstinctHealthClick, O.env.InstinctManaClick
check(barkskin.shown and innervate.shown, "options: the bar clicks on")
O.settings.healthClick:SetValue("none")
O.settings.manaClick:SetValue("none")
check(not barkskin.shown and not innervate.shown, "options: the bar clicks off at once")
O.slash("/inst diag")
contains(O.printed, "click on the health bar: nothing (in the options)", "diag: the bar clicks off in the options")
O.slash("/inst diag")
O.enterCombat()
check(not barkskin.shown, "options: the bar clicks stay off in combat")
O.leaveCombat()
O.settings.healthClick:SetValue("spell:22812")
O.settings.manaClick:SetValue("spell:29166")
check(barkskin.shown and innervate.shown, "options: the bar clicks back")
-- The alerts and their sound.
local optionsCC, optionsEclipse = O.env.InstinctClearcasting, O.env.InstinctEclipse
O.sounds = {}
O.settings.sound:SetValue(false)
O.spells[5185].cost = 0
O.advance(0.1)
check(optionsCC.shown, "options: Clearcasting proc")
eq(#O.sounds, 0, "options: no sound when turned off")
eq(O.env.InstinctDB.sound, false, "options: the same setting as /inst sound")
O.slash("/inst sound")
eq(O.env.InstinctDB.sound, true, "options: /inst sound turns it back on")
O.settings.clearcasting:SetValue(false)
O.advance(0.1)
check(not optionsCC.shown, "options: Clearcasting alert off at once")
O.slash("/inst diag")
contains(O.printed, "alert: OFF in the options", "diag: Clearcasting's alert off")
O.slash("/inst diag")
O.slash("/inst test")
check(not optionsCC.shown, "options: no fake Clearcasting proc while its alert is off")
O.settings.clearcasting:SetValue(true)
O.advance(0.1)
check(optionsCC.shown, "options: Clearcasting alert back")
O.spells[5185].cost = 50
O.advance(15.1)
O.enterCombat()
O.spells[2912].castTime = 2500
O.advance(0.1)
check(optionsEclipse.shown, "options: Eclipse proc")
O.leaveCombat()
O.settings.eclipse:SetValue(false)
O.advance(0.1)
check(not optionsEclipse.shown, "options: Eclipse alert off at once")
O.settings.eclipse:SetValue(true)
O.advance(0.1)
check(optionsEclipse.shown, "options: Eclipse alert back, the charges still up")
O.spells[2912].castTime = 3500
O.advance(0.1)
check(not optionsEclipse.shown, "options: Eclipse gone")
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
-- The minimap's addons menu: its entry opens them.
local compartment = M.tocField(M.ADDON_DIR, "AddonCompartmentFunc")
eq(compartment, "Instinct_OnAddonCompartmentClick", "addons menu: Instinct's entry declared")
O.call(O.env[compartment], "Instinct", "LeftButton")
eq(O.openedCategory, 77, "addons menu: its entry opens the options")
O.openedCategory = nil
O.enterCombat()
O.printed = {}
O.call(O.env[compartment], "Instinct", "LeftButton")
eq(O.openedCategory, nil, "addons menu: not in combat")
contains(O.printed, "the options open out of combat only.", "addons menu: says why in combat")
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
-- The panel's Defaults button: the places too, as /inst reset.
local function testDefaultsButton()
    local DB = M.newWorld()
    DB.player.health, DB.player.power[0] = 1000, 1000
    DB.login()
    local bars = DB.bars()
    local function places()
        local db = DB.env.InstinctDB
        local target = bars.target.points[1]
        return ("%s %g, %s %g, %s %g"):format(db.position.point, db.position.y, target[1], target[5],
            db.groupPosition.point, db.groupPosition.y)
    end
    local defaults = places()
    local function moveAll()
        DB.slash("/inst unlock")
        DB.drag(bars.frame, "TOPLEFT", 10, -10)
        DB.drag(bars.target, "TOPLEFT", 20, -20)
        DB.drag(DB.env.InstinctGroup.veil, "TOPLEFT", 30, -30)
        DB.slash("/inst lock")
    end
    local moved = "TOPLEFT -10, TOPLEFT -20, TOPLEFT 738"
    moveAll()
    eq(places(), moved, "Defaults: moved before")
    DB.trigger("Settings.CategoryDefaulted", { name = "another page" })
    eq(places(), moved, "Defaults: another page's, nothing moves")
    DB.advance(30)
    DB.printed = {}
    DB.trigger("Settings.CategoryDefaulted", DB.category)
    eq(places(), defaults, "Defaults: this page's, back to the default places")
    eq(anchor(bars.target, "BOTTOM", { [DB.UIParent] = "UIParent" }), "BOTTOM UIParent TOP 0 -201.5", "Defaults: the target's bar moved")
    contains(DB.printed, "bars back to their default place", "Defaults: says so")
    DB.trigger("SettingsPanel.OnHide")
    eq(alphas(bars), "1 1 1", "Defaults: the bars show once the options close")
    moveAll()
    DB.trigger("Settings.Defaulted")
    eq(places(), defaults, "Defaults: all the settings', the places too")
    moveAll()
    DB.enterCombat()
    DB.printed = {}
    DB.trigger("Settings.CategoryDefaulted", DB.category)
    eq(places(), moved, "Defaults: nothing moves in combat")
    contains(DB.printed, "out of combat only", "Defaults: says why in combat")
    clean(DB, "Defaults")
end
testDefaultsButton()

-- Blizzard's target frame, hidden by default: in a hidden frame, as the game
-- shows it again for each target, back to its parent when the option is off.
local BT = M.newWorld()
BT.login()
local blizzardTarget = BT.env.TargetFrame
local hider = blizzardTarget.parent
check(hider ~= BT.UIParent and hider ~= nil and not hider.shown, "Blizzard's target frame: in a hidden frame by default")
check(blizzardTarget.shown and not blizzardTarget:IsVisible(), "Blizzard's target frame: hidden, even shown by the game")
local hideTargetSetting = BT.settings.hideBlizzardTarget or { initializer = {} }
eq(hideTargetSetting.name, "Hide Blizzard's target frame", "Blizzard's target frame: its option")
eq(hideTargetSetting.initializer.tooltip, "The target's bar shows its health, level and name: Blizzard's frame "
    .. "hides, with its cast bar and its target's target.", "Blizzard's target frame: its option's description")
eq(hideTargetSetting.default, true, "Blizzard's target frame: hidden by default, in the options too")
BT.settings.hideBlizzardTarget:SetValue(true)
check(blizzardTarget.parent == hider, "Blizzard's target frame: hidden once")
BT.settings.hideBlizzardTarget:SetValue(false)
check(blizzardTarget.parent == BT.UIParent and blizzardTarget:IsVisible(), "Blizzard's target frame: back to its parent")
local kept = BT.reload()
kept.login()
check(kept.env.TargetFrame:IsVisible(), "Blizzard's target frame: still shown after a reload, once unticked")
clean(kept, "Blizzard's target frame kept")
BT.settings.hideBlizzardTarget:SetValue(true)
local BT2 = BT.reload()
BT2.login()
check(not BT2.env.TargetFrame:IsVisible(), "Blizzard's target frame: still hidden after a reload")
clean(BT2, "Blizzard's target frame reloaded")
BT.enterCombat()
BT.settings.hideBlizzardTarget:SetValue(false)
check(not blizzardTarget:IsVisible(), "Blizzard's target frame: in combat, the game forbids moving it: later")
BT.leaveCombat()
check(blizzardTarget:IsVisible(), "Blizzard's target frame: shown again at the end of combat")
BT.enterCombat()
BT.leaveCombat()
check(blizzardTarget:IsVisible(), "Blizzard's target frame: left alone at the next end of combat")
clean(BT, "Blizzard's target frame")
local BTC = M.newWorld({ inCombat = true })
BTC.login()
check(BTC.env.TargetFrame:IsVisible(), "Blizzard's target frame: logged in in combat, not yet hidden")
BTC.leaveCombat()
check(not BTC.env.TargetFrame:IsVisible(), "Blizzard's target frame: hidden at the end of combat")
clean(BTC, "Blizzard's target frame, logged in in combat")
local BTN = M.newWorld({ noTargetFrame = true })
BTN.login()
BTN.settings.hideBlizzardTarget:SetValue(false)
clean(BTN, "Blizzard's target frame replaced by another addon")
check(Warrior.settings.hideBlizzardTarget ~= nil, "Blizzard's target frame: its option for every class")
local BTP = M.newWorld()
local ownParent = BTP.targetFrame.parent.children[1] -- any frame of the game's
BTP.targetFrame.parent = ownParent
BTP.login()
BTP.settings.hideBlizzardTarget:SetValue(true)
BTP.settings.hideBlizzardTarget:SetValue(false)
check(BTP.targetFrame.parent == ownParent, "Blizzard's target frame: back to its own parent, whichever")

-- 8. Moving the bars --------------------------------------------------------------------------
local D = M.newWorld()
D.login()
local db = D.bars()
check(D.isProtected(db.frame), "moving: the clicks' buttons hang on the bars")
check(db.frame.clamped and db.target.clamped, "moving: the bars and the target's kept on the screen")
D.slash("/inst unlock")
check(db.highlight.shown and db.frame.mouse, "unlock: highlighted, the mouse drags them")
contains(D.printed, "bars unlocked", "unlock: says so")
D.drag(db.frame, "TOPLEFT", 100, -50)
local position = D.env.InstinctDB.position
eq(("%s %s %g %g"):format(position.point, position.relativePoint, position.x, position.y), "TOPLEFT TOPLEFT 100 -50",
    "drag: new place saved")
eq(anchor(db.target, "BOTTOM", { [D.UIParent] = "UIParent" }), "BOTTOM UIParent TOP 0 -201.5",
    "drag: the target's bar stays in its place")
-- Without a target: its bar shows its place, to be moved, empty but for its name.
check(db.target.shown, "unlock without a target: the target's bar shows")
eq(("%s|%s|%s|%s|%g"):format(db.target.nameText.text, db.target.levelText.text, db.target.leftText.text,
    db.target.rightText.text, db.target.value), "Target||||0", "unlock without a target: empty, named \"Target\"")
check(not db.portrait.shown and not db.target.totalText.shown, "unlock without a target: no portrait, no total")
-- The target's bar moves on its own, highlighted too.
D.setTarget({ health = 500, healthMax = 1000, reaction = 2 })
eq(db.target.nameText.text .. " " .. db.target.value, "Wolf 500", "unlock: a target fills its bar")
check(db.portrait.shown, "unlock: the target's portrait back")
check(db.targetHighlight.shown and db.targetHighlight.parent == db.target, "unlock: the target's bar highlighted too")
check(db.target.mouseClick and db.target.dragButton == "LeftButton", "unlock: the target's bar takes the clicks, to drag")
D.drag(db.target, "TOPLEFT", 40, -30)
position = D.env.InstinctDB.targetPlace
eq(("%s %s %g %g"):format(position.point, position.relativePoint, position.x, position.y), "TOPLEFT TOPLEFT 40 -30",
    "drag the target's bar: its own place saved")
eq(anchor(db.target, "TOPLEFT", { [D.UIParent] = "UIParent" }), "TOPLEFT UIParent TOPLEFT 40 -30",
    "drag the target's bar: it moved")
eq(D.env.InstinctDB.position.x .. " " .. anchor(db.frame, "TOPLEFT", { [D.UIParent] = "UIParent" }),
    "100 TOPLEFT UIParent TOPLEFT 100 -50", "drag the target's bar: the player's bars stay")
check(not db.target.moving and not db.frame.moving, "drag the target's bar: dropped")
D.hover(db.target, true)
check(db.target.totalText.shown, "unlock: the target's total under the mouse")
D.setTarget(nil)
check(db.target.shown and db.target.nameText.text == "Target" and not db.portrait.shown,
    "unlock: target gone, its bar shows its place again")
check(not db.target.totalText.shown, "unlock: target gone under the mouse, no total")
D.hover(db.target, false)
D.slash("/inst lock")
check(not db.highlight.shown and not db.frame.mouse, "lock: no highlight, no mouse")
check(not db.targetHighlight.shown and not db.target.mouseClick, "lock: the target's bar lets the clicks through again")
check(db.target.mouseMotion, "lock: the target's bar still hovered (its total)")
check(not db.target.shown, "lock: no target, no target's bar")
D.setTarget({ health = 500, healthMax = 1000, reaction = 2 })
D.drag(db.target, "TOPLEFT", 0, 0)
eq(D.env.InstinctDB.targetPlace.x, 40, "lock: no dragging the target's bar")
-- The click on the target's target follows its bar.
local function clickPlace(point)
    return anchor(D.env.InstinctTargetOfTarget.points[1][2], point, { [D.UIParent] = "UIParent" })
end
D.slash("/inst unlock")
D.drag(db.target, "TOPLEFT", 50, 60)
D.slash("/inst lock")
eq(clickPlace("TOPLEFT"), "TOPLEFT UIParent TOPLEFT 50 60", "drag: the click on the target's target follows")
D.slash("/inst reset")
eq(clickPlace("BOTTOM"), "BOTTOM UIParent TOP 0 -201.5", "reset: the click on the target's target too")
position = D.env.InstinctDB.position
eq(("%s %g %g"):format(position.point, position.x, position.y), "TOP 0 -98", "reset: default place saved")
eq(anchor(db.frame, "TOP", { [D.UIParent] = "UIParent" }), "TOP UIParent CENTER 0 -98", "reset: bars moved back")
eq(D.env.InstinctDB.targetPlace, nil, "reset: the target's place forgotten")
eq(anchor(db.target, "BOTTOM", { [D.UIParent] = "UIParent" }), "BOTTOM UIParent TOP 0 -201.5",
    "reset: the target's bar moved back")
D.slash("/inst unlock")
D.drag(db.frame, "CENTER", 10, 20)
D.drag(db.target, "CENTER", 30, 200)
D.slash("/inst lock")
local D2 = D.reload()
D2.login()
eq(anchor(D2.bars().frame, "CENTER", { [D2.UIParent] = "UIParent" }), "CENTER UIParent CENTER 10 20",
    "reload: place kept")
eq(anchor(D2.bars().target, "CENTER", { [D2.UIParent] = "UIParent" }), "CENTER UIParent CENTER 30 200",
    "reload: the target's place kept")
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
D.drag(db.target, "CENTER", 300, 300)
eq(D.env.InstinctDB.targetPlace.x, 30, "combat: dragging the target's bar refused")
D.slash("/inst lock")
check(db.highlight.shown, "combat: lock refused")
D.slash("/inst reset")
eq(D.env.InstinctDB.position.x, 10, "combat: reset refused")
D.leaveCombat()
D.slash("/inst lock")
D.trigger("EditMode.Enter")
check(db.highlight.shown and db.frame.mouse, "Edit Mode: bars unlocked")
check(db.targetHighlight.shown and db.target.mouseClick, "Edit Mode: the target's bar too")
D.setTarget(nil)
check(db.target.shown and db.target.nameText.text == "Target", "Edit Mode without a target: the target's bar shows its place")
D.trigger("EditMode.Exit")
check(not db.highlight.shown and not db.frame.mouse, "Edit Mode closed: bars locked")
check(not db.target.shown, "Edit Mode closed: no target, no target's bar")
-- Edit Mode opens and closes in combat too, but the game then forbids changing
-- the mouse on the bars: at the end of combat.
D.enterCombat()
D.trigger("EditMode.Enter")
check(db.highlight.shown and not db.frame.mouse, "Edit Mode in combat: highlighted, not dragged yet")
D.leaveCombat()
check(db.frame.mouse and db.target.mouseClick, "Edit Mode in combat: dragged after it")
check(not D.env.InstinctTargetMenu.unitWatch, "Edit Mode in combat: the target's menu off after it")
D.enterCombat()
D.trigger("EditMode.Exit")
check(not db.highlight.shown and not db.targetHighlight.shown, "Edit Mode closed in combat: no highlight")
D.leaveCombat()
check(not db.frame.mouse and not db.target.mouseClick, "Edit Mode closed in combat: the clicks go through after it")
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
contains(C.printed, "target: normal, boss: false, dragon: none", "diag: the target's classification")
contains(C.printed, "hiding: on: yes, 20 s out of combat: no, locked: yes, no proc: yes", "diag: hiding")
contains(C.printed, "Omen of Clarity (16864): learned", "diag: Omen of Clarity")
contains(C.printed, "Healing Touch (5185) cost: 50 (0 while the buff is up)", "diag: Clearcasting's probe")
contains(C.printed, "click on the health bar: Barkskin (spell:22812), active", "diag: the health bar's click")
contains(C.printed, "click on the mana or power bar: Innervate (spell:29166), active", "diag: the mana bar's click")
contains(C.printed, "bar clicks act on the press", "diag: when a click acts")
contains(C.printed, "Innervate's border (under 15% mana): ready, cooldown active: false",
    "diag: Innervate's border")
C.slash("/inst diag")
C.target = { health = 1000, healthMax = 1000, reaction = 2, classification = "elite" }
C.printed = {}
C.slash("/inst diag")
contains(C.printed, "target: elite, boss: false, dragon: UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold 99x96",
    "diag: an elite's dragon and its size")
C.env.C_Texture.GetAtlasInfo = function() return nil end
C.slash("/inst diag")
C.slash("/inst diag")
contains(C.printed, "target: elite, boss: false, dragon: MISSING from the game (UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold)",
    "diag: a dragon missing from the game")
C.target = nil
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
eq(Warrior.env.InstinctEclipse, nil, "warrior: no Eclipse icon")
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
eq(size(icon), "48x48", "Clearcasting: as high as both bars")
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

-- 10b. Eclipse (druids): Starfire quicker than usual, compared with Wrath ---------------------------
local E = M.newWorld()
E.player.health, E.player.power[0] = 1000, 1000 -- at rest
E.login()
local eb = E.bars()
local eclipseIcon = E.env.InstinctEclipse
local ccIcon = E.env.InstinctClearcasting
local enames = { [eb.frame] = "bars", [ccIcon] = "Clearcasting" }
check(eclipseIcon.parent == eb.frame, "Eclipse: icon on the bars")
check(not eclipseIcon.shown, "Eclipse: hidden at login")
eq(size(eclipseIcon), "48x48", "Eclipse: as high as both bars")
eq(texture(eclipseIcon, "ARTWORK").texture, "starfire.blp", "Eclipse: Starfire's icon, the spell to cast")
-- The charges and their time left: Blizzard's aura container reads the buff.
local charges = E.env.InstinctEclipseCharges or { slots = {}, points = {} }
check(charges.objectType == "AuraContainer" and charges.template == "CustomAuraContainerTemplate",
    "charges: Blizzard's aura container")
check(charges.parent == eclipseIcon and (charges.points[1] or {})[1] == "ALL", "charges: over the icon, shown with it")
eq(charges.unit, "player", "charges: the player's buff")
local slot = charges.slots.charges or { options = {}, frame = { bound = {}, boundOptions = {}, points = {} } }
eq(slot.filter, "HELPFUL", "charges: a buff")
local includeSpellIDs = (slot.options.candidateFilters or {}).includeSpellIDs or {}
check(includeSpellIDs[408255] and next(includeSpellIDs, next(includeSpellIDs)) == nil, "charges: Eclipse's buff only")
local slotButton = slot.frame
check((slotButton.points[1] or {})[1] == "ALL" and (slotButton.points[1] or {})[2] == eclipseIcon,
    "charges: the buff's icon over Eclipse's")
local chargesCooldown, chargesCount = slotButton.bound.cooldown or {}, slotButton.bound.count or { font = {} }
check(chargesCooldown.reverse, "charges: their time left, emptying")
eq(anchor(chargesCount, "BOTTOMRIGHT", {}), "BOTTOMRIGHT ? BOTTOMRIGHT -2 2", "charges: their number bottom right")
eq(chargesCount.font[2], 16, "charges: their number's size")
check((slotButton.boundOptions.count or {}).formatter ~= nil, "charges: 1 charge shown too (a formatter)")
check(chargesCount.parent and chargesCooldown.level and chargesCount.parent.level > chargesCooldown.level,
    "charges: their number above the cooldown's shade")
near(charges.scale, 48 / 44, "charges: at the icon's size")
E.settings.barHeight:SetValue(24)
near(charges.scale, 56 / 44, "charges: follow the icon's size")
E.settings.barHeight:SetValue(20)
E.advance(0.1)
check(not eclipseIcon.shown, "Eclipse: no charge, Starfire at its usual cast time")
E.advance(30)
eq(alphas(eb), "0 0 0", "Eclipse: bars hidden at rest before")
E.enterCombat()
E.spells[2912].castTime, E.spells[5176].castTime = 3182, 1818 -- 10% of haste
E.advance(0.1)
check(not eclipseIcon.shown, "Nature's Grace: both quicker, no charge")
E.spells[2912].castTime = 3027 -- rank 1, then the haste
E.advance(0.1)
check(eclipseIcon.shown, "Eclipse: a charge with Nature's Grace, Starfire quicker than Wrath")
E.spells[2912].castTime, E.spells[5176].castTime = 3500, 2000
E.advance(0.1)
check(not eclipseIcon.shown, "Eclipse: the charges spent")
E.spells[2912].castTime = 3450
E.advance(0.1)
check(not eclipseIcon.shown, "Eclipse: 50 ms quicker is no charge (rank 1 takes 170 ms off)")
E.spells[2912].castTime = 3330 -- rank 1: 0.17 s off
E.sounds, eclipseIcon.pulse.plays = {}, 0
E.advance(0.1)
check(eclipseIcon.shown, "proc: a charge, Starfire quicker")
eq(anchor(eclipseIcon, "RIGHT", enames), "RIGHT bars LEFT -8 0", "proc: next to the bars when alone")
eq(eclipseIcon.children[1].cooldown, nil, "proc: no countdown, the time left isn't known")
eq(eclipseIcon.pulse.plays, 1, "proc: the icon pulses")
rgb(eb.power.color, 0.7, 0.45, 1, "proc: power bar violet")
eq(table.concat(E.sounds, " "), "12867", "proc: its own sound")
eq(alphas(eb), "1 1 1", "proc: the bars show, even at rest")
E.advance(1)
eq(eclipseIcon.pulse.plays .. " " .. #E.sounds, "1 1", "proc: no new pulse nor sound while charges stay")
-- In cat and bear forms, the mana bar turns violet, never energy nor rage.
E.shift(3)
rgb(eb.power.color, 0.8, 0.65, 0, "cat: energy keeps its color")
rgb(eb.mana.color, 0.7, 0.45, 1, "cat: the mana bar violet")
E.spells[5185].cost = 0
E.advance(0.1)
rgb(eb.power.color, 0.45, 0.85, 1, "cat: Clearcasting still on energy")
rgb(eb.mana.color, 0.7, 0.45, 1, "cat: Eclipse still on the mana bar")
E.spells[5185].cost = 50
E.advance(0.1)
E.shift(1)
rgb(eb.power.color, 1, 0, 0, "bear: rage keeps its color")
rgb(eb.mana.color, 0.7, 0.45, 1, "bear: the mana bar violet")
E.shift(0)
rgb(eb.power.color, 0.7, 0.45, 1, "caster: the power bar violet again")
-- With Clearcasting too: its icon next to the bars, Eclipse's left of it, the latest one's color.
E.spells[5185].cost = 0
E.advance(0.1)
eq(anchor(ccIcon, "RIGHT", enames) .. ", " .. anchor(eclipseIcon, "RIGHT", enames),
    "RIGHT bars LEFT -8 0, RIGHT Clearcasting LEFT -4 0", "two procs: side by side")
rgb(eb.power.color, 0.45, 0.85, 1, "two procs: the latest one's color")
E.spells[5185].cost = 50
E.advance(0.1)
eq(anchor(eclipseIcon, "RIGHT", enames), "RIGHT bars LEFT -8 0", "two procs: Eclipse next to the bars again")
rgb(eb.power.color, 0.7, 0.45, 1, "two procs: Eclipse's color back")
E.spells[2912].castTime = 3500
E.advance(0.1)
check(not eclipseIcon.shown, "Eclipse gone: icon hidden")
rgb(eb.power.color, 0.1, 0.25, 1, "Eclipse gone: mana color back")
rgb(eb.mana.color, 0.1, 0.25, 1, "Eclipse gone: the mana bar's color back too")
-- The usual ratio: the one out of combat, once the charges have run out (talents, ranks).
E.leaveCombat()
E.spells[2912].castTime = 3000 -- a talent: Starfire quicker for good
E.advance(15)
check(eclipseIcon.shown, "usual ratio: unchanged right after combat, charges may be up")
E.advance(2)
check(not eclipseIcon.shown, "usual ratio: the new one, 16 s after combat")
E.slash("/inst diag")
contains(E.printed, "Eclipse: Starfire (2912) 3000 ms, Wrath (5176) 2000 ms, Starfire without a charge 3000 ms, quicker: no",
    "diag: Eclipse's cast times")
contains(E.printed, "Eclipse buff (408255): not seen", "diag: Eclipse's buff not up")
E.slash("/inst diag")
E.buffs = { { name = "Eclipse", spellId = 408255, applications = 2 } }
E.slash("/inst diag")
contains(E.printed, "Eclipse buff (408255): up, 2 charges", "diag: Eclipse's buff read out of combat")
E.slash("/inst diag")
E.buffs = { { name = "Mark of the Wild", spellId = 1126, applications = 0 }, { name = "Éclipse", spellId = 999, applications = 1 } }
E.printed = {}
E.slash("/inst diag")
contains(E.printed, "a buff named Éclipse: 999", "diag: a buff named like Eclipse, to find its ID")
E.slash("/inst diag")
E.buffs = {}
E.enterCombat()
E.printed = {}
E.slash("/inst diag")
contains(E.printed, "Eclipse buff (408255): hidden in combat", "diag: Eclipse's buff hidden in combat")
E.printed = {}
E.spells[2912].castTime = 2500
E.advance(0.1)
contains(E.printed, "Starfire 2500 ms, Wrath 2000 ms", "diag: cast times logged when they change")
contains(E.printed, "Eclipse", "diag: Eclipse logged")
E.spells[2912].castTime = 3000
E.advance(0.1)
contains(E.printed, "Eclipse gone", "diag: its end logged")
E.leaveCombat()
E.slash("/inst diag")
E.slash("/inst test")
check(eclipseIcon.shown and ccIcon.shown, "test: both fake procs")
E.advance(15.1)
check(not eclipseIcon.shown and not ccIcon.shown, "test: gone after 15 s")
clean(E, "Eclipse")
-- A fight opened with Wrath: its charges come before the combat.
local function testEclipseCalibration()
    local EP = M.newWorld()
    EP.login()
    local alert = EP.env.InstinctEclipse
    EP.advance(20)
    EP.spells[2912].castTime = 3000
    EP.advance(0.2)
    check(alert.shown, "Eclipse, opening Wrath: its charges seen before the combat")
    EP.enterCombat()
    EP.advance(1)
    check(alert.shown, "Eclipse, opening Wrath: still seen in combat")
    EP.spells[2912].castTime = 3500
    EP.advance(0.1)
    check(not alert.shown, "Eclipse, opening Wrath: gone with its charges")
    EP.spells[2912].castTime = 3000
    EP.advance(0.1)
    check(alert.shown, "Eclipse, opening Wrath: the next ones seen too")
    EP.advance(20)
    check(alert.shown, "Eclipse: still seen while Wraths renew the charges for long")
    -- The charges outlast the fight, then run out: still the same usual ratio.
    EP.leaveCombat()
    EP.advance(14)
    EP.spells[2912].castTime = 3500
    EP.advance(3)
    EP.enterCombat()
    EP.spells[2912].castTime = 3000
    EP.advance(0.1)
    check(alert.shown, "Eclipse: seen in the next fight")
    clean(EP, "Eclipse, opening Wrath")
    -- Logged in (/reload) with charges up: right as soon as they are gone.
    local ER = M.newWorld({ inCombat = true })
    ER.spells[2912].castTime = 3000
    ER.login()
    ER.advance(1)
    check(not ER.env.InstinctEclipse.shown, "Eclipse, /reload with charges: not seen yet, nothing to compare with")
    ER.spells[2912].castTime = 3500
    ER.advance(0.1)
    ER.spells[2912].castTime = 3000
    ER.advance(0.1)
    check(ER.env.InstinctEclipse.shown, "Eclipse, /reload with charges: the next ones seen, in the same fight")
    clean(ER, "Eclipse, /reload with charges")
    -- Casts slowed by 60%: a charge still shows, and none is seen once they aren't.
    EP.spells[2912].castTime, EP.spells[5176].castTime = 5600, 3200
    EP.advance(0.1)
    check(not alert.shown, "Eclipse, slowed casts: no charge")
    EP.spells[2912].castTime = 5328 -- rank 1
    EP.advance(0.1)
    check(alert.shown, "Eclipse, slowed casts: a charge")
    EP.spells[2912].castTime, EP.spells[5176].castTime = 3500, 2000
    EP.advance(0.1)
    check(not alert.shown, "Eclipse, slowed casts: no charge after them")
end
testEclipseCalibration()
-- For a moment around a loading screen, the player isn't loaded: the game gives
-- no power type (seen in game), and costs and cast times can be wrong.
local function testLoadingScreen()
    local LO = M.newWorld()
    LO.spells[2912].castTime, LO.spells[5176].castTime = 3000, 1500 -- with a talent
    LO.login()
    LO.shift(3)
    LO.advance(20)
    local lb = LO.bars()
    LO.loading = true
    LO.spells[2912].castTime, LO.spells[5176].castTime = 3500, 2000 -- without it: a lower ratio, as with a charge
    LO.spells[5185].cost = 0
    LO.advance(0.5)
    check(not LO.env.InstinctEclipse.shown, "loading screen: no false Eclipse")
    check(not LO.env.InstinctClearcasting.shown, "loading screen: no false Clearcasting")
    LO.fire("UNIT_DISPLAYPOWER", "player")
    LO.fire("UNIT_POWER_FREQUENT", "player", "ENERGY")
    LO.advance(31)
    check(lb.mana.shown and lb.combo.shown, "loading screen: the bars keep the last form")
    rgb(lb.power.color, 0.8, 0.65, 0, "loading screen: energy keeps its color")
    LO.loading = nil
    LO.spells[2912].castTime, LO.spells[5176].castTime, LO.spells[5185].cost = 3000, 1500, 50
    LO.shift(0)
    LO.advance(1)
    check(not lb.mana.shown, "after a loading screen: the form followed again")
    LO.spells[2912].castTime = 2500
    LO.advance(0.1)
    check(LO.env.InstinctEclipse.shown, "after a loading screen: Eclipse seen again")
    clean(LO, "loading screen")
    -- Logged in with the player not loaded yet: the bars follow once it is.
    local LI = M.newWorld()
    LI.loading = true
    LI.login()
    LI.advance(1)
    LI.loading = nil
    LI.shift(3)
    check(LI.bars().mana.shown and LI.bars().combo.shown, "login while loading: the form followed after it")
    clean(LI, "login while loading")
end
testLoadingScreen()
-- Cast times the addon can't read, or a spell not known: no proc.
local EU = M.newWorld()
EU.login()
EU.secretCastTimes = true
EU.spells[2912].castTime = 2500
EU.advance(0.1)
check(not EU.env.InstinctEclipse.shown, "secret cast times: no proc")
clean(EU, "unreadable cast times")
local EN = M.newWorld()
EN.spells[2912].known = false
EN.login()
EN.advance(0.1)
check(not EN.env.InstinctEclipse.shown, "Starfire not known: no proc")
EN.slash("/inst diag")
contains(EN.printed, "Eclipse: Starfire (2912) not known, Wrath (5176) 2000 ms, Starfire without a charge not known",
    "diag: Starfire not known")
clean(EN, "Starfire not known")

-- 11. Barkskin and Innervate on the bars (druids) ---------------------------------------------------------
-- A click on a bar casts its spell: Barkskin on the health bar (the bars' top
-- row), Innervate on the mana's (their bottom row, the mana's in every form).
local B = M.newWorld()
B.login()
local bb = B.bars()
local bnames = { [bb.frame] = "bars" }
local NO_BUTTON = { attributes = {}, regions = {}, points = {}, anchor = function() end, click = function() end, IsVisible = function() return false end }
local onHealth = B.env.InstinctHealthClick or NO_BUTTON
local onMana = B.env.InstinctManaClick or NO_BUTTON
for _, case in ipairs({ { onHealth, 22812, "TOP", "Barkskin" }, { onMana, 29166, "BOTTOM", "Innervate" } }) do
    local button, id, side, name = case[1], case[2], case[3], case[4]
    eq(button.template, "SecureActionButtonTemplate", name .. ": a secure button")
    check(button.parent == B.UIParent, name .. ": not a child of the bars, which stay free in combat")
    eq(anchor(button, side .. "LEFT", bnames), side .. "LEFT bars " .. side .. "LEFT 0 0", name .. ": over its row")
    eq(anchor(button, side .. "RIGHT", bnames), side .. "RIGHT bars " .. side .. "RIGHT 0 0", name .. ": the whole row's width")
    eq(button.height, 20, name .. ": as high as a bar")
    check(button.level and button.level > bb.mana.leftText.parent.level, name .. ": its light over the bars' texts")
    eq(table.concat(button.passThrough or {}, " "), "RightButton", name .. ": right clicks go to the world")
    eq(table.concat((texture(button, "HIGHLIGHT") or {}).color or {}, " "), "1 1 1 0.15", name .. ": lit under the mouse")
    -- Under the mouse, its spell's icon in the middle, over a black border.
    local hovered = {}
    for _, region in ipairs(button.regions) do
        if region.layer == "HIGHLIGHT" and region.subLevel then hovered[region.subLevel] = region end
    end
    local spellIcon, iconBorder = hovered[2] or { points = {} }, hovered[1] or { points = {} }
    eq(spellIcon.texture, B.spells[id].texture, name .. ": its spell's icon under the mouse")
    eq(table.concat(spellIcon.texCoord or {}, " "), "0.08 0.92 0.08 0.92", name .. ": the icon's own border cropped")
    eq((spellIcon.points[1] or {})[1] .. " " .. (iconBorder.points[1] or {})[1], "CENTER CENTER",
        name .. ": the icon in the bar's middle")
    eq(size(spellIcon) .. " " .. size(iconBorder), "20x20 22x22", name .. ": the icon as high as the bar, its border 1 px out")
    eq(table.concat(iconBorder.color or {}, " "), "0 0 0 1", name .. ": the icon's black border")
    -- Right of the icon, under the mouse too: its cooldown's time left, written by the game.
    local timeLeft, binding = button.timeLeft or { font = {}, anchor = function() end }, button.timeLeftBinding or {}
    eq(timeLeft.layer, "HIGHLIGHT", name .. ": its time left under the mouse")
    eq(anchor(timeLeft, "LEFT", { [iconBorder] = "icon" }), "LEFT icon RIGHT 4 0", name .. ": its time left right of the icon")
    eq((timeLeft.font or {})[2], 14, name .. ": its time left in the bars' text size")
    check(binding.fontString == timeLeft and binding.enabled, name .. ": the game writes its time left")
    eq((binding.formatter or {}).kind, "aura durations", name .. ": in the format of the auras' time left")
    eq(tostring(binding.zeroText) .. "|" .. tostring(binding.expiredText), "|", name .. ": nothing once ready")
    eq(tostring(button:GetAttribute("type")) .. " " .. tostring(button:GetAttribute("spell")) .. " "
        .. tostring(button:GetAttribute("unit")), "spell " .. id .. " player", name .. ": casts its spell on oneself")
    eq(table.concat(button.clicks or {}, " "), "LeftButtonDown LeftButtonUp", name .. ": left click, press and release")
    check(button.shown, name .. ": on once known, the bars all show after login")
    -- The game casts on the press with "Cast on key down" (its default), else on the release.
    for _, keyDown in ipairs({ "1", "0" }) do
        B.cvars.ActionButtonUseKeyDown = keyDown
        B.casts = {}
        button:click()
        eq(#B.casts == 1 and table.concat(B.casts[1], " "), id .. " player",
            name .. ": a click casts it once on oneself (key down " .. keyDown .. ")")
    end
    B.cvars.ActionButtonUseKeyDown = "1"
end
-- While its buff is up: its icon in the middle of its bar, blinking. Blizzard's aura container reads the buff.
for _, case in ipairs({ { "InstinctBarkskinActive", 22812, "TOP", onHealth, "Barkskin" },
                        { "InstinctInnervateActive", 29166, "BOTTOM", onMana, "Innervate" } }) do
    local name, id, side, button = case[1], case[2], case[3], case[4]
    local msg = case[5] .. " up"
    local active = B.env[name] or { slots = {}, points = {}, anchor = function() end }
    check(active.objectType == "AuraContainer" and active.template == "CustomAuraContainerTemplate",
        msg .. ": Blizzard's aura container")
    check(active.parent == bb.frame, msg .. ": a child of the bars, not secure: in combat too")
    local activePlace = placeOf(active)
    check(activePlace.parent == bb.frame, msg .. ": its place, on the bars")
    eq(anchor(activePlace, side, bnames), side .. " bars " .. side .. " 0 0", msg .. ": in the middle of its row")
    eq(size(activePlace), "20x20", msg .. ": as high as the bar")
    check(active.level and active.level > bb.mana.leftText.parent.level and active.level < button.level,
        msg .. ": over the bars' texts, under the button's icon (its cooldown, under the mouse)")
    eq(active.unit, "player", msg .. ": the player's buff")
    local activeSlot = active.slots.active or { options = {}, frame = { bound = {}, points = {}, regions = {}, shownAnimations = {} } }
    eq(activeSlot.filter, "HELPFUL", msg .. ": a buff")
    local ids = (activeSlot.options.candidateFilters or {}).includeSpellIDs or {}
    check(ids[id] and next(ids, next(ids)) == nil, msg .. ": its spell's buff only")
    local buffIcon = activeSlot.frame
    check((buffIcon.points[1] or {})[1] == "ALL" and (buffIcon.points[1] or {})[2] == activePlace,
        msg .. ": the buff's icon fills its place, not the container the game sizes")
    local spellIcon = buffIcon.bound.icon or { points = {}, parent = {} }
    local picture = spellIcon.parent
    check(picture.parent == buffIcon and (picture.points[1] or {})[1] == "ALL" and (spellIcon.points[1] or {})[1] == "ALL",
        msg .. ": the game gives the buff's picture, in a frame filling the icon")
    eq(table.concat(spellIcon.texCoord or {}, " "), "0.08 0.92 0.08 0.92", msg .. ": the picture's own border cropped")
    eq(table.concat((texture(picture, "BACKGROUND") or {}).color or {}, " "), "0 0 0 1",
        msg .. ": a thin black border, blinking with the picture")
    local timeLeft = buffIcon.bound.duration or { font = {}, anchor = function() end }
    check(timeLeft.parent == buffIcon and buffIcon.boundOptions.duration == nil,
        msg .. ": the game writes the buff's time left, as on its auras, outside the blinking frame")
    eq(anchor(timeLeft, "RIGHT", { [buffIcon] = "icon" }), "RIGHT icon LEFT -5 0",
        msg .. ": its time left on the left of the icon, past its border (the cooldown's on the right)")
    eq((timeLeft.font or {})[2], 14, msg .. ": its time left at the bars' font size")
    local blink = buffIcon.shownAnimations[1] or { animations = {}, plays = 0, stops = 0 }
    check(blink.parent == picture, msg .. ": the picture blinks, not its time left")
    local fade = blink.animations[1] or {}
    eq(#buffIcon.shownAnimations .. " " .. tostring(blink.looping), "1 BOUNCE", msg .. ": blinks, back and forth")
    eq(("%s %g-%g %gs"):format(tostring(fade.animationType), fade.fromAlpha or -1, fade.toAlpha or -1, fade.duration or -1),
        "Alpha 1-0.3 0.5s", msg .. ": its opacity, down to 30% in 0.5 s")
    check(not buffIcon.shown, msg .. ": hidden without the buff")
    B.setAura(buffIcon, true)
    check(buffIcon.shown and blink.plays == 1, msg .. ": the game shows it and plays its blinking")
    eq(size(active) .. " " .. size(activePlace), "1x1 20x20", msg .. ": the container shrunk by the game, its place kept")
    B.setAura(buffIcon, false)
    check(not buffIcon.shown and blink.stops == 1, msg .. ": gone with the buff, its blinking stopped")
end
B.settings.barHeight:SetValue(24)
eq(size(placeOf(B.env.InstinctBarkskinActive)) .. " " .. size(placeOf(B.env.InstinctInnervateActive)), "24x24 24x24",
    "buff up: the icons follow the bars' height")
B.settings.barHeight:SetValue(20)
B.settings.fontSize:SetValue(15)
eq(B.env.InstinctBarkskinActive.slots.active.frame.bound.duration.font[2] .. " "
    .. B.env.InstinctInnervateActive.slots.active.frame.bound.duration.font[2], "15 15",
    "buff up: the time left follows the font size")
-- The game denies its aura icons to the addon in combat: the font waits for its end.
do
    local text = B.env.InstinctBarkskinActive.slots.active.frame.bound.duration
    local setFont = text.SetFont
    text.SetFont = function(...)
        assert(not B.inCombat, "an aura icon's text in combat")
        return setFont(...)
    end
    B.enterCombat()
    B.settings.fontSize:SetValue(16)
    eq(text.font[2], 15, "buff up: the font size changed in combat waits")
    B.leaveCombat()
    eq(text.font[2], 16, "buff up: the font size changed in combat follows after it")
end
B.settings.fontSize:SetValue(14)
-- On cooldown: under the mouse, the icon grey and the time left right of it.
local barkskinIcon, barkskinTime = onHealth.icon or {}, onHealth.timeLeft or {}
check(not barkskinIcon.desaturated, "Barkskin ready: its icon in color")
eq(barkskinTime.text or "", "", "Barkskin ready: no time left")
B.spells[22812].cooldown = { isActive = true, isOnGCD = false, left = 45 }
B.fire("SPELL_UPDATE_COOLDOWN")
check(barkskinIcon.desaturated, "Barkskin on cooldown: its icon grey")
eq(barkskinTime.text, "45 s", "Barkskin on cooldown: its time left")
eq((onHealth.timeLeftBinding.duration or {}).ignoreGCD, true, "Barkskin's time left: without the global cooldown")
check(not (onMana.icon or {}).desaturated, "Barkskin on cooldown: Innervate's icon still in color")
B.enterCombat()
B.fire("BAG_UPDATE_COOLDOWN")
check(barkskinIcon.desaturated, "Barkskin on cooldown: still grey on another event, in combat")
B.spells[22812].cooldown = { isActive = true, isOnGCD = true, left = 1 }
B.fire("SPELL_UPDATE_COOLDOWN")
check(not barkskinIcon.desaturated, "global cooldown: Barkskin's icon in color")
eq(barkskinTime.text, "", "global cooldown: no time left")
B.leaveCombat()
check(not barkskinIcon.desaturated, "global cooldown as combat ends: still in color")
B.enterCombat()
B.spells[22812].cooldown = { isActive = true, isOnGCD = false, left = 10 }
B.fire("SPELL_UPDATE_COOLDOWN")
B.spells[22812].cooldown = nil
B.hover(onHealth, true)
check(not barkskinIcon.desaturated, "cooldown over without an event: seen under the mouse")
eq(barkskinTime.text, "", "cooldown over: no time left")
B.leaveCombat()
B.settings.fontSize:SetValue(15)
eq((barkskinTime.font or {})[2], 15, "time left: follows the bars' text size")
B.settings.fontSize:SetValue(14)
for name, frame in pairs({ health = bb.health, power = bb.power, mana = bb.mana, target = bb.target }) do
    check(not B.isProtected(frame), "bar clicks: the " .. name .. " bar stays free to change in combat")
end
-- Mana comes back often: nothing to set up again for it.
local fontChanges = barkskinTime.fontChanges
B.setPower(0, 500)
B.setPower(0, 510)
eq(barkskinTime.fontChanges, fontChanges, "bar clicks: not set up again as the mana changes")
-- The rows: 18 px each, 8 px apart, in a 44 px frame: the health bar is the top
-- one, the mana's the bottom one, in caster form as in cat form, in combat too.
eq(size(bb.frame), "260x48", "bar clicks: the frame holds two rows")
eq(anchor(bb.health, "TOP", bnames), "TOP bars TOP 0 0", "Barkskin: the health bar is the top row")
B.enterCombat()
B.shift(3)
local rnames = { [bb.health] = "health", [bb.mana] = "mana" }
eq(anchor(bb.mana, "TOP", rnames), "TOP health BOTTOM 0 -8", "Innervate: the mana bar on its row in cat form, in combat")
eq(anchor(bb.power, "TOP", rnames), "TOP mana BOTTOM 0 -8", "Innervate: energy below, in combat")
B.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
B.setComboPoints(2)
B.leaveCombat()
clean(B, "bar clicks")
-- What a click uses, chosen in the options: a spell or an item.
do
    local BC = M.newWorld()
    BC.spells[9999] = { name = "Internal Spell", known = true, hidden = true }
    BC.spells[5186] = { name = "Healing Touch", known = true, texture = "healing touch.blp" } -- its rank 2
    BC.spells[5185].lowRank = true
    BC.login()
    local onTop, onBottom = BC.env.InstinctHealthClick, BC.env.InstinctManaClick
    local function choices(key)
        local values, labels = {}, {}
        for _, choice in ipairs(BC.settings[key].initializer.options()) do
            values[#values + 1], labels[choice.value] = choice.value, choice.label
        end
        return table.concat(values, " "), labels
    end
    local function used(button)
        BC.casts = {}
        button:click()
        local cast = BC.casts[1] or {}
        return ("%d: %s on %s"):format(#BC.casts, tostring(cast[1]), tostring(cast[2]))
    end
    -- The list.
    local all = "none spell:774 spell:1126 spell:2782 spell:2893 spell:2912 spell:5176 spell:5186 spell:8921 spell:8936 spell:8946 "
        .. "spell:22812 spell:29166 item:11832 item:118 item:6948"
    local values, labels = choices("healthClick")
    eq(values, all, "bar click choices: nothing, the spells known at their highest rank but the passive ones, "
        .. "the items worn then in the bags that have a use, each once")
    eq(choices("manaClick"), all, "bar click choices: the same for the mana bar")
    eq(labels.none, "Nothing", "bar click choices: nothing's name")
    eq(labels["spell:22812"], "|Tbarkskin.blp:16|t Barkskin", "bar click choices: a spell's icon and name")
    eq(labels["item:118"], "|T134829:16|t Minor Healing Potion", "bar click choices: an item's icon and name")
    eq(BC.settings.healthClick.name .. ", " .. BC.settings.manaClick.name, "Health bar, Mana bar", "bar click choices: their bar")
    contains({ BC.settings.healthClick.initializer.tooltip }, "at their highest rank", "bar click choices: described")
    -- Another spell: on oneself, or on the target if it harms.
    BC.settings.healthClick:SetValue("spell:774")
    eq(used(onTop), "1: 774 on player", "bar click: another spell, on oneself, at once")
    eq(used(onBottom), "1: 29166 on player", "bar click: the other bar keeps its spell")
    BC.settings.manaClick:SetValue("spell:2912")
    eq(used(onBottom), "1: 2912 on nil", "bar click: a spell that harms, on the target")
    eq(onBottom.icon.texture, "starfire.blp", "bar click: the icon of the spell chosen")
    -- An item, on oneself.
    BC.settings.manaClick:SetValue("item:118")
    eq(used(onBottom), "1: item:118 on player", "bar click: an item, on oneself")
    eq(onBottom.icon.texture, 134829, "bar click: the item's icon")
    check(not onBottom.icon.desaturated, "bar click: the item ready, in color")
    eq(onBottom.timeLeft.text, "", "bar click: the item ready, no time left")
    BC.enterCombat()
    eq(used(onBottom), "1: item:118 on player", "bar click: the item in combat too")
    BC.items[118].count, BC.items[118].cooldown = 4, { BC.env.GetTime(), 120 }
    BC.fire("BAG_UPDATE_COOLDOWN")
    check(onBottom.icon.desaturated, "bar click: the item on cooldown, grey")
    eq(onBottom.timeLeft.text, "120 s", "bar click: the item's time left")
    BC.advance(50)
    BC.hover(onBottom, true)
    eq(onBottom.timeLeft.text, "70 s", "bar click: the item's time left, later")
    BC.items[118].count, BC.items[118].cooldown = 0, nil
    BC.hover(onBottom, true)
    check(onBottom.icon.desaturated, "bar click: grey without any such item left")
    BC.leaveCombat()
    check(onBottom.shown, "bar click: still on without any such item left")
    BC.items[118].count = 5
    BC.hover(onBottom, true)
    check(not onBottom.icon.desaturated, "bar click: back in color with new ones")
    -- Back to a spell on cooldown: its own state, not the item's.
    BC.spells[29166].cooldown = { isActive = true, isOnGCD = false, left = 300 }
    BC.settings.manaClick:SetValue("spell:29166")
    check(onBottom.icon.desaturated, "bar click: a spell chosen while on cooldown, grey at once")
    eq(onBottom.timeLeft.text, "300 s", "bar click: a spell chosen while on cooldown, its time left")
    -- Nothing: the clicks go through this bar only.
    BC.settings.healthClick:SetValue("none")
    check(not onTop.shown and onBottom.shown, "bar click: nothing chosen, off for this bar only")
    BC.enterCombat()
    check(not onTop.shown, "bar click: nothing chosen, still off in combat")
    -- Chosen in combat, the options still open: once it ends.
    BC.settings.healthClick:SetValue("item:6948")
    check(not onTop.shown, "bar click: chosen in combat, waits")
    BC.leaveCombat()
    eq(used(onTop), "1: item:6948 on player", "bar click: chosen in combat, used after it")
    -- An item no longer there, a spell not known: still in the list, by their value without a name.
    BC.settings.healthClick:SetValue("item:3385")
    values, labels = choices("healthClick")
    eq(values, all .. " item:3385", "bar click choices: the one chosen, even without any left")
    eq(labels["item:3385"], "|T134853:16|t Lesser Mana Potion", "bar click choices: named without any left")
    BC.items[3385].name = nil
    eq(select(2, choices("healthClick"))["item:3385"], "|T134853:16|t item:3385", "bar click choices: an item not loaded yet")
    BC.settings.healthClick:SetValue("spell:21849")
    check(not onTop.shown, "bar click: a spell not known, off")
    eq((choices("healthClick")), all .. " spell:21849", "bar click choices: the one chosen, not known yet")
    BC.printed = {}
    BC.slash("/inst diag")
    contains(BC.printed, "click on the health bar: Gift of the Wild (spell:21849), NOT KNOWN", "diag: a click's spell not known")
    BC.slash("/inst diag")
    -- A new rank: it takes the place of the one chosen.
    BC.settings.healthClick:SetValue("spell:5186")
    BC.spells[5186].lowRank = true
    BC.spells[5187] = { name = "Healing Touch", known = true }
    BC.fire("SPELLS_CHANGED")
    eq(used(onTop), "1: 5187 on player", "bar click: a new rank learned, cast at once")
    eq(BC.env.InstinctDB.healthClick, "spell:5187", "bar click: the new rank, the one the options list")
    -- The druid's icons and border don't depend on it.
    check(BC.env.InstinctBarkskinActive.slots.active and BC.env.InstinctInnervateActive.slots.active,
        "bar click: Barkskin's and Innervate's buff icons stay")
    clean(BC, "bar click choices")
    local after = BC.reload()
    after.spells[5187] = { name = "Healing Touch", known = true }
    after.spells[5185].lowRank = true
    after.login()
    eq(after.env.InstinctHealthClick:GetAttribute("spell"), 5187, "bar click: kept after a reload")
    clean(after, "bar click choices, reloaded")
    -- Another class: its power bar.
    local WC = M.newWorld({ class = "WARRIOR" })
    WC.player.powerType = 1
    WC.login()
    eq(WC.settings.healthClick.default .. " " .. WC.settings.manaClick.default, "none none", "warrior: nothing by default")
    eq(WC.settings.manaClick.name, "Power bar", "warrior: the click on the power bar")
    WC.settings.manaClick:SetValue("item:118")
    WC.casts = {}
    WC.env.InstinctManaClick:click()
    eq(tostring((WC.casts[1] or {})[1]), "item:118", "warrior: an item on the power bar")
    check(not WC.env.InstinctHealthClick.shown, "warrior: still nothing on the health bar")
    clean(WC, "warrior's bar clicks")
    -- 1.0.0's option, on or off for both.
    for _, case in ipairs({ { false, "none none" }, { true, "spell:22812 spell:29166" } }) do
        local OC = M.newWorld({ db = { spellClicks = case[1] } })
        OC.login()
        local saved = OC.env.InstinctDB
        eq(saved.healthClick .. " " .. saved.manaClick, case[2], "1.0.0's clicks, " .. tostring(case[1]) .. ": kept")
        eq(saved.spellClicks, nil, "1.0.0's clicks: the old setting gone")
    end
end
-- Innervate ready and mana under 15%: a golden border around the mana's row.
local RB = M.newWorld()
RB.login()
local rb = RB.bars()
local ready = RB.env.InstinctInnervateReady or { regions = {}, points = {}, anchor = function() end }
check(ready.parent == rb.frame, "ready border: on the bars, not secure")
eq(anchor(ready, "BOTTOMLEFT", { [rb.frame] = "bars" }), "BOTTOMLEFT bars BOTTOMLEFT -3 -3",
    "ready border: around the bottom row, outside its black border")
eq(anchor(ready, "BOTTOMRIGHT", { [rb.frame] = "bars" }), "BOTTOMRIGHT bars BOTTOMRIGHT 3 -3",
    "ready border: the whole row's width")
eq(ready.height, 26, "ready border: the row and its two edges")
eq(outlineEdges(ready), "OVERLAY 1 0.82 0 1 side, OVERLAY 1 0.82 0 1 side, "
    .. "OVERLAY 1 0.82 0 1 top or bottom, OVERLAY 1 0.82 0 1 top or bottom", "ready border: four golden edges, 2 px")
check(ready.shown, "ready border: Innervate ready")
near(ready.alpha, 0, "ready border: invisible at 60% mana")
RB.setPower(0, 100)
near(ready.alpha, 1, "ready border: shown at 10% mana")
RB.setPower(0, 150)
near(ready.alpha, 0, "ready border: invisible at 15% mana")
RB.setPower(0, 149)
near(ready.alpha, 1, "ready border: shown under 15% mana")
RB.player.powerMax[0] = 500
RB.fire("UNIT_MAXPOWER", "player", "MANA")
near(ready.alpha, 0, "ready border: max mana follows")
RB.enterCombat()
RB.shift(3)
RB.setPower(0, 40)
near(ready.alpha, 1, "ready border: follows the mana in combat, in cat form")
RB.setPower(3, 20)
near(ready.alpha, 1, "ready border: energy changes nothing")
-- The game tells whether it is the global cooldown only during SPELL_UPDATE_COOLDOWN.
RB.spells[29166].cooldown = { isActive = true, isOnGCD = true }
RB.fire("SPELL_UPDATE_COOLDOWN")
check(ready.shown, "ready border: not hidden by the global cooldown alone")
RB.setPower(0, 35)
check(ready.shown, "ready border: still shown when mana changes during the global cooldown")
RB.spells[29166].cooldown = { isActive = true, isOnGCD = false }
RB.fire("SPELL_UPDATE_COOLDOWN")
check(not ready.shown, "ready border: hidden while Innervate is on cooldown, in combat too")
RB.setPower(0, 30)
check(not ready.shown, "ready border: still hidden when mana changes during Innervate's cooldown")
RB.spells[29166].cooldown = nil
RB.setPower(0, 25)
check(ready.shown, "ready border: back once Innervate is ready, seen on a change of mana")
RB.spells[29166].cooldown = { isActive = true, isOnGCD = false }
RB.fire("SPELL_UPDATE_COOLDOWN")
RB.spells[29166].cooldown = nil
RB.fire("SPELL_UPDATE_COOLDOWN")
check(ready.shown, "ready border: back once Innervate is ready, seen on SPELL_UPDATE_COOLDOWN")
-- The options stay open as a fight starts, but the game forbids sizing the bars
-- in combat: a change waits for its end.
RB.settings.barHeight:SetValue(24)
eq(ready.height .. " " .. rb.health.height .. " " .. rb.frame.height, "26 20 48", "options in combat: the bars keep their size")
RB.leaveCombat()
eq(ready.height .. " " .. rb.health.height .. " " .. rb.frame.height, "30 24 56",
    "options in combat: the bars, their frame and Innervate's border follow after it")
clean(RB, "ready border")
-- On while the bars all show and stay in place.
local MB = M.newWorld()
MB.login()
local function bothShown()
    return MB.env.InstinctHealthClick.shown and MB.env.InstinctManaClick.shown
end
local function noneShown()
    return not MB.env.InstinctHealthClick.shown and not MB.env.InstinctManaClick.shown
end
MB.shift(3)
check(bothShown(), "bar clicks: on in cat form")
MB.slash("/inst unlock")
check(noneShown(), "bar clicks: off while the bars can be dragged")
MB.slash("/inst lock")
check(bothShown(), "bar clicks: on again once locked")
MB.advance(30)
check(noneShown(), "bar clicks: off while the bars hide at rest")
MB.casts = {}
MB.env.InstinctHealthClick:click()
MB.env.InstinctManaClick:click()
eq(#MB.casts, 0, "bar clicks: nothing cast where the bars are hidden")
MB.enterCombat()
check(bothShown(), "bar clicks: on in combat")
MB.leaveCombat()
check(bothShown(), "bar clicks: on after combat, while the bars show")
MB.advance(30)
check(noneShown(), "bar clicks: off at rest again")
MB.settings.hideWhenIdle:SetValue(false)
check(bothShown(), "bar clicks: on when the bars never hide")
MB.settings.hideWhenIdle:SetValue(true)
check(noneShown(), "bar clicks: off when they hide again")
clean(MB, "bar clicks on and off")
-- A spell learned later: its bar casts it then; in combat, once combat ends.
local LS = M.newWorld()
LS.spells[22812].known, LS.spells[29166].known = false, false
LS.login()
check(not LS.env.InstinctManaClick.shown and not LS.env.InstinctHealthClick.shown,
    "not known: no click on the bars")
check(not LS.env.InstinctInnervateReady.shown, "not known: no ready border")
LS.spells[29166].known = true
LS.fire("SPELLS_CHANGED")
check(LS.env.InstinctManaClick.shown, "learned: the mana bar casts it")
check(LS.env.InstinctInnervateReady.shown, "learned: its ready border")
check(not LS.env.InstinctHealthClick.shown, "learned: only the learned spell's bar")
LS.enterCombat()
LS.spells[22812].known = true
LS.fire("SPELLS_CHANGED")
check(not LS.env.InstinctHealthClick.shown, "learned in combat: not yet")
LS.leaveCombat()
check(LS.env.InstinctHealthClick.shown, "learned in combat: the health bar casts it when combat ends")
LS.enterCombat()
LS.settings.barHeight:SetValue(22)
eq(LS.env.InstinctHealthClick.height, 20, "height changed in combat: buttons wait")
LS.leaveCombat()
eq(LS.env.InstinctHealthClick.height .. " " .. LS.env.InstinctManaClick.height, "22 22",
    "height changed in combat: buttons follow after it")
local lsIcon = LS.env.InstinctManaClick.icon or { width = 0, height = 0 }
eq(size(lsIcon), "22x22", "height changed in combat: the spell's icon follows after it")
clean(LS, "spells learned")
-- Logged in (or /reload) in combat: the buttons come at the end of combat.
local IC = M.newWorld({ inCombat = true })
IC.login()
eq(IC.env.InstinctHealthClick, nil, "logged in in combat: no button yet")
check(IC.env.InstinctInnervateReady and IC.env.InstinctInnervateReady.shown, "logged in in combat: the ready border at once")
eq(IC.env.InstinctTargetOfTarget, nil, "logged in in combat: no click on the target's target yet")
local icTimeLeft = ((IC.env.InstinctBarkskinActive or { slots = {} }).slots.active or { frame = { bound = {} } }).frame.bound.duration
eq(((icTimeLeft or {}).font or {})[2], 14, "logged in in combat: the buff's time left has its font at once")
eq(IC.cvars.nameplateShowSelf, "1", "logged in in combat: Blizzard's option left alone")
check(IC.bars().health.shown, "logged in in combat: bars shown")
IC.leaveCombat()
check(IC.env.InstinctManaClick and IC.env.InstinctManaClick.shown
    and IC.env.InstinctHealthClick and IC.env.InstinctHealthClick.shown,
    "logged in in combat: the bar clicks after combat")
check(IC.env.InstinctTargetOfTarget and IC.env.InstinctTargetOfTarget.unitWatch,
    "logged in in combat: the click on the target's target after combat")
check(IC.env.InstinctTargetMenu and IC.env.InstinctTargetMenu.unitWatch, "logged in in combat: the target's menu after combat")
clean(IC, "logged in in combat")

-- 12. French client ---------------------------------------------------------------------------------------
local F = M.newWorld({ locale = "frFR" })
F.login()
contains(F.printed, "|cffff7d0aInstinct|r : les barres d'Instinct remplacent celles de Blizzard : "
    .. "« Personal Resource Display » a été désactivé (Options > Combat).", "frFR: login message")
eq(F.settings.width.name, "Largeur des barres", "frFR: options")
eq(F.category.initializers[1].text, "Barres", "frFR: options' sections")
eq(F.settings.onlyMyDebuffs.name, "N'afficher que mes altérations", "frFR: debuffs' option")
eq(F.settings.powerOpacity.name, "Barre d'énergie ou de rage", "frFR: a bar's opacity")
eq(F.settings.onlyMyDebuffs.initializer.tooltip, "Masque sur la cible les altérations que vous n'avez pas posées. "
    .. "Ses améliorations restent toutes affichées.", "frFR: debuffs' option's description")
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
eq(nfSize, 14, "font: its size from the options")
clean(NF, "font not seen yet")

-- 14. The target's debuffs and buffs: the others' right of its bar, the player's under it -----------------
-- The game fills the icons itself (Blizzard's aura container): the tests check
-- what the addon sets up, not the auras.
local A = M.newWorld()
A.login()
local ab = A.bars()
local auras = A.env.InstinctTargetAuras
check(auras ~= nil and auras.objectType == "AuraContainer", "auras: Blizzard's aura container")
eq(auras.template, "CustomAuraContainerTemplate", "auras: the template made for addons")
check(auras.parent == ab.target, "auras: on the target's bar, hidden with it")
eq(auras:GetUnit(), "target", "auras: the target's")
eq(#auras.groups, 2, "auras: two groups")
-- A group, or an empty one if it is missing: the checks below fail instead of stopping the tests.
local function auraGroup(i)
    return auras.groups[i] or { key = "?", filter = "?", options = { layout = {} }, frames = {} }
end
eq(auraGroup(1).key .. " " .. auraGroup(1).filter, "debuffs HARMFUL|!PLAYER", "auras: debuffs first, but the player's")
eq(auraGroup(2).key .. " " .. auraGroup(2).filter, "buffs HELPFUL|!PLAYER", "auras: then buffs, but the player's")
for _, group in ipairs(auras.groups) do
    eq(group.options.sortMethod, nil, "auras: the game's order, for the " .. group.key)
end
-- Their places in the grid: 24 px icons, 4 px apart, 15 px between the lines.
local function auraPlaces(debuffs, buffs)
    local places = A.auraPlaces(auras, { debuffs = debuffs, buffs = buffs })
    return tostring(places.debuffs) .. " | " .. tostring(places.buffs)
end
local function auraLine(y) return ("0,%d 28,%d 56,%d 84,%d 112,%d 140,%d 168,%d"):format(y, y, y, y, y, y, y) end
eq(auraPlaces(2, 0), "0,0 28,0 | ", "auras: from the bar to the right")
eq(auraPlaces(0, 1), " | 0,0", "auras: the buffs alone on the first line")
eq(auraPlaces(2, 1), "0,0 28,0 | 0,44", "auras: the buffs on their own line, 20 px under the debuffs")
eq(auraPlaces(8, 8), auraLine(0) .. " 0,39 | " .. auraLine(83) .. " 0,122", "auras: 7 in a line, then a new one")
eq(auraPlaces(40, 40), auraLine(0) .. " " .. auraLine(39) .. " " .. auraLine(78) .. " | " .. auraLine(122) .. " "
    .. auraLine(161), "auras: 7 x 5 at most, 3 lines of debuffs and 2 of buffs")
eq((auras:anchor("BOTTOMLEFT") or {})[2], ab.target, "auras: on the target's bar")
eq((auras:anchor("BOTTOMLEFT") or {})[3], "BOTTOMRIGHT", "auras: right of it")
near((auras:anchor("BOTTOMLEFT") or {})[4], 8 * 24 / 26, "auras: 8 px from it, in their scale")
eq(auras:GetScale(), 26 / 24, "auras: as high as the target's bar")
-- Each icon: the parts the game fills.
local auraIcon = auraGroup(1).frames[1] or { width = 0, height = 0, bound = {}, boundOptions = {}, regions = {} }
eq(size(auraIcon), "24x24", "aura icon: size before scaling")
local bound = auraIcon.bound
local auraTexture, auraCooldown, count = bound.icon or {}, bound.cooldown or {}, bound.count
local dispel = auraIcon.boundOptions.dispel or {}
eq(auraTexture.layer, "ARTWORK", "aura icon: its icon")
eq(table.concat(auraTexture.texCoord or {}, " "), "0.08 0.92 0.08 0.92", "aura icon: its own border cropped")
check(auraCooldown.reverse, "aura icon: time left, emptying")
eq(auraCooldown.template, "CooldownFrameTemplate", "aura icon: the game's countdown")
check(auraCooldown.hideNumbers, "aura icon: without the countdown's numbers, too big for it")
check(count ~= nil, "aura icon: stacks")
local countFile, countSize = (count and count.font or {})[1], (count and count.font or {})[2]
eq(countFile, "Interface\\AddOns\\Instinct\\Fonts\\LiberationSans-Bold.ttf", "aura icon: stacks in the bars' font")
eq(countSize, 11, "aura icon: stacks' size")
check(count and auraCooldown.level and count.parent.level > auraCooldown.level, "aura icon: stacks above the cooldown's shade")
local duration = bound.duration or { font = {}, anchor = function() end }
eq(anchor(duration, "TOP", { [auraIcon] = "icon" }), "TOP icon BOTTOM 0 -1", "aura icon: time left under it")
eq(duration.font[1], countFile, "aura icon: time left in the bars' font")
eq(duration.font[2], 10, "aura icon: time left's size")
-- In the game's format, its color by the seconds left: white, yellow under 10 s, red under 5 s.
local durationOptions = auraIcon.boundOptions.duration or {}
local textColor = durationOptions.textColor or { curve = { value = function() return {} end } }
check(durationOptions.textFormat == nil and durationOptions.textFormatter == nil and durationOptions.binding == nil,
    "aura icon: time left in the game's format")
eq(textColor.property, A.env.Enum.DurationTextBindingProperty.RemainingDuration, "aura icon: color by the seconds left")
eq(textColor.curve.curveType, A.env.Enum.LuaCurveType.Step, "aura icon: one color per band, not blended")
for _, case in ipairs({ { 0, "1 0.2 0.2", "red" }, { 4.9, "1 0.2 0.2", "red" }, { 5, "1 0.82 0", "yellow" },
                        { 9.9, "1 0.82 0", "yellow" }, { 10, "1 1 1", "white" }, { 3600, "1 1 1", "white" } }) do
    local color = textColor.curve:value(case[1])
    eq(("%g %g %g"):format(color.r or -1, color.g or -1, color.b or -1), case[2],
        "aura icon: time left " .. case[3] .. " at " .. case[1] .. " s")
end
check(duration.parent and auraCooldown.level and duration.parent.level > auraCooldown.level,
    "aura icon: time left above the cooldown's shade")
eq(dispel.style, A.env.Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
    "aura icon: the dispel type colors the border")
check(dispel.showWithoutDispelType, "aura icon: debuffs without a dispel type too")
eq(borderEdges(auraIcon, -8), thinBorder("0 0 0 1"), "aura icon: black border under it")
eq(borderEdges(auraIcon, -7), thinBorder("1 1 1 1"), "aura icon: the dispel type's border over it, white for the game to color")
eq(#(auraIcon.dispelTextures or {}), 4, "aura icon: the game colors its four edges")
for _, group in ipairs(auras.groups) do
    for i, frame in ipairs(group.frames) do
        check(frame.bound.icon and frame.bound.cooldown and frame.bound.count and frame.bound.dispel
            and frame.bound.duration,
            "aura icon: " .. group.key .. " " .. i .. " set up")
    end
end
-- More than 10 debuffs: the game creates other icons, in combat too.
A.enterCombat()
A.createAuraBatch(auras, auraGroup(1))
check(#auraGroup(1).frames == 20 and auraGroup(1).frames[20].bound.duration ~= nil, "auras: more icons set up in combat")
A.leaveCombat()
-- A new target: the container shows its auras when told.
local refreshes = auras.refreshes
A.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
eq(auras.refreshes, refreshes + 1, "auras: refreshed for a new target")
A.setTarget({ health = 500, healthMax = 1000, reaction = 5 })
eq(auras.refreshes, refreshes + 2, "auras: refreshed for each target")
-- They follow the height of the target's bar.
A.settings.barHeight:SetValue(24)
eq(auras:GetScale(), 30 / 24, "auras: scaled with the target's bar")
near((auras:anchor("BOTTOMLEFT") or {})[4], 8 * 24 / 30, "auras: still 8 px from the bar, in their scale")
-- Only the player's debuffs, in the options: the others' buffs still show.
A.settings.onlyMyDebuffs:SetValue(true)
eq(auraPlaces(2, 1), " | 0,0", "only my debuffs: not the others' any more, their buffs in their place")
A.enterCombat()
A.settings.onlyMyDebuffs:SetValue(false)
eq(auraPlaces(2, 1), "0,0 28,0 | 0,44", "only my debuffs: off again, in combat too")
A.leaveCombat()
A.settings.onlyMyDebuffs:SetValue(true)
clean(A, "target auras")
local A2 = A.reload()
A2.login()
check(A2.env.InstinctTargetAuras.groups[1].disabled, "only my debuffs: kept after a reload")
clean(A2, "target auras reloaded")
-- The player's own, under the bar: debuffs then buffs on a line, centered (the
-- game sizes the container to its icons), as wide as the bar at most.
do -- out of the main function's 200 locals
local function testOwnAuras()
    local OW = M.newWorld()
    OW.login()
    local bar, own = OW.bars().target, OW.env.InstinctTargetOwnAuras
    eq(own.objectType .. " " .. own.template .. " " .. own:GetUnit(), "AuraContainer CustomAuraContainerTemplate target",
        "own auras: Blizzard's aura container, on the target")
    check(own.parent == bar, "own auras: on the target's bar, hidden with it")
    local groups = {}
    for i, group in ipairs(own.groups) do groups[i] = group.filter end
    eq(table.concat(groups, ", "), "HARMFUL|PLAYER, HELPFUL|PLAYER", "own auras: the player's debuffs, then their buffs")
    local function place()
        return ("%d %s, scale %g"):format(#own.points, anchor(own, "TOP", { [bar] = "bar" }), own:GetScale())
    end
    eq(place(), ("1 TOP bar BOTTOM 0 %g, scale %g"):format(-4 * 24 / 26, 26 / 24), "own auras: centered 4 px under the bar, as high as it")
    local function places(debuffs, buffs)
        local list = OW.auraPlaces(own, { HARMFUL = debuffs, HELPFUL = buffs })
        return list.HARMFUL .. " | " .. list.HELPFUL
    end
    eq(places(2, 1), "0,0 28,0 | 56,0", "own auras: all on a line")
    eq(places(14, 0):match("%S+ %S+ |"), "336,0 0,39 |", "own auras: 13 in a line as wide as the bar, then a new one")
    OW.settings.width:SetValue(120)
    OW.settings.targetWidth:SetValue(100)
    OW.settings.barHeight:SetValue(24)
    eq(places(5, 0), "0,0 28,0 56,0 0,39 28,39 | ", "own auras: 3 in a line with a narrow bar, clear of the target's target")
    eq(place(), ("1 TOP bar BOTTOM 0 %g, scale %g"):format(-4 * 24 / 30, 30 / 24), "own auras: with the bar's height")
    for _, group in ipairs(own.groups) do
        local first = group.frames[1]
        check(first.bound.icon and first.bound.cooldown and first.bound.count and first.bound.dispel and first.bound.duration,
            "own auras: icons like the others', " .. group.key)
    end
    local before = own.refreshes
    OW.setTarget({ health = 1000, healthMax = 1000, reaction = 2 })
    eq(own.refreshes, before + 1, "own auras: refreshed for a new target")
    OW.settings.onlyMyDebuffs:SetValue(true)
    eq(places(1, 1), "0,0 | 28,0", "own auras: the option hides the others' only")
    OW.settings.aurasUp:SetValue(false)
    eq(own.points[1][1], "TOP", "own auras: under the bar too when the others' lines go down")
    clean(OW, "own auras")
end
testOwnAuras()
end
-- Up from the bar, its target under it; or down, its target above it.
local function testAurasUp()
    local U = M.newWorld()
    U.login()
    U.setTarget({ health = 500, healthMax = 1000, reaction = 2, target = { name = "Tank" } })
    local bar, lines, its, click = U.bars().target, U.env.InstinctTargetAuras, U.bars().targetOfTarget, U.env.InstinctTargetOfTarget
    local frameNames = { [bar] = "bar", [click.points[1][2]] = "bar" }
    local direction = U.env.AnchorUtil.FlowDirection
    local function places()
        local list = {}
        for _, frame in ipairs({ lines, its, click }) do
            local point = frame.points[1]
            list[#list + 1] = #frame.points .. " " .. anchor(frame, point[1], frameNames)
        end
        return table.concat(list, ", ")
    end
    local function flow()
        return lines.flowAnchor .. (lines.flowX == direction.Right and " right" or " left")
            .. (lines.flowY == direction.Up and " up" or " down")
    end
    local gap = ("%g"):format(8 * 24 / 26)
    local DOWN = ("1 TOPLEFT bar TOPRIGHT %s 0, 1 BOTTOMLEFT bar TOPRIGHT 8 5, 1 BOTTOMLEFT bar TOPRIGHT 8 5"):format(gap)
    local UP = ("1 BOTTOMLEFT bar BOTTOMRIGHT %s 0, 1 TOPLEFT bar BOTTOMRIGHT 8 -16.25, 1 TOPLEFT bar BOTTOMRIGHT 8 -16.25"):format(gap)
    eq(flow() .. ": " .. places(), "BOTTOMLEFT right up: " .. UP, "auras: up by default, from the bar's line, the "
        .. "target's target and its click under it, clear of the time left (15 px, scaled)")
    eq(U.settings.aurasUp.name, "Debuffs and buffs upwards", "auras up: the option")
    U.settings.aurasUp:SetValue(false)
    eq(flow() .. ": " .. places(), "TOPLEFT right down: " .. DOWN, "auras down: the target's target and its click above it")
    U.settings.aurasUp:SetValue(true)
    eq(flow() .. ": " .. places(), "BOTTOMLEFT right up: " .. UP, "auras up: again")
    U.settings.barHeight:SetValue(26)
    eq(its.points[1][5] .. " " .. click.points[1][5], "-20 -20", "auras up: still clear of it with a higher bar")
    U.settings.barHeight:SetValue(20)
    -- In combat: all together, at its end.
    U.enterCombat()
    U.settings.aurasUp:SetValue(false)
    eq(flow() .. ": " .. places(), "BOTTOMLEFT right up: " .. UP, "auras up: turned off in combat, nothing moves yet")
    U.leaveCombat()
    eq(flow() .. ": " .. places(), "TOPLEFT right down: " .. DOWN, "auras up: turned off, at the end of combat")
    clean(U, "auras up")
    local U2 = U.reload()
    U2.login()
    eq(U2.env.InstinctTargetAuras.flowAnchor .. " " .. U2.bars().targetOfTarget.points[1][1], "TOPLEFT BOTTOMLEFT",
        "auras down: kept after a reload")
    clean(U2, "auras down, reloaded")
    eq(F.settings.aurasUp.name, "Altérations et améliorations vers le haut", "auras up: the option in French")
end
testAurasUp()
-- The bar's default place: the highest line of the others' at the top of the screen.
do
    local TP = M.newWorld({ screenHeight = 1200 })
    TP.login()
    local bar, grid = TP.bars().target, TP.env.InstinctTargetAuras
    local click = TP.env.InstinctTargetOfTarget.points[1][2]
    local function overTheTop() -- how far the highest line's border goes, with every line
        local highest = TP.auraPlaces(grid, { debuffs = 40, buffs = 40 }).buffs:match(",(%d+)$")
        return (highest + 24 + 1) * grid:GetScale() + bar.points[1][5]
    end
    local function place() return anchor(bar, "BOTTOM", { [TP.UIParent] = "UIParent" }) end
    near(overTheTop(), 0, "target's place: its auras' highest line at the top of the screen")
    eq(place(), "BOTTOM UIParent TOP 0 -201.5", "target's place: whatever the screen's height")
    TP.settings.barHeight:SetValue(24)
    near(overTheTop(), 0, "target's place: with another height too")
    eq(place() .. ", " .. click.points[1][5], "BOTTOM UIParent TOP 0 -232.5, -232.5", "target's place: moved at once, its clicks too")
    TP.slash("/inst unlock")
    TP.drag(bar, "TOPLEFT", 40, -30)
    TP.slash("/inst lock")
    TP.settings.barHeight:SetValue(20)
    eq(bar.points[1][5] .. " " .. #bar.points, "-30 1", "target's place: stays where it was dragged")
    clean(TP, "target's place")
end
-- For every class.
check(Warrior.env.InstinctTargetAuras ~= nil, "auras: for every class")

-- 15. Battle Shout (warriors) ------------------------------------------------------------------------------
local BATTLE_SHOUT_RANKS = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 }
local G = M.newWorld({ class = "WARRIOR" })
G.player.powerType = 1
G.spells[6673] = { name = "Battle Shout", known = true } -- each rank learned stays known
G.spells[6192] = { name = "Battle Shout", known = true }
G.login()
clean(G, "Battle Shout")
local gb = G.bars()
local shout = G.env.InstinctBattleShout or { slots = {}, points = {}, anchor = function() end }
check(shout.objectType == "AuraContainer" and shout.template == "CustomAuraContainerTemplate",
    "Battle Shout: Blizzard's aura container")
check(shout.parent == gb.frame, "Battle Shout: a child of the bars")
local shoutPlace = placeOf(shout)
check(shoutPlace.parent == gb.frame, "Battle Shout: its place, on the bars")
eq(anchor(shoutPlace, "RIGHT", { [gb.frame] = "bars" }), "RIGHT bars LEFT -8 0", "Battle Shout: left of the bars, as the procs")
eq(size(shoutPlace), "48x48", "Battle Shout: as high as the bars")
eq(shout.unit, "player", "Battle Shout: the warrior's buff")
local shoutSlot = shout.slots.buff or { options = {}, frame = { bound = {}, points = {}, regions = {} } }
eq(shoutSlot.filter, "HELPFUL", "Battle Shout: a buff")
local shoutIds = (shoutSlot.options.candidateFilters or {}).includeSpellIDs or {}
local idCount = 0
for _ in pairs(shoutIds) do idCount = idCount + 1 end
local allRanks = idCount == #BATTLE_SHOUT_RANKS
for _, id in ipairs(BATTLE_SHOUT_RANKS) do allRanks = allRanks and shoutIds[id] == true end
check(allRanks, "Battle Shout: its 7 ranks, and nothing else")
local shoutButton = shoutSlot.frame
check((shoutButton.points[1] or {})[1] == "ALL" and (shoutButton.points[1] or {})[2] == shoutPlace,
    "Battle Shout: the icon fills its place, not the container the game sizes")
eq(table.concat((texture(shoutButton, "BACKGROUND") or {}).color or {}, " "), "0 0 0 1", "Battle Shout: a thin black border")
local shoutPicture = shoutButton.bound.icon or {}
check(shoutPicture.parent == shoutButton and (shoutPicture.points or {})[1] ~= nil, "Battle Shout: the game gives its picture")
eq(table.concat(shoutPicture.texCoord or {}, " "), "0.08 0.92 0.08 0.92", "Battle Shout: the picture's own border cropped")
local shoutCooldown = shoutButton.bound.cooldown or {}
check(shoutCooldown.reverse == true and shoutCooldown.hideNumbers == false,
    "Battle Shout: its time left, counted down by the game, as on the procs' icons")
check(not shoutButton.shown, "Battle Shout: hidden without the buff")
G.setAura(shoutButton, true)
check(shoutButton.shown, "Battle Shout: shown by the game while it is up")
eq(size(shout) .. " " .. size(shoutPlace), "1x1 48x48", "Battle Shout: the container shrunk by the game, its place kept")
G.settings.barHeight:SetValue(24)
eq(size(shoutPlace), "56x56", "Battle Shout: follows the bars' height")
G.settings.barHeight:SetValue(20)
-- At rest, it hides with the health bar.
G.setHealth(1000)
G.advance(30)
eq(gb.health.alpha .. " " .. gb.power.alpha .. " " .. shout.alpha, "0 0 0",
    "Battle Shout: hidden at rest with the bars (full health, no rage)")
G.setHealth(900)
eq(gb.health.alpha .. " " .. shout.alpha, "1 1", "Battle Shout: shown with the health bar")
G.enterCombat()
eq(shout.alpha, 1, "Battle Shout: shown in combat")
G.leaveCombat()
-- The options: a warrior's section, the icon on or off.
eq(G.settings.battleShout and G.settings.battleShout.name, "Battle Shout's icon", "Battle Shout: its option")
eq(G.settings.battleShout and G.settings.battleShout.initializer.tooltip,
    "While Battle Shout is up on you, its icon shows left of the bars, with its time left.", "Battle Shout: its description")
local warriorLayout = {}
for _, initializer in ipairs(G.category.initializers) do
    warriorLayout[#warriorLayout + 1] = initializer.kind == "header" and initializer.text or initializer.setting.key
end
eq(table.concat(warriorLayout, ", ", #warriorLayout - 1), "Warrior, battleShout", "Battle Shout: the warrior's section, last")
G.settings.battleShout:SetValue(false)
check(not shout.shown, "Battle Shout: off in the options")
G.settings.battleShout:SetValue(true)
check(shout.shown, "Battle Shout: on again")
local NoShout = M.newWorld({ class = "WARRIOR", db = { battleShout = false } })
NoShout.login()
check(not NoShout.env.InstinctBattleShout.shown, "Battle Shout: off at login too")
-- /inst diag: the rank known, the buff out of combat.
G.printed = {}
G.slash("/inst diag")
contains(G.printed, "Battle Shout: rank 3 (6192) known, buff not up, icon: on", "Battle Shout: diag, its highest rank known")
G.slash("/inst diag")
G.buffs = { { name = "Battle Shout", spellId = 11549 } }
G.settings.battleShout:SetValue(false)
G.printed = {}
G.slash("/inst diag")
contains(G.printed, "Battle Shout: rank 3 (6192) known, buff up (11549), icon: OFF in the options",
    "Battle Shout: diag, a buff from another warrior, the icon off")
G.slash("/inst diag")
G.enterCombat()
G.printed = {}
G.slash("/inst diag")
contains(G.printed, "Battle Shout: rank 3 (6192) known, buff hidden in combat, icon: OFF in the options",
    "Battle Shout: diag in combat")
G.slash("/inst diag")
G.leaveCombat()
G.spells[6673], G.spells[6192] = nil, nil
G.printed = {}
G.slash("/inst diag")
contains(G.printed, "Battle Shout: not known (warrior trainer), buff up (11549), icon: OFF in the options",
    "Battle Shout: diag, not learned")
G.slash("/inst diag")
clean(G, "Battle Shout")
-- The French client.
local GF = M.newWorld({ class = "WARRIOR", locale = "frFR" })
GF.login()
eq(GF.settings.battleShout and GF.settings.battleShout.name, "Icône du Cri de guerre", "Battle Shout: its option in French")
-- Not for druids.
eq(W.env.InstinctBattleShout, nil, "druid: no Battle Shout icon")
eq(W.settings.battleShout, nil, "druid: no Battle Shout option")

-- 16. The group's cells, in place of Blizzard's frames (every class) ----------------------------------
local function testGroup() -- its own function: Lua allows 200 local variables in one
local MEMBERS = { "player", "party1", "party2", "party3", "party4" }
local function memberCell(world, name) return world.env["InstinctGroup_" .. name] or NO_BUTTON end
-- A cell's width, without its class's icon nor its squares.
local function cellWidth(button) return button.cell:anchor("BOTTOMRIGHT")[4] - button.cell:anchor("TOPLEFT")[4] end
local function shownCells(world)
    local list = {}
    for _, name in ipairs(MEMBERS) do if memberCell(world, name):IsVisible() then list[#list + 1] = name end end
    return table.concat(list, " ")
end
local function groupPlace(world, point)
    return anchor(world.env.InstinctGroup, point, { [world.UIParent] = "UIParent" })
end
local function testGroupCells()
local GC = M.newWorld({ class = "WARRIOR" })
GC.login()
eq(shownCells(GC) .. " " .. memberCell(GC, "player").nameText.text, "player Me", "group: the player's cell, alone too")
GC.enterCombat()
eq(shownCells(GC), "player", "group: alone, in combat")
GC.leaveCombat()
local bob = { name = "Bob", class = "MAGE", health = 300, healthMax = 400, power = { [0] = 50 }, powerMax = { [0] = 200 } }
local lea = { name = "Lea", class = "DRUID", health = 500, healthMax = 500, powerType = 3, power = { [3] = 80 }, powerMax = { [3] = 100 } }
GC.setParty(bob, lea)
eq(shownCells(GC), "player party1 party2", "group: the player and each member, for a warrior too")
local block = GC.env.InstinctGroup
eq(groupPlace(GC, "TOPLEFT"), "TOPLEFT UIParent TOPLEFT 26 -330", "group: on the left of the screen, as Blizzard's")
eq(size(block), "244x310", "group: five cells high")
check(block.clamped and block.parent == GC.UIParent, "group: kept on the screen")
for i, name in ipairs(MEMBERS) do
    local button, msg = memberCell(GC, name), "group, " .. name
    eq(tostring(button.template) .. " " .. tostring(button.attributes.unit), "SecureUnitButtonTemplate " .. name,
        msg .. ": a secure unit button")
    eq(size(button) .. " " .. anchor(button, "TOPLEFT", { [block] = "block" }), ("244x46 TOPLEFT block TOPLEFT 0 %g"):format(-(i - 1) * 66),
        msg .. ": its size, and its place from top to bottom")
    eq(table.concat(button.clicks or {}, " "), "LeftButtonUp RightButtonUp", msg .. ": left and right clicks")
    eq(table.concat(button.passThrough or {}, " "), "MiddleButton Button4 Button5", msg .. ": the other clicks go to the world")
    GC.targeted, GC.menus = {}, {}
    local before = button.shown
    button.shown = true
    button:click()
    button:click("RightButton")
    button.shown = before
    eq(table.concat(GC.targeted, " ") .. ", " .. table.concat(GC.menus, " "), name .. ", " .. name,
        msg .. ": a left click targets, a right click opens the menu")
    local cell = button.cell
    check(cell.parent == button and not GC.isProtected(cell), msg .. ": its cell hides with it, but changes in combat")
    eq(anchor(cell, "TOPLEFT", { [button] = "button" }) .. ", " .. anchor(cell, "BOTTOMRIGHT", { [button] = "button" }),
        "TOPLEFT button TOPLEFT 24 0, BOTTOMRIGHT button BOTTOMLEFT 244 0", msg .. ": the cell fills it, without a square")
    local picture = button.classIcon
    eq(size(picture) .. " " .. shownEdges({ unpack(picture.regions, 1, 4) }), "22x22 4", msg .. ": its class's icon, small, in a thin black border")
    check(picture.parent == cell and picture.texture.points[1][1] == "ALL", msg .. ": dimmed with it")
    check(#button.squares == 0 and button.swiftmend == nil and button.missingBuff == nil, msg .. ": no square button for a warrior, by default")
    eq(anchor(button.health, "BOTTOMRIGHT", { [cell] = "cell" }), "BOTTOMRIGHT cell BOTTOMRIGHT 0 9", msg .. ": its health")
    eq(anchor(button.power, "BOTTOMLEFT", { [cell] = "cell" }) .. " " .. button.power.height, "BOTTOMLEFT cell BOTTOMLEFT 0 0 8",
        msg .. ": its power under it")
    eq((button.nameText.font or {})[2] .. " " .. (button.statusText.font or {})[2] .. " " .. tostring(button.nameText.wordWrap),
        "13 10 false", msg .. ": its texts")
    -- The levels: everything under the button, which takes the clicks.
    local highest = 0
    for _, frame in ipairs(GC.frames) do
        local parent = frame.parent
        while parent and parent ~= cell do parent = parent.parent end
        if parent == cell then highest = math.max(highest, frame.level) end
    end
    check(button.level > highest, msg .. ": the button over all that its cell shows")
    check(block.veil.level > button.level, msg .. ": under the block's veil")
end
-- What a cell shows.
local mine, his, hers = memberCell(GC, "player"), memberCell(GC, "party1"), memberCell(GC, "party2")
eq(mine.nameText.text .. " " .. his.nameText.text .. " " .. hers.nameText.text, "Me Bob Lea", "group: the names")
-- The levels, in a black square under the class's icon: together, as high as the cell.
local levelSquare = mine.levelSquare
eq(anchor(levelSquare, "TOP", { [mine.classIcon] = "icon" }) .. " " .. size(levelSquare), "TOP icon BOTTOM 0 -2 22x22", "group: the level's square, under the class's icon, as big")
eq(2 * mine.classIcon.height + 2, mine.height, "group: both as high as the cell")
check(levelSquare.parent == mine.cell and shownEdges({ unpack(levelSquare.regions, 1, 4) }) == 4, "group: the level's square, in the same border")
eq(table.concat(levelSquare.regions[5].color, " ") .. " " .. levelSquare.regions[5].layer, "0 0 0 1 BACKGROUND", "group: the level's square, black")
eq(("%s %s %d %g %g %g"):format(tostring(mine.levelText.text), mine.levelText.points[1][1], mine.levelText.font[2],
    unpack(mine.levelText.textColor or {})), "40 CENTER 13 1 0.82 0", "group: the player's level, in gold")
-- The level a cell shows, and how far above the middle the class's icon is.
local function levelOf(button)
    return (button.levelSquare:IsVisible() and button.levelText.text or "none") .. " "
        .. anchor(button.classIcon, "LEFT", { [button] = "button" }):gsub("LEFT button LEFT 0 ", "")
end
eq(levelOf(mine) .. ", " .. levelOf(his) .. ", " .. levelOf(hers), "40 12, 10 12, 10 12", "group: everyone's level, the icon and the level in the middle")
local function classIcon(button) return button.classIcon:IsVisible() and button.classIcon.texture.atlas or "none" end
eq(classIcon(mine) .. " " .. classIcon(his), "classicon-WARRIOR classicon-MAGE", "group: the icon of each class")
eq(("%g/%g %s"):format(his.health.value, his.health.max, his.statusText.text), "300/400 75%", "group: the health and its percentage")
eq(his.health.interpolation, GC.env.Enum.StatusBarInterpolation.ExponentialEaseOut, "group: the health glides")
rgb(his.health.color, 0.25 * 0.8, 0.78 * 0.8, 0.92 * 0.8, "group: the class's color, darker")
eq(("%g/%g"):format(his.power.value, his.power.max), "50/200", "group: the mana")
rgb(his.power.color, 0.1, 0.25, 1, "group: the mana's color")
eq(("%g/%g"):format(hers.power.value, hers.power.max), "80/100", "group: the energy")
rgb(hers.power.color, 0.8, 0.65, 0, "group: the energy's color")
local function event(world, name, unitName, changes)
    local member = unitName == "player" and world.player or world.party[tonumber(unitName:match("%d"))]
    for key, value in pairs(changes) do member[key] = value ~= "nil" and value or nil end
    world.fire(name, unitName)
end
for _, name in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_FLAGS" }) do
    event(GC, name, "party1", { health = 100 })
    eq(his.health.value .. " " .. his.statusText.text, "100 25%", "group: the health followed, " .. name)
    event(GC, name, "party1", { health = 300 })
end
for _, name in ipairs({ "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do
    event(GC, name, "party1", { power = { [0] = 150 } })
    eq(his.power.value, 150, "group: the power followed, " .. name)
    event(GC, name, "party1", { power = { [0] = 50 } })
end
event(GC, "UNIT_DISPLAYPOWER", "party2", { powerType = 0, power = { [0] = 7 }, powerMax = { [0] = 10 } })
rgb(hers.power.color, 0.1, 0.25, 1, "group: another power, another color")
-- The heals and the shields to come.
local function predictions(button)
    local list = {}
    for _, key in ipairs({ "heals", "shields", "healAbsorbs" }) do
        list[#list + 1] = ("%g/%g"):format(button[key].value, button[key].max)
    end
    return table.concat(list, " ")
end
eq(predictions(his), "0/400 0/400 0/400", "group: no heal on its way")
for _, name in ipairs({ "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" }) do
    event(GC, name, "party1", { heals = 60, shields = 40, healAbsorbs = 20 })
    eq(predictions(his), "60/400 40/400 20/400", "group: the heals, the shields and what absorbs heals, " .. name)
    event(GC, name, "party1", { heals = "nil", shields = "nil", healAbsorbs = "nil" })
    eq(predictions(his), "0/400 0/400 0/400", "group: over, " .. name)
end
event(GC, "UNIT_MAXHEALTH", "party1", { healthMax = 500 })
eq(predictions(his), "0/500 0/500 0/500", "group: the heals at the health's new scale")
event(GC, "UNIT_MAXHEALTH", "party1", { healthMax = 400 })
local fill, healed = his.health.fills[1], his.heals.fills[1]
local ends = { [fill] = "fill", [healed] = "heals" }
eq(anchor(his.heals, "TOPLEFT", ends) .. ", " .. anchor(his.heals, "BOTTOMLEFT", ends), "TOPLEFT fill TOPRIGHT 0 0, BOTTOMLEFT fill BOTTOMRIGHT 0 0",
    "group: the heals from the end of the health")
eq(anchor(his.shields, "TOPLEFT", ends), "TOPLEFT heals TOPRIGHT 0 0", "group: the shields after them")
eq(anchor(his.healAbsorbs, "TOPRIGHT", ends) .. " " .. tostring(his.healAbsorbs.reversed) .. " " .. tostring(his.heals.reversed),
    "TOPRIGHT fill TOPRIGHT 0 0 true false", "group: what absorbs heals, back over the health")
check(his.heals.parent.clips and his.heals.parent.parent == his.health and his.heals.width == 220,
    "group: at the health's scale, cut off at its end")
-- The player's heal being cast, over the power of who will get it.
local function healCastTests()
    local world = M.newWorld({ class = "PRIEST" })
    world.login()
    world.setParty({ name = "Bob", class = "MAGE", pet = { name = "Rex" } }, { name = "Lea", class = "ROGUE" })
    local me, mage, rogue = memberCell(world, "player"), memberCell(world, "party1"), memberCell(world, "party2")
    -- What each cell shows: the amount its bar got (any fills it), and when its progress starts and ends.
    local function castIn(button)
        local cast = button.cast
        if not cast:IsVisible() or cast.value == 0 then return "none" end
        return ("%g: %g to %g"):format(cast.value, cast.progress.timer.from, cast.progress.timer.to)
    end
    local function castsShown() return castIn(me) .. ", " .. castIn(mage) .. ", " .. castIn(rogue) end
    eq(castsShown(), "none, none, none", "heal cast: none")
    local now = world.env.GetTime()
    world.player.cast = { name = "Heal", icon = 1, from = now, to = now + 3 }
    world.fire("UNIT_SPELLCAST_START", "player")
    eq(castsShown(), "none, none, none", "heal cast: nobody's yet")
    event(world, "UNIT_HEAL_PREDICTION", "party1", { heals = 90, myHeals = 60 })
    eq(castsShown(), ("none, 60: %g to %g, none"):format(now, now + 3), "heal cast: for who gets it only")
    eq(mage.heals.value, 90, "heal cast: everyone's heals over the health still")
    event(world, "UNIT_HEAL_PREDICTION", "party2", { heals = 500 })
    eq(castIn(rogue), "none", "heal cast: not another healer's")
    world.player.cast.to = now + 3.5
    world.fire("UNIT_SPELLCAST_DELAYED", "player")
    eq(castIn(mage), ("60: %g to %g"):format(now, now + 3.5), "heal cast: hit during it, it takes longer")
    world.player.cast = nil
    world.fire("UNIT_SPELLCAST_STOP", "player")
    check(not mage.cast:IsVisible() and not me.cast:IsVisible(), "heal cast: over, the power again")
    event(world, "UNIT_HEAL_PREDICTION", "party1", { heals = "nil", myHeals = "nil" })
    -- The heal known before the cast's event, on oneself, in combat.
    world.enterCombat()
    event(world, "UNIT_HEAL_PREDICTION", "player", { heals = 70, myHeals = 70 })
    eq(castIn(me), "none", "heal cast: no cast yet")
    world.player.cast = { name = "Heal", icon = 1, from = now + 5, to = now + 7 }
    world.fire("UNIT_SPELLCAST_START", "player")
    eq(castsShown(), ("70: %g to %g, none, none"):format(now + 5, now + 7), "heal cast: on oneself, known first")
    world.player.cast, world.player.heals, world.player.myHeals = nil, nil, nil
    world.fire("UNIT_SPELLCAST_STOP", "player")
    world.leaveCombat()
    -- Its look: the progress is as wide as the dark bar's fill, so nothing without a heal.
    local cast = mage.cast
    check(cast.parent == mage.power and cast.points[1][1] == "ALL", "heal cast: over the whole power")
    eq(cast.min .. " " .. cast.max, "0 1", "heal cast: any heal fills it")
    check(cast.progress.parent == cast and cast.progress.points[1][1] == "ALL"
        and cast.progress.points[1][2] == cast.fills[1], "heal cast: its progress over its fill")
    rgb(cast.color, 0.02, 0.18, 0.09, "heal cast: dark behind")
    rgb(cast.progress.color, 0.1, 0.9, 0.45, "heal cast: the color of the heals")
    eq(memberCell(world, "partypet1").cast, nil, "heal cast: not in a pet's cell, without power")
    -- The raid's other groups.
    world.player.group = 1
    world.setRaid(world.player, { name = "Zed", class = "MAGE", group = 2 })
    local zed = memberCell(world, "raid2")
    world.player.cast = { name = "Heal", icon = 1, from = now, to = now + 2 }
    world.fire("UNIT_SPELLCAST_START", "player")
    world.raid[2].myHeals = 30
    world.fire("UNIT_HEAL_PREDICTION", "raid2")
    eq(castIn(zed), ("30: %g to %g"):format(now, now + 2), "heal cast: in the raid's other groups too")
    clean(world, "heal cast")
end
healCastTests()
-- Dead, ghost, offline.
event(GC, "UNIT_HEALTH", "party1", { health = 0, dead = true })
eq(his.statusText.text, "Dead", "group: dead")
event(GC, "UNIT_HEALTH", "party1", { health = 1, ghost = true })
eq(his.statusText.text, "Ghost", "group: a ghost")
event(GC, "UNIT_CONNECTION", "party1", { dead = "nil", ghost = "nil", offline = true, health = 0 })
eq(his.statusText.text .. " " .. his.health.value, "Offline 400", "group: offline, the bar full")
rgb(his.health.color, 0.4, 0.4, 0.4, "group: offline, grey")
event(GC, "UNIT_CONNECTION", "party1", { offline = "nil", health = 300 })
eq(his.statusText.text, "75%", "group: back online")
rgb(his.health.color, 0.2, 0.624, 0.736, "group: back online, in color")
-- The icons on the name's line, which make room for each other.
local function nameLine(button)
    local parts = {}
    for _, shownIcon in ipairs({ button.roleIcon, button.leaderIcon, button.pvpIcon }) do
        if shownIcon:IsVisible() then
            parts[#parts + 1] = ("%s %g"):format(shownIcon.atlas:match("(%a+)$"),
                (shownIcon:anchor("TOPLEFT") or shownIcon:anchor("TOPRIGHT"))[4])
        end
    end
    parts[#parts + 1] = ("name %g to %g"):format(button.nameText:anchor("TOPLEFT")[4], button.nameText:anchor("TOPRIGHT")[4])
    return table.concat(parts, ", ")
end
eq(nameLine(his), "name 3 to -3", "group: no icon, the name alone")
event(GC, "PLAYER_ROLES_ASSIGNED", "party1", { role = "TANK" })
eq(nameLine(his), "tank 3, name 16 to -3", "group: a tank")
event(GC, "PARTY_LEADER_CHANGED", "party1", { leader = true })
eq(nameLine(his), "tank 3, LeaderIcon 16, name 29 to -3", "group: the leader")
event(GC, "UNIT_FACTION", "party1", { pvp = true, faction = "Horde" })
eq(nameLine(his), "tank 3, LeaderIcon 16, Horde -3, name 29 to -16", "group: PvP on")
event(GC, "UNIT_FACTION", "party1", { faction = "Alliance" })
eq(his.pvpIcon.atlas, "UI-HUD-UnitFrame-SmallCircle-Alliance", "group: PvP, the Alliance's")
event(GC, "UNIT_FACTION", "party1", { pvp = "FFA" })
eq(his.pvpIcon.atlas, "UI-HUD-UnitFrame-Player-PVP-FFAIcon", "group: PvP, a free for all")
event(GC, "PLAYER_ROLES_ASSIGNED", "party1", { role = "DAMAGER", pvp = "nil" })
eq(nameLine(his), "LeaderIcon 3, name 16 to -3", "group: no icon for a damage dealer, the leader's takes its place")
event(GC, "UNIT_NAME_UPDATE", "party1", { leader = "nil", role = "HEALER", name = "Bobby" })
eq(his.nameText.text .. ", " .. nameLine(his), "Bobby, healer 3, name 16 to -3", "group: a healer, and a new name")
eq(size(his.roleIcon) .. " " .. size(his.leaderIcon) .. " " .. size(his.pvpIcon), "12x12 12x12 12x12", "group: small icons")
event(GC, "UNIT_NAME_UPDATE", "party1", { role = "nil", name = "Bob" })
-- In the middle: what is asked of the member.
local Summon = GC.env.Enum.SummonStatus
local function status(button) return button.statusIcon:IsVisible() and button.statusIcon.atlas or "none" end
eq(status(his) .. " " .. size(his.statusIcon), "none 20x20", "group: nothing asked")
event(GC, "INCOMING_SUMMON_CHANGED", "party1", { summon = Summon.Pending })
eq(status(his), "RaidFrame-Icon-SummonPending", "group: a summon")
event(GC, "INCOMING_SUMMON_CHANGED", "party1", { summon = Summon.Accepted })
eq(status(his), "RaidFrame-Icon-SummonAccepted", "group: a summon accepted")
event(GC, "INCOMING_SUMMON_CHANGED", "party1", { summon = Summon.Declined })
eq(status(his), "RaidFrame-Icon-SummonDeclined", "group: a summon declined")
event(GC, "INCOMING_SUMMON_CHANGED", "party1", { summon = "nil" })
eq(status(his), "none", "group: no more summon")
event(GC, "INCOMING_RESURRECT_CHANGED", "party1", { resurrected = true })
eq(status(his), "RaidFrame-Icon-Rez", "group: a resurrection on its way")
event(GC, "INCOMING_RESURRECT_CHANGED", "party1", { resurrected = "nil" })
event(GC, "UNIT_PHASE", "party1", { phase = 0 })
eq(status(his), "RaidFrame-Icon-Phasing", "group: in another phase")
event(GC, "UNIT_PHASE", "party1", { offline = true })
eq(status(his), "none", "group: offline, no phase")
event(GC, "UNIT_OTHER_PARTY_CHANGED", "party1", { offline = "nil", phase = "nil", otherGroup = true })
eq(status(his), "RaidFrame-Icon-LFR", "group: in another group")
event(GC, "UNIT_OTHER_PARTY_CHANGED", "party1", { otherGroup = "nil" })
-- A ready check: the answers stay 11 seconds after it, the silence is a no.
local function readyCheck(name, first, second)
    bob.ready, lea.ready = first, second
    GC.fire(name, "party1")
    return status(his) .. " " .. status(hers)
end
eq(readyCheck("READY_CHECK", "waiting", "waiting"), "UI-LFG-PendingMark-Raid UI-LFG-PendingMark-Raid", "ready check: waiting")
eq(readyCheck("READY_CHECK_CONFIRM", "ready", "waiting"), "UI-LFG-ReadyMark-Raid UI-LFG-PendingMark-Raid", "ready check: ready")
eq(readyCheck("READY_CHECK_FINISHED"), "UI-LFG-ReadyMark-Raid UI-LFG-DeclineMark-Raid", "ready check: over, no answer")
GC.advance(10)
eq(status(his), "UI-LFG-ReadyMark-Raid", "ready check: the answers stay")
eq(readyCheck("READY_CHECK", "waiting", "notready"), "UI-LFG-PendingMark-Raid UI-LFG-DeclineMark-Raid", "ready check: another one")
GC.advance(2)
eq(status(his), "UI-LFG-PendingMark-Raid", "ready check: not erased by the last one")
readyCheck("READY_CHECK_FINISHED")
GC.advance(11)
eq(status(his) .. " " .. status(hers), "none none", "ready check: gone")
-- The player's level, and the resting icon, left of the PvP one.
GC.player.level = 41
GC.fire("UNIT_LEVEL", "player")
eq(levelOf(mine), "41 12", "group: a level gained")
GC.enterCombat()
GC.player.level, GC.party[1].level, GC.party[2].level = 60, 59, 0
for _, name in ipairs({ "player", "party1", "party2" }) do GC.fire("UNIT_LEVEL", name) end
eq(levelOf(mine) .. ", " .. levelOf(his) .. ", " .. levelOf(hers), "none 0, 59 12, none 0",
    "group: no level at the highest one, in combat too, nor while unknown: the icon alone, in the middle")
GC.leaveCombat()
GC.player.level, GC.party[2].level = 41, 10
for _, name in ipairs({ "player", "party2" }) do GC.fire("UNIT_LEVEL", name) end
eq(levelOf(mine) .. ", " .. levelOf(hers), "41 12, 10 12", "group: the levels back")
local restIcon = mine.restIcon
check(not restIcon:IsVisible(), "group: not resting")
GC.player.resting = true
GC.fire("PLAYER_UPDATE_RESTING")
check(restIcon:IsVisible() and restIcon.loop.playing, "group: resting, its icon plays")
eq(restIcon.atlas .. " " .. size(restIcon) .. " " .. anchor(restIcon, "TOPRIGHT", { [mine.health.texts] = "cell" }), "UI-HUD-UnitFrame-Player-Rest-Flipbook 18x18 TOPRIGHT cell TOPRIGHT 0 1",
    "group: resting, its icon")
local flipBook = restIcon.loop.animations[1]
eq(("%s %s %d %d %d %g"):format(restIcon.loop.looping, flipBook.animationType, flipBook.rows, flipBook.columns, flipBook.frames, flipBook.duration),
    "REPEAT FlipBook 7 6 42 1.5", "group: resting, its animation")
eq(mine.nameText:anchor("TOPRIGHT")[4], -16, "group: resting, the name leaves its room")
event(GC, "UNIT_FACTION", "player", { pvp = true })
eq(restIcon:anchor("TOPRIGHT")[4] .. " " .. mine.nameText:anchor("TOPRIGHT")[4], "-13 -29", "group: resting, left of the PvP icon")
event(GC, "UNIT_FACTION", "player", { pvp = "nil" })
GC.player.resting = nil
GC.fire("PLAYER_UPDATE_RESTING")
eq(tostring(restIcon:IsVisible()) .. " " .. tostring(restIcon.loop.playing) .. " " .. mine.nameText:anchor("TOPRIGHT")[4], "false false -3",
    "group: no longer resting")
check(his.restIcon == nil, "group: the player's only")
-- The target, the threat, the range.
eq(his.selection.alpha .. " " .. hers.selection.alpha, "0 0", "group: no target")
GC.setTarget(bob)
eq(his.selection.alpha .. " " .. hers.selection.alpha, "1 0", "group: the target outlined")
eq(outlineEdges(his.selection):match("^OVERLAY 1 1 1 1") ~= nil, true, "group: in white")
GC.setTarget(nil)
eq(his.selection.alpha, 0, "group: no longer")
check(not his.threat:IsVisible(), "group: no threat")
event(GC, "UNIT_THREAT_SITUATION_UPDATE", "party1", { threat = 3 })
check(his.threat:IsVisible(), "group: attacked")
rgb(his.threat.regions[1].color, 1, 0, 0, "group: attacked, in red")
event(GC, "UNIT_THREAT_SITUATION_UPDATE", "party1", { threat = 1 })
check(his.threat:IsVisible(), "group: about to be attacked")
rgb(his.threat.regions[4].color, 1, 1, 0.5, "group: about to be, in yellow")
event(GC, "UNIT_THREAT_SITUATION_UPDATE", "party1", { threat = 0 })
check(not his.threat:IsVisible(), "group: no longer attacked")
eq(anchor(his.threat, "TOPLEFT", { [his.cell] = "cell" }) .. ", " .. anchor(his.threat, "BOTTOMRIGHT", { [his.cell] = "cell" }),
    "TOPLEFT cell TOPLEFT -3 3, BOTTOMRIGHT cell BOTTOMRIGHT 3 -3", "group: the threat's outline around the cell")
event(GC, "UNIT_IN_RANGE_UPDATE", "party1", { notInRange = true })
eq(("%g %g %g"):format(mine.cell.alpha, his.cell.alpha, hers.cell.alpha), "1 0.4 1", "group: out of range, dimmed")
event(GC, "UNIT_IN_RANGE_UPDATE", "party1", { notInRange = "nil" })
eq(his.cell.alpha, 1, "group: back in range")
-- The debuffs and the player's own buffs, at the bottom of the health.
local hisAuras, clip = his.auras, his.aurasClip
eq(tostring(hisAuras.unit) .. " " .. hisAuras.template, "party1 CustomAuraContainerTemplate", "group's auras: read by Blizzard's container")
eq(hisAuras.groups[1].key .. " " .. hisAuras.groups[1].filter .. ", " .. hisAuras.groups[2].key .. " " .. hisAuras.groups[2].filter,
    "debuffs HARMFUL, buffs HELPFUL|PLAYER|RAID", "group's auras: the debuffs, then one's own buffs")
eq(hisAuras.groups[1].options.maxFrameCount .. " " .. hisAuras.groups[2].options.maxFrameCount, "4 4", "group's auras: four of each at most")
local places = GC.auraPlaces(hisAuras, { debuffs = 2, buffs = 1 })
eq(places.debuffs .. " " .. places.buffs, "0,0 16,0 32,0", "group's auras: on one line")
eq(size(hisAuras.groups[1].frames[1]) .. " " .. hisAuras.groups[1].frames[1].bound.count.font[2], "14x14 9", "group's auras: small icons")
check(hisAuras.groups[1].frames[1].bound.cooldown and hisAuras.groups[1].frames[1].bound.dispel, "group's auras: their time left and their type")
eq(size(clip) .. " " .. tostring(clip.clips), "176x16 true", "group's auras: as many as the room left of the percentage")
-- From the bottom of the name to the top of the icons.
local function gap()
    return his.height - his.health:anchor("BOTTOMRIGHT")[5] - clip:anchor("BOTTOMLEFT")[5] - clip.height
        + his.nameText:anchor("TOPLEFT")[5] - his.nameText.font[2]
end
eq(gap(), 4, "group's auras: clear of the name")
GC.settings.cellHeight:SetValue(44)
eq(gap(), 2, "group's auras: clear of the name in the lowest cells too")
GC.settings.cellHeight:SetValue(42)
eq(anchor(clip, "BOTTOMLEFT", { [his.health] = "health" }) .. ", " .. anchor(hisAuras, "TOPLEFT", { [clip] = "clip" }),
    "BOTTOMLEFT health BOTTOMLEFT 2 2, TOPLEFT clip TOPLEFT 1 -1", "group's auras: at the bottom of the health")
eq(tostring(hisAuras.groups[1].options.sortMethod) .. " " .. tostring(hisAuras.groups[2].options.sortMethod), "nil 4",
    "group's auras: of the buffs, the first to end first")
-- In combat: the names above the cells of one's own group, and bigger auras.
local function raisedNamesTests()
    local world = M.newWorld({ class = "DRUID" })
    world.login()
    world.player.group = 1
    local tank = { name = "Bob", group = 1, role = "TANK", leader = true, pvp = true, faction = "Horde", pet = { name = "Rex" } }
    world.setRaid(world.player, tank, { name = "Zed", group = 2 })
    local me, member, other = memberCell(world, "player"), memberCell(world, "party1"), memberCell(world, "raid3")
    local pet = memberCell(world, "partypet1")
    -- The top of the name's line, where it starts and ends; then the auras' scale, place and width.
    local function look(button)
        local first, last = button.nameText:anchor("TOPLEFT"), button.nameText:anchor("TOPRIGHT")
        return ("%g: %g to %s %g"):format(first[5], first[4], last[3], last[4])
    end
    local function line(button)
        local frame = button.aurasClip
        local point = frame.points[1]
        return ("%d x%g %s %g %g, %g"):format(#frame.points, frame:GetScale(), point[1], point[4] * frame:GetScale(), point[5], frame.width)
    end
    local function looks() return look(me) .. ", " .. look(member) .. ", " .. look(pet) .. ", " .. look(other) end
    local before = looks()
    eq(before, "-2: 3 to TOPRIGHT -3, -2: 29 to TOPRIGHT -16, -2: 3 to TOPRIGHT -32, -2: 3 to TOPRIGHT -3", "raised names: in the cells at rest")
    eq(line(member) .. " / " .. line(other), "1 x1 BOTTOMLEFT 2 2, 144 / 1 x1 BOTTOMLEFT 2 2, 80", "raised names: small auras at rest")
    world.enterCombat()
    eq(looks(), "17: 3 to TOP -8, 17: 29 to TOPRIGHT -3, -2: 3 to TOPRIGHT -32, -2: 3 to TOPRIGHT -3",
        "raised names: in combat, one's own group's only, one's own short of the group's number")
    eq(member.roleIcon:anchor("TOPLEFT")[5] .. " " .. member.leaderIcon:anchor("TOPLEFT")[5] .. " " .. member.pvpIcon:anchor("TOPRIGHT")[5],
        "17 17 -2", "raised names: their icons with them, but the PvP one")
    eq(line(member) .. " / " .. line(other), "1 x1.75 LEFT 2 0, 80 / 1 x1 BOTTOMLEFT 2 2, 80", "raised names: bigger auras, five of them")
    check(member.aurasClip.height * 1.75 <= member.height - 9, "raised names: no higher than the health")
    -- The room above a cell: the name, between the outlines of both.
    local room = member:anchor("TOPLEFT")[5] - memberCell(world, "party2"):anchor("TOPLEFT")[5] - member.height - 2 - pet.height
    eq(room, 20, "raised names: their room, under a pet too")
    world.party[1].name = "Ann"
    world.fire("UNIT_NAME_UPDATE", "party1")
    eq(member.nameText.text .. " " .. look(member), "Ann 17: 29 to TOPRIGHT -3", "raised names: still there as the name changes")
    world.advance(3)
    eq(looks(), "17: 3 to TOP -8, 17: 29 to TOPRIGHT -3, -2: 3 to TOPRIGHT -32, -2: 3 to TOPRIGHT -3",
        "raised names: still there later, and the pet's and the other group's still in their cells")
    world.leaveCombat()
    eq(looks(), before, "raised names: back in the cells")
    eq(line(member), "1 x1 BOTTOMLEFT 2 2, 144", "raised names: small auras again")
    clean(world, "raised names")
    -- A cell that shows in combat only, and Swiftmend's place left free.
    local mending = M.newWorld({ class = "DRUID" })
    mending.spells[18562].known = true
    mending.login()
    mending.enterCombat()
    mending.setParty({ name = "Bob" })
    local bobs = memberCell(mending, "party1")
    eq(look(bobs) .. " " .. line(bobs), "17: 3 to TOPRIGHT -3 1 x1.75 LEFT 2 0, 64", "raised names: a new member in combat, four auras beside Swiftmend")
    clean(mending, "raised names, Swiftmend")
end
raisedNamesTests()
-- Under the mouse: the tooltip, and all the auras beside the cell.
local all = GC.env.InstinctGroupAuras
check(not all:IsVisible(), "group, hovered: nothing before")
GC.hover(his, true)
eq(tostring(GC.tooltip) .. " " .. tostring(all:IsVisible()) .. " " .. all.unit, "party1 true party1", "group, hovered: the tooltip and the auras")
eq(anchor(all, "TOPLEFT", { [his] = "cell" }) .. " " .. #all.points, "TOPLEFT cell TOPRIGHT 8 0 1", "group, hovered: beside the cell")
eq(all.groups[1].filter .. " " .. all.groups[2].filter .. " " .. all.groups[2].options.maxFrameCount, "HARMFUL HELPFUL 21",
    "group, hovered: all the debuffs and buffs")
check(all.clamped and all.strata == "TOOLTIP", "group, hovered: over the rest, on the screen")
check(all.groups[1].frames[1].mouse == false and all.groups[2].frames[1].mouse == false, "group, hovered: no tooltip on these icons")
check(all.groups[1].frames[1].bound.duration, "group, hovered: their time left")
check(GC.env.InstinctTargetAuras.groups[1].frames[1].mouse ~= false, "target's auras: still their tooltip")
GC.hover(his, false)
GC.enterCombat()
GC.hover(hers, true)
eq(tostring(GC.tooltip) .. " " .. all.unit .. " " .. #all.points, "party2 party2 1", "group, hovered: another one, in combat")
GC.hover(hers, false)
eq(tostring(GC.tooltip) .. " " .. tostring(all:IsVisible()), "nil false", "group, hovered: gone with the mouse")
-- The group changes in combat: the game shows and hides the cells.
local refreshesBefore = his.auras.refreshes
GC.setParty({ name = "Lea", class = "DRUID", health = 5, healthMax = 10 })
eq(classIcon(his), "classicon-DRUID", "group: another member's class, in combat")
eq(shownCells(GC) .. " " .. his.nameText.text .. " " .. his.statusText.text, "player party1 Lea 50%", "group: another member in the same place, in combat")
check(his.auras.refreshes > refreshesBefore, "group: this member's auras, not the former's")
GC.setParty({ name = "Lea" }, { name = "Tom", health = 1, healthMax = 4 }, { name = "Zoe" }, { name = "Bob" })
eq(shownCells(GC), "player party1 party2 party3 party4", "group: new members in combat")
eq(memberCell(GC, "party2").nameText.text .. " " .. memberCell(GC, "party2").statusText.text, "Tom 25%", "group: a new member's cell up to date")
-- What the game doesn't tell: checked now and then, and after a loading screen.
local bobby = memberCell(GC, "party4")
GC.party[4].name, GC.party[4].phase, GC.party[4].health, GC.party[4].healthMax, GC.party[4].notInRange = "Bobby", 1, 1, 4, true
GC.advance(3)
eq(("%s %s %s %g"):format(bobby.nameText.text, status(bobby), bobby.statusText.text, bobby.cell.alpha), "Bobby RaidFrame-Icon-Phasing 25% 0.4",
    "group: what the game doesn't tell, a little later")
GC.party[4].name, GC.party[4].threat, GC.party[4].heals = "Bob", 3, 2
GC.fire("PLAYER_ENTERING_WORLD", false, false)
eq(("%s %s %g"):format(bobby.nameText.text, tostring(bobby.threat:IsVisible()), bobby.heals.value), "Bob true 2",
    "group: all up to date after a loading screen")
GC.setParty()
eq(shownCells(GC), "player", "group: the player's cell only once out of it, in combat too")
GC.setParty({ name = "Lea" })
eq(shownCells(GC), "player party1", "group: back with one, in combat too")
-- The options, in combat: at its end.
GC.settings.groupFrames:SetValue(false)
eq(shownCells(GC), "player party1", "group: turned off in combat, not yet")
GC.leaveCombat()
eq(shownCells(GC), "", "group: off at the end of combat")
GC.setParty({ name = "Lea" }, { name = "Tom" })
eq(shownCells(GC), "", "group: still off when the group changes")
GC.settings.groupFrames:SetValue(true)
eq(shownCells(GC), "player party1 party2", "group: on again at once")
GC.settings.ownGroupWidth:SetValue(120)
GC.settings.cellHeight:SetValue(48)
eq(size(block) .. " " .. size(his) .. " " .. his:anchor("TOPLEFT")[5], "145x320 145x48 -68", "group: resized")
eq(size(his.classIcon) .. " " .. size(his.levelSquare) .. " " .. levelOf(his) .. " " .. cellWidth(his), "23x23 23x23 10 12.5 120",
    "group: the icon and the level follow the height, the cell keeps its width")
eq(cellWidth(his) .. " " .. his.heals.width .. " " .. clip.width, "120 120 80", "group: what the cells show too")
eq(GC.settings.groupFrames.name, "Instinct's character, group and raid frames", "group: its option")
for _, key in ipairs({ "ownGroupWidth", "cellHeight", "raidCellWidth", "raidLines" }) do
    local initializer = GC.settings[key].initializer
    check(initializer.parent == GC.settings.groupFrames.initializer and initializer.modifier() == true, "group: " .. key .. " under its checkbox")
    GC.env.InstinctDB.groupFrames = false
    eq(initializer.modifier(), false, "group: " .. key .. " greyed out when it is off")
    GC.env.InstinctDB.groupFrames = true
end
for _, key in ipairs({ "partySwiftmend", "missingBuffs" }) do eq(GC.settings[key], nil, "warrior: no option " .. key) end
GC.printed = {}
GC.slash("/inst diag")
contains(GC.printed, "Group frames: shown", "group: diag, shown")
contains(GC.printed, "Raid: not in one", "group: diag, no raid")
lacks(GC.printed, "Square 1", "group: diag, no squares for a warrior")
eq(GC.env.InstinctSquare1_player or GC.env.InstinctSquare2_player, nil, "group: no squares for a warrior")
GC.slash("/inst diag")
clean(GC, "group")
eq(F.settings.groupFrames.name, "Cadres de personnage, de groupe et de raid d'Instinct", "group: its option in French")
-- What the game keeps secret goes straight to the widgets, or isn't known.
local GS = M.newWorld({ secret = true })
GS.login()
GS.enterCombat()
GS.setParty({ name = "Bob", class = "MAGE", health = 1, healthMax = 2, power = { [0] = 3 }, powerMax = { [0] = 4 }, role = "TANK",
    leader = true, pvp = true, threat = 3, phase = 1, heals = 1 })
GS.setTarget(GS.party[1])
GS.advance(3)
local secretCell = memberCell(GS, "party1")
eq(("%s %s %g %g %g"):format(secretCell.nameText.text, secretCell.statusText.text, secretCell.health.value, secretCell.power.value,
    secretCell.selection.alpha), "Bob 50% 1 3 1", "group, secret: shown all the same")
rgb(secretCell.health.color, 0, 0.6, 0.096, "group, secret: a class not known, green")
check(not secretCell.classIcon:IsVisible(), "group, secret: without its icon")
eq(nameLine(secretCell) .. " " .. status(secretCell) .. " " .. tostring(secretCell.threat:IsVisible()), "name 3 to -3 none false",
    "group, secret: nothing guessed")
GS.secret = false
GS.fire("PLAYER_ROLES_ASSIGNED")
GS.secret = true
GS.advance(3)
eq(nameLine(secretCell), "tank 3, name 16 to -3", "group, secret: the last role known stays")
clean(GS, "group, secret")
-- Moved, while the bars are unlocked.
local GM = M.newWorld({ class = "WARRIOR" })
GM.login()
local veil = GM.env.InstinctGroup.veil
check(not veil:IsVisible(), "group's place: no veil while locked")
GM.slash("/inst unlock")
check(veil:IsVisible() and veil.mouse, "group's place: shown without a group while unlocked, under the mouse")
eq(veil.regions[2].text .. " " .. tostring(veil.dragButton), "Group LeftButton", "group's place: named, dragged with the left button")
GM.drag(veil, "BOTTOMRIGHT", -30, 40)
local savedPlace = GM.env.InstinctDB.groupPosition
eq(("%s %s %g %g"):format(savedPlace.point, savedPlace.relativePoint, savedPlace.x, savedPlace.y), "TOPLEFT BOTTOMLEFT 1091 350",
    "group's place: dragged, its top left corner saved")
eq(GM.env.InstinctDB.position.y .. " " .. tostring(GM.env.InstinctDB.targetPlace), "-98 nil", "group's place: the bars stay")
GM.setParty({ name = "Bob" })
check(veil:IsVisible(), "group's place: in a group too")
GM.settings.groupFrames:SetValue(false)
check(not GM.env.InstinctGroup:IsVisible(), "group's place: hidden when it is off")
GM.settings.groupFrames:SetValue(true)
check(veil:IsVisible(), "group's place: back when it is on")
GM.slash("/inst lock")
eq(tostring(veil:IsVisible()) .. " " .. shownCells(GM), "false player party1", "group's place: locked, the cells clickable")
GM.setParty()
eq(shownCells(GM), "player", "group's place: locked, the player's cell only without a group")
GM.trigger("EditMode.Enter")
check(veil:IsVisible(), "group's place: in Edit Mode too")
GM.setParty({ name = "Bob" })
GM.enterCombat()
GM.drag(veil, "TOP", 1, 1)
eq(GM.env.InstinctDB.groupPosition.x, 1091, "group's place: no dragging in combat")
GM.trigger("EditMode.Exit")
eq(tostring(veil:IsVisible()) .. " " .. shownCells(GM), "false player party1", "group's place: Edit Mode closed in combat")
GM.leaveCombat()
GM.setParty()
eq(shownCells(GM), "player", "group's place: the player's cell only without a group after it")
local GR = GM.reload()
GR.login()
eq(groupPlace(GR, "TOPLEFT"), "TOPLEFT UIParent BOTTOMLEFT 1091 350", "group's place: kept after a reload")
GR.slash("/inst reset")
eq(groupPlace(GR, "TOPLEFT"), "TOPLEFT UIParent TOPLEFT 26 -330", "group's place: reset")
clean(GM, "group moved")
clean(GR, "group reset")
-- Blizzard's frames: hidden while the addon's are on.
local GB = M.newWorld({ class = "WARRIOR" })
GB.login()
local function blizzards(world)
    local list = {}
    for _, name in ipairs({ "PlayerFrame", "PartyFrame", "CompactRaidFrameContainer" }) do
        list[#list + 1] = tostring(world.env[name]:IsVisible())
    end
    return table.concat(list, " ")
end
eq(blizzards(GB), "false false false", "Blizzard's group frames: hidden by default")
GB.env.PartyFrame:Show()
eq(blizzards(GB), "false false false", "Blizzard's group frames: still hidden when the game shows them")
GB.settings.hideBlizzardTarget:SetValue(false)
eq(blizzards(GB), "false false false", "Blizzard's group frames: not the target's option")
GB.settings.groupFrames:SetValue(false)
eq(blizzards(GB), "true true true", "Blizzard's group frames: back with the option")
check(GB.env.PartyFrame.parent == GB.UIParent, "Blizzard's group frames: in their own parent")
GB.enterCombat()
GB.settings.groupFrames:SetValue(true)
eq(blizzards(GB), "true true true", "Blizzard's group frames: in combat, not yet")
GB.leaveCombat()
eq(blizzards(GB), "false false false", "Blizzard's group frames: hidden at the end of combat")
clean(GB, "Blizzard's group frames")
-- What the game attaches to the player's frame doesn't hide with it.
local castBar = GB.env.PlayerCastingBarFrame
check(castBar:IsVisible(), "Blizzard's cast bar: stays")
GB.env.PlayerFrame_AttachCastBar()
check(castBar:IsVisible(), "Blizzard's cast bar: stays once locked under the player's frame")
GB.settings.groupFrames:SetValue(false)
GB.env.PlayerFrame_AttachCastBar()
check(castBar.parent == GB.env.PlayerFrame, "Blizzard's cast bar: left alone with Blizzard's frames")
GB.settings.groupFrames:SetValue(true)
check(castBar:IsVisible(), "Blizzard's cast bar: stays when the frames hide again")
check(not GB.env.PlayerBottomManagedFrameContainer:IsVisible(), "Blizzard's pet frame: hidden with the player's")
clean(GB, "Blizzard's cast bar")
local GT = M.newWorld({ class = "SHAMAN" })
GT.login()
eq(tostring(GT.env.PlayerBottomManagedFrameContainer:IsVisible()) .. " " .. blizzards(GT), "true false false false", "Blizzard's totems: stay for shamans")
clean(GT, "Blizzard's totems")
local GN = M.newWorld({ noGroupFrames = true })
GN.login()
GN.settings.groupFrames:SetValue(false)
clean(GN, "Blizzard's group frames, replaced by another addon")
-- Logged in in combat: created at its end, Blizzard's stay until then.
local GI = M.newWorld({ inCombat = true })
GI.party = { { name = "Bob" } }
GI.login()
eq(tostring(GI.env.InstinctGroup) .. " " .. blizzards(GI), "nil true true true", "group: logged in in combat, Blizzard's for now")
GI.fire("GROUP_ROSTER_UPDATE")
GI.fire("READY_CHECK")
GI.advance(3)
GI.printed = {}
GI.slash("/inst diag")
contains(GI.printed, "Group frames: waiting for the end of combat", "group: diag, logged in in combat")
GI.slash("/inst diag")
GI.leaveCombat()
eq(shownCells(GI) .. " " .. memberCell(GI, "party1").nameText.text .. " " .. blizzards(GI), "player party1 Bob false false false",
    "group: at the end of combat")
clean(GI, "group, logged in in combat")
-- Off in the options at login.
local GO = M.newWorld({ db = { groupFrames = false } })
GO.login()
GO.setParty({ name = "Bob" })
eq(shownCells(GO) .. blizzards(GO), "true true true", "group: off in the options at login, Blizzard's stay")
GO.printed = {}
GO.slash("/inst diag")
contains(GO.printed, "Group frames: OFF in the options", "group: diag, off in the options")
clean(GO, "group off")
end
testGroupCells()

-- 17. The poisons and curses (druids) ------------------------------------------------------------------
-- A square at the end of each cell: a click cures.
local function cure(world, name) return world.env["InstinctSquare1_" .. name] or NO_BUTTON end
-- Turns a square on, with its default spells, or off, with none.
local SQUARE_SPELLS = { { 2893, 2782 }, { 774, 8936 }, { 5185, 0 } }
-- left, right: a spell's ID, an item's setting, or 0 for nothing.
local function setClicks(world, number, left, right)
    for side, value in pairs({ Left = left, Right = right }) do
        if type(value) == "number" then value = value == 0 and "none" or "spell:" .. value end
        world.settings["button" .. number .. side]:SetValue(value)
    end
end
local function setSquare(world, number, on)
    setClicks(world, number, unpack(on and SQUARE_SPELLS[number] or { 0, 0 }))
end
local function castsOf(world, name, square)
    world.casts = {}
    square = square or cure(world, name)
    square:click()
    square:click("RightButton")
    local list = {}
    for _, cast in ipairs(world.casts) do list[#list + 1] = tostring(cast[1]) .. " " .. tostring(cast[2]) end
    return table.concat(list, ", ")
end
-- The icon of a square with nothing to do.
local function idleIcon(square)
    local idle = square.icons[2]
    return ("%s %g%s%s"):format(tostring(idle.texture), idle.alpha, idle.desaturated and " grey" or "",
        idle.points[1][1] == "ALL" and idle.points[1][2] == square.iconPlace and " in its place" or "")
end
local function testCures()
local PC = M.newWorld()
PC.login()
PC.setParty({ name = "Bob" }, { name = "Lea" })
for _, name in ipairs(MEMBERS) do
    local square, button, msg = cure(PC, name), memberCell(PC, name), "cures, " .. name
    eq(tostring(square.template) .. " " .. tostring(square.attributes.unit), "SecureActionButtonTemplate " .. name,
        msg .. ": a secure button on this member")
    check(square.parent == button.squaresFrame and square.level > button.level, msg .. ": over the cell's button, it takes the clicks")
    eq(size(square) .. " " .. anchor(square, "LEFT", { [button.squaresFrame] = "button" }), "34x34 LEFT button LEFT 210 0", msg .. ": a square at its end")
    eq(cellWidth(button) .. " " .. button.heals.width .. " " .. button.aurasClip.width, "184 184 144",
        msg .. ": the cell leaves it its room")
    eq(table.concat(square.clicks or {}, " "), "LeftButtonDown LeftButtonUp RightButtonDown RightButtonUp",
        msg .. ": left and right clicks, press and release")
    eq(table.concat(square.passThrough or {}, " "), "MiddleButton Button4 Button5", msg .. ": the other clicks go to the world")
    eq(table.concat((texture(square, "HIGHLIGHT") or {}).color or {}, " "), "1 1 1 0.25", msg .. ": lit under the mouse")
    local squareAuras = square.auras
    local place = squareAuras.parent
    check(not PC.isProtected(place), msg .. ": what it shows changes in combat")
    eq(table.concat(place.regions[5].color, " "), "0.1 0.1 0.1 0.6", msg .. ": dark and discreet at rest")
    eq(shownEdges({ unpack(place.regions, 1, 4) }), 4, msg .. ": in a thin black border")
    eq(idleIcon(square), "abolish.blp 0.35 grey in its place", msg .. ": its spell's icon, grey and faint")
    check(square.icons[2].parent == place and square.iconPlace.level > place.level, msg .. ": under what it shows")
    -- The debuff, shown by Blizzard's aura container.
    eq(tostring(squareAuras.unit) .. " " .. tostring(squareAuras.template), name .. " CustomAuraContainerTemplate",
        msg .. ": Blizzard's aura container reads this member's auras")
    local debuffSlot = squareAuras.slots.aura
    eq(debuffSlot.filter, "HARMFUL", msg .. ": a debuff")
    local types = debuffSlot.options.candidateFilters.includeDispelTypes
    check(types.Poison and types.Curse and not types.Magic and not types.Disease, msg .. ": poisons and curses only")
    local debuff = debuffSlot.frame
    check(debuff.points[1][1] == "ALL" and debuff.points[1][2] == place, msg .. ": the debuff fills the square")
    local color, picture = debuff.bound.dispel, debuff.bound.icon
    check(color.layer == "BACKGROUND" and color.points[1][1] == "ALL" and table.concat(color.color, " ") == "1 1 1 1"
        and debuff.boundOptions.dispel.style == PC.env.Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
        msg .. ": the whole square in the color of its type, the game's")
    check(picture.parent.points[1][2] == square.iconPlace, msg .. ": its icon in the middle")
    eq(size(square.iconPlace) .. " " .. anchor(square.iconPlace, "CENTER", { [place] = "place" }), "34x34 CENTER place CENTER 0 0",
        msg .. ": as big as the square")
    local blink = debuff.shownAnimations[1]
    check(blink.parent == color.parent and picture.parent.parent == color.parent and blink.looping == "BOUNCE"
        and blink.animations[1].toAlpha == 0.3, msg .. ": the color and the icon blink")
    local timeLeft = debuff.bound.duration
    check(timeLeft.parent.parent == debuff and timeLeft.parent.level > picture.parent.level,
        msg .. ": its time left over the icon, not blinking")
    eq(timeLeft.font[2], 12, msg .. ": its time left in small type")
    check(button.level > timeLeft.parent.level, msg .. ": the buttons over all of it")
end
eq(castsOf(PC, "party1"), "Abolish Poison party1, Remove Curse party1", "cures: left click Abolish Poison, right click Remove Curse")
eq(castsOf(PC, "player"), "Abolish Poison player, Remove Curse player", "cures: on oneself too")
memberCell(PC, "party1"):click()
eq(#PC.casts .. " " .. table.concat(PC.targeted, " "), "2 party1", "cures: a click on the rest of the cell targets")
PC.cvars.ActionButtonUseKeyDown = "0"
eq(castsOf(PC, "party2"), "Abolish Poison party2, Remove Curse party2", "cures: once too when the game casts on the release")
PC.cvars.ActionButtonUseKeyDown = "1"
-- Out of the spells' range: dimmed.
local function cureAlphas(world)
    return ("%g %g %g"):format(cure(world, "player").place.alpha, cure(world, "party1").place.alpha, cure(world, "party2").place.alpha)
end
PC.party[2].outOfRange = true
PC.advance(0.3)
eq(cureAlphas(PC), "1 1 0.4", "cures: a member out of range dimmed")
PC.enterCombat()
PC.party[1].outOfRange, PC.party[2].outOfRange = true, nil
PC.advance(0.3)
eq(cureAlphas(PC), "1 0.4 1", "cures: the range followed in combat")
local refreshesBefore = cure(PC, "party1").auras.refreshes
PC.setParty({ name = "Lea" })
check(cure(PC, "party1").auras.refreshes > refreshesBefore, "cures: a new member's auras, in combat")
PC.advance(0.3)
eq(cureAlphas(PC), "1 1 1", "cures: the range of the new member")
PC.party[1].far = true
PC.advance(0.3)
eq(cureAlphas(PC), "1 0.4 1", "cures: dimmed too when the member is too far for the game to tell the range")
PC.party[1].far = nil
PC.advance(0.3)
eq(cureAlphas(PC), "1 1 1", "cures: no longer dimmed once back")
PC.leaveCombat()
-- The option.
setSquare(PC, 1, false)
eq(tostring(cure(PC, "party1"):IsVisible()) .. " " .. shownCells(PC) .. " " .. cellWidth(memberCell(PC, "party1")),
    "false player party1 184", "cures: off, the next one in its room")
setSquare(PC, 1, true)
check(cure(PC, "party1"):IsVisible(), "cures: on again at once")
PC.settings.cellHeight:SetValue(48)
eq(size(cure(PC, "party1")) .. " " .. cellWidth(memberCell(PC, "party1")), "36x36 182", "cures: resized with the cells")
PC.settings.cellHeight:SetValue(42)
-- The poisons' spell: the one chosen.
PC.settings.button1Left:SetValue("spell:8946")
eq(castsOf(PC, "party1"), "Cure Poison party1, Remove Curse party1", "cures: Cure Poison chosen, still Remove Curse")
eq(cure(PC, "party1").icons[2].texture, "cure.blp", "cures: the icon of the one chosen")
PC.enterCombat()
PC.settings.button1Left:SetValue("spell:2893")
eq(castsOf(PC, "party1"), "Cure Poison party1, Remove Curse party1", "cures: another choice in combat, not yet")
PC.leaveCombat()
eq(castsOf(PC, "party1"), "Abolish Poison party1, Remove Curse party1", "cures: Abolish Poison chosen, at the end of combat")
for _, key in ipairs({ "button1Left", "button1Right", "button1When", "button2Left", "button2Right", "button3Left", "button3Right", "partySwiftmend", "missingBuffs" }) do
    check(PC.settings[key].initializer.parent == PC.settings.groupFrames.initializer, "cures: " .. key .. " under the group's checkbox")
end
PC.printed = {}
PC.slash("/inst diag")
contains(PC.printed, "Button 1, left click: Abolish Poison", "cures: diag, the poisons")
contains(PC.printed, "Button 1, right click: Remove Curse", "cures: diag, the curses")
PC.slash("/inst diag")
setSquare(PC, 1, false)
PC.printed = {}
PC.slash("/inst diag")
check(not table.concat(PC.printed, "\n"):find("Button 1", 1, true), "cures: diag, nothing on this one")
clean(PC, "cures")
-- The spells known: the squares with the first one, then more as they are learned.
local PL = M.newWorld()
for _, id in ipairs({ 2782, 2893, 8946 }) do PL.spells[id].known = false end
PL.login()
PL.setParty({ name = "Bob" })
eq(shownCells(PL) .. " " .. tostring(cure(PL, "party1"):IsVisible()) .. " " .. cellWidth(memberCell(PL, "party1")),
    "player party1 false 184", "cures: no square before the first spell")
PL.printed = {}
PL.slash("/inst diag")
contains(PL.printed, "Button 1, left click: Abolish Poison, NOT KNOWN", "cures: diag, no spell for the poisons")
contains(PL.printed, "Button 1, right click: Remove Curse, NOT KNOWN", "cures: diag, nor for the curses")
PL.slash("/inst diag")
local function curedTypes(world)
    local list = {}
    for dispelType in pairs(cure(world, "party1").auras.slots.aura.options.candidateFilters.includeDispelTypes) do
        list[#list + 1] = dispelType
    end
    table.sort(list)
    return table.concat(list, " ")
end
PL.spells[8946].known = true
PL.fire("SPELLS_CHANGED")
eq(cure(PL, "party1").icons[2].texture, "cure.blp", "cures: the icon of the first one known")
eq(castsOf(PL, "party1") .. ", " .. curedTypes(PL), "Cure Poison party1, Poison", "cures: Cure Poison first, poisons only, nothing on a right click")
PL.enterCombat()
PL.spells[2893].known, PL.spells[2782].known = true, true
PL.fire("SPELLS_CHANGED")
eq(castsOf(PL, "party1"), "Cure Poison party1", "cures: spells learned in combat, not yet")
PL.leaveCombat()
eq(castsOf(PL, "party1") .. ", " .. curedTypes(PL), "Abolish Poison party1, Remove Curse party1, Curse Poison",
    "cures: the best poison spell and the curses, at the end of combat")
PL.spells[2782].known = false
PL.fire("SPELLS_CHANGED")
eq(castsOf(PL, "party1"), "Abolish Poison party1", "cures: the curses' spell followed alone too")
clean(PL, "cures learned")
-- The range can be unknown.
local PS = M.newWorld({ secret = true })
PS.env.C_Spell.IsSpellInRange = function() return M.secret(false) end
PS.login()
PS.setParty({ name = "Bob" })
PS.advance(1)
eq(cure(PS, "party1").place.alpha, 1, "cures: a secret range not dimmed")
local secretRange = PS.env.C_Spell.IsSpellInRange
PS.env.C_Spell.IsSpellInRange = function() return false end
PS.advance(0.3)
PS.env.C_Spell.IsSpellInRange = secretRange
PS.advance(0.3)
eq(cure(PS, "party1").place.alpha, 1, "cures: no longer dimmed once the range is secret")
clean(PS, "cures, secret")
eq(G.env.InstinctSquare1_player, nil, "warrior: no cures")
end
testCures()

-- 17b. The heals (druids) ------------------------------------------------------------------------------
-- A second square at the end of each cell: a click heals.
local function testHeals()
local function heal(world, name) return world.env["InstinctSquare2_" .. name] or NO_BUTTON end
local function casts(world, name) return castsOf(world, name, heal(world, name)) end
local function cellWidths(world, name)
    local button = memberCell(world, name)
    return ("%g of %g"):format(cellWidth(button), button.width)
end
local HW = M.newWorld()
HW.env.InstinctDB = { button3Left = "none", button3Right = "none" } -- without the third square, tested below
HW.login()
HW.setParty({ name = "Bob", health = 100, healthMax = 100 }, { name = "Lea", health = 50, healthMax = 100 })
for _, name in ipairs(MEMBERS) do
    local square, button, msg = heal(HW, name), memberCell(HW, name), "heals, " .. name
    eq(tostring(square.template) .. " " .. tostring(square.attributes.unit), "SecureActionButtonTemplate " .. name,
        msg .. ": a secure button on this member")
    check(square.parent == button.squaresFrame and square.level > button.level, msg .. ": over the cell's button, it takes the clicks")
    eq(size(square) .. " " .. anchor(square, "LEFT", { [button.squaresFrame] = "button" }), "34x34 LEFT button LEFT 246 0", msg .. ": a square at its end")
    eq(cellWidths(HW, name), "184 of 280", msg .. ": added to the cell and the cures' square, as wide as before")
    eq(table.concat(square.clicks or {}, " "), "LeftButtonDown LeftButtonUp RightButtonDown RightButtonUp",
        msg .. ": left and right clicks, press and release")
    local iconPlace = square.iconPlace
    check(square.place.parent == square and square.place.points[1][1] == "ALL", msg .. ": what it shows over it")
    check(not HW.isProtected(iconPlace) and square.place.level < button.level, msg .. ": it changes in combat, under the buttons")
    eq(table.concat(square.place.regions[5].color, " "), "0.1 0.1 0.1 0.6", msg .. ": dark and discreet at full health")
    eq(idleIcon(square), "rejuvenation.blp 0.35 grey in its place", msg .. ": Rejuvenation's icon, grey and faint, to tell it from the cures'")
    check(square.icons[2].parent == square.place and iconPlace.level > square.place.level, msg .. ": under the bright one")
    eq(size(iconPlace) .. " " .. (texture(iconPlace, "ARTWORK") or {}).texture, "34x34 rejuvenation.blp", msg .. ": Rejuvenation's icon")
end
eq(HW.env.InstinctGroup.width, 280, "heals: the block as wide as its cells")
eq(casts(HW, "party1"), "Rejuvenation party1, Regrowth party1", "heals: left click Rejuvenation, right click Regrowth, by name")
eq(casts(HW, "player"), "Rejuvenation player, Regrowth player", "heals: on oneself too")
eq(castsOf(HW, "party1"), "Abolish Poison party1, Remove Curse party1", "heals: the cures' square as before")
-- Its icon: only without full health, in combat too.
local function icons(world, units)
    local list = {}
    for i, name in ipairs(units or { "player", "party1", "party2" }) do
        list[i] = ("%g"):format(heal(world, name).iconPlace:seenAlpha())
    end
    return table.concat(list, " ")
end
local function health(world, i, values)
    for key, value in pairs(values) do world.party[i][key] = value end
    world.fire("UNIT_HEALTH", "party" .. i)
end
HW.setHealth(HW.player.healthMax)
eq(icons(HW), "0 0 1", "heals: the icon for who lacks health only")
HW.enterCombat()
health(HW, 1, { health = 99 })
health(HW, 2, { health = 100 })
eq(icons(HW), "0 1 0", "heals: in combat too, from the first point missing")
HW.setHealth(1)
eq(icons(HW), "1 1 0", "heals: for oneself too")
eq(casts(HW, "party1"), "Rejuvenation party1, Regrowth party1", "heals: the clicks in combat")
health(HW, 1, { health = 0, dead = true })
eq(icons(HW), "1 0 0", "heals: not for a dead member")
health(HW, 1, { health = 50, dead = false })
HW.party[1].offline = true
HW.fire("UNIT_CONNECTION", "party1")
eq(icons(HW), "1 0 0", "heals: nor for one offline")
HW.party[1].offline = nil
HW.fire("UNIT_CONNECTION", "party1")
HW.party[1].notInRange = true
HW.fire("UNIT_IN_RANGE_UPDATE", "party1")
eq(icons(HW), "1 0.4 0", "heals: out of range, dimmed with the cell")
HW.party[1].notInRange = nil
HW.setParty({ name = "Tom", health = 1, healthMax = 2 })
eq(icons(HW, { "party1" }), "1", "heals: a new member's health, in combat")
setSquare(HW, 2, false)
check(heal(HW, "party1"):IsVisible(), "heals: turned off in combat, not yet")
HW.leaveCombat()
-- The option.
eq(tostring(heal(HW, "party1"):IsVisible()) .. " " .. tostring(heal(HW, "party1").place:IsVisible()) .. " " .. cellWidths(HW, "party1"),
    "false false 184 of 244", "heals: off, without their room")
local percents, percentOf = 0, HW.env.UnitHealthPercent
HW.env.UnitHealthPercent = function(...) percents = percents + 1; return percentOf(...) end
health(HW, 1, { health = 2 })
eq(percents, 1, "heals: off, the health only read for its percentage")
HW.env.UnitHealthPercent = percentOf
HW.printed = {}
setSquare(HW, 2, true)
HW.slash("/inst diag")
contains(HW.printed, "Button 2, left click: Rejuvenation", "heals: diag, the left click")
contains(HW.printed, "Button 2, right click: Regrowth", "heals: diag, the right click")
HW.slash("/inst diag")
eq(tostring(heal(HW, "party1"):IsVisible()) .. " " .. icons(HW, { "party1" }) .. " " .. cellWidths(HW, "party1"), "true 0 184 of 280",
    "heals: on again at once, the health up to date")
setSquare(HW, 1, false)
eq(tostring(cure(HW, "party1"):IsVisible()) .. " " .. tostring(heal(HW, "party1"):IsVisible()) .. " " .. cellWidths(HW, "party1"),
    "false true 184 of 244", "heals: without the cures' squares")
eq(HW.env.InstinctSquare2_pet, nil, "heals: none for the pets")
clean(HW, "heals")
-- In a raid.
local HR = M.newWorld()
HR.env.InstinctDB = { button3Left = "none", button3Right = "none" }
HR.login()
HR.player.group = 1
HR.setRaid(HR.player, { name = "Ann", group = 2, health = 1, healthMax = 2 })
local ann = heal(HR, "raid2")
eq(size(ann) .. " " .. size(ann.iconPlace) .. " " .. cellWidths(HR, "raid2"), "28x46 28x28 100 of 178", "heals: narrower in the raid's other groups")
eq(casts(HR, "raid2") .. ", " .. icons(HR, { "raid2" }), "Rejuvenation raid2, Regrowth raid2, 1", "heals: in a raid too")
clean(HR, "heals, raid")
-- The spells known.
local HL = M.newWorld()
HL.env.InstinctDB = { button3Left = "none", button3Right = "none" }
HL.spells[774].known, HL.spells[8936].known = false, false
HL.login()
HL.setParty({ name = "Bob" })
eq(tostring(heal(HL, "party1"):IsVisible()) .. " " .. cellWidths(HL, "party1"), "false 184 of 244", "heals: no square before the first spell")
HL.printed = {}
HL.slash("/inst diag")
contains(HL.printed, "Button 2, left click: Rejuvenation, NOT KNOWN", "heals: diag, not known")
HL.slash("/inst diag")
HL.spells[774].known = true
HL.fire("SPELLS_CHANGED")
eq(tostring(heal(HL, "party1"):IsVisible()) .. " " .. casts(HL, "party1"), "true Rejuvenation party1", "heals: Rejuvenation first, nothing on a right click")
HL.enterCombat()
HL.spells[8936].known = true
HL.fire("SPELLS_CHANGED")
eq(casts(HL, "party1"), "Rejuvenation party1", "heals: a spell learned in combat, not yet")
HL.leaveCombat()
eq(casts(HL, "party1"), "Rejuvenation party1, Regrowth party1", "heals: at its end")
clean(HL, "heals learned")
-- The health is secret: the game itself makes it an opacity.
local HS = M.newWorld({ secret = true })
HS.login()
HS.setParty({ name = "Bob", health = 1, healthMax = 2 })
eq(icons(HS, { "party1" }), "1", "heals: a secret health, given as it is")
clean(HS, "heals, secret")
end
testHeals()

-- 17c. Healing Touch (druids) --------------------------------------------------------------------------
-- A third square: Healing Touch, and nothing on a right click.
local function testTouch()
local function touch(world, name) return world.env["InstinctSquare3_" .. name] or NO_BUTTON end
-- What its two clicks cast.
local function casts(world, name) return castsOf(world, name, touch(world, name)) end
local TW = M.newWorld()
TW.login()
TW.setParty({ name = "Bob", health = 50, healthMax = 100 }, { name = "Lea", health = 100, healthMax = 100 })
for _, name in ipairs(MEMBERS) do
    local square, button, msg = touch(TW, name), memberCell(TW, name), "touch, " .. name
    eq(tostring(square.template) .. " " .. size(square) .. " " .. anchor(square, "LEFT", { [button.squaresFrame] = "button" }),
        "SecureActionButtonTemplate 34x34 LEFT button LEFT 282 0", msg .. ": a secure button, right of the heals' square")
    check(square.parent == button.squaresFrame and square.level > button.level, msg .. ": over the cell's button, it takes the clicks")
    eq(button.width .. " " .. cellWidth(button), "316 184", msg .. ": added to the cell")
    eq(idleIcon(square), "touch.blp 0.35 grey in its place", msg .. ": Healing Touch's icon, grey and faint")
    eq((texture(square.iconPlace, "ARTWORK") or {}).texture, "touch.blp", msg .. ": then bright")
    check(not TW.isProtected(square.iconPlace), msg .. ": it changes in combat")
end
eq(casts(TW, "party1"), "Healing Touch party1", "touch: a left click casts it on the member, by name, a right one nothing")
eq(casts(TW, "player"), "Healing Touch player", "touch: on oneself too")
-- Its icon: health missing.
local function icons() return touch(TW, "party1").iconPlace:seenAlpha() .. " " .. touch(TW, "party2").iconPlace:seenAlpha() end
eq(icons(), "1 0", "touch: the icon for who lacks health only")
TW.enterCombat()
TW.party[2].health = 10
TW.fire("UNIT_HEALTH", "party2")
eq(icons(), "1 1", "touch: in combat too")
eq(casts(TW, "party2"), "Healing Touch party2", "touch: the click in combat")
TW.leaveCombat()
TW.printed = {}
TW.slash("/inst diag")
contains(TW.printed, "Button 3, left click: Healing Touch", "touch: diag, on")
check(not table.concat(TW.printed, "\n"):find("Button 3, right", 1, true), "touch: diag, nothing on a right click")
TW.slash("/inst diag")
-- The option, and the other squares off.
setSquare(TW, 2, false)
eq(anchor(touch(TW, "party1"), "LEFT", { [memberCell(TW, "party1").squaresFrame] = "button" }) .. " " .. memberCell(TW, "party1").width,
    "LEFT button LEFT 246 0 280", "touch: without the heals' square, in its place")
TW.party[1].health = 100
TW.fire("UNIT_HEALTH", "party1")
eq(icons(), "0 1", "touch: its icon without the heals' square too")
setSquare(TW, 3, false)
eq(tostring(touch(TW, "party1"):IsVisible()) .. " " .. tostring(touch(TW, "party1").place:IsVisible()) .. " " .. memberCell(TW, "party1").width,
    "false false 244", "touch: off, without its room")
setSquare(TW, 3, true)
-- In the other group of a raid of 10 too; not in a bigger raid, which lacks the room.
setSquare(TW, 2, true)
TW.player.group = 1
local ann, cid = { name = "Ann", group = 2, health = 50, healthMax = 100 }, { name = "Cid", group = 2, health = 100, healthMax = 100 }
TW.setRaid(TW.player, ann)
local function raidTouch(name)
    local square, button = touch(TW, name), memberCell(TW, name)
    local placeShows = square.place ~= nil and square.place:IsVisible() -- not created while it never showed
    return ("%s %s %g of %g"):format(tostring(square:IsVisible()), tostring(placeShows), cellWidth(button), button.width)
end
local hers = touch(TW, "raid2")
eq(raidTouch("raid2") .. ", " .. size(hers) .. " " .. size(hers.iconPlace) .. " "
    .. anchor(hers, "LEFT", { [memberCell(TW, "raid2").squaresFrame] = "button" }),
    "true true 100 of 208, 28x46 28x28 LEFT button LEFT 180 0", "touch: in a raid of 10, right of the other group's heals, narrower")
eq(TW.env.InstinctRaid.width .. " " .. tostring(touch(TW, "player"):IsVisible()), "208 true", "touch: the other group's column wider, one's own as before")
eq(casts(TW, "raid2"), "Healing Touch raid2", "touch: in the other group, the same click")
eq(hers.iconPlace:seenAlpha(), 1, "touch: in the other group, the icon for who lacks health")
ann.health = 100
TW.fire("UNIT_HEALTH", "raid2")
eq(hers.iconPlace:seenAlpha(), 0, "touch: in the other group, gone at full health")
cid.health = 1
TW.setRaid(TW.player, ann, cid)
eq(raidTouch("raid3") .. " " .. touch(TW, "raid3").iconPlace:seenAlpha(), "true true 100 of 208 1", "touch: a new member")
TW.enterCombat()
TW.setRaid(TW.player, ann, cid, { name = "Dan", group = 3 })
eq(raidTouch("raid2"), "true true 100 of 208", "touch: a third group during a fight, not yet")
TW.leaveCombat()
eq(raidTouch("raid2") .. ", " .. raidTouch("raid4"), "false false 100 of 178, false false 100 of 178", "touch: with a third group, in none of the others")
eq(casts(TW, "raid2") .. tostring(touch(TW, "player"):IsVisible()), "true", "touch: no click there, still in one's own group")
TW.setRaid(TW.player, ann, cid)
eq(raidTouch("raid2"), "true true 100 of 208", "touch: back with two groups")
setSquare(TW, 3, false)
eq(raidTouch("raid2"), "false false 100 of 178", "touch: off in the options, in the other group too")
setSquare(TW, 3, true)
clean(TW, "touch")
-- Unlearned, then learned.
local TT = M.newWorld()
TT.login()
TT.spells[5185].known = false
TT.fire("SPELLS_CHANGED")
eq(tostring(touch(TT, "player"):IsVisible()) .. " " .. memberCell(TT, "player").width, "false 280", "touch: not without the spell")
TT.slash("/inst diag")
contains(TT.printed, "Button 3, left click: Healing Touch, NOT KNOWN", "touch: diag, not known")
TT.slash("/inst diag")
TT.spells[5185].known = true
TT.fire("SPELLS_CHANGED")
eq(tostring(touch(TT, "player"):IsVisible()) .. " " .. casts(TT, "player"), "true Healing Touch player", "touch: once learned")
clean(TT, "touch, learned")
end
testTouch()

-- 17c1. What the squares' clicks cast, in the options (druids) -------------------------------------------
-- What a square shows follows the spells chosen.
local function testSquareChoices()
local function square(world, number, name) return world.env["InstinctSquare" .. number .. "_" .. name] or NO_BUTTON end
local choose = setClicks
-- Its clicks; its icon, how bright; what it cures, "-" for nothing.
local function state(world, number, name)
    local this = square(world, number, name)
    if not this:IsVisible() then return "hidden" end
    local types = {}
    if this.auras and this.auras:IsVisible() then
        for dispelType in pairs(this.auras.slots.aura.options.candidateFilters.includeDispelTypes) do types[#types + 1] = dispelType end
        table.sort(types)
    end
    return ("%s | %s %g | %s"):format(castsOf(world, name, this), tostring(this.icons[1].texture), this.iconPlace:seenAlpha(),
        types[1] and table.concat(types, " ") or "-")
end
local CW = M.newWorld()
CW.spells[467].known = true
CW.login()
CW.setParty({ name = "Bob", health = 50, healthMax = 100 }, { name = "Lea", health = 100, healthMax = 100 })
-- The choices.
local labels, values = {}, {}
for i, choice in ipairs(CW.settings.button2Right.initializer.options()) do labels[i], values[i] = choice.label, choice.value end
eq(table.concat(values, " "), "none spell:2893 spell:8946 spell:2782 spell:774 spell:8936 spell:5185 spell:18562 spell:408120 "
    .. "spell:467 spell:1126 spell:22812 spell:29166 item:11832 item:118 item:6948",
    "squares: nothing, the druid's cures and heals, the other spells known but those that harm, then the items with a use")
eq(labels[1] .. ", " .. labels[2] .. ", " .. labels[10] .. ", " .. labels[15], "Nothing, |Tabolish.blp:16|t Abolish Poison, |Tthorns.blp:16|t Thorns, |T134829:16|t Minor Healing Potion",
    "squares: their icons and names")
eq(labels[8], "|Tswiftmend.blp:16|t |cff808080Swiftmend|r", "squares: in grey, those not known")
CW.spells[18562].known = true
CW.fire("SPELLS_CHANGED")
eq(CW.settings.button3Left.initializer.options()[8].label, "|Tswiftmend.blp:16|t Swiftmend", "squares: no longer once learned")
CW.spells[18562].known = nil
CW.fire("SPELLS_CHANGED")
local titles = {}
for _, world in ipairs({ CW, F }) do
    for number = 1, 3 do
        titles[#titles + 1] = world.settings["button" .. number .. "Left"].name .. ", " .. world.settings["button" .. number .. "Right"].name
    end
end
eq(titles[1] .. "; " .. titles[3] .. "; " .. titles[5], "Button 1, left click, Button 1, right click; Button 3, left click, Button 3, right click; Bouton 2, clic gauche, Bouton 2, clic droit",
    "squares: the options' names")
for number, expected in ipairs({ false, false, true, true }) do
    eq(CW.settings["button" .. number .. "Left"].initializer.tooltip:find("From the third one on", 1, true) ~= nil, expected,
        "squares: where the third one shows, in the description of the button " .. number)
end
-- By default.
eq(state(CW, 1, "party1"), "Abolish Poison party1, Remove Curse party1 | abolish.blp 0 | Curse Poison", "squares: the first one cures")
eq(state(CW, 2, "party1"), "Rejuvenation party1, Regrowth party1 | rejuvenation.blp 1 | -", "squares: the second one heals")
eq(square(CW, 2, "party1").auras, nil, "squares: nothing to look for the debuffs in a square that doesn't cure")
-- A heal in the first one: as the second one.
choose(CW, 1, 774, 0)
eq(state(CW, 1, "party1") .. "; " .. state(CW, 1, "party2"), "Rejuvenation party1 | rejuvenation.blp 1 | -; Rejuvenation party2 | rejuvenation.blp 0 | -",
    "squares: a heal in the first one, nothing on its right click")
eq(square(CW, 1, "party1").icons[2].texture, "rejuvenation.blp", "squares: its icon at rest too")
local function dims(number) return square(CW, number, "party1").place.alpha end
CW.party[1].outOfRange = true -- of the 30 yards
CW.advance(0.3)
eq(dims(1) .. " " .. dims(2), "1 1", "squares: the heals, not dimmed out of 30 yards")
CW.party[1].notInRange = true -- of the 40 yards
CW.fire("UNIT_IN_RANGE_UPDATE", "party1")
eq(dims(1) .. " " .. dims(2), "0.4 0.4", "squares: the heals, dimmed out of 40 yards")
-- A cure back in it, while the member is out of both ranges, then back in them.
choose(CW, 1, 2782, 0)
CW.advance(0.3)
eq(state(CW, 1, "party1") .. " " .. dims(1), "Remove Curse party1 | curse.blp 0 | Curse 0.4", "squares: a cure, for its debuffs only, dimmed at the next check")
CW.party[1].notInRange = nil
CW.fire("UNIT_IN_RANGE_UPDATE", "party1")
eq(dims(1) .. " " .. dims(2), "0.4 1", "squares: back in the heals' range only")
choose(CW, 2, 467, 0)
eq(dims(2), 0.4, "squares: another spell there, dimmed at once")
choose(CW, 2, 774, 8936)
eq(dims(2), 1, "squares: a heal again, no longer")
choose(CW, 2, 467, 0)
eq(dims(2), 0.4, "squares: the other spell back, dimmed again")
choose(CW, 2, 774, 8936)
CW.party[1].outOfRange = nil
CW.advance(0.3)
eq(dims(1), 1, "squares: back in both")
-- A heal and a cure in the same one, each way.
choose(CW, 2, 8936, 2893)
eq(state(CW, 2, "party1"), "Regrowth party1, Abolish Poison party1 | regrowth.blp 1 | Poison", "squares: heals and cures")
choose(CW, 2, 8946, 774)
eq(state(CW, 2, "party1") .. "; " .. state(CW, 2, "party2"),
    "Cure Poison party1, Rejuvenation party1 | cure.blp 1 | Poison; Cure Poison party2, Rejuvenation party2 | cure.blp 0 | Poison", "squares: cures and heals")
local debuff = square(CW, 2, "party1").auras.slots.aura.frame
check(debuff.bound.icon.parent.level > square(CW, 2, "party1").iconPlace.level, "squares: the debuff over the spell's icon")
-- Neither: always bright, dimmed out of 30 yards.
choose(CW, 2, 467, 29166)
eq(state(CW, 2, "party1") .. "; " .. state(CW, 2, "party2"), "Thorns party1, Innervate party1 | thorns.blp 1 | -; Thorns party2, Innervate party2 | thorns.blp 1 | -",
    "squares: another spell, bright whatever the health, the debuffs no longer looked for")
CW.party[1].outOfRange = true
CW.advance(0.3)
eq(dims(2) .. " " .. dims(3), "0.4 1", "squares: another spell, dimmed out of 30 yards")
CW.party[1].outOfRange = nil
CW.advance(0.3)
-- Nothing on the left click: the right one's icon.
choose(CW, 2, 0, 467)
eq(state(CW, 2, "party1"), "Thorns party1 | thorns.blp 1 | -", "squares: the right click alone")
-- Nothing at all: no square, nor its room.
local function widths() return cellWidth(memberCell(CW, "party1")) .. " of " .. memberCell(CW, "party1").width end
eq(widths(), "184 of 316", "squares: the three")
choose(CW, 2, 0, 0)
eq(state(CW, 2, "party1") .. " " .. widths(), "hidden 184 of 280", "squares: nothing on both clicks, hidden")
choose(CW, 2, 20484, 437138)
eq(state(CW, 2, "party1") .. " " .. widths(), "hidden 184 of 280", "squares: nor with spells not known")
-- The right click's icon in the corner: over the bright icon, the idle one, then the debuff's.
local function corners(number)
    local list = {}
    for i, corner in ipairs(square(CW, number, "party1").corners) do
        list[i] = corner.shown and tostring(corner.icon.texture) or "-"
    end
    return table.concat(list, " ")
end
choose(CW, 1, 2893, 2782)
choose(CW, 2, 774, 8936)
choose(CW, 3, 5185, 0)
eq(corners(1) .. ", " .. corners(3), "curse.blp curse.blp curse.blp, - -", "corner: the right click's icon, none without it")
eq(table.concat({ corners(2):match("^(%S+) (%S+)") }, " "), "regrowth.blp regrowth.blp", "corner: in the heals' square")
do
    local this, button = square(CW, 1, "party1"), memberCell(CW, "party1")
    local bright, idle, over = unpack(this.corners)
    for i, corner in ipairs(this.corners) do
        local from, to = corner.points[1], corner.points[2]
        eq(#corner.points .. " " .. from[1] .. " " .. tostring(from[2] == this.iconPlace) .. " " .. from[3] .. " " .. to[1] .. " "
            .. tostring(to[2] == this.iconPlace) .. " " .. to[3], "2 TOPLEFT true CENTER BOTTOMRIGHT true BOTTOMRIGHT",
            "corner " .. i .. ": the bottom right quarter of the icon")
        check(corner.level < button.level and not CW.isProtected(corner), "corner " .. i .. ": under the cell's button, seen in combat too")
    end
    check(bright.parent == this.iconPlace and bright.level > this.iconPlace.level, "corner: the bright one comes and goes with the bright icon")
    eq(bright.icon.alpha .. " " .. tostring(bright.icon.desaturated), "1 nil", "corner: bright")
    check(idle.parent == this.place and idle.level > this.place.level and idle.level < this.iconPlace.level,
        "corner: the idle one over the idle icon, under the bright one")
    eq(idle.icon.alpha .. " " .. tostring(idle.icon.desaturated), "0.35 true", "corner: the idle one grey and faint")
    local backdrop
    for _, region in ipairs(idle.regions) do
        if region.layer == "BACKGROUND" and region.points[1][1] == "ALL" then backdrop = table.concat(region.color, " ") end
    end
    eq(backdrop, "0 0 0 1", "corner: on black, the icon under it doesn't show through")
    local cured = this.auras.slots.aura.frame
    check(over.parent == cured and over.level > cured.bound.icon.parent.level, "corner: the debuff's, over its icon, doesn't blink")
    check(cured.bound.duration.parent.level > over.level, "corner: the time left over it")
end
choose(CW, 1, 2893, 774)
eq(corners(1), "rejuvenation.blp rejuvenation.blp rejuvenation.blp", "corner: another spell")
CW.settings.button1Right:SetValue("item:118")
eq(corners(1), "134829 134829 134829", "corner: an item")
choose(CW, 1, 0, 2782)
eq(corners(1) .. " " .. tostring(square(CW, 1, "party1").icons[1].texture), "- - - curse.blp", "corner: none with a right click only, whose icon is the big one")
choose(CW, 1, 2893, 20484)
eq(corners(1), "- - -", "corner: none for a spell not known")
-- Nature's Swiftness: a spell like any other.
CW.spells[17116].known = true
choose(CW, 2, 17116, 774)
eq(castsOf(CW, "party1", square(CW, 2, "party1")) .. " " .. tostring(square(CW, 2, "party1").icons[1].texture),
    "Nature's Swiftness party1, Rejuvenation party1 swiftness.blp", "squares: Nature's Swiftness alone")
CW.spells[17116].known = nil
choose(CW, 2, 774, 8936)
-- In combat: at its end.
CW.enterCombat()
choose(CW, 2, 8936, 0)
check(state(CW, 2, "party1"):find("^Rejuvenation party1"), "squares: chosen in combat, not yet")
CW.leaveCombat()
eq(state(CW, 2, "party1"), "Regrowth party1 | regrowth.blp 1 | -", "squares: at the end of combat")
-- The range is checked only for what shows it.
local checks, inRange = 0, CW.env.C_Spell.IsSpellInRange
CW.env.C_Spell.IsSpellInRange = function(...) checks = checks + 1; return inRange(...) end
choose(CW, 1, 774, 0)
CW.settings.missingBuffs:SetValue(false)
CW.advance(0.9)
eq(checks, 0, "squares: no range checked with heals only")
CW.settings.missingBuffs:SetValue(true)
CW.party[2].outOfRange = true
CW.advance(0.3)
eq(checks .. " " .. memberCell(CW, "party2").missingBuff.alpha .. " " .. square(CW, 1, "party2").place.alpha, "2 0.4 1", "squares: once per member for Mark of the Wild's icon")
CW.spells[408120] = nil
eq(#CW.settings.button1Left.initializer.options(), #values - 1, "squares: a spell that the game doesn't have, not in the list")
clean(CW, "squares' choices")
-- The health is secret: the same.
local CS = M.newWorld({ secret = true })
CS.login()
CS.setParty({ name = "Bob", health = 1, healthMax = 2 })
choose(CS, 1, 5185, 2782)
eq(state(CS, 1, "party1"), "Healing Touch party1, Remove Curse party1 | touch.blp 1 | Curse", "squares: a secret health, a heal in the first one")
clean(CS, "squares' choices, secret")
end
testSquareChoices()

-- 17c2. The square buttons of every class: as many as have something to do ---------------------------------
local function testButtons()
local function square(world, number, name) return world.env["InstinctSquare" .. number .. "_" .. name] or NO_BUTTON end
-- Those that show on a member, with what their clicks do.
local function buttonsOf(world, name)
    local list = {}
    for number = 1, 7 do
        if square(world, number, name):IsVisible() then list[#list + 1] = number .. ": " .. castsOf(world, name, square(world, number, name)) end
    end
    return table.concat(list, "; ")
end
-- The buttons whose settings the options show.
local function offered(world)
    local list = {}
    for number = 1, 6 do
        local left, right = world.settings["button" .. number .. "Left"].initializer, world.settings["button" .. number .. "Right"].initializer
        eq(left:ShouldShow(), right:ShouldShow(), "buttons: both clicks of the button " .. number .. " in the options, or none")
        if left:ShouldShow() then list[#list + 1] = number end
    end
    return table.concat(list, " ")
end
local function choicesOf(world, key)
    local list, labels = {}, {}
    for _, choice in ipairs(world.settings[key].initializer.options()) do list[#list + 1], labels[choice.value] = choice.value, choice.label end
    return table.concat(list, " "), labels
end
local function typesOf(this)
    local list = {}
    for dispelType in pairs(this.auras.slots.aura.options.candidateFilters.includeDispelTypes) do list[#list + 1] = dispelType end
    table.sort(list)
    return table.concat(list, " ")
end
local WB = M.newWorld({ class = "WARRIOR" })
WB.spells = {
    [355] = { name = "Taunt", known = true, harmful = true },
    [6673] = { name = "Battle Shout", texture = "shout.blp" },
    [5242] = { name = "Battle Shout", known = true, lowRank = true, texture = "shout.blp" },
    [6192] = { name = "Battle Shout", known = true, texture = "shout.blp" },
}
WB.login()
WB.setParty({ name = "Bob", health = 1, healthMax = 2 })
-- Nothing by default.
eq(buttonsOf(WB, "party1") .. offered(WB), "1", "buttons, warrior: none by default, the first one's settings only")
eq(cellWidth(memberCell(WB, "party1")) .. " of " .. memberCell(WB, "party1").width, "220 of 244", "buttons, warrior: no room taken")
eq(choicesOf(WB, "button1Left"), "none spell:6192 item:11832 item:118 item:6948", "buttons, warrior: the spells known but those that harm, and the items")
WB.printed = {}
WB.slash("/inst diag")
contains(WB.printed, "Buttons: none", "buttons, warrior: diag, none")
check(not table.concat(WB.printed, "\n"):find("Swift", 1, true), "buttons, warrior: diag, nothing of the druids'")
WB.slash("/inst diag")
-- One, then two: the next one's settings each time.
setClicks(WB, 1, "item:118", 0)
eq(buttonsOf(WB, "party1") .. " " .. offered(WB), "1: item:118 party1 1 2", "buttons, warrior: an item, used on the member")
eq(buttonsOf(WB, "player"), "1: item:118 player", "buttons, warrior: on oneself too")
eq(cellWidth(memberCell(WB, "party1")) .. " of " .. memberCell(WB, "party1").width, "184 of 244", "buttons, warrior: the cell leaves the first one its room")
check(WB.env.InstinctSquaresToggle:IsVisible(), "buttons, warrior: the button that hides them too")
local potion = square(WB, 1, "party1")
eq(tostring(potion.icons[1].texture) .. " " .. potion.iconPlace:seenAlpha(), "134829 1", "buttons, warrior: an item's icon, bright")
setClicks(WB, 2, 6192, "item:6948")
eq(buttonsOf(WB, "party1") .. " " .. offered(WB), "1: item:118 party1; 2: Battle Shout party1, item:6948 party1 1 2 3", "buttons, warrior: two")
eq(cellWidth(memberCell(WB, "party1")) .. " of " .. memberCell(WB, "party1").width, "184 of 280", "buttons, warrior: the second one's room added")
-- The items follow the cell's range, 40 yards; a spell has its own.
WB.party[1].notInRange = true
WB.fire("UNIT_IN_RANGE_UPDATE", "party1")
WB.advance(0.3)
eq(potion.place.alpha .. " " .. square(WB, 2, "party1").place.alpha, "0.4 1", "buttons, warrior: an item dimmed with the cell")
WB.party[1].notInRange, WB.party[1].outOfRange = nil, true
WB.fire("UNIT_IN_RANGE_UPDATE", "party1")
WB.advance(0.3)
eq(potion.place.alpha .. " " .. square(WB, 2, "party1").place.alpha, "1 0.4", "buttons, warrior: a spell dimmed by its own range")
WB.party[1].outOfRange = nil
WB.printed = {}
WB.slash("/inst diag")
contains(WB.printed, "Button 1, left click: Minor Healing Potion", "buttons, warrior: diag, an item")
contains(WB.printed, "Button 2, left click: Battle Shout", "buttons, warrior: diag, a spell")
check(not table.concat(WB.printed, "\n"):find("Button 1, right", 1, true), "buttons, warrior: diag, not a click without anything")
WB.slash("/inst diag")
-- A spell chosen at a rank that is no longer the highest one: cast by name, and still the choice shown.
WB.settings.button2Left:SetValue("spell:5242")
eq(choicesOf(WB, "button2Left"), "none spell:5242 item:11832 item:118 item:6948", "buttons, warrior: a lower rank chosen, in place of the highest one")
eq(choicesOf(WB, "button1Left"), "none spell:6192 item:11832 item:118 item:6948", "buttons, warrior: the highest one for another click")
check(buttonsOf(WB, "party1"):find("2: Battle Shout party1", 1, true), "buttons, warrior: a lower rank chosen, cast by name")
-- An item without any left, still in the list.
WB.settings.button1Right:SetValue("item:3385")
eq(choicesOf(WB, "button1Right"), "none spell:6192 item:11832 item:118 item:6948 item:3385", "buttons, warrior: an item without any left, still chosen")
WB.settings.button1Right:SetValue("none")
-- As many as six; the third one and the next ones in a small raid only.
for number = 3, 6 do setClicks(WB, number, "item:118", 0) end
eq(select(2, buttonsOf(WB, "party1"):gsub("party1;?", "")) .. ", " .. offered(WB), "7, 1 2 3 4 5 6", "buttons, warrior: six at most")
eq(memberCell(WB, "party1").width, 424, "buttons, warrior: the room of the six")
WB.player.group = 1
WB.setRaid(WB.player, { name = "Ann", group = 2 })
check(square(WB, 6, "raid2"):IsVisible(), "buttons, warrior: all in the other group of a raid of 10")
WB.setRaid(WB.player, { name = "Ann", group = 2 }, { name = "Cid", group = 3 })
eq(tostring(square(WB, 2, "raid2"):IsVisible()) .. " " .. tostring(square(WB, 3, "raid2"):IsVisible()) .. " " .. tostring(square(WB, 6, "player"):IsVisible()),
    "true false true", "buttons, warrior: two in those of a bigger raid, all in one's own group")
eq(#memberCell(WB, "raid3").squares, 2, "buttons, warrior: none created for nothing")
WB.setParty({ name = "Bob" })
-- Fewer: those before the last one used stay in the options.
for _, number in ipairs({ 1, 2, 3, 5, 6 }) do setClicks(WB, number, 0, 0) end
eq(buttonsOf(WB, "party1") .. ", " .. offered(WB), "4: item:118 party1, 1 2 3 4 5", "buttons, warrior: the fourth one alone")
eq(anchor(square(WB, 4, "party1"), "LEFT", { [memberCell(WB, "party1").squaresFrame] = "button" }), "LEFT button LEFT 210 0", "buttons, warrior: in the first one's place")
setClicks(WB, 4, 0, 0)
eq(buttonsOf(WB, "party1") .. offered(WB) .. " " .. tostring(WB.env.InstinctSquaresToggle:IsVisible()), "1 false", "buttons, warrior: none again")
-- In combat: at its end.
WB.enterCombat()
setClicks(WB, 1, "item:118", 0)
eq(buttonsOf(WB, "party1") .. ", " .. offered(WB), ", 1 2", "buttons, warrior: added in combat, not yet, but in the options")
WB.leaveCombat()
eq(buttonsOf(WB, "party1"), "1: item:118 party1", "buttons, warrior: at the end of combat")
clean(WB, "buttons, warrior")
-- The druid's first three, and one more in the options.
local DB = M.newWorld()
DB.login()
eq(offered(DB), "1 2 3 4", "buttons, druid: three by default, and the next one in the options")
clean(DB, "buttons, druid")
-- What the other classes cure and heal. A cure not known yet: the one before it.
local PB = M.newWorld({ class = "PRIEST" })
PB.spells = { [527] = { name = "Dispel Magic", known = true, harmful = true }, [528] = { name = "Cure Disease", known = true },
              [552] = { name = "Abolish Disease" }, [139] = { name = "Renew", known = true, lowRank = true },
              [6074] = { name = "Renew", known = true }, [1243] = { name = "Power Word: Fortitude", known = true } }
PB.login()
PB.setParty({ name = "Bob", health = 1, healthMax = 2 }, { name = "Lea", health = 2, healthMax = 2 })
local values, labels = choicesOf(PB, "button1Left")
eq(values, "none spell:527 spell:552 spell:528 spell:139 spell:1243 item:11832 item:118 item:6948", "buttons, priest: the cures and the heals first, those the game has")
eq(labels["spell:552"], "|Tnil:16|t |cff808080Abolish Disease|r", "buttons, priest: in grey, one not known")
setClicks(PB, 1, 527, 552)
setClicks(PB, 2, 139, 1243)
eq(buttonsOf(PB, "party1"), "1: Dispel Magic party1, Cure Disease party1; 2: Renew party1, Power Word: Fortitude party1", "buttons, priest: their clicks")
eq(typesOf(square(PB, 1, "party1")), "Disease Magic", "buttons, priest: blinks for the magic and the diseases")
eq(square(PB, 2, "party1").iconPlace:seenAlpha() .. " " .. square(PB, 2, "party2").iconPlace:seenAlpha(), "1 0", "buttons, priest: lit for who lacks health")
PB.spells[552].known = true
PB.fire("SPELLS_CHANGED")
eq(buttonsOf(PB, "party2"), "1: Dispel Magic party2, Abolish Disease party2; 2: Renew party2, Power Word: Fortitude party2", "buttons, priest: the new one once learned")
clean(PB, "buttons, priest")
local PP = M.newWorld({ class = "PALADIN" })
PP.spells = { [1152] = { name = "Purify", known = true }, [4987] = { name = "Cleanse" }, [20473] = { name = "Devotion", known = true } }
PP.env.InstinctDB = { button1Left = "spell:4987" }
PP.login()
PP.setParty({ name = "Bob" })
eq(buttonsOf(PP, "party1") .. ", " .. typesOf(square(PP, 1, "party1")), "1: Purify party1, Disease Poison", "buttons, paladin: Purify until Cleanse is learned")
PP.spells[4987].known = true
PP.fire("SPELLS_CHANGED")
eq(buttonsOf(PP, "party1") .. ", " .. typesOf(square(PP, 1, "party1")), "1: Cleanse party1, Disease Magic Poison", "buttons, paladin: then Cleanse, for the magic too")
-- Another spell, forgotten then learned again.
setClicks(PP, 2, 20473, 0)
check(square(PP, 2, "party1"):IsVisible(), "buttons, paladin: another spell")
PP.spells[20473].known = false
PP.fire("SPELLS_CHANGED")
check(not square(PP, 2, "party1"):IsVisible(), "buttons, paladin: not once forgotten")
eq(choicesOf(PP, "button2Left"), "none spell:4987 spell:1152 item:11832 item:118 item:6948 spell:20473", "buttons, paladin: still in the list, as chosen")
PP.spells[20473].known = true
PP.fire("SPELLS_CHANGED")
check(square(PP, 2, "party1"):IsVisible(), "buttons, paladin: back once learned again")
clean(PP, "buttons, paladin")
end
testButtons()

-- 17c3. What lights each button up, in the options ------------------------------------------------------
local function testConditions()
local function square(world, number, name) return world.env["InstinctSquare" .. number .. "_" .. name] or NO_BUTTON end
local WN = M.newWorld()
WN.spells[1058] = { name = "Rejuvenation", known = true, lowRank = true, texture = "rejuvenation.blp" }
WN.spells[1430] = { name = "Rejuvenation" }
WN.login()
WN.setParty({ name = "Bob", health = 50, healthMax = 100 }, { name = "Lea", health = 100, healthMax = 100 })
local function when(number, value) WN.settings["button" .. number .. "When"]:SetValue(value) end
local function setHealthOf(number, value)
    WN.party[number].health = value
    WN.fire("UNIT_HEALTH", "party" .. number)
end
-- On both members, its icon: 1 bright, 0 idle; then the debuffs looked for, and whether the player's spell is.
local function lit(number)
    local this, types = square(WN, number, "party1"), {}
    if this.auras and this.auras:IsVisible() then
        for dispelType in pairs(this.auras.slots.aura.options.candidateFilters.includeDispelTypes) do types[#types + 1] = dispelType end
        table.sort(types)
    end
    return ("%g %g %s%s"):format(this.iconPlace:seenAlpha(), square(WN, number, "party2").iconPlace:seenAlpha(),
        types[1] and table.concat(types, " ") or "-", this.cover and this.cover:IsVisible() and " +" or "")
end
-- The options.
local function choicesOf(world)
    local list = {}
    for i, choice in ipairs(world.settings.button1When.initializer.options()) do list[i] = choice.value .. " " .. choice.label end
    return table.concat(list, ", ")
end
eq(choicesOf(WN), "auto Automatic, always Always, health:100 Health under 100%, health:90 Health under 90%, health:75 Health under 75%, "
    .. "health:50 Health under 50%, health:35 Health under 35%, debuff:Poison Poison, debuff:Curse Curse, debuff:Disease Disease, "
    .. "debuff:Magic Magic, absent My spell missing", "conditions: the choices")
contains({ choicesOf(F) }, "auto Automatique, always Toujours, health:100 Vie sous 100 %, ", "conditions: in French")
contains({ choicesOf(F) }, "debuff:Poison Poison, debuff:Curse Malédiction, debuff:Disease Maladie, debuff:Magic Magie, absent Mon sort est absent",
    "conditions: the debuffs in French")
eq(WN.settings.button2When.name .. ", " .. F.settings.button2When.name, "Button 2, lights up, Bouton 2, s'allume", "conditions: the options' names")
local function offered()
    local list = ""
    for number = 1, 6 do list = list .. (WN.settings["button" .. number .. "When"].initializer:ShouldShow() and number or "") end
    return list
end
eq(offered(), "123", "conditions: for the buttons set up only")
setClicks(WN, 4, 0, 467)
setClicks(WN, 1, 0, 0)
eq(offered(), "234", "conditions: with a right click alone too, not for one with nothing")
setClicks(WN, 4, 0, 0)
setClicks(WN, 1, 2893, 2782)
-- By default, by the clicks.
eq(lit(1) .. ", " .. lit(2) .. ", " .. lit(3), "0 0 Curse Poison, 1 0 -, 1 0 -", "conditions: automatic")
-- Always.
when(1, "always")
when(2, "always")
eq(lit(1) .. ", " .. lit(2), "1 1 -, 1 1 -", "conditions: always, a cure and a heal")
-- Under a threshold of health.
for _, threshold in ipairs({ 100, 90, 75, 50, 35 }) do
    when(3, "health:" .. threshold)
    setHealthOf(1, threshold - 1)
    setHealthOf(2, threshold)
    eq(lit(3), "1 0 -", "conditions: health under " .. threshold .. "%")
end
when(1, "health:50")
setHealthOf(1, 40)
eq(lit(1) .. ", " .. lit(3), "1 1 -, 0 0 -", "conditions: a cure by the health, each button its threshold")
setHealthOf(1, 34)
eq(lit(1) .. ", " .. lit(3), "1 1 -, 1 0 -", "conditions: under both")
WN.party[1].dead = true
WN.fire("UNIT_HEALTH", "party1")
eq(lit(1) .. ", " .. lit(3), "0 1 -, 0 0 -", "conditions: not for the dead")
WN.party[1].dead = nil
setHealthOf(1, 40)
-- Read once for the buttons with the same threshold in a row.
local percents, percentOf = 0, WN.env.UnitHealthPercent
WN.env.UnitHealthPercent = function(...) percents = percents + 1; return percentOf(...) end
when(2, "health:50")
percents = 0
setHealthOf(1, 41)
eq(percents, 3, "conditions: the health read for its percentage, and once by threshold")
WN.env.UnitHealthPercent = percentOf
-- A type of debuff, whatever the clicks do.
for _, dispelType in ipairs({ "Poison", "Curse", "Disease", "Magic" }) do
    when(2, "debuff:" .. dispelType)
    eq(lit(2), "0 0 " .. dispelType, "conditions: " .. dispelType .. ", not the health")
end
WN.settings.button2Left:SetValue("item:118")
eq(lit(2), "0 0 Magic", "conditions: a debuff for an item")
WN.settings.button2Left:SetValue("spell:774")
-- The player's spell missing.
when(2, "absent")
eq(lit(2), "1 1 - +", "conditions: my spell missing, whatever the health")
local this, button = square(WN, 2, "party1"), memberCell(WN, "party1")
local function ranks()
    local list = {}
    for id in pairs(this.cover.slots.aura.options.candidateFilters.includeSpellIDs) do list[#list + 1] = id end
    table.sort(list)
    return table.concat(list, " ")
end
eq(tostring(this.cover.unit) .. " " .. this.cover.slots.aura.filter .. " " .. ranks(), "party1 HELPFUL|PLAYER 774 1058",
    "conditions: the player's own, at any rank known, of the left click")
WN.spells[1430].known = true
WN.fire("SPELLS_CHANGED")
eq(ranks(), "774 1058 1430", "conditions: a rank just learned")
local applied, setUp = 0, WN.ns.groupFrames.applySettings
WN.ns.groupFrames.applySettings = function(...) applied = applied + 1; return setUp(...) end
WN.fire("SPELLS_CHANGED")
eq(applied, 0, "conditions: nothing done again without a new one")
WN.ns.groupFrames.applySettings = setUp
do
    local found = this.cover.slots.aura.frame
    local cover, corner, timeLeft = this.icons[3].parent, this.corners[#this.corners], found.bound.duration
    check(cover.parent == found and found.points[1][1] == "ALL" and found.points[1][2] == this.iconPlace, "conditions: once there, it covers the icon")
    check(cover.level > this.corners[1].level and timeLeft.parent.level > corner.level and timeLeft.parent.level < button.level
        and corner.parent == cover, "conditions: over the bright icons, with its time left, under the cell's button")
    eq(table.concat((texture(cover, "BACKGROUND") or {}).color or {}, " "), "0 0 0 1", "conditions: the bright icon doesn't show through")
    eq(("%s %g %s, %s %g %s"):format(this.icons[3].texture, this.icons[3].alpha, tostring(this.icons[3].desaturated),
        corner.icon.texture, corner.icon.alpha, tostring(corner.icon.desaturated)),
        "rejuvenation.blp 0.35 true, regrowth.blp 0.35 true", "conditions: as with nothing to do")
    check(not found.bound.icon and not WN.isProtected(found), "conditions: not the buff's icon, and in combat too")
end
WN.party[1].dead = true
WN.fire("UNIT_HEALTH", "party1")
eq(lit(2), "0 1 - +", "conditions: my spell missing, not for the dead")
WN.party[1].dead = nil
setHealthOf(1, 41)
WN.enterCombat()
local refreshed = this.cover.refreshes
WN.setParty({ name = "Zoe", health = 1, healthMax = 2 }, WN.party[2])
check(this.cover.refreshes > refreshed, "conditions: another member's buffs, not the former's, in combat too")
WN.leaveCombat()
setClicks(WN, 2, 0, 8936)
eq(ranks(), "8936", "conditions: the right click's spell, alone")
WN.settings.button2Right:SetValue("item:118")
eq(lit(2) .. " " .. ranks(), "1 1 - + ", "conditions: an item leaves no buff to look for")
setClicks(WN, 2, 774, 8936)
-- /inst diag.
WN.printed = {}
WN.slash("/inst diag")
WN.slash("/inst diag")
contains(WN.printed, "Button 2, lit by: absent", "conditions: diag")
when(3, "auto")
WN.printed = {}
WN.slash("/inst diag")
WN.slash("/inst diag")
check(not table.concat(WN.printed, "\n"):find("Button 3, lit", 1, true), "conditions: diag, nothing when automatic")
-- Chosen in combat: at its end. Then automatic again.
setHealthOf(2, 100)
WN.enterCombat()
when(1, "auto")
when(2, "auto")
eq(lit(2), "1 1 - +", "conditions: chosen in combat, not yet")
WN.leaveCombat()
eq(lit(1) .. ", " .. lit(2), "0 0 Curse Poison, 1 0 -", "conditions: automatic again")
check(square(WN, 3, "party1").cover == nil and square(WN, 3, "party1").auras == nil, "conditions: nothing looked for where none asks for it")
clean(WN, "conditions")
-- The health is secret: the same.
local WS = M.newWorld({ secret = true })
WS.login()
WS.setParty({ name = "Bob", health = 30, healthMax = 100 }, { name = "Lea", health = 60, healthMax = 100 })
WS.settings.button2When:SetValue("health:50")
WS.settings.button3When:SetValue("absent")
local function opacities(number) return square(WS, number, "party1").iconPlace:seenAlpha() .. " " .. square(WS, number, "party2").iconPlace:seenAlpha() end
eq(opacities(2) .. ", " .. opacities(3), "1 0, 1 1", "conditions: a secret health")
clean(WS, "conditions, secret")
end
testConditions()

-- 17c2. Swiftmend (druids) ------------------------------------------------------------------------------
-- Its icon in the cells of one's own group, with one's Rejuvenation or Regrowth only.
local function testSwiftmend()
local function mend(world, name) return world.env["InstinctSwiftmend_" .. name] or NO_BUTTON end
local function cast(world, name, mouseButton)
    world.casts = {}
    mend(world, name):click(mouseButton)
    for i, done in ipairs(world.casts) do world.casts[i] = table.concat(done, " ") end
    return table.concat(world.casts, ", ")
end
local MW = M.newWorld()
MW.spells[18562].known = true
MW.login()
MW.setParty({ name = "Bob", health = 50, healthMax = 100 }, { name = "Lea" })
for _, name in ipairs(MEMBERS) do
    local square, button, msg = mend(MW, name), memberCell(MW, name), "swiftmend, " .. name
    eq(("%s %s %s"):format(tostring(square.template), size(square), anchor(square, "TOPRIGHT", { [button.squaresFrame] = "button" })),
        "SecureActionButtonTemplate 33x33 TOPRIGHT button TOPLEFT 176 -2", msg .. ": a secure button in the health, left of the percentage")
    eq(button.width .. " " .. cellWidth(button) .. " " .. button.aurasClip.width, "316 184 112", msg .. ": in the cell, without taking room, and no aura under it")
    check(square.parent == button.squaresFrame and square.level > button.level, msg .. ": over the cell's button, it takes the clicks")
    eq(table.concat(square.clicks or {}, " ") .. ", " .. table.concat(square.passThrough or {}, " "),
        "LeftButtonDown LeftButtonUp, RightButton MiddleButton Button4 Button5", msg .. ": the left ones only")
    local place, finder = square.place, square.auras
    check(place.parent == button.cell and place.points[1][1] == "ALL" and place.points[1][2] == square, msg .. ": in its place, dimmed with the cell")
    eq(#place.regions .. " " .. tostring(square.icons), "0 nil", msg .. ": nothing without the buffs")
    eq(tostring(finder.unit) .. " " .. finder.slots.buff.filter, name .. " HELPFUL|PLAYER", msg .. ": the player's own buffs on this member")
    local ids, ranks = finder.slots.buff.options.candidateFilters.includeSpellIDs, 0
    for _ in pairs(ids) do ranks = ranks + 1 end
    check(ranks == 20 and ids[774] and ids[25299] and ids[8936] and ids[9858], msg .. ": every rank of Rejuvenation and Regrowth")
    local buff = finder.slots.buff.frame
    check(buff.points[1][1] == "ALL" and buff.points[1][2] == place and not buff.bound.icon, msg .. ": in all its place")
    eq((texture(buff, "ARTWORK") or {}).texture, "swiftmend.blp", msg .. ": Swiftmend's icon, not the buff's")
    local timeLeft = buff.bound.duration
    check(timeLeft.parent.level > buff.level and timeLeft.parent.level < button.nameText.parent.level, msg .. ": the time left over it, under the texts")
    check(buff.level > button.auras.groups[1].frames[1].bound.count.parent.level, msg .. ": over the cell's auras")
end
eq(cast(MW, "party1", "LeftButton") .. ", " .. cast(MW, "player", "LeftButton"), "Swiftmend party1, Swiftmend player",
    "swiftmend: a left click casts it on the member, by name")
eq(cast(MW, "party1", "RightButton"), "", "swiftmend: a right click goes to the cell")
-- The mouse on it is still on the cell.
MW.hover(mend(MW, "party1"), true)
eq(tostring(MW.tooltip) .. " " .. tostring(MW.env.InstinctGroupAuras:IsVisible()), "party1 true", "swiftmend, hovered: the member's tooltip and auras")
MW.hover(mend(MW, "party1"), false)
eq(tostring(MW.tooltip) .. " " .. tostring(MW.env.InstinctGroupAuras:IsVisible()), "nil false", "swiftmend, hovered: gone with the mouse")
-- Once ready only.
local function lit() return ("%g %g"):format(mend(MW, "player").auras.alpha, mend(MW, "party1").auras.alpha) end
eq(lit(), "1 1", "swiftmend: ready")
MW.enterCombat()
MW.spells[18562].cooldown = { isActive = true, isOnGCD = true }
MW.fire("SPELL_UPDATE_COOLDOWN")
eq(lit(), "1 1", "swiftmend: the global cooldown doesn't count")
MW.spells[18562].cooldown = { isActive = true, isOnGCD = false }
MW.fire("SPELL_UPDATE_COOLDOWN")
eq(lit(), "0 0", "swiftmend: no icon while on cooldown, in combat too")
local function diagnosis()
    MW.printed = {}
    MW.slash("/inst diag")
    MW.slash("/inst diag")
    return MW.printed
end
contains(diagnosis(), "Swiftmend, in the cell: on cooldown", "swiftmend: diag, on cooldown")
MW.advance(1)
eq(lit(), "0 0", "swiftmend: still on cooldown")
MW.spells[18562].cooldown = nil
MW.advance(0.3)
eq(lit(), "1 1", "swiftmend: ready again, without an event")
contains(diagnosis(), "Swiftmend, in the cell: ready", "swiftmend: diag, ready")
local refreshed = mend(MW, "party1").auras.refreshes
MW.setParty({ name = "Zoe" }, { name = "Lea" })
check(mend(MW, "party1").auras.refreshes > refreshed, "swiftmend: another member's buffs, not the former's")
MW.leaveCombat()
-- Its size and its place follow the cell's.
MW.settings.cellHeight:SetValue(56)
MW.settings.ownGroupWidth:SetValue(120)
eq(size(mend(MW, "party1")) .. " " .. mend(MW, "party1"):anchor("TOPRIGHT")[4], "43x43 71", "swiftmend: follows the cell")
MW.settings.cellHeight:SetValue(46)
MW.settings.ownGroupWidth:SetValue(220)
-- Hidden with the other squares, or alone by its option.
local function visible() return tostring(mend(MW, "party1"):IsVisible()) .. " " .. tostring(mend(MW, "party1").place:IsVisible()) end
eq(visible(), "true true", "swiftmend: shown")
MW.env.InstinctSquaresToggle:click()
eq(visible(), "false false", "swiftmend: hidden with the other squares")
MW.env.InstinctSquaresToggle:click()
for number = 1, 3 do setSquare(MW, number, false) end
eq(visible() .. " " .. tostring(MW.env.InstinctSquaresToggle:IsVisible()), "true true true", "swiftmend: alone, with the button that hides it")
MW.settings.partySwiftmend:SetValue(false)
eq(visible() .. " " .. tostring(MW.env.InstinctSquaresToggle:IsVisible()), "false false false", "swiftmend: off")
contains(diagnosis(), "Swiftmend, in the cell: OFF in the options", "swiftmend: diag, off")
eq(MW.settings.partySwiftmend.name .. ", " .. F.settings.partySwiftmend.name, "Swiftmend with a click, Prompte guérison d'un clic", "swiftmend: its option")
MW.settings.partySwiftmend:SetValue(true)
MW.player.group = 1
MW.setRaid(MW.player, { name = "Ann", group = 2 })
eq(tostring(MW.env.InstinctSwiftmend_raid2) .. " " .. tostring(mend(MW, "player"):IsVisible()), "nil true", "swiftmend: in one's own group only")
clean(MW, "swiftmend")
-- Without the talent, then with it; learned on cooldown.
local MT = M.newWorld()
MT.login()
eq(tostring(mend(MT, "player"):IsVisible()) .. " " .. tostring(mend(MT, "player").place:IsVisible()),
    "false false", "swiftmend: not without the talent")
MT.printed = {}
MT.slash("/inst diag")
contains(MT.printed, "Swiftmend, in the cell: NOT KNOWN (a talent)", "swiftmend: diag, not known")
MT.slash("/inst diag")
MT.spells[18562].known, MT.spells[18562].cooldown = true, { isActive = true, isOnGCD = false }
MT.fire("SPELLS_CHANGED")
eq(tostring(mend(MT, "player"):IsVisible()) .. " " .. cast(MT, "player", "LeftButton") .. " " .. mend(MT, "player").auras.alpha,
    "true Swiftmend player 0", "swiftmend: with the talent, on cooldown")
clean(MT, "swiftmend, talent")
-- Logged in while it is on cooldown: not ready before the game says so.
local MC = M.newWorld()
MC.spells[18562].known, MC.spells[18562].cooldown = true, { isActive = true, isOnGCD = false }
MC.login()
MC.setHealth(1)
eq(mend(MC, "player").auras.alpha, 0, "swiftmend: logged in on cooldown")
clean(MC, "swiftmend, logged in on cooldown")
end
testSwiftmend()

-- 17d. The button that hides and shows these squares (druids) -------------------------------------------
local function testToggle()
local function toggleOf(world) return world.env.InstinctSquaresToggle or NO_BUTTON end
-- The squares seen of some members, and what the heals' ones show.
local function squaresSeen(world, units)
    local list = {}
    for i, name in ipairs(units) do
        local button, states = memberCell(world, name), {}
        for _, square in ipairs(button.squares) do
            states[#states + 1] = (square:IsVisible() and "1" or "0") .. (square.iconPlace:IsVisible() and "1" or "0")
        end
        list[i] = table.concat(states, " ")
    end
    return table.concat(list, ", ")
end
local TG = M.newWorld()
TG.login()
TG.player.group = 1
TG.setRaid(TG.player, { name = "Bob", group = 1, health = 1, healthMax = 2 }, { name = "Ann", group = 2 })
local all = { "player", "party1", "raid3" }
local toggle = toggleOf(TG)
eq(tostring(toggle.template) .. " " .. tostring(toggle.parent and toggle.parent.name) .. " " .. size(toggle) .. " "
    .. anchor(toggle, "BOTTOMRIGHT", { [TG.env.InstinctGroup] = "group" }),
    "SecureHandlerClickTemplate InstinctGroup 18x18 BOTTOMRIGHT group TOPLEFT 208 4", "toggle: a small secure button, over the player's cell")
-- At the right end of the cell, whatever the options.
local function atCellsEnd()
    local own = memberCell(TG, "player").cell
    return toggle:anchor("BOTTOMRIGHT")[4] - own:anchor("BOTTOMRIGHT")[4]
end
eq(atCellsEnd(), 0, "toggle: at its right end")
TG.settings.ownGroupWidth:SetValue(180)
eq(toggle:anchor("BOTTOMRIGHT")[4] .. " " .. atCellsEnd(), "168 0", "toggle: follows the cell's width")
TG.settings.ownGroupWidth:SetValue(220)
local back = toggle.regions[5]
eq(shownEdges({ unpack(toggle.regions, 1, 4) }) .. " " .. back.layer .. " " .. back.points[1][1] .. " " .. table.concat(back.color or {}, " ") .. " " .. table.concat((texture(toggle, "HIGHLIGHT") or {}).color or {}, " "),
    "4 BACKGROUND ALL 0 0 0 1 1 1 1 0.25", "toggle: a black square, in a thin black border, lit under the mouse")
-- Its sign: the lines that show in its middle.
local function sign(world)
    local lines = {}
    for _, region in ipairs(toggleOf(world).regions) do
        if region.layer == "ARTWORK" and region:IsVisible() then
            lines[#lines + 1] = region.points[1][1] .. " " .. size(region) .. " " .. table.concat(region.color, "")
        end
    end
    local text = table.concat(lines, ", ")
    return ({ ["CENTER 10x2 1111"] = "-", ["CENTER 10x2 1111, CENTER 2x10 1111"] = "+" })[text] or text
end
local cell = memberCell(TG, "party1")
eq(cell.squaresFrame.points[1][1] .. " " .. tostring(cell.squaresFrame.parent == cell) .. " " .. tostring(cell.squaresFrame.template),
    "ALL true SecureFrameTemplate", "toggle: the squares' frame, as big as the cell, secure for the snippet to reach it in combat")
eq(squaresSeen(TG, all) .. " " .. sign(TG), "11 11 11, 11 11 11, 11 11 11 -", "toggle: all shown at first, a minus sign")
local widths = cell.width .. " " .. cellWidth(cell) .. " " .. size(TG.env.InstinctRaid)
toggle:click()
eq(squaresSeen(TG, all) .. " " .. sign(TG), "00 00 00, 00 00 00, 00 00 00 +", "toggle: all hidden with a click, the raid's too, then a plus sign")
eq(cell.width .. " " .. cellWidth(cell) .. " " .. size(TG.env.InstinctRaid), widths, "toggle: they keep their room")
eq(castsOf(TG, "party1"), "", "toggle: hidden, no click on them")
check(TG.env.InstinctBuff_party1:IsVisible(), "toggle: Mark of the Wild's icon stays")
toggle:click()
eq(squaresSeen(TG, all) .. " " .. sign(TG), "11 11 11, 11 11 11, 11 11 11 -", "toggle: shown again with another one")
-- In combat.
TG.enterCombat()
toggle:click()
eq(squaresSeen(TG, all) .. " " .. sign(TG) .. " " .. tostring(TG.env.InstinctDB.squaresShown), "00 00 00, 00 00 00, 00 00 00 + false", "toggle: in combat too")
TG.fire("GROUP_ROSTER_UPDATE")
TG.leaveCombat()
eq(squaresSeen(TG, all), "00 00 00, 00 00 00, 00 00 00", "toggle: still hidden after it")
TG.setRaid(TG.player, { name = "Bob", group = 1 }, { name = "Ann", group = 2 }, { name = "Eve", group = 2 })
eq(squaresSeen(TG, { "raid3", "raid4" }), "00 00 00, 00 00 00", "toggle: a new member's too")
TG.enterCombat()
toggle:click()
eq(squaresSeen(TG, { "player", "raid4" }) .. ", " .. castsOf(TG, "raid4"), "11 11 11, 11 11 11, Abolish Poison raid4, Remove Curse raid4", "toggle: shown in combat, they cast")
TG.leaveCombat()
eq(squaresSeen(TG, { "player", "raid4" }), "11 11 11, 11 11 11", "toggle: still shown after it")
-- Its tooltip, and the diagnosis.
TG.hover(toggle, true)
eq(tostring(TG.tooltip) .. " " .. tostring(TG.tooltipOwner == toggle), "Show or hide the buttons true", "toggle: its tooltip")
TG.hover(toggle, false)
eq(TG.tooltip, nil, "toggle: gone with the mouse")
TG.slash("/inst diag")
contains(TG.printed, "Buttons: shown", "toggle: diag, shown")
TG.slash("/inst diag")
toggle:click()
TG.printed = {}
TG.slash("/inst diag")
contains(TG.printed, "Buttons: HIDDEN by the +/- button", "toggle: diag, hidden")
TG.slash("/inst diag")
-- With the squares turned off one by one in the options.
setSquare(TG, 2, false)
toggle:click()
eq(squaresSeen(TG, all), "11 00 11, 11 00 11, 11 00 11", "toggle: only those that the options turn on")
for number = 1, 3 do
    for other = 1, 3 do setSquare(TG, other, other == number) end
    check(toggle:IsVisible(), "toggle: there with the square " .. number .. " alone")
end
setSquare(TG, 3, false)
check(not toggle:IsVisible(), "toggle: not without any square")
clean(TG, "toggle")
-- Saved: hidden as the player logs in. In French, and for the other classes.
local TH = M.newWorld({ locale = "frFR" })
TH.env.InstinctDB = { squaresShown = false }
TH.login()
eq(squaresSeen(TH, { "player" }) .. " " .. sign(TH), "00 00 00 +", "toggle: hidden at login too")
toggleOf(TH):click()
eq(squaresSeen(TH, { "player" }), "11 11 11", "toggle: shown with one click")
TH.hover(toggleOf(TH), true)
eq(TH.tooltip, "Afficher ou cacher les boutons", "toggle: its tooltip in French")
clean(TH, "toggle, login")
local TF = M.newWorld({ class = "WARRIOR" })
TF.login()
check(not toggleOf(TF):IsVisible(), "toggle: not for a warrior without any square")
clean(TF, "toggle, warrior")
end
testToggle()

-- 18. Who lacks Mark of the Wild (druids) -------------------------------------------------------------
-- Out of combat, its icon beside the cell of each member without it.
local function testMissingMark()
local function mark(world, name) return world.env["InstinctBuff_" .. name] or NO_BUTTON end
local function marks(world)
    local list = {}
    for _, name in ipairs(MEMBERS) do if mark(world, name):IsVisible() then list[#list + 1] = name end end
    return table.concat(list, " ")
end
local MARK, GIFT, OTHER = { name = "Mark of the Wild" }, { name = "Gift of the Wild" }, { name = "Thorns" }
local W1 = M.newWorld()
W1.login()
eq(marks(W1), "player", "mark: alone, the player's")
W1.setParty({ name = "Bob", buffs = { OTHER } }, { name = "Lea", buffs = { OTHER, MARK } }, { name = "Tom", buffs = { GIFT } })
eq(marks(W1), "player party1", "mark: beside each member without it; Gift of the Wild is as good")
for _, name in ipairs(MEMBERS) do
    local button, msg = mark(W1, name), "mark, " .. name
    local cellButton = memberCell(W1, name)
    eq(tostring(button.template) .. " " .. tostring(button.attributes.unit), "SecureActionButtonTemplate " .. name,
        msg .. ": a secure button on this member")
    check(button.parent == cellButton, msg .. ": hides with its cell")
    eq(anchor(button, "LEFT", { [cellButton] = "cell" }) .. " " .. size(button), "LEFT cell RIGHT 4 0 34x34", msg .. ": right of the cell")
    if button:IsVisible() then eq((texture(button, "ARTWORK") or {}).texture, "mark.blp", msg .. ": the spell's icon") end
    eq(shownEdges({ unpack(button.regions, 2, 5) }), 4, msg .. ": in a thin black border")
    eq(table.concat((texture(button, "HIGHLIGHT") or {}).color or {}, " "), "1 1 1 0.25", msg .. ": lit under the mouse")
    eq(table.concat(button.passThrough or {}, " "), "RightButton MiddleButton Button4 Button5",
        msg .. ": the other clicks go to the world")
end
local function castOn(name)
    W1.casts = {}
    mark(W1, name):click()
    mark(W1, name):click("RightButton")
    local list = {}
    for _, cast in ipairs(W1.casts) do list[#list + 1] = tostring(cast[1]) .. " " .. tostring(cast[2]) end
    return table.concat(list, ", ")
end
eq(castOn("party1"), "Mark of the Wild party1", "mark: a left click casts it, by name for its highest rank")
eq(castOn("player"), "Mark of the Wild player", "mark: on oneself too")
W1.cvars.ActionButtonUseKeyDown = "0"
eq(castOn("party1"), "Mark of the Wild party1", "mark: once too when the game casts on the release")
W1.cvars.ActionButtonUseKeyDown = "1"
W1.party[1].buffs = { MARK }
W1.fire("UNIT_AURA", "party1")
eq(marks(W1), "player", "mark: gone at once when cast")
W1.buffs = { GIFT }
W1.fire("UNIT_AURA", "player")
W1.party[2].buffs = {}
W1.fire("UNIT_AURA", "party2")
eq(marks(W1), "party2", "mark: back once the buff is over")
-- Those it can't be cast on, or of whom the game knows nothing.
W1.party[2].dead = true
W1.advance(3)
eq(marks(W1), "", "mark: not for a dead member")
W1.party[2].dead = nil
W1.advance(3)
eq(marks(W1), "party2", "mark: back once alive")
W1.party[2].far = true
W1.advance(3)
eq(marks(W1), "", "mark: not for a member too far for the game to know")
W1.party[2].far, W1.party[2].outOfRange = nil, true
W1.advance(3)
near(mark(W1, "party2"):seenAlpha(), 0.4, "mark: dimmed out of range")
W1.party[2].outOfRange = nil
-- In combat, the game hides the buffs: no marks.
W1.enterCombat()
eq(marks(W1), "", "mark: hidden as combat starts")
W1.party[1].buffs = {}
W1.fire("UNIT_AURA", "party1")
W1.advance(3)
W1.settings.missingBuffs:SetValue(false)
W1.settings.missingBuffs:SetValue(true)
eq(marks(W1), "", "mark: none in combat")
W1.leaveCombat()
eq(marks(W1), "party1 party2", "mark: back at once at the end of combat")
W1.battleground = true
W1.advance(3)
eq(marks(W1), "", "mark: none where the buffs are secret out of combat too")
W1.battleground = nil
W1.advance(3)
eq(marks(W1), "party1 party2", "mark: back once out of there")
-- The options, and the size of the cells.
eq(W1.settings.missingBuffs.name, "Show who lacks your buffs", "mark: its option")
-- The spells left out of a cell's buffs: every rank of both, while who lacks them shows.
local function leftOut(name)
    local groups, ids = memberCell(W1, name).auras.groupsByKey, {}
    for id in pairs((groups.buffs.options.candidateFilters or {}).excludeSpellIDs or {}) do ids[#ids + 1] = id end
    table.sort(ids)
    eq(groups.debuffs.options.candidateFilters, nil, "mark: no debuff left out")
    return table.concat(ids, " ")
end
eq(leftOut("player"), "1126 5232 5234 6756 8907 9884 9885 21849 21850", "mark: left out of the cell's buffs, at any rank")
eq(leftOut("party1"), leftOut("player"), "mark: left out of everyone's buffs")
W1.settings.missingBuffs:SetValue(false)
eq(marks(W1), "", "mark: off in the options, at once")
eq(leftOut("party1"), "", "mark: off in the options, back among the buffs")
W1.fire("UNIT_AURA", "party1")
W1.advance(3)
eq(marks(W1), "", "mark: still off")
W1.printed = {}
W1.slash("/inst diag")
contains(W1.printed, "Missing buff: Mark of the Wild, OFF in the options", "mark: diag, off")
W1.settings.missingBuffs:SetValue(true)
W1.slash("/inst diag")
W1.slash("/inst diag")
contains(W1.printed, "Missing buff: Mark of the Wild, known", "mark: diag, known")
W1.slash("/inst diag")
eq(marks(W1), "party1 party2", "mark: on again at once")
setSquare(W1, 1, false)
eq(marks(W1), "party1 party2", "mark: without the cures' squares too")
W1.settings.cellHeight:SetValue(48)
eq(size(mark(W1, "party1")), "36x36", "mark: resized with the cells")
W1.setParty()
eq(marks(W1), "", "mark: alone, nothing with the buff")
W1.buffs = {}
W1.fire("UNIT_AURA", "player")
eq(marks(W1), "player", "mark: alone, back once the buff is over")
eq(castOn("player"), "Mark of the Wild player", "mark: alone, a click casts it")
W1.enterCombat()
eq(marks(W1), "", "mark: alone, hidden in combat")
W1.leaveCombat()
eq(marks(W1), "player", "mark: alone, back at the end of combat")
W1.settings.groupFrames:SetValue(false)
eq(marks(W1), "", "mark: off with the cells, alone too")
clean(W1, "mark")
-- Not known, then learned.
local W2 = M.newWorld()
W2.spells[1126].known = false
W2.login()
W2.setParty({ name = "Bob" })
eq(marks(W2), "", "mark: nothing until it is known")
W2.slash("/inst diag")
contains(W2.printed, "Missing buff: Mark of the Wild, NOT KNOWN", "mark: diag, not known")
W2.spells[1126].known = true
W2.fire("SPELLS_CHANGED")
eq(marks(W2), "player party1", "mark: once learned")
clean(W2, "mark learned")
-- Logged in in combat.
local W3 = M.newWorld({ inCombat = true })
W3.party = { { name = "Bob" } }
W3.login()
W3.advance(1)
W3.leaveCombat()
eq(marks(W3), "player party1", "mark: logged in in combat, at its end")
clean(W3, "mark, logged in in combat")
eq(F.settings.missingBuffs.name, "Montrer qui n'a pas vos buffs", "mark: its option in French")
end
testMissingMark()

-- The other classes' buffs, the same way: one icon per member, for the first buff missing.
local function testMissingBuffs()
local SPELLS = {
    MAGE = { [1459] = { name = "Arcane Intellect", known = true }, [23028] = { name = "Arcane Brilliance" } },
    PRIEST = { [1243] = { name = "Power Word: Fortitude", known = true }, [21562] = { name = "Prayer of Fortitude" },
               [14752] = { name = "Divine Spirit", known = true }, [27681] = { name = "Prayer of Spirit" } },
    PALADIN = { [20217] = { name = "Blessing of Kings", known = true }, [25898] = { name = "Greater Blessing of Kings" },
                [19742] = { name = "Blessing of Wisdom", known = true }, [25894] = { name = "Greater Blessing of Wisdom" },
                [19740] = { name = "Blessing of Might", known = true }, [25782] = { name = "Greater Blessing of Might" } },
}
local function newWorld(class, unknown)
    local world = M.newWorld({ class = class })
    for id, spell in pairs(SPELLS[class] or {}) do
        world.spells[id] = { name = spell.name, known = spell.known and id ~= unknown, texture = spell.name .. ".blp" }
    end
    return world
end
-- What a click on each icon shown casts: "<unit> <spell>", with the texture if it isn't the spell's.
local function icons(world)
    local list = {}
    for _, name in ipairs(MEMBERS) do
        local buffIcon = world.env["InstinctBuff_" .. name] or NO_BUTTON
        if buffIcon:IsVisible() then
            world.casts = {}
            buffIcon:click()
            local cast = world.casts[1] or {}
            local picture = buffIcon.picture.texture == tostring(cast[1]) .. ".blp" and "" or " " .. tostring(buffIcon.picture.texture)
            list[#list + 1] = name .. (cast[2] == name and " " or " on another one ") .. tostring(cast[1]) .. picture
        end
    end
    return table.concat(list, ", ")
end
local function setBuffs(world, number, ...)
    world.party[number].buffs = { ... }
    world.fire("UNIT_AURA", "party" .. number)
end
local function leftOut(world)
    local options, ids = memberCell(world, "party1").auras.groupsByKey.buffs.options, {}
    for id in pairs((options.candidateFilters or {}).excludeSpellIDs or {}) do ids[#ids + 1] = id end
    table.sort(ids)
    return table.concat(ids, " ")
end

-- Mages: who has mana only.
local MA = newWorld("MAGE")
MA.login()
MA.setParty({ name = "Bob", class = "WARRIOR" }, { name = "Lea", class = "DRUID" }, { name = "Tom", class = "ROGUE" }, { name = "Ann", class = "PRIEST" })
eq(icons(MA), "player Arcane Intellect, party2 Arcane Intellect, party4 Arcane Intellect", "buffs, mage: for who has mana")
local lea = MA.env.InstinctBuff_party2
eq(anchor(lea, "LEFT", { [memberCell(MA, "party2")] = "cell" }) .. " " .. size(lea), "LEFT cell RIGHT 4 0 34x34", "buffs, mage: right of the cell")
eq(leftOut(MA), "1459 1460 1461 10156 10157 23028", "buffs, mage: left out of the cells' buffs")
setBuffs(MA, 2, { name = "Arcane Brilliance" })
setBuffs(MA, 4, { name = "Mark of the Wild" })
eq(icons(MA), "player Arcane Intellect, party4 Arcane Intellect", "buffs, mage: the whole group's version is as good")
MA.party[4].outOfRange = true
MA.advance(0.3)
eq(MA.env.InstinctBuff_party4.alpha, 0.4, "buffs, mage: dimmed out of range")
MA.party[4].outOfRange = nil
MA.advance(0.3)
eq(MA.env.InstinctBuff_party4.alpha, 1, "buffs, mage: back in range")
-- Its range is checked for the icons shown only, and not in combat.
local checks, inRange = 0, MA.env.C_Spell.IsSpellInRange
MA.env.C_Spell.IsSpellInRange = function(...) checks = checks + 1; return inRange(...) end
MA.advance(3)
eq(checks, 10, "buffs, mage: the range, once per icon, not one's own")
MA.enterCombat()
eq(icons(MA), "", "buffs, mage: hidden as combat starts")
checks = 0
MA.auraReads = 0
MA.advance(3)
MA.fire("UNIT_AURA", "party4")
eq(checks .. " " .. MA.auraReads, "0 0", "buffs, mage: nothing checked in combat")
MA.leaveCombat()
eq(icons(MA), "player Arcane Intellect, party4 Arcane Intellect", "buffs, mage: back at its end")
eq(MA.settings.missingBuffs.initializer.parent, MA.settings.groupFrames.initializer, "buffs, mage: the option, under the cells'")
eq(#memberCell(MA, "party1").squares, 0, "buffs, mage: no square by default")
MA.printed = {}
MA.slash("/inst diag")
contains(MA.printed, "Missing buff: Arcane Intellect, known", "buffs, mage: diag")
MA.settings.missingBuffs:SetValue(false)
eq(icons(MA) .. leftOut(MA), "", "buffs, mage: off, and back among the cells' buffs")
MA.settings.missingBuffs:SetValue(true)
-- Beside the group in a big raid, clear of the icons, as for druids.
MA.player.group = 1
MA.setRaid(MA.player, { name = "Bob", class = "MAGE", group = 2 }, { name = "Lea", class = "MAGE", group = 3 })
eq(anchor(MA.env.InstinctRaid, "TOPLEFT", { [MA.env.InstinctGroup] = "group" }), "TOPLEFT group TOPRIGHT 54 16", "buffs, mage: the raid's other groups, clear of the icons")
local bob = MA.env.InstinctBuff_raid2
check(bob:IsVisible() and bob.attributes.spell == "Arcane Intellect", "buffs, mage: in the raid's other groups too")
eq(size(bob), "14x14", "buffs, mage: small there")
clean(MA, "buffs, mage")

-- Priests: two buffs, one after the other.
local PR = newWorld("PRIEST")
PR.login()
PR.setParty({ name = "Bob", class = "WARRIOR" }, { name = "Lea", class = "MAGE" })
eq(icons(PR), "player Power Word: Fortitude, party1 Power Word: Fortitude, party2 Power Word: Fortitude", "buffs, priest: Fortitude first")
setBuffs(PR, 1, { name = "Power Word: Fortitude", mine = true })
setBuffs(PR, 2, { name = "Prayer of Fortitude", mine = true })
eq(icons(PR), "player Power Word: Fortitude, party2 Divine Spirit", "buffs, priest: then Divine Spirit, for who has mana")
setBuffs(PR, 2, { name = "Prayer of Fortitude" }, { name = "Prayer of Spirit" })
eq(icons(PR), "player Power Word: Fortitude", "buffs, priest: then nothing")
setBuffs(PR, 2, { name = "Divine Spirit" })
eq(icons(PR), "player Power Word: Fortitude, party2 Power Word: Fortitude", "buffs, priest: Fortitude again once it is over")
eq(leftOut(PR), "1243 1244 1245 2791 10937 10938 14752 14818 14819 21562 21564 27681 27841", "buffs, priest: both left out of the cells' buffs")
clean(PR, "buffs, priest")
-- Divine Spirit not known yet, then learned.
local PY = newWorld("PRIEST", 14752)
PY.login()
PY.setParty({ name = "Bob", class = "MAGE", buffs = { { name = "Power Word: Fortitude" } } })
PY.buffs = { { name = "Power Word: Fortitude" } }
PY.fire("UNIT_AURA", "player")
eq(icons(PY), "", "buffs, young priest: nothing for a spell not known")
eq(leftOut(PY), "1243 1244 1245 2791 10937 10938 21562 21564", "buffs, young priest: another priest's still shows")
PY.slash("/inst diag")
contains(PY.printed, "Missing buff: Power Word: Fortitude, known", "buffs, young priest: diag")
contains(PY.printed, "Missing buff: Divine Spirit, NOT KNOWN", "buffs, young priest: diag, not known")
PY.spells[14752].known = true
PY.fire("SPELLS_CHANGED")
eq(icons(PY), "player Divine Spirit, party1 Divine Spirit", "buffs, young priest: once learned")
clean(PY, "buffs, young priest")

-- Paladins: one blessing of theirs per member, whichever it is.
local PA = newWorld("PALADIN")
PA.login()
PA.setParty({ name = "Bob", class = "WARRIOR" }, { name = "Lea", class = "MAGE" })
eq(icons(PA), "player Blessing of Kings, party1 Blessing of Kings, party2 Blessing of Kings", "buffs, paladin: Kings")
setBuffs(PA, 1, { name = "Blessing of Kings" })
setBuffs(PA, 2, { name = "Greater Blessing of Kings" })
eq(icons(PA), "player Blessing of Kings, party1 Blessing of Might, party2 Blessing of Wisdom", "buffs, paladin: with another one's Kings, one that helps the member")
setBuffs(PA, 1, { name = "Blessing of Wisdom", mine = true })
setBuffs(PA, 2, { name = "Blessing of Kings" }, { name = "Greater Blessing of Might", mine = true })
eq(icons(PA), "player Blessing of Kings", "buffs, paladin: nothing with any of one's own")
eq(leftOut(PA), "", "buffs, paladin: the cells show which blessing is on")
clean(PA, "buffs, paladin")
local PK = newWorld("PALADIN", 20217)
PK.login()
PK.setParty({ name = "Bob", class = "WARRIOR" })
eq(icons(PK), "player Blessing of Wisdom, party1 Blessing of Might", "buffs, young paladin: until Kings is learned")
clean(PK, "buffs, young paladin")

-- The others have none.
for _, class in ipairs({ "WARRIOR", "ROGUE", "HUNTER", "SHAMAN", "WARLOCK" }) do
    local world = newWorld(class)
    world.login()
    world.setParty({ name = "Bob" })
    world.slash("/inst diag")
    eq(world.env.InstinctBuff_party1, nil, "buffs, " .. class .. ": no icon")
    eq(world.settings.missingBuffs, nil, "buffs, " .. class .. ": no option")
    check(not table.concat(world.printed, "\n"):find("Missing buff", 1, true), "buffs, " .. class .. ": not in diag")
    clean(world, "buffs, " .. class)
end
end
testMissingBuffs()

-- 19. The raid's other groups ---------------------------------------------------------------------------
-- The same cells, narrower, in a second block: one column per group under its number.
local function testRaidCells()
local RC = M.newWorld()
RC.login()
local function button(world, i) return memberCell(world, "raid" .. i) end
-- The cells shown: "index name column,line", its group before the first one's.
local function cells(world)
    local list = {}
    local lines = world.env.InstinctDB.raidLines
    for i = 1, 40 do
        local member = world.env["InstinctGroup_raid" .. i]
        if member and member:IsVisible() then
            local place, number = member:anchor("TOPLEFT"), member.groupText.text
            local x, y = place[4], -place[5]
            if lines then x = x - 16 else y = y - 16 end
            list[#list + 1] = ("%s%d %s %g,%g"):format(number ~= "" and number .. ": " or "", i,
                tostring(member.nameText.text), x / (member.width + 6), y / (member.height + 6))
        end
    end
    return table.concat(list, "; ")
end
local function ownCells(world)
    local list = {}
    for _, name in ipairs(MEMBERS) do
        local member = memberCell(world, name)
        if member:IsVisible() then list[#list + 1] = member.nameText.text end
    end
    return table.concat(list, " ")
end
local function place(world)
    local raid = world.env.InstinctRaid
    return anchor(raid, (raid.points[1] or {})[1], { [world.UIParent] = "UIParent", [world.env.InstinctGroup] = "group" })
end
local block = RC.env.InstinctRaid
local function ownNumber(world) return tostring(memberCell(world, "player").groupText.text) end
RC.setParty({ name = "Bob" })
eq(ownNumber(RC), "", "raid: no number above one's own group out of a raid")
eq(RC.env.InstinctGroup_raid1, nil, "raid: no cells before the first raid")
local me = RC.player
me.group = 2
local ann, bob, cid = { name = "Ann", group = 1, health = 1, healthMax = 2 }, { name = "Bob", group = 2 }, { name = "Cid", group = 1 }
local dan, eve, zoe = { name = "Dan", group = 4 }, { name = "Eve", group = 4 }, { name = "Zoe", group = 2 }
RC.setRaid(ann, bob, dan, me, cid, zoe, eve)
eq(ownCells(RC), "Me Bob Zoe", "raid: one's own group in its block, oneself first")
local mine = memberCell(RC, "player")
eq(ownNumber(RC) .. " " .. anchor(mine.groupText, "BOTTOM", { [mine.cell] = "cell" }) .. " " .. mine.groupText.font[2], "2 BOTTOM cell TOP 0 4 11",
    "raid: its number above it, like the others'")
eq(tostring(memberCell(RC, "party1").groupText.text), "nil", "raid: once, not above each member")
eq(cells(RC), "1: 1 Ann 0,0; 4: 3 Dan 1,0; 5 Cid 0,1; 7 Eve 1,1",
    "raid: the other groups, one column each under its number, neither one's own nor the empty ones")
eq(RC.env.InstinctGroup_raid8, nil, "raid: as many cells as members")
eq(size(block), "362x270", "raid: as wide as its two columns, as high as the numbers and five members")
eq(place(RC), "TOPLEFT group TOPRIGHT 54 16", "raid: beside the group, level with it, clear of Mark of the Wild's icons")
check(block.clamped and block.parent == RC.UIParent, "raid: kept on the screen")
local annButton = button(RC, 1)
eq(tostring(annButton.template) .. " " .. tostring(annButton.attributes.unit) .. " " .. size(annButton),
    "SecureUnitButtonTemplate raid1 178x46", "raid: secure buttons on the raid's members, narrower")
eq(anchor(annButton.groupText, "BOTTOM", { [annButton.cell] = "cell" }) .. " " .. #annButton.groupText.points, "BOTTOM cell TOP 0 4 1",
    "raid: the number above its column")
eq(size(annButton.classIcon) .. " " .. anchor(annButton.classIcon, "LEFT", { [annButton] = "button" }) .. " " .. annButton.cell:anchor("TOPLEFT")[4],
    "16x16 LEFT button LEFT 0 9 18", "raid: a small icon of the class, left of the cell")
eq(("%s %s %s %d"):format(tostring(annButton.levelSquare:IsVisible()), annButton.levelText.text, size(annButton.levelSquare), annButton.levelText.font[2]),
    "true 10 16x16 11", "raid: a small level under it")
ann.level = 60
RC.fire("UNIT_LEVEL", "raid1")
eq(tostring(annButton.levelSquare:IsVisible()) .. " " .. anchor(annButton.classIcon, "LEFT", { [annButton] = "button" }), "false LEFT button LEFT 0 0",
    "raid: no level at the highest one, the icon in the middle")
eq(annButton.nameText.font[2] .. " " .. annButton.groupText.font[2], "11 11", "raid: smaller names")
eq(annButton.statusText.text .. "|" .. annButton.health.value, "|1", "raid: the health, without its percentage")
ann.pvp = true
RC.fire("UNIT_FACTION", "raid1")
check(not annButton.pvpIcon:IsVisible(), "raid: no PvP icon")
ann.dead, ann.leader, ann.mainAssist = true, true, true
RC.fire("PARTY_LEADER_CHANGED")
RC.fire("UNIT_HEALTH", "raid1")
eq(annButton.statusText.text .. " " .. annButton.leaderIcon.atlas .. " " .. annButton.roleIcon.atlas,
    "Dead UI-HUD-UnitFrame-Player-Group-LeaderIcon RaidFrame-Icon-MainAssist", "raid: dead, leader, main assist")
ann.dead, ann.mainAssist, ann.mainTank = nil, nil, true
RC.fire("PLAYER_ROLES_ASSIGNED")
eq(annButton.roleIcon.atlas, "roleicon-tiny-tank", "raid: the main tank is a tank")
ann.leader, ann.mainTank = nil, nil
-- Their square, and their clicks.
eq(size(cure(RC, "raid1")) .. " " .. size(cure(RC, "raid1").iconPlace) .. " " .. cellWidth(annButton), "28x46 28x28 100",
    "raid: a narrower square")
eq(annButton.aurasClip.width, 80, "raid: room for five auras")
local types = cure(RC, "raid1").auras.slots.aura.options.candidateFilters.includeDispelTypes
check(types.Poison and types.Curse, "raid: poisons and curses")
eq(castsOf(RC, "raid5"), "Abolish Poison raid5, Remove Curse raid5", "raid: the same cures")
RC.targeted = {}
button(RC, 5):click()
eq(table.concat(RC.targeted, " "), "raid5", "raid: a click targets")
cid.outOfRange, cid.notInRange = true, true
RC.advance(3)
eq(("%g %g %g %g"):format(cure(RC, "raid5").place.alpha, button(RC, 5).cell.alpha, cure(RC, "raid1").place.alpha, annButton.cell.alpha), "0.4 0.4 1 1",
    "raid: a member out of range dimmed")
cid.outOfRange, cid.notInRange = nil, nil
RC.printed = {}
RC.slash("/inst diag")
contains(RC.printed, "Raid: own group 2", "raid: diag, one's own group")
RC.slash("/inst diag")
-- Changes: at once out of combat, at the end of a fight otherwise.
cid.group = 3
RC.fire("GROUP_ROSTER_UPDATE")
eq(cells(RC), "1: 1 Ann 0,0; 4: 3 Dan 2,0; 3: 5 Cid 1,0; 7 Eve 2,1", "raid: a member moved to another group")
eq(size(block), "546x270", "raid: a third column")
RC.enterCombat()
local refreshesBefore = button(RC, 3).auras.refreshes
RC.setRaid(ann, bob, eve, me, cid, zoe)
eq(cells(RC), "1: 1 Ann 0,0; 4: 3 Eve 2,0; 3: 5 Cid 1,0", "raid: in combat, the cells keep the right names")
check(button(RC, 3).auras.refreshes > refreshesBefore, "raid: in combat, the new member's auras")
eq(castsOf(RC, "raid3"), "Abolish Poison raid3, Remove Curse raid3", "raid: in combat, a click goes to the member named")
RC.setRaid(ann, bob, eve, me, cid, zoe, dan, { name = "New", group = 5 })
check(not RC.env.InstinctGroup_raid8, "raid: who joins in combat, not yet")
RC.leaveCombat()
eq(cells(RC), "1: 1 Ann 0,0; 4: 3 Eve 2,0; 3: 5 Cid 1,0; 7 Dan 2,1; 5: 8 New 3,0", "raid: at the end of combat")
me.group = 1
RC.setRaid(ann, bob, eve, me, cid, zoe)
eq(ownCells(RC) .. " / " .. cells(RC), "Me Ann / 2: 2 Bob 0,0; 4: 3 Eve 2,0; 3: 5 Cid 1,0; 6 Zoe 0,1",
    "raid: oneself moved to another group, still first")
eq(ownNumber(RC), "1", "raid: under its new number")
-- Their size, and the option of the block.
RC.settings.raidCellWidth:SetValue(60)
RC.settings.cellHeight:SetValue(48)
eq(size(block) .. " " .. size(button(RC, 2)) .. " " .. button(RC, 6):anchor("TOPLEFT")[5], "336x280 108x48 -70", "raid: resized")
eq(memberCell(RC, "player").width, 321, "raid: not one's own group's cells")
RC.settings.raidCellWidth:SetValue(130)
RC.settings.cellHeight:SetValue(42)
RC.settings.groupFrames:SetValue(false)
eq(ownCells(RC) .. cells(RC), "", "raid: off with the group's cells")
RC.settings.groupFrames:SetValue(true)
check(cells(RC) ~= "", "raid: on again at once")
-- Out of the raid, in combat too.
RC.enterCombat()
RC.setParty({ name = "Bob" })
eq(ownCells(RC) .. " / " .. cells(RC), "Me Bob / ", "raid: left in combat")
RC.leaveCombat()
eq(ownCells(RC) .. " / " .. cells(RC) .. ownNumber(RC), "Me Bob / ", "raid: left, no number any more")
clean(RC, "raid")
-- One line per group, for a warrior.
local RL = M.newWorld({ class = "WARRIOR", db = { raidLines = true } })
RL.login()
RL.player.group = 2
RL.setRaid({ name = "Ann", group = 1 }, RL.player, { name = "Dan", group = 4 }, { name = "Cid", group = 1 }, { name = "Eve", group = 4 },
    { name = "Zoe", group = 1 })
eq(cells(RL), "1: 1 Ann 0,0; 4: 3 Dan 0,1; 4 Cid 1,0; 5 Eve 1,1; 6 Zoe 2,0", "raid's lines: one per group")
eq(size(RL.env.InstinctRaid), "780x98", "raid's lines: as wide as the numbers and five members, as high as the two groups")
local first = button(RL, 1)
eq(anchor(first.groupText, "RIGHT", { [first] = "member" }) .. " " .. #first.groupText.points, "RIGHT member LEFT -4 0 1",
    "raid's lines: the number left of its line")
eq(ownNumber(RL) .. " " .. memberCell(RL, "player").groupText.points[1][1], "2 BOTTOM", "raid's lines: one's own number above, its group is a column")
eq(place(RL), "TOPLEFT group TOPRIGHT 8 0", "raid's lines: beside the group, nothing between them for a warrior")
eq(cellWidth(first), 130, "raid's lines: no square for a warrior")
eq(RL.settings.raidLines.name, "One line per group of the raid", "raid's lines: their option")
RL.settings.raidLines:SetValue(false)
eq(cells(RL), "1: 1 Ann 0,0; 4: 3 Dan 1,0; 4 Cid 0,1; 5 Eve 1,1; 6 Zoe 0,2", "raid's lines: turned off, one column per group at once")
eq(#first.groupText.points .. " " .. first.groupText.points[1][1], "1 BOTTOM", "raid's lines: turned off, the number above its column")
RL.enterCombat()
RL.settings.raidLines:SetValue(true)
eq(first.groupText.points[1][1], "BOTTOM", "raid's lines: in combat, not yet")
RL.leaveCombat()
eq(first.groupText.points[1][1], "RIGHT", "raid's lines: at the end of combat")
RL.setParty()
RL.slash("/inst unlock")
eq(size(RL.env.InstinctRaid), "780x46", "raid's lines: their place out of a raid, one group")
clean(RL, "raid's lines")
eq(F.settings.raidLines.name, "Une ligne par groupe du raid", "raid's lines: their option in French")
-- Joined in combat: created at its end.
local J = M.newWorld()
J.login()
J.enterCombat()
J.player.group = 1
J.setRaid(J.player, { name = "Ann", group = 2 })
eq(ownCells(J) .. " / " .. tostring(J.env.InstinctGroup_raid1), "Me / nil", "raid: joined in combat, one's own cell only")
J.leaveCombat()
eq(cells(J), "2: 2 Ann 0,0", "raid: joined in combat, the others at its end")
clean(J, "raid joined in combat")
-- A full raid: seven other groups.
local FR, members = M.newWorld(), {}
FR.login()
for i = 1, 40 do members[i] = i == 12 and FR.player or { name = "P" .. i } members[i].group = math.ceil(i / 5) end
FR.setRaid(unpack(members))
eq(select(2, cells(FR):gsub(";", "")) + 1, 35, "raid: 35 members in the other groups of a full raid")
eq(size(FR.env.InstinctRaid), "1282x270", "raid: seven columns")
clean(FR, "raid, full")
-- The groups hidden by the game: no cells, no error.
local SR = M.newWorld({ secret = true })
SR.login()
SR.player.group = 1
SR.setRaid(SR.player, { name = "Ann", group = 2 })
SR.advance(3)
eq(cells(SR), "", "raid: secret groups, no cells")
clean(SR, "raid, secret")
-- Moved on their own; until then they follow the group.
local MR = M.newWorld()
MR.login()
local veil = MR.env.InstinctRaid.veil
check(not veil:IsVisible(), "raid's place: no veil while locked")
MR.slash("/inst unlock")
check(veil:IsVisible() and veil.mouse, "raid's place: shown out of a raid while unlocked, under the mouse")
eq(veil.regions[2].text .. " " .. tostring(veil.dragButton) .. " " .. size(MR.env.InstinctRaid), "Raid LeftButton 208x270",
    "raid's place: named, dragged with the left button, one group wide")
eq(place(MR), "BOTTOMLEFT group TOPLEFT 0 24", "raid's place: just above the group, for a raid of 10")
MR.drag(MR.env.InstinctGroup.veil, "TOP", 5, -200)
eq(place(MR), "TOPLEFT group TOPRIGHT 54 16", "raid's place: beside the group moved too high, until it is moved itself")
MR.drag(veil, "TOPLEFT", 40, -50)
MR.slash("/inst lock")
eq(place(MR), "TOPLEFT UIParent BOTTOMLEFT 40 718", "raid's place: moved on its own")
eq(MR.env.InstinctDB.groupPosition.x, 529.5, "raid's place: the group stays")
MR.player.group = 1
MR.setRaid(MR.player, { name = "Ann", group = 2 })
check(button(MR, 2):IsVisible() and not veil:IsVisible(), "raid's place: locked, the cells clickable")
MR.trigger("EditMode.Enter")
check(veil:IsVisible() and veil.level > cure(MR, "raid2").level, "raid's place: in Edit Mode too, its veil over the cells")
MR.enterCombat()
MR.trigger("EditMode.Exit")
check(not veil:IsVisible() and button(MR, 2):IsVisible(), "raid's place: Edit Mode closed in combat, the cells clickable")
MR.leaveCombat()
local PR = MR.reload()
PR.login()
eq(place(PR), "TOPLEFT UIParent BOTTOMLEFT 40 718", "raid's place: kept after a reload")
PR.slash("/inst reset")
eq(place(PR), "BOTTOMLEFT group TOPLEFT 0 24", "raid's place: reset, above the group again")
clean(MR, "raid moved")
clean(PR, "raid reset")
-- By default: one other group above the player's, while there is room; more of them beside it.
local function testRaidPlace()
    local RP = M.newWorld()
    RP.env.InstinctDB = { groupPosition = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 26, y = -147 } }
    RP.login()
    eq(RP.env.InstinctDB.groupPosition.y, -330, "raid's default place: the group lower than its first default")
    local function raidOf(...)
        RP.setRaid(RP.player, ...)
        return place(RP)
    end
    local above, beside = "BOTTOMLEFT group TOPLEFT 0 24", "TOPLEFT group TOPRIGHT 54 16"
    RP.player.group = 1
    eq(raidOf({ name = "Bob", group = 1 }), above, "raid's default place: a raid of one group")
    eq(raidOf({ name = "Ann", group = 2 }, { name = "Bob", group = 1 }, { name = "Cid", group = 2 }), above, "raid's default place: another group above")
    eq(raidOf({ name = "Ann", group = 2 }, { name = "Dan", group = 3 }), beside, "raid's default place: two others beside")
    RP.settings.raidLines:SetValue(true)
    eq(place(RP), "TOPLEFT group TOPRIGHT 54 0", "raid's default place: two lines too")
    eq(raidOf({ name = "Ann", group = 2 }), above, "raid's default place: one line above")
    RP.settings.raidLines:SetValue(false)
    -- The room: 330 px above the group, for 24 + 16 + 5 cells of 46 and their pets' 18, 6 px apart.
    local hunters = {}
    for i = 1, 5 do hunters[i] = { name = "H" .. i, group = 2, class = i <= 2 and "HUNTER" or "MAGE" } end
    eq(raidOf(unpack(hunters)), above, "raid's default place: with the pets of two members")
    hunters[3].class = "WARLOCK"
    eq(raidOf(unpack(hunters)), beside, "raid's default place: of three, no room above")
    RP.enterCombat()
    hunters[3].class = "MAGE"
    eq(raidOf(unpack(hunters)), beside, "raid's default place: in combat, not yet")
    RP.leaveCombat()
    eq(place(RP), above, "raid's default place: at its end")
    clean(RP, "raid's default place")
end
testRaidPlace()
-- Mark of the Wild for the whole raid, in the cells' corner.
local MW = M.newWorld()
MW.login()
MW.player.group, MW.buffs = 1, { { name = "Mark of the Wild" } }
local lea, tom = { name = "Lea", group = 2 }, { name = "Tom", group = 3, buffs = { { name = "Gift of the Wild" } } }
MW.setRaid(MW.player, lea, tom, { name = "Bob", group = 1 })
local function raidMarks(world)
    local list = {}
    for _, name in ipairs({ "player", "party1", "raid1", "raid2", "raid3", "raid4" }) do
        if (world.env["InstinctBuff_" .. name] or NO_BUTTON):IsVisible() then list[#list + 1] = name end
    end
    return table.concat(list, " ")
end
eq(raidMarks(MW), "party1 raid2", "raid's marks: each member without it, once")
local leaMark, leaButton = MW.env.InstinctBuff_raid2, button(MW, 2)
check(leaMark.parent == leaButton and leaMark.level > leaButton.level, "raid's marks: over the cell, they take the click")
eq(anchor(leaMark, "TOPRIGHT", { [leaButton.cell] = "cell" }) .. " " .. size(leaMark), "TOPRIGHT cell TOPRIGHT 0 0 14x14",
    "raid's marks: in the cell's corner")
MW.casts = {}
leaMark:click()
eq(#MW.casts .. " " .. tostring((MW.casts[1] or {})[1]) .. " " .. tostring((MW.casts[1] or {})[2]), "1 Mark of the Wild raid2",
    "raid's marks: a left click casts it")
lea.buffs = { { name = "Mark of the Wild" } }
MW.fire("UNIT_AURA", "raid2")
eq(raidMarks(MW), "party1", "raid's marks: gone once cast")
lea.buffs = nil
MW.enterCombat()
MW.advance(1)
eq(raidMarks(MW), "", "raid's marks: none in combat")
MW.leaveCombat()
eq(raidMarks(MW), "party1 raid2", "raid's marks: back at its end")
clean(MW, "raid's marks")
-- The cells hidden aren't checked: those of the raid once out of it, those of the
-- group alone, nor the raid's of one's own group.
local LC, reads = M.newWorld(), {}
local function countReads(functions, name)
    local original = functions[name]
    functions[name] = function(...)
        local unitName = name == "IsSpellInRange" and select(2, ...) or ...
        if unitName ~= "target" then reads[name] = (reads[name] or 0) + 1 end
        return original(...)
    end
end
countReads(LC.env, "UnitName")
countReads(LC.env, "UnitIsVisible")
countReads(LC.env, "UnitHealthMax")
countReads(LC.env.C_Spell, "IsSpellInRange")
LC.login()
local function readsIn3Seconds()
    LC.advance(0.3)
    reads = {}
    LC.advance(3)
    return ("%d names, %d buffs, %d ranges"):format(reads.UnitName or 0, reads.UnitIsVisible or 0, reads.IsSpellInRange or 0)
end
eq(readsIn3Seconds(), "1 names, 1 buffs, 0 ranges", "checks: alone, one's own cell only")
LC.player.group = 1
LC.setRaid(LC.player, { name = "Ann", group = 1 }, { name = "Bob", group = 2 })
eq(readsIn3Seconds(), "3 names, 3 buffs, 40 ranges", "checks: in a raid, each cell shown, once for its square and its missing buff")
reads = {}
LC.fire("UNIT_HEALTH", "party1")
LC.fire("UNIT_HEALTH", "raid2")
eq(reads.UnitHealthMax, 1, "checks: an event of a hidden cell costs nothing")
LC.fire("UNIT_AURA", "raid2") -- one's own group's, in its block only
eq(reads.UnitIsVisible, nil, "checks: nor the buffs of a hidden cell")
LC.enterCombat()
eq(readsIn3Seconds(), "3 names, 0 buffs, 20 ranges", "checks: in combat, no buffs")
LC.leaveCombat()
LC.setParty()
eq(readsIn3Seconds(), "1 names, 1 buffs, 0 ranges", "checks: out of the raid, one's own cell only again")
clean(LC, "checks")
-- Each event only reads what it changes, and nothing is read for what is off.
local EV = M.newWorld()
for _, name in ipairs({ "UnitName", "UnitHealth", "UnitGetIncomingHeals", "UnitPower", "UnitCastingInfo" }) do
    countReads(EV.env, name)
end
for _, name in ipairs({ "GetSpellName", "GetSpellInfo", "GetSpellPowerCost" }) do countReads(EV.env.C_Spell, name) end
EV.login()
EV.setParty({ name = "Bob", class = "HUNTER", pet = { name = "Rex" } })
local function readsOf(act, ...)
    reads = {}
    act(...)
    local list = {}
    for name, times in pairs(reads) do list[#list + 1] = name .. " " .. times end
    table.sort(list)
    return table.concat(list, ", ")
end
eq(readsOf(EV.fire, "UNIT_HEALTH", "party1"), "UnitHealth 1", "checks: the health, not the heals to come")
eq(readsOf(EV.fire, "UNIT_HEAL_PREDICTION", "party1"), "UnitGetIncomingHeals 1", "checks: the heals to come, not the health")
eq(readsOf(EV.fire, "UNIT_SPELLCAST_START", "party1"), "", "checks: not another one's cast")
eq(readsOf(EV.fire, "UNIT_POWER_UPDATE", "party1"), "UnitPower 1", "checks: a member's power")
eq(readsOf(EV.fire, "UNIT_POWER_UPDATE", "partypet1"), "", "checks: not a pet's power, which doesn't show")
eq(readsOf(EV.fire, "SPELLS_CHANGED"):find("UnitName"), nil, "checks: the spellbook changed, but not the cures: the cells stay as they are")
EV.advance(3)
eq(readsOf(EV.advance, 1), "GetSpellInfo 20, GetSpellPowerCost 10", "checks: Eclipse and Clearcasting, on")
EV.slash("/inst diag")
EV.printed = {}
EV.advance(1)
eq(#EV.printed, 0, "checks: the diagnostics only tell the changes")
EV.slash("/inst diag")
EV.settings.eclipse:SetValue(false)
EV.settings.clearcasting:SetValue(false)
EV.advance(2.5)
eq(readsOf(EV.advance, 0.4), "", "checks: Eclipse and Clearcasting, off in the options")
eq(readsOf(EV.advance, 3), "UnitHealth 3, UnitName 3", "checks: every 3 s, only what the game may tell late")
-- An opacity is set again only when it changes.
local function countAlphas(frame)
    local original = frame.SetAlpha
    function frame.SetAlpha(...)
        reads.SetAlpha = (reads.SetAlpha or 0) + 1
        return original(...)
    end
end
countAlphas(EV.env.InstinctSquare1_party1.place)
eq(readsOf(EV.advance, 0.9):find("SetAlpha"), nil, "checks: a member's range, the same")
EV.party[1].outOfRange = true
eq(readsOf(EV.advance, 0.9):match("SetAlpha %d"), "SetAlpha 1", "checks: out of range, once")
countAlphas(EV.bars().health)
EV.enterCombat()
eq(readsOf(EV.fire, "UNIT_HEALTH", "player"):find("SetAlpha"), nil, "checks: the bars, opaque all along a fight")
EV.leaveCombat()
clean(EV, "checks of the events")
end
testRaidCells()

---------------------------------------------------------------------------
-- 20. The pets, under their owners
---------------------------------------------------------------------------
local function testPets()
local PT = M.newWorld({ class = "WARRIOR" })
PT.login()
local PETS = { "pet", "partypet1", "partypet2", "partypet3", "partypet4" }
local function shownPets(world)
    local list = {}
    for _, name in ipairs(PETS) do if memberCell(world, name):IsVisible() then list[#list + 1] = name end end
    return table.concat(list, " ")
end
-- How far from the top each member's cell is, then the block's height.
local function heights(world)
    local list = {}
    for _, name in ipairs(MEMBERS) do list[#list + 1] = ("%g"):format(math.abs(memberCell(world, name):anchor("TOPLEFT")[5])) end
    return table.concat(list, " ") .. " / " .. world.env.InstinctGroup.height
end
local function setPet(world, name, pet)
    local owner = name == "player" and world.player or world.party[tonumber(name:match("%d"))]
    owner.pet = pet
    world.fire("UNIT_PET", name)
end
setPet(PT, "player", { name = "Own" })
eq(shownPets(PT) .. ", " .. heights(PT), "pet, 0 84 150 216 282 / 328", "pets: one's own, without a group too")
setPet(PT, "player", nil)
local bob, lea, tom = { name = "Bob", class = "HUNTER" }, { name = "Lea", class = "MAGE" }, { name = "Tom", class = "MAGE" }
PT.setParty(bob, lea, tom)
eq(shownPets(PT), "", "pets: none yet")
eq(heights(PT), "0 66 150 216 282 / 328", "pets: the room of a hunter's, without it too")
setPet(PT, "party1", { name = "Rex", class = "WARRIOR", health = 50, healthMax = 200, pvp = true })
eq(shownPets(PT) .. ", " .. heights(PT), "partypet1, 0 66 150 216 282 / 328", "pets: a hunter's, nothing moves")
local hunter, rex = memberCell(PT, "party1"), memberCell(PT, "partypet1")
eq(tostring(rex.template) .. " " .. tostring(rex.attributes.unit) .. " " .. size(rex), "SecureUnitButtonTemplate partypet1 220x16",
    "pets: a secure unit button, lower")
eq(anchor(rex, "TOPLEFT", { [hunter] = "owner" }), "TOPLEFT owner BOTTOMLEFT 24 -2", "pets: just under its owner")
check(rex.level == hunter.level, "pets: over its cell too")
rex:click()
rex:click("RightButton")
eq(table.concat(PT.targeted, " ") .. ", " .. table.concat(PT.menus, " "), "partypet1, partypet1", "pets: the same clicks")
eq(rex.nameText.text .. " " .. rex.statusText.text .. " " .. rex.health.value, "Rex 25% 50", "pets: its name and its health")
eq(rex.nameText:anchor("TOPLEFT")[4] .. " " .. rex.nameText:anchor("TOPRIGHT")[4], "3 -32", "pets: its name left of its percentage")
rgb(rex.health.color, 0, 0.6, 0.096, "pets: green, not in the color of a class")
eq(rex.classIcon or rex.levelText, nil, "pets: nor its icon, nor a level")
eq(rex.nameText.font[2], 11, "pets: its name smaller")
eq(anchor(rex.cell, "TOPLEFT", { [rex] = "pet" }), "TOPLEFT pet TOPLEFT 0 0", "pets: under its owner's cell, not under the icon")
eq(tostring(rex.power:IsVisible()) .. " " .. anchor(rex.health, "BOTTOMRIGHT", { [rex.cell] = "cell" }), "false BOTTOMRIGHT cell BOTTOMRIGHT 0 0",
    "pets: the health fills the cell, no power")
eq(cellWidth(rex) .. " " .. rex.heals.width, "220 220", "pets: as wide as its owner's")
check(not rex.pvpIcon:IsVisible() and rex.auras == nil and rex.pet == nil, "pets: no PvP icon, no auras, no pet of its own")
bob.pet.health = 100
PT.fire("UNIT_HEALTH", "partypet1")
eq(rex.statusText.text, "50%", "pets: its health followed")
bob.pet.threat, bob.pet.notInRange = 3, true
PT.fire("UNIT_THREAT_SITUATION_UPDATE", "partypet1")
PT.fire("UNIT_IN_RANGE_UPDATE", "partypet1")
PT.fire("UNIT_PET", "partypet1") -- a pet has none
PT.setTarget(bob.pet)
eq(tostring(rex.threat:IsVisible()) .. " " .. rex.cell.alpha .. " " .. rex.selection.alpha .. " " .. hunter.selection.alpha, "true 0.4 1 0",
    "pets: attacked, out of range, targeted")
PT.setTarget(nil)
PT.hover(rex, true)
eq(PT.tooltip .. " " .. PT.env.InstinctGroupAuras.unit, "partypet1 partypet1", "pets: its tooltip and its auras under the mouse")
PT.hover(rex, false)
-- In combat, nothing can move: it shows where its room is kept.
PT.enterCombat()
setPet(PT, "party1", nil)
eq(shownPets(PT) .. ", " .. heights(PT), ", 0 66 150 216 282 / 328", "pets: dismissed in combat")
setPet(PT, "party1", { name = "Max", health = 1, healthMax = 1 })
eq(shownPets(PT) .. " " .. rex.nameText.text, "partypet1 Max", "pets: another one called in combat")
setPet(PT, "party1", { name = "Kit", health = 1, healthMax = 1 })
eq(rex.nameText.text, "Kit", "pets: replaced at once")
setPet(PT, "party2", { name = "Imp" })
eq(shownPets(PT) .. ", " .. heights(PT), "partypet1, 0 66 150 216 282 / 328", "pets: without a room, not before the end of combat")
PT.leaveCombat()
eq(shownPets(PT) .. ", " .. heights(PT), "partypet1 partypet2, 0 66 150 234 300 / 346", "pets: then in its room")
setPet(PT, "party2", nil)
eq(shownPets(PT) .. ", " .. heights(PT), "partypet1, 0 66 150 216 282 / 328", "pets: gone, its room too")
setPet(PT, "player", { name = "Own" })
eq(shownPets(PT) .. ", " .. heights(PT), "pet partypet1, 0 84 168 234 300 / 346", "pets: one's own")
-- Moved, the block keeps its top whatever its height.
PT.slash("/inst unlock")
PT.drag(PT.env.InstinctGroup.veil, "LEFT", 10, 0)
PT.slash("/inst lock")
eq(groupPlace(PT, "TOPLEFT"), "TOPLEFT UIParent BOTTOMLEFT 10 557", "pets: the block moved")
setPet(PT, "player", nil)
eq(groupPlace(PT, "TOPLEFT") .. " " .. PT.env.InstinctGroup.height, "TOPLEFT UIParent BOTTOMLEFT 10 557 328", "pets: its top stays")
PT.setParty(lea)
eq(shownPets(PT) .. ", " .. heights(PT), ", 0 66 132 198 264 / 310", "pets: gone with their owner")
clean(PT, "pets")
-- The happiness of a hunter's own pet.
local PH = M.newWorld({ class = "HUNTER" })
PH.login()
local own = memberCell(PH, "pet")
local function mood()
    return own.roleIcon:IsVisible() and own.roleIcon.atlas .. " " .. own.nameText:anchor("TOPLEFT")[4] or "none"
end
eq(heights(PH), "0 84 150 216 282 / 328", "pets: the room of one's own, for a hunter")
setPet(PH, "player", { name = "Rex", happiness = 3 })
eq(mood(), "UI-PetHappiness 16", "pets: happy, left of its name")
PH.player.pet.happiness = 2
PH.fire("UNIT_HAPPINESS", "pet")
eq(mood(), "UI-PetNeutral 16", "pets: content")
PH.player.pet.happiness = 1
PH.fire("UNIT_HAPPINESS", "pet")
eq(mood(), "UI-PetMad 16", "pets: unhappy")
PH.player.pet.happiness = nil
PH.fire("UNIT_HAPPINESS", "pet")
eq(mood(), "none", "pets: not told")
PH.player.pet.happiness = 3
PH.setParty({ name = "Bob", class = "HUNTER", pet = { name = "Max", happiness = 1 } })
check(not memberCell(PH, "partypet1").roleIcon:IsVisible(), "pets: not another hunter's")
PH.player.class = "WARLOCK"
PH.advance(3)
eq(mood(), "none", "pets: a hunter's only")
clean(PH, "pets, happiness")
-- A druid's cells: no square for the pets.
local PD = M.newWorld()
PD.login()
PD.setParty({ name = "Bob", class = "HUNTER", pet = { name = "Rex", dead = true } })
local his = memberCell(PD, "partypet1")
eq(size(his) .. " " .. his.statusText.text .. " " .. tostring(his.squares), "184x16 Dead nil", "pets: as wide as the cell without its square")
setSquare(PD, 1, false)
eq(size(his), "184x16", "pets: as wide as the cell, with the next square in the first one's room")
-- The raid's: under their owners too.
local rex2 = { name = "Rex", dead = true }
setSquare(PD, 1, true)
PD.player.group = 1
PD.setRaid(PD.player, { name = "Ann", class = "HUNTER", group = 2, pet = rex2 }, { name = "Cid", group = 2 },
    { name = "Dan", group = 3 }, { name = "Eve", group = 3 })
local function raidPlaces(world)
    local list = {}
    for i = 2, #world.raid do
        local point = memberCell(world, "raid" .. i):anchor("TOPLEFT")
        list[#list + 1] = ("%g,%g"):format(point[4], -point[5])
    end
    return table.concat(list, " ") .. " / " .. size(world.env.InstinctRaid)
end
eq(raidPlaces(PD), "0,16 0,86 184,16 184,68 / 362x270", "raid's pets: a column, with their room")
local hers = memberCell(PD, "raidpet2")
eq(size(hers) .. " " .. hers.nameText.text .. " " .. hers.nameText:anchor("TOPRIGHT")[4] .. " " .. tostring(hers.statusText:IsVisible()), "100x16 Rex -3 false",
    "raid's pets: their name only on their health")
check(hers:IsVisible() and not memberCell(PD, "raidpet3"):IsVisible(), "raid's pets: for who has one")
PD.settings.raidLines:SetValue(true)
eq(raidPlaces(PD), "16,0 200,0 16,70 200,70 / 930x116", "raid's pets: a line as high as its highest cell")
PD.settings.raidLines:SetValue(false)
local hunters = { PD.player }
for i = 1, 5 do hunters[i + 1] = { name = "H" .. i, class = "HUNTER", group = 2 } end
PD.setRaid(unpack(hunters))
eq(raidPlaces(PD), "0,16 0,86 0,156 0,226 0,296 / 208x360", "raid's pets: five hunters")
PD.player.group = 2
PD.setRaid(PD.player, { name = "Ann", class = "HUNTER", group = 2, pet = rex2 })
eq(shownPets(PD) .. " " .. tostring(memberCell(PD, "raidpet2"):IsVisible()), "partypet1 false", "raid's pets: one's own group's, in its block only")
clean(PD, "raid's pets")
-- What the game keeps secret.
local PS = M.newWorld({ secret = true })
PS.login()
PS.setParty({ name = "Bob", class = "HUNTER" }, { name = "Lea", class = "HUNTER", pet = { name = "Rex", health = 1, healthMax = 2 } })
eq(heights(PS) .. " " .. shownPets(PS) .. " " .. memberCell(PS, "partypet2").nameText.text, "0 66 132 216 282 / 328 partypet2 Rex",
    "pets, secret: a room only for who has one, while the class isn't known")
clean(PS, "pets, secret")
end
testPets()
end
testGroup()

-- 20. The enemies' bars, during a fight ----------------------------------------------------------------------
local function testEnemies()
local FW = M.newWorld({ class = "WARRIOR" })
FW.login()
local block = FW.env.InstinctEnemies
-- The bars seen, from top to bottom: "name at its height".
local function rows(world)
    local list = {}
    for i = 2, #world.env.InstinctEnemies.children do -- after the veil
        local bar = world.env.InstinctEnemies.children[i]
        if bar:IsVisible() then
            local point = bar:anchor("TOPLEFT")
            check(point[2] == bar.parent and point[3] == "TOPLEFT" and point[4] == 0, "enemies: on the block's left side")
            list[#list + 1] = { bar.nameText.text, point[5] }
        end
    end
    table.sort(list, function(upper, lower) return upper[2] > lower[2] end)
    for i, row in ipairs(list) do list[i] = ("%s at %g"):format(row[1], row[2]) end
    return table.concat(list, ", ")
end
-- The bar of a nameplate that came the n-th.
local function bar(n) return block.children[n + 1] end
eq(anchor(block, "TOPRIGHT", { [FW.UIParent] = "UIParent" }) .. " " .. size(block), "TOPRIGHT UIParent RIGHT -260 120 200x265",
    "enemies: right of the character")
local wolf = { name = "Wolf", health = 50, healthMax = 100, reaction = 2, fighting = true }
local boar = { name = "Boar", health = 30, healthMax = 30, reaction = 4 }
local guard = { name = "Guard", health = 1, healthMax = 1, reaction = 5, fighting = true }
local tapped = { name = "Tapped", health = 1, healthMax = 1, reaction = 2, fighting = true, tapDenied = true }
FW.setNameplate(1, boar)
FW.setNameplate(2, wolf)
FW.setNameplate(3, guard)
FW.setNameplate(4, tapped)
eq(rows(FW), "", "enemies: hidden out of combat")
FW.enterCombat()
eq(rows(FW), "", "enemies: one alone fighting, neither a friend nor someone else's: no bar")
FW.fire("UNIT_HEALTH", "nameplate2")
FW.fire("PLAYER_TARGET_CHANGED")
eq(tostring(bar(2).value) .. " " .. tostring(bar(2).selection.alpha), "nil 1", "enemies: nothing read for it")
check(not (bar(2).mouse or bar(2).mouseClick), "enemies: the clicks go through")
boar.fighting = true
FW.fire("UNIT_FLAGS", "nameplate1")
eq(rows(FW), "Wolf at 0, Boar at -53", "enemies: from two of them, who joins the fight under the others")
eq(size(bar(2)) .. " " .. bar(2).min .. "-" .. bar(2).max .. " " .. bar(2).value .. " " .. bar(2).percentText.text, "200x20 0-100 50 50%",
    "enemies: health")
rgb(bar(2).color, 0.8, 0.3, 0.22, "enemies: hostile")
rgb(bar(1).color, 0.9, 0.7, 0, "enemies: neutral")
tapped.tapDenied = false
FW.fire("UNIT_FACTION", "nameplate4")
eq(rows(FW), "Wolf at 0, Boar at -53, Tapped at -106", "enemies: no longer someone else's")
wolf.fighting = false
FW.fire("UNIT_THREAT_LIST_UPDATE", "nameplate2")
eq(rows(FW), "Boar at 0, Tapped at -53", "enemies: leaving it, the others move up")
boar.fighting = false
FW.fire("UNIT_FLAGS", "nameplate1")
eq(rows(FW), "", "enemies: only one left")
tapped.name = "Untapped"
FW.fire("UNIT_NAME_UPDATE", "nameplate4")
eq(bar(4).nameText.text, "Tapped", "enemies: alone, its bar isn't kept up to date either")
boar.fighting = true
FW.fire("UNIT_FLAGS", "nameplate1")
eq(rows(FW), "Untapped at 0, Boar at -53", "enemies: two again, up to date")
tapped.name = "Tapped"
FW.fire("UNIT_NAME_UPDATE", "nameplate4")
wolf.health = 40
FW.fire("UNIT_HEALTH", "nameplate2")
eq(bar(2).value, 50, "enemies: a hidden bar isn't kept up to date")
wolf.fighting = true
FW.fire("UNIT_HEALTH", "nameplate2")
eq(rows(FW) .. " " .. bar(2).value, "Tapped at 0, Boar at -53, Wolf at -106 40", "enemies: back, up to date")
wolf.health = 20
FW.fire("UNIT_HEALTH", "nameplate2")
eq(bar(2).value .. " " .. bar(2).percentText.text, "20 20%", "enemies: health followed")
wolf.healthMax = 200
FW.fire("UNIT_MAXHEALTH", "nameplate2")
eq(bar(2).max .. " " .. bar(2).percentText.text, "200 10%", "enemies: maximum health followed")
wolf.dead = true
FW.fire("UNIT_FLAGS", "nameplate2")
rgb(bar(2).color, 0.5, 0.5, 0.5, "enemies: dead")
wolf.name = "Old Wolf"
FW.fire("UNIT_NAME_UPDATE", "nameplate2")
eq(bar(2).nameText.text, "Old Wolf", "enemies: name followed")
-- The nameplates come and go.
FW.setNameplate(1, nil)
eq(rows(FW), "Tapped at 0, Old Wolf at -53", "enemies: a nameplate gone")
local bear = { name = "Bear", health = 5, healthMax = 10, reaction = 1, fighting = true, marker = 7 }
FW.setNameplate(1, bear)
eq(rows(FW) .. " " .. bar(1).marker.cell, "Tapped at 0, Old Wolf at -53, Bear at -106 7 of 4x4", "enemies: another one in its place")
FW.setNameplate(9, { name = "Rat", reaction = 4 })
FW.setNameplate(9, nil)
FW.fire("NAME_PLATE_UNIT_REMOVED", "nameplate10") -- shown before the addon loaded
eq(rows(FW) .. " " .. #block.children, "Tapped at 0, Old Wolf at -53, Bear at -106 6", "enemies: not fighting")

-- The threat: yellow from 1, red over it for who attacks the player.
local function threat()
    local strip = bar(1).threat
    return ("%s %g"):format(strip.value >= strip.max and "yellow" or strip.value <= strip.min and "none" or "?", strip.attacked.alpha)
end
rgb(bar(1).threat.color, 1, 0.9, 0.1, "enemies: the threat's color")
rgb(bar(1).threat.attacked.color, 1, 0, 0, "enemies: the color of who attacks the player")
eq(threat(), "none 0", "enemies: no threat")
for status, expected in pairs({ [0] = "none 0", "yellow 0", "yellow 1", "yellow 1" }) do
    bear.threatStatus, bear.attacksPlayer = status, status >= 2
    FW.fire("UNIT_THREAT_LIST_UPDATE", "nameplate1")
    eq(threat(), expected, "enemies: threat " .. status)
end

-- The target's white outline, the raid target marker.
eq(bar(1).selection.alpha .. " " .. bar(2).selection.alpha, "0 0", "enemies: no target")
FW.setTarget(bear)
eq(bar(1).selection.alpha .. " " .. bar(2).selection.alpha, "1 0", "enemies: the target")
check(not bar(2).marker:IsVisible(), "enemies: no marker")
FW.setMarker("nameplate2", 8)
eq(tostring(bar(2).marker:IsVisible()) .. " " .. bar(2).marker.cell .. " " .. size(bar(2).marker), "true 8 of 4x4 20x20", "enemies: marker")

-- Who each enemy targets, right of its bar.
local function targeted(enemyBar)
    if enemyBar.targetText.text == "" then return "nobody" end
    return ("%s %g %g %g"):format(enemyBar.targetText.text, unpack(enemyBar.targetText.textColor))
end
eq(("%s %g %d %s"):format(anchor(bar(1).targetText, "LEFT", { [bar(1)] = "bar" }), bar(1).targetText.width, bar(1).targetText.font[2],
    tostring(bar(1).targetText.wordWrap)), "LEFT bar RIGHT 6 0 120 12 false", "enemies' targets: right of the bar, clear of the outline, on one line")
eq(targeted(bar(1)), "nobody", "enemies' targets: none")
bear.target = FW.player
FW.fire("UNIT_TARGET", "nameplate1")
eq(targeted(bar(1)) .. ", " .. targeted(bar(2)), "» Me 0.78 0.61 0.43, nobody", "enemies' targets: the player, in the color of their class, for this enemy only")
FW.party[1] = { name = "Bob", class = "MAGE" }
bear.target = FW.party[1]
FW.fire("UNIT_TARGET", "nameplate1")
eq(targeted(bar(1)), "» Bob 0.25 0.78 0.92", "enemies' targets: another one, in combat")
bear.target = { name = "Rex", class = "WARRIOR" }
FW.fire("UNIT_TARGET", "nameplate1")
eq(targeted(bar(1)), "» Rex 1 1 1", "enemies' targets: a pet, in white")
FW.party[1].class = nil
bear.target = FW.party[1]
FW.fire("UNIT_TARGET", "nameplate1")
eq(targeted(bar(1)), "» Bob 1 1 1", "enemies' targets: a player whose class isn't known, in white")
local unitName = FW.env.UnitName
FW.env.UnitName = function() end
FW.fire("UNIT_TARGET", "nameplate1")
FW.env.UnitName = unitName
eq(targeted(bar(1)), "»  1 1 1", "enemies' targets: a name not known yet")
FW.settings.enemyTargets:SetValue(false)
eq(targeted(bar(1)), "nobody", "enemies' targets: turned off, in combat too")
FW.fire("UNIT_TARGET", "nameplate1")
eq(targeted(bar(1)), "nobody", "enemies' targets: still off")
FW.settings.enemyTargets:SetValue(true)
eq(targeted(bar(1)), "» Bob 1 1 1", "enemies' targets: on again")
bear.target = nil
FW.fire("UNIT_TARGET", "nameplate1")
eq(targeted(bar(1)), "nobody", "enemies' targets: none any more")
FW.party[1] = nil
local targetsOption = FW.settings.enemyTargets
check(targetsOption.initializer.parent == FW.settings.enemyBars.initializer and targetsOption.initializer.modifier() == true, "enemies' targets: its option under the bars'")
eq(targetsOption.name .. ", " .. F.settings.enemyTargets.name, "Show who each enemy targets, Montrer qui chaque ennemi cible", "enemies' targets: its option's name")
-- As the bars show, with a secret name and a secret class.
local ST = M.newWorld({ secret = true })
ST.login()
ST.enterCombat()
ST.setNameplate(1, { name = "Bear", health = 1, healthMax = 2, reaction = 2, fighting = true, target = ST.player })
ST.setNameplate(2, { name = "Wolf", health = 1, healthMax = 2, reaction = 2, fighting = true })
local secretBars = ST.env.InstinctEnemies.children
eq(targeted(secretBars[2]) .. ", " .. targeted(secretBars[3]), "» Me 1 0.49 0.04, nobody", "enemies' targets, secret: shown all the same")
clean(ST, "enemies' targets, secret")

-- Under each bar, in a line: the crowd controls, the player's debuffs, the enemy's buffs.
local function testEnemyAuras()
    local EA = M.newWorld({ secret = true })
    EA.login()
    EA.setNameplate(1, { name = "Bear", health = 1, healthMax = 2, reaction = 2, fighting = true })
    EA.setNameplate(2, { name = "Wolf", health = 1, healthMax = 2, reaction = 2, fighting = true })
    EA.setNameplate(3, { name = "Sheep", health = 1, healthMax = 2, reaction = 4 })
    local bars = EA.env.InstinctEnemies.children -- after the veil
    eq(tostring(bars[2].auras), "nil", "enemies' auras: no icon out of combat")
    EA.enterCombat()
    eq(tostring(bars[4].auras), "nil", "enemies' auras: no icon for who doesn't fight")
    local line = bars[2].auras
    local container = line.children[1]
    eq(container.unit .. " " .. bars[3].auras.children[1].unit, "nameplate1 nameplate2", "enemies' auras: each bar its enemy's")
    eq(("%s %s %s"):format(anchor(line, "TOPLEFT", { [bars[2]] = "bar" }), size(line), anchor(container, "TOPLEFT", { [line] = "line" })),
        "TOPLEFT bar BOTTOMLEFT -1 -4 200x22 TOPLEFT line TOPLEFT 1 -1", "enemies' auras: under the bar, clear of the outline, as wide as it")
    check(line.clips, "enemies' auras: what doesn't fit is cut")
    local groups = {}
    for i, group in ipairs(container.groups) do groups[i] = ("%s %d"):format(group.filter, group.options.maxFrameCount) end
    eq(table.concat(groups, ", "), "HARMFUL|CROWD_CONTROL|INCLUDE_NAME_PLATE_ONLY 8, HARMFUL|PLAYER|!CROWD_CONTROL|INCLUDE_NAME_PLATE_ONLY 8, "
        .. "HELPFUL|INCLUDE_NAME_PLATE_ONLY 8", "enemies' auras: controls, the player's debuffs, buffs")
    local counts = {}
    for i, group in ipairs(container.groups) do counts[group.key] = i end
    local places = EA.auraPlaces(container, counts)
    eq(places[container.groups[1].key] .. " / " .. places[container.groups[2].key] .. " / " .. places[container.groups[3].key],
        "0,0 / 25,0 50,0 / 75,0 100,0 125,0", "enemies' auras: on one line, evenly")
    local aura = container.groups[1].frames[1]
    eq(("%s %s %d %d"):format(size(aura), anchor(aura.bound.duration, "TOP", { [aura.bound.duration.parent] = "icon" }), aura.bound.duration.font[2], aura.bound.count.font[2]),
        "20x20 TOP icon TOP 0 0 10 10", "enemies' auras: as high as the bar, the time left in the icon")
    check(aura.boundOptions.duration.textColor and aura.bound.icon and aura.bound.cooldown and aura.bound.dispel, "enemies' auras: all their parts")
    eq(aura.mouseClick, false, "enemies' auras: the clicks go through")
    -- The option, in combat too: the bars close up.
    local option = EA.settings.enemyAuras
    eq(rows(EA), "Bear at 0, Wolf at -53", "enemies' auras: with room for them")
    option:SetValue(false)
    eq(("%s %s %s"):format(rows(EA), tostring(line:IsVisible()), size(EA.env.InstinctEnemies)), "Bear at 0, Wolf at -28 false 200x140", "enemies' auras: turned off")
    option:SetValue(true)
    eq(("%s %s %s"):format(rows(EA), tostring(line:IsVisible()), size(EA.env.InstinctEnemies)), "Bear at 0, Wolf at -53 true 200x265", "enemies' auras: on again")
    check(bars[2].auras == line, "enemies' auras: the same icons")
    eq(tostring(bars[4].auras), "nil", "enemies' auras: still none for who doesn't fight")
    eq(option.name .. ", " .. F.settings.enemyAuras.name, "Show the enemies' debuffs and buffs, Montrer les altérations et améliorations des ennemis",
        "enemies' auras: its option's name")
    check(option.initializer.parent == EA.settings.enemyBars.initializer and option.initializer.modifier() == true, "enemies' auras: its option under the bars'")
    clean(EA, "enemies' auras")
    -- Off at login, then turned on during a fight.
    EA = M.newWorld({ db = { enemyAuras = false } })
    EA.login()
    EA.enterCombat()
    EA.setNameplate(1, { name = "Bear", health = 1, healthMax = 2, reaction = 2, fighting = true })
    EA.setNameplate(2, { name = "Wolf", health = 1, healthMax = 2, reaction = 2, fighting = true })
    bars = EA.env.InstinctEnemies.children
    eq(rows(EA) .. " " .. tostring(bars[2].auras), "Bear at 0, Wolf at -28 nil", "enemies' auras: off, no icon at all")
    EA.settings.enemyAuras:SetValue(true)
    check(bars[2].auras:IsVisible() and bars[3].auras:IsVisible(), "enemies' auras: turned on during a fight")
    clean(EA, "enemies' auras, off at login")
end
testEnemyAuras()

-- The threat on the target's bar too: the same, on its left edge, clear of its percentage.
local function testTargetThreat()
    local TT = M.newWorld()
    TT.login()
    local tt = TT.bars()
    local function threatSeen()
        return ("%s %g"):format(tt.threat.value >= tt.threat.max and "yellow" or "none", tt.threat.attacked.alpha)
    end
    eq(tt.threat.width .. " " .. tt.target.leftText:anchor("LEFT")[4], "5 11", "target's threat: its place")
    local ogre = { name = "Ogre", health = 5, healthMax = 10, reaction = 2, threatStatus = 3, attacksPlayer = true }
    TT.setTarget(ogre)
    eq(threatSeen(), "yellow 1", "target's threat: it attacks the player")
    local drawn = tt.portrait.texture.draws
    ogre.threatStatus, ogre.attacksPlayer = 1, false
    TT.fire("UNIT_THREAT_LIST_UPDATE", "target")
    eq(threatSeen(), "yellow 0", "target's threat: about to")
    eq(tt.portrait.texture.draws, drawn, "target's threat: nothing else drawn again for it")
    ogre.threatStatus = 0
    local inCombatLockdown, asked = TT.env.InCombatLockdown, 0
    TT.env.InCombatLockdown = function() asked = asked + 1; return inCombatLockdown() end
    TT.fire("UNIT_THREAT_LIST_UPDATE", "target")
    TT.env.InCombatLockdown = inCombatLockdown
    eq(asked, 0, "target's threat: the bars' hiding isn't checked for it")
    eq(threatSeen(), "none 0", "target's threat: none")
    ogre.threatStatus, ogre.attacksPlayer = 2, true
    TT.fire("UNIT_THREAT_LIST_UPDATE", "target")
    TT.setTarget({ name = "Friend", health = 5, healthMax = 10, reaction = 5 })
    eq(threatSeen(), "none 0", "target's threat: not on a friend")
    TT.setTarget(ogre)
    TT.setTarget(nil)
    TT.slash("/inst unlock")
    eq(tostring(tt.target.shown) .. " " .. threatSeen(), "true none 0", "target's threat: none on its empty place")
    clean(TT, "target's threat")
end
testTargetThreat()

-- The option, at once, in combat too: nothing is kept up to date while it is off.
FW.settings.enemyBars:SetValue(false)
eq(rows(FW), "", "enemies: turned off")
eq(targetsOption.initializer.modifier(), false, "enemies' targets: greyed out with the bars off")
bear.health = 4
FW.fire("UNIT_HEALTH", "nameplate1")
FW.setNameplate(5, { name = "Boar", health = 1, healthMax = 1, reaction = 2, fighting = true })
eq(rows(FW) .. " " .. bar(1).value, " 5", "enemies: off, nothing shows nor changes")
FW.slash("/inst lock") -- refused in combat
FW.leaveCombat()
FW.slash("/inst unlock")
check(not block.veil:IsVisible(), "enemies: off, no place to move")
FW.slash("/inst lock")
FW.settings.enemyBars:SetValue(true)
FW.enterCombat()
FW.setNameplate(2, nil)
FW.setNameplate(4, nil)
FW.setNameplate(5, nil)
FW.setNameplate(6, { name = "Rat", health = 1, healthMax = 1, reaction = 2, fighting = true })
eq(rows(FW) .. " " .. bar(1).value, "Bear at 0, Rat at -53 4", "enemies: turned on again, up to date")

-- Unlocked, the block shows its place, out of combat too, and can be moved.
FW.leaveCombat()
eq(rows(FW), "", "enemies: hidden after the fight")
FW.slash("/inst unlock")
check(block:IsVisible() and block.veil:IsVisible(), "enemies: shown to be moved")
FW.enterCombat()
FW.leaveCombat()
check(block:IsVisible(), "enemies: still shown after a fight")
FW.enterCombat()
FW.trigger("EditMode.Exit")
check(block:IsVisible() and not block.veil:IsVisible(), "enemies: locked in combat, its bars stay")
FW.leaveCombat()
check(not block:IsVisible(), "enemies: then hidden after the fight")
FW.slash("/inst unlock")
FW.drag(block.veil, "TOPLEFT", 10, -20)
FW.slash("/inst lock")
eq(anchor(block, "TOPLEFT", { [FW.UIParent] = "UIParent" }), "TOPLEFT UIParent BOTTOMLEFT 10 748", "enemies: moved")
FW.trigger("EditMode.Enter")
check(block.veil:IsVisible(), "enemies: shown in Edit Mode")
FW.drag(block.veil, "TOPLEFT", 30, -40)
FW.trigger("EditMode.Exit")
eq(anchor(block, "TOPLEFT", { [FW.UIParent] = "UIParent" }) .. " " .. tostring(block.veil:IsVisible()), "TOPLEFT UIParent BOTTOMLEFT 30 728 false",
    "enemies: moved in Edit Mode")
eq(FW.env.InstinctGroup:anchor("TOPLEFT")[4], 26, "enemies: the other blocks stay")
clean(FW, "enemies")
local later = FW.reload()
later.login()
eq(anchor(later.env.InstinctEnemies, "TOPLEFT", { [later.UIParent] = "UIParent" }), "TOPLEFT UIParent BOTTOMLEFT 30 728",
    "enemies: at the same place next session")
later.slash("/inst reset")
eq(anchor(later.env.InstinctEnemies, "TOPRIGHT", { [later.UIParent] = "UIParent" }), "TOPRIGHT UIParent RIGHT -260 120",
    "enemies: back in place")
clean(later, "enemies, next session")

-- Blizzard's option for the nameplates off screen, turned on once.
local function offscreen(world) return tostring(world.cvars.nameplateShowOffscreen) end
local OFF = M.newWorld()
OFF.login()
eq(offscreen(OFF), "1", "off screen: turned on")
contains(OFF.printed, "Blizzard's option \"Show Offscreen Nameplates\" was turned on", "off screen: says so")
OFF.cvars.nameplateShowOffscreen = "0"
OFF = OFF.reload()
OFF.login()
eq(offscreen(OFF), "0", "off screen: turned off by the player, it stays off")
lacks(OFF.printed, "Show Offscreen", "off screen: nothing more to say")
OFF = M.newWorld({ cvars = { nameplateShowOffscreen = "1" } })
OFF.login()
lacks(OFF.printed, "Show Offscreen", "off screen: already on, nothing to say")
OFF = M.newWorld({ db = { enemyBars = false } })
OFF.login()
eq(offscreen(OFF), "nil", "off screen: left alone without the bars")
OFF.settings.enemyBars:SetValue(true)
eq(offscreen(OFF), "1", "off screen: turned on with them")
OFF = M.newWorld({ inCombat = true })
OFF.login()
eq(offscreen(OFF), "nil", "off screen: not in combat")
OFF.leaveCombat()
eq(offscreen(OFF), "1", "off screen: then at its end")
clean(OFF, "off screen")

-- What the game keeps secret goes to the bars all the same. Logged in in combat.
local ES = M.newWorld({ secret = true, inCombat = true })
ES.login()
ES.setNameplate(1, { name = "Bear", health = 5, healthMax = 10, reaction = 1, fighting = true, threatStatus = 3, attacksPlayer = true })
ES.setNameplate(2, { name = "Wolf", health = 5, healthMax = 10, reaction = 1, fighting = true, threatStatus = 1 })
ES.setTarget(ES.nameplates[1])
eq(rows(ES), "Bear at 0, Wolf at -53", "enemies, secret: shown at once in combat")
local first, second = ES.env.InstinctEnemies.children[2], ES.env.InstinctEnemies.children[3]
eq(first.value .. " " .. first.percentText.text .. " " .. first.threat.value .. " " .. first.threat.attacked.alpha .. " " .. first.selection.alpha,
    "5 50% 3 1 1", "enemies, secret: all shown")
eq(second.threat.value .. " " .. second.threat.attacked.alpha .. " " .. second.selection.alpha, "1 0 0", "enemies, secret: the other one")
clean(ES, "enemies, secret")
end
testEnemies()

-- What the target casts, under the first line of the player's auras on it.
local function testTargetCast()
    local TC = M.newWorld({ secret = true })
    TC.login()
    local cast, target = TC.env.InstinctTargetCast, TC.bars().target
    local function color(part) return ("%g %g %g"):format(part.vertexColor:GetRGB()) end
    -- "name icon from-to value, the color of the fill, of the rest", as the game draws them.
    local function drawn()
        if not cast:IsVisible() then return "none" end
        TC.call(cast.scripts.OnUpdate, cast, 0.01)
        local bar = cast.bar
        return ("%s %s %g-%g %g, %s, %s"):format(M.reveal(cast.nameText.text), cast.icon.texture, bar.min, bar.max, bar.value,
            color(bar:GetStatusBarTexture()), color(bar.background))
    end
    local orange, grey, dark = "0.85 0.5 0.1", "0.5 0.5 0.5", "0.1 0.1 0.1"
    local mage = { name = "Mage", health = 5, healthMax = 10, reaction = 2 }
    TC.setTarget(mage)
    eq(drawn(), "none", "target's cast: nothing cast")
    local now = TC.now
    mage.cast = { name = "Fireball", icon = 135812, from = now, to = now + 3 }
    TC.fire("UNIT_SPELLCAST_START", "target")
    eq(drawn(), ("Fireball 135812 %g-%g %g, %s, %s"):format(now * 1000, now * 1000 + 3000, now * 1000, orange, dark), "target's cast: its start")
    TC.advance(2)
    eq(drawn(), ("Fireball 135812 %g-%g %g, %s, %s"):format(now * 1000, now * 1000 + 3000, now * 1000 + 2000, orange, dark), "target's cast: fills with the time")
    mage.cast.to = now + 4
    TC.fire("UNIT_SPELLCAST_DELAYED", "target")
    eq(cast.bar.max, now * 1000 + 4000, "target's cast: delayed")
    mage.cast.locked = true
    TC.fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "target")
    check(drawn():find(grey .. ", " .. dark, 1, true), "target's cast: grey while it can't be interrupted")
    mage.cast.locked = false
    TC.fire("UNIT_SPELLCAST_INTERRUPTIBLE", "target")
    check(drawn():find(orange .. ", " .. dark, 1, true), "target's cast: it can be again")
    for _, event in ipairs({ "STOP", "FAILED", "INTERRUPTED" }) do
        local spell = mage.cast
        mage.cast = nil
        TC.fire("UNIT_SPELLCAST_" .. event, "target")
        eq(drawn(), "none", "target's cast: over, " .. event)
        mage.cast = spell
        TC.fire("UNIT_SPELLCAST_START", "target")
        check(cast:IsVisible(), "target's cast: another one after " .. event)
    end
    -- A channel: the rest is lit, and shrinks.
    mage.cast = { name = "Blizzard", icon = 135857, from = now, to = now + 8, channel = true }
    TC.fire("UNIT_SPELLCAST_CHANNEL_START", "target")
    eq(drawn(), ("Blizzard 135857 %g-%g %g, %s, %s"):format(now * 1000, now * 1000 + 8000, now * 1000 + 2000, dark, orange), "target's channel: empties")
    mage.cast.to = now + 6
    TC.fire("UNIT_SPELLCAST_CHANNEL_UPDATE", "target")
    eq(cast.bar.max, now * 1000 + 6000, "target's channel: shortened")
    mage.cast.locked = true
    TC.fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "target")
    check(drawn():find(dark .. ", " .. grey, 1, true), "target's channel: can't be interrupted")
    -- With the target.
    TC.setTarget({ name = "Wolf", health = 5, healthMax = 10, reaction = 2 })
    eq(drawn(), "none", "target's cast: not the new target's")
    TC.setTarget(mage)
    check(drawn():find("Blizzard", 1, true), "target's cast: a target already casting")
    TC.setTarget(nil)
    eq(drawn(), "none", "target's cast: no target")
    TC.setTarget(mage)
    mage.cast = nil
    TC.fire("UNIT_SPELLCAST_CHANNEL_STOP", "target")
    eq(drawn(), "none", "target's channel: over")
    -- The player's own aren't secret.
    TC.player.cast = { name = "Slam", icon = 1, from = now, to = now + 1 }
    TC.setTarget(TC.player)
    check(drawn():find("Slam 1 ", 1, true), "target's cast: oneself")
    -- Its place and its size, from the options.
    local frames = { [target] = "target", [cast.iconFrame] = "icon" }
    eq(anchor(cast, "TOPLEFT", frames) .. ", " .. anchor(cast, "TOPRIGHT", frames), "TOPLEFT target BOTTOMLEFT 0 -46.25, TOPRIGHT target BOTTOMRIGHT 0 -46.25",
        "target's cast: under the first line of the player's auras, as wide as the bar")
    eq(("%d %s, %s, %d"):format(cast.height, size(cast.iconFrame), anchor(cast.bar, "TOPLEFT", frames), cast.nameText.font[2]),
        "20 20x20, TOPLEFT icon TOPRIGHT 4 0, 14", "target's cast: as high as the player's bars")
    check(cast.nameText.wordWrap == false and cast.nameText:anchor("RIGHT"), "target's cast: a long name is cut short")
    eq(table.concat(cast.bar.background.color, " "), "1 1 1 1", "target's cast: its empty part takes the color given")
    TC.settings.barHeight:SetValue(28)
    TC.settings.fontSize:SetValue(16)
    eq(("%g %d %s %d"):format(cast:anchor("TOPLEFT")[5], cast.height, size(cast.iconFrame), cast.nameText.font[2]), "-59.25 28 28x28 16",
        "target's cast: follows the options' sizes")
    -- The option, in combat too.
    local option = TC.settings.targetCast
    TC.enterCombat()
    option:SetValue(false)
    eq(drawn(), "none", "target's cast: turned off")
    TC.fire("UNIT_SPELLCAST_START", "target")
    eq(drawn(), "none", "target's cast: still off")
    option:SetValue(true)
    check(drawn():find("Slam", 1, true), "target's cast: on again")
    eq(option.name .. ", " .. F.settings.targetCast.name, "Show what the target casts, Afficher le sort que lance la cible", "target's cast: its option's name")
    clean(TC, "target's cast")
    -- After a /reload, the target may be casting already.
    TC = M.newWorld()
    TC.target = { name = "Mage", health = 5, healthMax = 10, reaction = 2, cast = { name = "Frostbolt", icon = 2, from = 0, to = 9 } }
    TC.login()
    check(TC.env.InstinctTargetCast:IsVisible(), "target's cast: at login")
    clean(TC, "target's cast, at login")
end
testTargetCast()

print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
