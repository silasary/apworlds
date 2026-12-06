-- ============================================================================
-- Toy Story 2 (PS1) Archipelago - ALL-IN-ONE BizHawk script
-- ----------------------------------------------------------------------------
-- CONNECTOR VERSION: 4.0.2   <-- must match the .apworld release.
--   If a player reports odd behaviour (e.g. checks sending early), have them
--   confirm this line. It is also printed in the BizHawk Lua console on load and
--   again when settings are received, so they can read it back without opening
--   the file. A mismatch with the current release means their connector is stale.
-- ============================================================================
-- This ONE file replaces BOTH old scripts. You no longer load
-- connector_bizhawk_generic.lua separately - it is bundled at the bottom here.
-- Open the BizHawk Lua Console and load ONLY this file (after your ROM is open).
--
--   Part 1: Toy Story 2 tracking logic. Registers an onframestart handler
--           (ts2_main) and returns - it does NOT block.
--   Part 2: the stock Archipelago generic BizHawk connector (c) 2023 Zunawe,
--           MIT. It runs the blocking frame loop that talks to the Python
--           client; ts2_main fires every frame inside that loop.
--
-- Each part is wrapped in its own do...end so their top-level locals get
-- separate scopes (Lua caps locals at 200 per function/chunk). Global functions
-- (ts2_main, the connector's main/tick) and the onframestart handler still work
-- across the boundary. Do not split this file.
-- ============================================================================

-- === Part 1: Toy Story 2 logic =============================================

-- Single source of truth for the connector release version (see header). Bump this
-- in lockstep with the .apworld release. Global so it stays in scope across the
-- Part 1 / Part 2 do...end blocks without consuming a local slot.
TS2_VERSION = "4.0.2"
-- Free-text build tag, printed beside the version on load. NOT parsed anywhere:
-- the client and the title screen only ever read TS2_VERSION, so a hotfix can
-- be told apart in a player's console without tripping the version check.
TS2_BUILD = nil

-- ── Debug log (ON by default since 3.1.2) ──────────────────────────────────
-- Every session writes ts2_debug.txt in a ts2_debug folder next to ts2.lua
-- (normally Archipelago\data\lua\ts2_debug -- BizHawk runs a script from its
-- own folder), so a player who hits a crash already has the log when they
-- report it, and can delete the whole folder whenever they like. Lua can't
-- make folders without popping a command window, so the CLIENT creates it
-- (3.1.3); without it (no client, or ts2.lua loaded from somewhere else) the
-- files go straight next to ts2.lua as in 3.1.2. A seed whose
-- yaml has "Turn Debug Off" on switches it off: the client says so through
-- DEBUG_ADDR, and until it does, lines are held in memory rather than written
-- (so a debug-off player never gets a file). If no client turns up within
-- TS2_DEBUG_DECIDE_FRAMES the held lines are written anyway -- "it never
-- connected" is exactly the session worth having a log of.
--
-- What it records: the session (connector, BizHawk, Lua, ROM), the client
-- handshake, level changes, boss defeats and boss health, deaths, savestate
-- loads, every change to the shared bytes the client drives (items, traps,
-- death links), every on-screen item-feed message, every change to the game
-- code words this script patches, a heartbeat every ~10s, any Lua error, and,
-- if the game looks frozen in a level, a FREEZE report plus a one-off RAM dump
-- (ts2_freeze_dump.bin) taken while the crash is still on screen.
-- Setting TS2_DEBUG = false here turns it off for every seed.
TS2_DEBUG = true
TS2_DEBUG_FILE = "ts2_debug.txt"
TS2_DEBUG_OLD_FILE = "ts2_debug.old.txt"        -- the previous log, once it gets big
TS2_DEBUG_MAX_BYTES = 5 * 1024 * 1024
TS2_DEBUG_DUMP_FILE = "ts2_freeze_dump.bin"
TS2_DEBUG_DIR = "ts2_debug"
ts2_dbg_dir_ok = nil         -- does TS2_DEBUG_DIR exist? (checked on first use)
-- Where a debug file goes: inside TS2_DEBUG_DIR when it exists, else beside
-- ts2.lua. Opening a file for append inside it only works if it exists.
function ts2_dbg_path(name)
    if ts2_dbg_dir_ok == nil then
        local f = io.open(TS2_DEBUG_DIR .. "/" .. TS2_DEBUG_FILE, "a")
        ts2_dbg_dir_ok = f ~= nil
        if f then f:close() end
    end
    return ts2_dbg_dir_ok and (TS2_DEBUG_DIR .. "/" .. name) or name
end
TS2_DEBUG_HEARTBEAT = 600   -- frames between heartbeat snapshots (~10s at 60fps)
TS2_DEBUG_DECIDE_FRAMES = 3600   -- write without a client after ~60s
TS2_DEBUG_HOLD_MAX = 3000        -- lines held while undecided
-- 0x1FEC27, client -> lua: 0xD0 debug on, 0xD1 "Turn Debug Off". Zeroed on init
-- so boot garbage can never read as either.
DEBUG_ADDR = 0x1FEC27
DEBUG_TAG  = 0xD0
-- Globals (not locals): the main chunk is at the 200-local ceiling.
ts2_dbg_handle = nil
ts2_dbg_hb_frame = 0
ts2_dbg_state = "pending"        -- "pending" (holding lines), "on", "off"
ts2_dbg_held = {}
ts2_dbg_wait = 0
ts2_dbg_settings_wait = 0
function ts2_dbg_open()
    if ts2_dbg_handle then return ts2_dbg_handle end
    -- Keep the file from growing forever now that it is always on: past the
    -- cap, the current log becomes ts2_debug.old.txt and a fresh one starts.
    local f = io.open(ts2_dbg_path(TS2_DEBUG_FILE), "rb")
    if f then
        local size = f:seek("end") or 0
        f:close()
        if size > TS2_DEBUG_MAX_BYTES then
            pcall(os.remove, ts2_dbg_path(TS2_DEBUG_OLD_FILE))
            pcall(os.rename, ts2_dbg_path(TS2_DEBUG_FILE), ts2_dbg_path(TS2_DEBUG_OLD_FILE))
        end
    end
    ts2_dbg_handle = io.open(ts2_dbg_path(TS2_DEBUG_FILE), "a")
    if ts2_dbg_handle then
        local function g(fn) local ok, v = pcall(fn); return ok and tostring(v) or "?" end
        ts2_dbg_handle:write(string.format(
            "\n==== ts2 debug session %s ====\n"
            .. "connector %s%s | BizHawk %s | %s | ROM %s (hash %s)\n"
            .. "If you are reporting a bug, attach this whole file.\n",
            os.date("%Y-%m-%d %H:%M:%S"), tostring(TS2_VERSION),
            TS2_BUILD and (" (" .. TS2_BUILD .. ")") or "",
            g(client.getversion), tostring(_VERSION),
            g(gameinfo.getromname), g(gameinfo.getromhash)))
        ts2_dbg_handle:flush()
    end
    return ts2_dbg_handle
end
function ts2_debug(msg)
    if not TS2_DEBUG or ts2_dbg_state == "off" then return end
    local fr = (type(emu) == "table" and emu.framecount and emu.framecount()) or -1
    local line = string.format("[f%d %s] %s\n", fr, os.date("%H:%M:%S"), msg)
    if ts2_dbg_state == "pending" then
        if #ts2_dbg_held < TS2_DEBUG_HOLD_MAX then ts2_dbg_held[#ts2_dbg_held + 1] = line end
        return
    end
    local h = ts2_dbg_open()
    if h then h:write(line); h:flush() end
end
-- Slow-frame log (3.2.0). A frame where this script takes longer than
-- TS2_PROF.slow_ms is noted with where the time went, at most one line a
-- second, plus a count once a minute. Two clocks: the script's own frame work
-- (ts2_main) and the client's messages (the connector's tick). If the game
-- hitches and neither shows up here, the hitch is not this script.
TS2_PROF = { slow_ms = 8, last = -9999, n = 0, worst = 0, cn = 0, cworst = 0, t = 0,
             x = 0, dbg = 0, lc = 0, s = {}, mark = 0, mem0 = 0 }
-- Section clock: time since the last mark goes to `name`. A handful of these
-- run through ts2_main every frame; os.clock and one table write each.
function ts2_ps(name)
    if TS2_OFF and TS2_OFF.profiler then return end
    local P = TS2_PROF
    local now = os.clock()
    P.s[name] = (P.s[name] or 0) + (now - P.mark)
    P.mark = now
end
function ts2_ps_top()
    local t = {}
    for k, v in pairs(TS2_PROF.s) do if v >= 0.0005 then t[#t + 1] = { k, v } end end
    table.sort(t, function(a, b) return a[2] > b[2] end)
    local out = {}
    for i = 1, math.min(6, #t) do out[#out + 1] = string.format("%s %.1f", t[i][1], t[i][2] * 1000) end
    return table.concat(out, ", ")
end
function ts2_prof_frame(kind, sec)
    local ms = sec * 1000
    local P = TS2_PROF
    local f = (type(emu) == "table" and emu.framecount and emu.framecount()) or 0
    if ms >= P.slow_ms then
        if kind == "script" then
            P.n = P.n + 1; if ms > P.worst then P.worst = ms end
        else
            P.cn = P.cn + 1; if ms > P.cworst then P.cworst = ms end
        end
        if f - P.last >= 60 then
            P.last = f
            if kind == "script" then
                local mem = collectgarbage("count")
                ts2_debug(string.format("slow frame: script %.1f ms in level %d -- %s -- Lua memory %.0f KB -> %.0f KB",
                    ms, mainmemory.read_u8(0x0A16A8), ts2_ps_top(), P.mem0, mem))
            else
                ts2_debug(string.format("slow frame: client messages %.1f ms", ms))
            end
        end
    end
    if f - P.t >= 3600 then
        if P.n + P.cn > 0 then
            ts2_debug(string.format("slow frames this minute: script %d (worst %.1f ms), client messages %d (worst %.1f ms)",
                P.n, P.worst, P.cn, P.cworst))
        end
        P.t, P.n, P.worst, P.cn, P.cworst = f, 0, 0, 0, 0
    end
end

-- Settle "on" or "off" once per script session. Runs every frame until then.
function ts2_debug_decide()
    if ts2_dbg_state ~= "pending" then return end
    if not TS2_DEBUG then ts2_dbg_state = "off"; ts2_dbg_held = {}; return end
    local v = mainmemory.read_u8(DEBUG_ADDR)
    local verdict = nil
    if (v & 0xFE) == DEBUG_TAG then
        verdict = (v & 1) == 1 and "off" or "on"
    elseif SETTINGS_SEEN then
        -- A client from before 3.1.2 never writes the byte: count it as on.
        ts2_dbg_settings_wait = ts2_dbg_settings_wait + 1
        if ts2_dbg_settings_wait > 300 then verdict = "on" end
    else
        ts2_dbg_wait = ts2_dbg_wait + 1
        if ts2_dbg_wait >= TS2_DEBUG_DECIDE_FRAMES then verdict = "on" end
    end
    if verdict == "off" then
        ts2_dbg_state = "off"; ts2_dbg_held = {}
        print("[TS2] Debug log off (this seed's yaml has Turn Debug Off).")
    elseif verdict == "on" then
        ts2_dbg_state = "on"
        local h = ts2_dbg_open()
        if h then
            for _, line in ipairs(ts2_dbg_held) do h:write(line) end
            h:flush()
        end
        ts2_dbg_held = {}
        if not SETTINGS_SEEN then ts2_debug("no client settings after 60s -- logging anyway") end
        print("[TS2] Debug log on: " .. ts2_dbg_path(TS2_DEBUG_FILE)
              .. (ts2_dbg_dir_ok and ", in the folder next to ts2.lua." or ", next to ts2.lua."))
    end
end

-- Watchers: log what changed, never what stayed the same. Each entry is
-- {address, size (1/2/4), label}. Read once per frame; cheap.
TS2_DBG_SHARED = {
    {0x1FFFE3, 1, "tokens"}, {0x1FFFE5, 1, "level unlocks lo"}, {0x1FFFE7, 1, "level unlocks hi"},
    {0x1FFFE9, 1, "tickets"}, {0x1FFFEB, 1, "laser level"}, {0x1FFFEC, 1, "spin level"},
    {0x1FFFED, 1, "move unlocks lo"}, {0x1FFFEF, 1, "move unlocks hi"},
    {0x1FFFF2, 1, "boss defeats"}, {0x1FFFD2, 1, "dizzy trap queue"},
    {0x1FE981, 1, "narrow vision trap queue"}, {0x1FE982, 1, "invincible enemies trap queue"},
    {0x1FE983, 1, "freeze trap queue"}, {0x1FE984, 1, "cutscene trap queue"},
    {0x1FE985, 1, "damage trap queue"}, {0x1FE986, 1, "death link queue"},
    {0x1FE987, 1, "extra life queue"}, {0x1FE988, 1, "extra battery queue"},
    {0x1FE96B, 1, "invincible buzz queue"}, {0x1FEC22, 1, "missions"},
    {0x1FEC25, 1, "challenge flags"}, {0x1FEC26, 1, "battery capacity count"},
    {0x0A136E, 1, "death/exit state"}, {0x0B2222, 1, "lives"},
}
-- Game code this script rewrites. A CPU crash is most often a bad instruction,
-- so every change here (ours, or the game reloading an overlay) is logged.
TS2_DBG_CODE = {
    {0x048AC4, 4, "push"}, {0x049A04, 4, "double jump"}, {0x04A636, 4, "laser prog"},
    {0x04AD20, 4, "spin L2"}, {0x04AFF4, 4, "pole vault"}, {0x04B000, 4, "vault"},
    {0x04BD48, 4, "rope"}, {0x04C308, 4, "ledge a"}, {0x04C310, 4, "ledge"},
    {0x04C31C, 4, "ledge b"}, {0x04C324, 4, "ledge c"}, {0x06D610, 4, "enemy damage"},
    {0x0750C0, 4, "shop patch A"}, {0x0778D8, 4, "shop patch B"},
    {0x074FE8, 4, "spin meter box"}, {0x075DBC, 4, "spin meter bar"},
}
ts2_dbg_last = {}
ts2_dbg_code_count = {}
ts2_dbg_feed_seq = nil
ts2_dbg_boss_hp = nil
ts2_dbg_freeze = {sig = nil, same = 0, reported = false, dumped = false}
function ts2_dbg_read(a, n)
    if n == 1 then return mainmemory.read_u8(a)
    elseif n == 2 then return mainmemory.read_u16_le(a) end
    return mainmemory.read_u32_le(a)
end
function ts2_debug_watch(level)
    for _, w in ipairs(TS2_DBG_SHARED) do
        local v = ts2_dbg_read(w[1], w[2])
        local was = ts2_dbg_last[w[1]]
        if was ~= nil and was ~= v then
            ts2_debug(string.format("%s: %d -> %d", w[3], was, v))
        end
        ts2_dbg_last[w[1]] = v
    end
    for _, w in ipairs(TS2_DBG_CODE) do
        local v = ts2_dbg_read(w[1], 4)
        local key = w[1] + 0x10000000
        local was = ts2_dbg_last[key]
        if was ~= nil and was ~= v then
            local n = (ts2_dbg_code_count[key] or 0) + 1
            ts2_dbg_code_count[key] = n
            if n <= 50 then
                ts2_debug(string.format("code 0x%06X (%s): %08X -> %08X  level=%d%s",
                    w[1], w[3], was, v, level, n == 50 and "  (no more lines for this one)" or ""))
            end
        end
        ts2_dbg_last[key] = v
    end
    -- The on-screen item feed: one line per message shown.
    local seq = mainmemory.read_u8(0x1FEA00)
    if ts2_dbg_feed_seq ~= nil and seq ~= ts2_dbg_feed_seq and seq ~= 0 then
        local t = {}
        for i = 0, 127 do
            local c = mainmemory.read_u8(0x1FEA01 + i)
            if c == 0 then break end
            t[#t + 1] = (c >= 32 and c < 127) and string.char(c) or "."
        end
        ts2_debug("item feed: " .. table.concat(t))
    end
    ts2_dbg_feed_seq = seq
    -- Boss health, only in a boss fight (the address means nothing elsewhere).
    if level == 3 or level == 6 or level == 9 or level == 12 or level == 15 then
        local hp = mainmemory.read_u16_le(0x0C2F1A)
        if ts2_dbg_boss_hp ~= nil and hp ~= ts2_dbg_boss_hp then
            ts2_debug(string.format("boss hp: %d -> %d (level %d)", ts2_dbg_boss_hp, hp, level))
        end
        ts2_dbg_boss_hp = hp
    else
        ts2_dbg_boss_hp = nil
    end
end
-- Freeze detector. The game redraws its transform table (0x180000-0x19FFFF)
-- every frame while a level is running; a crashed PS1 CPU stops touching it.
-- 3.1.3: the game's own globals (0x0A0000-0x0BFFFF) are sampled too, because
-- they keep ticking through dialogs and quiet moments that can leave the
-- drawing static, and a crashed CPU stops those as well. Sampled every 30
-- frames, and only while the level is live and not paused, so menus and
-- loading screens can't trip it. 10 seconds of nothing changing in a live
-- level is reported (at most TS2_DEBUG_FREEZE_MAX times a session), with one
-- RAM dump taken while the crash is still on screen.
-- (3.1.2 also asked BizHawk for the CPU registers here. Nymashock doesn't
-- support that and prints an error to the Lua Console, pcall or not.)
TS2_DEBUG_FREEZE_MAX = 3
-- ── Performance test switches (3.2.0) ───────────────────────────────────────
-- For tracking down a hitch: put a file named ts2_disable.txt next to ts2.lua
-- (Archipelago\data\lua) with any of these words in it, then reload ts2.lua.
-- Each word turns that part off for the session, and the debug log says so.
--   rex          Rex Hide 'n Seek placement (Rex stays at his own spot)
--   zone         only the "show Rex in any room" hook
--   music        the music randomizer's code patches (music stays vanilla)
--   shortcuts    Remembered Shortcuts
--   sounds       the sound traps, Buzz Quip and Eject Buzz
--   souls        Souls (3.4.0): nothing hidden, no fight held back
--   rooms        the Airport Infiltration rooms fix (4.0.2)
--   freezecheck  the debug log's freeze check
--   profiler     the debug log's slow-frame timing
--   all          every one of the above: ts2.lua then does per frame only
--                what 3.1.4 did (plus the frame watch below)
--   watch        the frame watch (long frames and lag-frame runs)
-- Without the file (the normal case) nothing is off.
-- Whether the file was found is printed to the Lua Console when ts2.lua
-- loads, so a test that didn't take is easy to spot.
TS2_OFF = {}
TS2_OFF_FOUND = false
do
    local f = io.open("ts2_disable.txt", "r")
    if f then
        TS2_OFF_FOUND = true
        local txt = (f:read("a") or ""):lower()
        f:close()
        for w in txt:gmatch("%a+") do TS2_OFF[w] = true end
        if TS2_OFF.all then
            for _, w in ipairs({ "rex", "zone", "music", "shortcuts", "sounds", "freezecheck", "profiler", "souls", "rooms" }) do
                TS2_OFF[w] = true
            end
        end
    end
end
function ts2_off_line()
    if not TS2_OFF_FOUND then return nil end
    local t = {}
    for k in pairs(TS2_OFF) do t[#t + 1] = k end
    table.sort(t)
    return "performance test: ts2_disable.txt found, turned off: " .. (#t > 0 and table.concat(t, ", ") or "(no known words)")
end
print(TS2_OFF_FOUND and ("[TS2] " .. ts2_off_line())
    or "[TS2] ts2_disable.txt not found next to ts2.lua: everything is on.")

-- Frame watch (3.2.0, for the hitch hunt). Two things the script's own timing
-- can't see:
--   * a long frame: real time between two frames well over the normal 16.7 ms,
--     with how much of it was this script and the client's messages. A long
--     frame that isn't ours is BizHawk itself (or Windows).
--   * a run of lag frames: frames where the game didn't read the controller,
--     i.e. the game itself slowing down (too much to do, e.g. drawing). That
--     kind of hitch never shows as a long frame.
-- Lines are rate-limited (one a second) and summed up once a minute.
TS2_WATCH = { last = nil, script = 0, client = 0, lag_run = 0, lag_n = 0, frames = 0,
              long_n = 0, long_worst = 0, run_n = 0, run_worst = 0, said = -9999, t = nil,
              mem = 0 }
function ts2_watch_frame()
    if TS2_OFF.watch then return end
    local W = TS2_WATCH
    local now = os.clock()
    local f = emu.framecount()
    W.t = W.t or f
    local function say(msg)
        if f - W.said >= 60 then W.said = f; ts2_debug(msg) end
    end
    if W.last then
        local gap = (now - W.last) * 1000
        -- Over 2 s is BizHawk paused or a menu open, not a hitch.
        if gap >= 50 and gap < 2000 then
            W.long_n = W.long_n + 1
            if gap > W.long_worst then W.long_worst = gap end
            local mem = collectgarbage("count")
            say(string.format("long frame: %.0f ms (script %.1f ms, client %.1f ms, rest is BizHawk) level %d, Lua memory %.0f KB -> %.0f KB",
                gap, W.script * 1000, W.client * 1000, mainmemory.read_u8(0x0A16A8), W.mem, mem))
        end
    end
    local ok, lagged = pcall(emu.islagged)
    if ok and lagged then
        W.lag_run = W.lag_run + 1; W.lag_n = W.lag_n + 1
    else
        if W.lag_run >= 4 then
            W.run_n = W.run_n + 1
            if W.lag_run > W.run_worst then W.run_worst = W.lag_run end
            say(string.format("lag run: the game skipped %d frames in a row in level %d", W.lag_run, mainmemory.read_u8(0x0A16A8)))
        end
        W.lag_run = 0
    end
    W.frames = W.frames + 1
    if f - W.t >= 3600 then
        ts2_debug(string.format("frame watch this minute: %d lag frames of %d, %d lag runs of 4+ (longest %d), %d long frames (worst %.0f ms)",
            W.lag_n, W.frames, W.run_n, W.run_worst, W.long_n, W.long_worst))
        W.t, W.lag_n, W.frames, W.run_n, W.run_worst, W.long_n, W.long_worst = f, 0, 0, 0, 0, 0, 0
    end
    W.last, W.script, W.client, W.mem = now, 0, 0, collectgarbage("count")
end

function ts2_debug_freeze(level, live)
    if TS2_OFF.freezecheck then return end
    local fz = ts2_dbg_freeze
    if not live or mainmemory.read_u8(0x0A10F4) ~= 0 then fz.sig = nil; fz.same = 0; fz.i = nil; return end
    -- 3.2.0: the 384 samples are read 13 a frame, a full pass every 30 frames,
    -- instead of all 384 on every 30th frame -- that one heavy frame showed up
    -- as a small regular hitch.
    if fz.i == nil then fz.i, fz.acc, fz.f0 = 0, 0, emu.framecount() end
    local acc, i = fz.acc, fz.i
    for _ = 1, 13 do
        if i >= 384 then break end
        local a = (i < 128) and (0x180000 + i * 0x400) or (0x0A0000 + (i - 128) * 0x200)
        acc = (acc * 31 + mainmemory.read_u32_le(a)) % 4294967291
        i = i + 1
    end
    fz.acc, fz.i = acc, i
    if i < 384 then return end
    local spent = math.max(1, emu.framecount() - fz.f0)
    fz.i = nil
    if acc == fz.sig then fz.same = fz.same + spent else fz.sig = acc; fz.same = 0; fz.reported = false end
    if fz.same >= 600 and not fz.reported and (fz.count or 0) < TS2_DEBUG_FREEZE_MAX then
        fz.reported = true
        fz.count = (fz.count or 0) + 1
        ts2_debug(string.format(
            "FREEZE? nothing in the game has changed for 10s in level %d (hp=%d lives=%d)",
            level, mainmemory.read_s16_le(0x0B221E), mainmemory.read_u8(0x0B2222)))
        if not fz.dumped then
            fz.dumped = true
            local okd, err = pcall(function()
                local out = io.open(ts2_dbg_path(TS2_DEBUG_DUMP_FILE), "wb")
                if not out then error("could not open " .. ts2_dbg_path(TS2_DEBUG_DUMP_FILE)) end
                local CH = 0x10000
                for base = 0, 0x200000 - CH, CH do
                    local t = mainmemory.read_bytes_as_array and mainmemory.read_bytes_as_array(base, CH)
                    local parts = {}
                    if t then
                        for i = 1, CH, 4096 do
                            parts[#parts + 1] = string.char(table.unpack(t, i, math.min(i + 4095, CH)))
                        end
                    else
                        local r = mainmemory.readbyterange(base, CH)
                        local buf = {}
                        for i = 0, CH - 1 do buf[#buf + 1] = string.char(r[i] or 0) end
                        parts[1] = table.concat(buf)
                    end
                    out:write(table.concat(parts))
                end
                out:close()
            end)
            ts2_debug(okd and ("RAM saved to " .. ts2_dbg_path(TS2_DEBUG_DUMP_FILE) .. " -- send it with this log")
                          or ("RAM dump failed: " .. tostring(err)))
        end
    end
end

-- ── Pad trace (OFF by default) ──────────────────────────────────────────────
-- Diagnostic for "the controller stops responding". Set
--   TS2_PAD_TRACE = true
-- reproduce the problem, close the script, and send ts2_padtrace.txt (written
-- next to EmuHawk.exe). It records two things:
--
--   1. Once a second: the raw bytes around the game's pad buffer, the two
--      button words the game's own code tests, and what the emulator says is
--      actually pressed (including analog stick values when the pad has them).
--      Read side by side, those show what analog mode changes in memory.
--
--   2. Every write -- from this script OR from the AP client, which writes
--      through the connector -- that lands inside those same ranges, with the
--      function and line it came from. That shows which of OUR writes touches
--      the input path, and from which frame.
--
-- Off, it installs nothing and costs one flag check. On, it routes memory
-- writes through a thin proxy, so leave it off for normal play.
TS2_PAD_TRACE = false
TS2_PAD_TRACE_FILE = "ts2_padtrace.txt"
TS2_PAD_TRACE_WATCH = {
    {0x0A3DC0, 0x0A3DFF, "pad"},       -- raw pad buffer (0x0A3DDA/DB = button bytes)
    {0x0A12A8, 0x0A12C7, "visorw"},    -- button word the visor code tests (0x0A12B4)
    {0x0A15B0, 0x0A15CF, "jumpw"},     -- button word the jump code tests  (0x0A15BC)
}
-- Globals, not locals: the main chunk is at Lua's 200-local ceiling.
ts2_pt = { fh = nil, frame = 0, seen = {}, counts = {}, skip = {} }

function ts2_pt_log(line)
    if not ts2_pt.fh then
        ts2_pt.fh = io.open(TS2_PAD_TRACE_FILE, "a")
        if ts2_pt.fh then
            ts2_pt.fh:write("\n==== ts2 pad trace (connector " .. tostring(TS2_VERSION) .. ") ====\n")
            ts2_pt.fh:write("Reproduce: play a few seconds, press some buttons, toggle ANALOG,\n")
            ts2_pt.fh:write("press buttons again, wait 5s, close the script. Attach this file.\n\n")
        end
    end
    if ts2_pt.fh then ts2_pt.fh:write(line .. "\n"); ts2_pt.fh:flush() end
    print("[padtrace] " .. line)
end

function ts2_pt_hit(addr, size)
    for _, w in ipairs(TS2_PAD_TRACE_WATCH) do
        if addr <= w[2] and addr + size - 1 >= w[1] then return w[3] end
    end
    return nil
end

function ts2_pt_where()
    -- Walk up until we leave the tracer itself. A fixed depth is wrong the
    -- moment anything (pcall, a wrapper) adds a frame, and naming the tracer's
    -- own function as the culprit would send the investigation the wrong way.
    if type(debug) ~= "table" or type(debug.getinfo) ~= "function" then return "?" end
    for level = 2, 12 do
        local info = debug.getinfo(level, "Slnf")
        if not info then break end
        if info.what ~= "C" and not ts2_pt.skip[info.func] then
            return string.format("%s:%s", tostring(info.name or "main"),
                                 tostring(info.currentline or "?"))
        end
    end
    return "?"
end

function ts2_pt_record(kind, addr, size, value, domain)
    if domain and domain ~= "MainRAM" then return end
    local tag = ts2_pt_hit(addr, size)
    if not tag then return end
    local where = ts2_pt_where()
    local key = string.format("%s %06X %s", kind, addr, where)
    ts2_pt.counts[key] = (ts2_pt.counts[key] or 0) + 1
    if not ts2_pt.seen[key] then
        ts2_pt.seen[key] = true
        ts2_pt_log(string.format("[f%d] FIRST WRITE %-6s %s 0x%06X = %s  from %s",
            ts2_pt.frame, tag, kind, addr, tostring(value), where))
    end
end

if TS2_PAD_TRACE then
    -- Proxy the globals rather than poking fields on BizHawk's own library
    -- tables, which may not accept assignment. Every call site looks
    -- `mainmemory` / `memory` up by name at call time, so this catches them all.
    TS2_REAL_MAINMEMORY = mainmemory
    TS2_REAL_MEMORY = memory
    mainmemory = setmetatable({
        write_u8 = function(a, v)
            ts2_pt_record("u8", a, 1, v); return TS2_REAL_MAINMEMORY.write_u8(a, v) end,
        write_u16_le = function(a, v)
            ts2_pt_record("u16", a, 2, v); return TS2_REAL_MAINMEMORY.write_u16_le(a, v) end,
        write_u32_le = function(a, v)
            ts2_pt_record("u32", a, 4, string.format("0x%08X", v))
            return TS2_REAL_MAINMEMORY.write_u32_le(a, v) end,
    }, { __index = TS2_REAL_MAINMEMORY })
    memory = setmetatable({
        write_bytes_as_array = function(a, bytes, domain)
            -- The AP client's writes arrive here; tag them as such.
            if type(bytes) == "table" then
                ts2_pt_record("client", a, #bytes, #bytes .. "b", domain)
            end
            return TS2_REAL_MEMORY.write_bytes_as_array(a, bytes, domain)
        end,
    }, { __index = TS2_REAL_MEMORY })

    event.onframestart(function()
        ts2_pt.frame = ts2_pt.frame + 1
        if ts2_pt.frame % 60 ~= 0 then return end
        local rd = TS2_REAL_MAINMEMORY
        local hex = {}
        for a = 0x0A3DD4, 0x0A3DE7 do hex[#hex+1] = string.format("%02X", rd.read_u8(a)) end
        local pressed, axes = {}, {}
        local ok, pad = pcall(joypad.get)
        if ok and type(pad) == "table" then
            for k, v in pairs(pad) do
                if v == true then pressed[#pressed+1] = tostring(k)
                elseif type(v) == "number" then axes[#axes+1] = string.format("%s=%s", tostring(k), tostring(v)) end
            end
        end
        table.sort(pressed); table.sort(axes)
        ts2_pt_log(string.format("[f%d] pad[DD4..DE7]=%s  visorw=%04X jumpw=%04X  held={%s}  axes={%s}",
            ts2_pt.frame, table.concat(hex, " "),
            rd.read_u16_le(0x0A12B4), rd.read_u16_le(0x0A15BC),
            table.concat(pressed, ","), table.concat(axes, ",")))
        -- and how often each traced write fired in the last second
        local n = 0
        for key, c in pairs(ts2_pt.counts) do
            ts2_pt_log(string.format("           x%-4d %s", c, key)); n = n + 1
        end
        ts2_pt.counts = {}
    end)
    ts2_pt.skip[ts2_pt_where] = true
    ts2_pt.skip[ts2_pt_record] = true
    for _, f in pairs({mainmemory.write_u8, mainmemory.write_u16_le,
                       mainmemory.write_u32_le, memory.write_bytes_as_array}) do
        ts2_pt.skip[f] = true
    end
    ts2_pt_log("pad trace ON -- writes into the pad and button-word ranges are being recorded")
end

do
-- ============================================================
-- Toy Story 2: Buzz Lightyear to the Rescue
-- Archipelago Combined Script
-- ============================================================
-- Requires connector_bizhawk_generic.lua to be running
-- Settings are written by the Python client via shared memory
-- ============================================================

-- ============================================================
-- SHARED MEMORY ADDRESSES
-- ============================================================

-- Core settings
local SHARED_GAME_MODE        = 0x1FFFD1
local SHARED_BUNDLE_SIZE      = 0x1FFFD3
local SHARED_TOKEN_POOL       = 0x1FFFD5
local SHARED_TICKETS_REQ      = 0x1FFFD7
-- Gates
local SHARED_GATE_1           = 0x1FFFD9
local SHARED_GATE_2           = 0x1FFFDB
local SHARED_GATE_3           = 0x1FFFDD
local SHARED_GATE_4           = 0x1FFFDF
local SHARED_GATE_5           = 0x1FFFE1
-- Player state
local SHARED_TOKENS           = 0x1FFFE3
local SHARED_UNLOCKS_LOW      = 0x1FFFE5
local SHARED_UNLOCKS_HIGH     = 0x1FFFE7
local SHARED_TICKETS          = 0x1FFFE9
local SHARED_LASER_LEVEL      = 0x1FFFEB
local SHARED_MOVE_UNLOCKS_LOW = 0x1FFFED
local SHARED_MOVE_UNLOCKS_HIGH= 0x1FFFEF
local SHARED_BOSS_DEFEATS     = 0x1FFFF2
-- Rex / Prospector
local SHARED_REX_LOW          = 0x1FE9C4
local SHARED_REX_HIGH         = 0x1FE9C5
local SHARED_PROSP_ITEM       = 0x1FE9C6
-- Despawn seeds (server -> Lua, ONE DIRECTION). The client derives the current
-- level's collected mask from the AP server's checked_locations and writes it
-- here every tick; the Lua only READS these to hide already-collected objects.
-- We never write them, and the client never reads them back, so merging them can
-- never produce a phantom check (unlike the SHARED_BATTERY/LIFE/LASER/TOY masks,
-- which carry our own fresh-collection reports outward). Globals to stay under
-- the 200-local limit in main.
SHARED_DESPAWN_BATTERY  = 0x1FE97F
SHARED_DESPAWN_LIFE      = 0x1FE980
SHARED_DESPAWN_LASER     = 0x1FE9C7
SHARED_DESPAWN_TOY       = 0x1FE9FF
-- Traps / death / filler
local SHARED_TRAP_NARROW      = 0x1FE981
local SHARED_TRAP_INVINCIBLE  = 0x1FE982
local SHARED_TRAP_FREEZE      = 0x1FE983
local SHARED_TRAP_CUTSCENE    = 0x1FE984
local SHARED_TRAP_DAMAGE      = 0x1FE985
local SHARED_DEATH_LINK       = 0x1FE986
local SHARED_EXTRA_LIFE       = 0x1FE987
local SHARED_HEALTH_UP        = 0x1FE988
SHARED_INVINCIBLE_BUZZ  = 0x1FE96B  -- filler: 15s of Buzz invincibility (global: main chunk is at the 200-local limit)
-- On-screen item feed: client writes a sequence byte (bumped on each new
-- message) at 0x1FFF60, then up to 63 ASCII bytes + null terminator starting at
-- 0x1FFF61. The Lua shows the latest message top-right for a few seconds.
-- Parts collected
local SHARED_EAR_COLLECTED    = 0x1FE989
local SHARED_EYE_COLLECTED    = 0x1FE98A
local SHARED_ARM_COLLECTED    = 0x1FE98B
local SHARED_FOOT_COLLECTED   = 0x1FE98C
local SHARED_MOUTH_COLLECTED  = 0x1FE98D
-- Parts received
local SHARED_EAR_RECEIVED     = 0x1FE98E
local SHARED_EYE_RECEIVED     = 0x1FE98F
local SHARED_ARM_RECEIVED     = 0x1FE990
local SHARED_FOOT_RECEIVED    = 0x1FE991
local SHARED_MOUTH_RECEIVED   = 0x1FE992
-- Parts exchanged (turned in to Mr. Potato Head) — 0x1FE9E1-0x1FE9E5
local SHARED_EAR_EXCHANGED    = 0x1FE9E1
local SHARED_EYE_EXCHANGED    = 0x1FE9E2
local SHARED_ARM_EXCHANGED    = 0x1FE9E3
local SHARED_FOOT_EXCHANGED   = 0x1FE9E4
local SHARED_MOUTH_EXCHANGED  = 0x1FE9E5
-- Gadgets received

local SHARED_COINS = {
    [1]=0x1FE971,[2]=0x1FE972,[4]=0x1FE973,[5]=0x1FE974,
    [7]=0x1FE975,[8]=0x1FE976,[10]=0x1FE977,[11]=0x1FE978,
    [13]=0x1FE979,[14]=0x1FE97A,
}
-- Coin bundle ITEMS received from AP (count of bundles granted, to convert to
-- a coin count). SEPARATE from SHARED_COINS (coinsanity detection).
local SHARED_COIN_ITEMS = {
    [1]=0x1FE9E6,[2]=0x1FE9E7,[4]=0x1FE9E8,[5]=0x1FE9E9,
    [7]=0x1FE9EA,[8]=0x1FE9EB,[10]=0x1FE9EC,[11]=0x1FE9ED,
    [13]=0x1FE9EE,[14]=0x1FE9EF,
}
-- Hamm "50 coins" check done per coin level (client writes 1 from checked_locations).
-- Global to avoid the 200-local limit.
SHARED_HAMM_DONE = {
    [1]=0x1FE960,[2]=0x1FE961,[4]=0x1FE962,[5]=0x1FE963,
    [7]=0x1FE964,[8]=0x1FE965,[10]=0x1FE966,[11]=0x1FE967,
    [13]=0x1FE968,[14]=0x1FE969,
}

-- ============================================================
-- HAMM'S SHOP  (Hamm Checks == Shopsanity)          [2.3.0]
-- ============================================================
-- Hamm stops being a one-time 50-coin toll and becomes a shop: talking to him
-- renders a page of AP items with coin prices, and a button press claims one.
--
-- A PRICE IS A THRESHOLD. Hamm counts the coins you are holding and hands the
-- item over; he never takes them. So claiming one slot can never cost you
-- another, the order you claim in never matters, and reaching a number once
-- opens every slot at or under it for the rest of the seed.
--
-- WHERE THE NUMBERS COME FROM. Nothing here is decided in Lua. Generation rolls
-- every price, works out which slot needs how many coins, and the client
-- publishes the result into the block below. Lua renders what it is given,
-- reads the pad, and reports claims back. That split is deliberate: prices
-- have to be identical on every reconnect and identical to what AP's logic
-- believed when it placed items, and the only way to guarantee that is to roll
-- them exactly once, at generation.
--
-- THE TWO CODE PATCHES. The game hard-codes "50 coins" in two places, both the
-- same word, both taking the same patch:
--     0x0750C0  hud prompt path   (HYPOTHESIS — never verified in play)
--     0x0778D8  token award path  (CONFIRMED — probe round 3)
--   vanilla 0x28420032  slti $v0, $v0, 50
--   patched 0x28427FFF  slti $v0, $v0, 32767   always true, so the branch
--                                              always skips the payload
-- Both are re-asserted EVERY FRAME, never one-shot. A savestate reverts game
-- RAM but not Lua variables, so a one-shot restore never re-fires and the game
-- runs on with a hole in its code until it freezes solid — EmuHawk stays
-- responsive and no Lua error ever prints, which is what makes that class of
-- bug so expensive to find. shop_assert_patch also refuses to write over any
-- word that is neither the vanilla nor the patched value: anything else means
-- the code there is not what was disassembled, and guessing would be worse than
-- stopping.
--
-- Site A being unverified is why the 0xFFFF write to the Hamm UI timer runs as
-- well whenever the player is holding enough coins to trip the prompt. It is
-- belt and braces, and it is what ts2.lua already did for the vanilla token.
--
-- MEMORY. The shop's own bytes sit in the gap between the health beacon and the
-- coin tables, which nothing has ever used; the item-name buffer extends the
-- shared block upward into the margin the 2.2.0 move left above it. See the
-- SHARED BLOCK note near ts2_check_shared_block for what "free" has to mean.
SHOP_MODE_ADDR    = 0x1FE8AA   -- client -> lua, magic-tagged 0xB0 + mode
SHOP_ITEMS_ADDR   = 0x1FE8AB   -- client -> lua, slots stocked per level (1-10)
-- free: 0x1FE8AC - 0x1FE8AE  (was the shop refusal channel; there is nothing
--   left to refuse now that prices are thresholds and claiming is automatic)
SHOP_HINT_LVL     = 0x1FE8AF   -- lua -> client, "the shop page just opened in
                               --   this level" — the client turns it into real
                               --   AP hints for that level's slots, once. Set
                               --   on every render; the client clears it.
SHOP_WALLET_BASE  = 0x1FE8B0   -- client -> lua, 10 bytes: coins COLLECTED per
                               --   level index. Coinsanity-off only. Nothing is
                               --   subtracted: claims cost no coins.
SHOP_PRICES_BASE  = 0x1FE8BC   -- client -> lua, [li*SHOP_MAX_SLOTS + slot-1].
                               --   60 bytes in use; the field keeps its old
                               --   100-byte reservation so the addresses after
                               --   it did not have to move when the stock
                               --   ceiling came down from ten to six.
SHOP_BOUGHT_BASE  = 0x1FE920   -- lua -> client, u16 LE per level index
SHOP_SOLD_BASE    = 0x1FE934   -- client -> lua, u16 LE per level index
COIN_TOTAL_BASE   = 0x1FE948   -- client -> lua, 10 bytes: what each level is
                               --   WORTH in coins after the Coin Total Per
                               --   Level option. Vanilla = what the level
                               --   holds; Uniform 99 = 99 everywhere. Read
                               --   instead of COIN_MAX wherever the question is
                               --   "how many coins can this level give me",
                               --   because with Uniform 99 the two differ.
EJECT_SEQ         = 0x1FE952   -- lua -> client, ++ each time the level-lock
                               --   failsafe throws a player out. A sequence
                               --   byte rather than a flag, so being thrown out
                               --   of the same level twice reads as two.
EJECT_LVL         = 0x1FE953   -- lua -> client, the level they were thrown out of
-- free: 0x1FE954 - 0x1FE95F
SHOP_NAME_LVL     = 0x1FEB20   -- client -> lua, which level the names describe
SHOP_NAMES_BASE   = 0x1FEB21   -- client -> lua, 6 x 36 bytes, NUL padded
SHOP_PROG_MASK    = 0x1FEC1F   -- client -> lua, bit per slot: reads as progression
-- Missing toy reward (2.3.1). Client -> lua, one level's worth at a time, the
-- same shape as the shop's name buffer; and one byte back the other way so the
-- client knows the offer was just read and can hint it.
TOY_NAME_LVL  = 0x1FEBF9   -- level the buffer below describes (0 = nothing)
TOY_NAME_BASE = 0x1FEBFA   -- 36 bytes, "owner|item", NUL padded
TOY_HINT_LVL  = 0x1FEC1E   -- lua -> client, level whose offer was just shown
-- 0x1FEC20: quick-load switch (client -> lua).
-- 0x1FEC21: feature flags (3.0.0, client -> lua). High nibble 0xB tags a value
-- the client wrote; boot garbage or an older client reads as "no flags".
--   bit0 = move Alleys and Gullies' boss-arena battery down
--   bit1 = move Andy's Neighborhood's Top of Tree battery
FEATURE_ADDR  = 0x1FEC21
-- 0x1FEC22: Star Command Missions state (3.0.0, client -> lua). High nibble 0xD
-- tags a value the client wrote; bit0 = the seed has missions, bit1 = enough
-- Mission Stars. Untagged (no client yet, older client) reads as "no missions".
-- 0x1FEC23: Mission Stars still needed (for the Final Showdown label/popup).
MISSIONS_ADDR      = 0x1FEC22
MISSIONS_NEED_ADDR = 0x1FEC23
-- 0x1FEC24: level-live (3.0.0, lua -> client): the level id while the level is
-- loaded and in play (buzz_moved), 0 otherwise.
LEVEL_LIVE_ADDR    = 0x1FEC24
-- 0x1FEC25: Challenge options (3.1.0, client -> lua). Tag 0xA0 in the top three
-- bits; bit0 Progressive Battery Capacity, bit1 Extra Battery Capacity, bit2
-- Rechargeable Battery Capacity, bit3 Lives Carry More Weight, bit4 ...spares
-- death links. Untagged (no client yet, older client) reads as all off.
-- 0x1FEC26: how many Progressive Battery Capacity items have been received.
-- 0x1FEC27: debug log on/off (3.1.2, client -> lua), DEBUG_ADDR up top.
-- 0x1FEC28-0x1FEC2B: spin meter mirror (3.1.2, lua -> game HUD), SPIN_MIRROR_ADDR.
CHALLENGE_ADDR     = 0x1FEC25
BATTERY_CAP_COUNT_ADDR = 0x1FEC26
-- 0x1FEC2C remembered shortcuts bits 0-7, 0x1FEC2D-0x1FEC32 sound traps / Eject
-- Buzz / Buzz Quip / Jump Scare queues, 0x1FEC33 shortcuts bits 8-13 (4.0.0).
-- free: 0x1FEC34 - 0x1FEC3F
-- Potato Head reward (3.0.0). Same shape as the missing toy reward above, in
-- its own buffer: Potato Head and a missing-toy owner share every Potato level,
-- so one buffer cannot describe both. Sited above the 2.3.0 top in the same
-- probed free run (see the SHARED BLOCK note at the bottom).
POTATO_NAME_LVL  = 0x1FEC40   -- level the buffer below describes (0 = nothing)
POTATO_NAME_BASE = 0x1FEC41   -- 36 bytes, "owner|item", NUL padded
POTATO_HINT_LVL  = 0x1FEC65   -- lua -> client, level whose offer was just shown
-- free: 0x1FEC66 - 0x1FEC7F

SHOP_NAME_W       = 36   -- the item name gets a whole line to itself
SHOP_WIDTH        = 36
-- TWO lines per slot: price and button prompt on one, the item name centred on
-- the next. That buys back most of a long item name -- the old single-line
-- layout cut names to 26 characters, which left almost nothing once a
-- recipient was appended.
--
-- SIX is the ceiling, and it is not arbitrary. A dialog box renders fourteen
-- lines; two header lines plus six slots at two lines each is exactly fourteen.
-- Everything Hamm stocks is therefore on screen at once, with no paging.
--
-- (It used to matter for a second reason: six slots meant the shop could bind
-- shoulder and face buttons only, never a direction, so walking into Hamm could
-- not buy anything. There are no buttons now -- see the note below SHOP_LEVEL_INDEX
-- -- but fourteen lines is still fourteen lines.)
SHOP_MAX_SLOTS    = 6

-- Level index must match __init__.COIN_LEVELS, because that is what the
-- location IDs and every published table are keyed on.
SHOP_LEVEL_INDEX = {
    [1]=0, [2]=1, [4]=2, [5]=3, [7]=4,
    [8]=5, [10]=6, [11]=7, [13]=8, [14]=9,
}

-- There are no buttons any more. A price is a threshold, so "press L1 to get"
-- was asking the player to confirm a decision that had already been made for
-- them: if they are holding the coins the item is theirs, and if they are not,
-- no button helps. Talking to Hamm now hands over everything they qualify for
-- in one go, which also retires the whole press-detection apparatus -- the arming
-- delay, the stale-press rejection and the tap-not-hold test all existed only to
-- stop a player buying something by walking into Hamm on a held direction.

SHOP_PATCH_VANILLA = 0x28420032
SHOP_PATCH_PATCHED = 0x28427FFF
SHOP_PATCH_SITES = {
    {name="A", addr=0x0750C0, note="hud prompt path"},
    {name="B", addr=0x0778D8, note="token award path"},
}
SHOP_HAMM_UI = 0x0C2ADA

-- Session state. Claims made this session live here and are republished to
-- SHOP_BOUGHT_BASE every frame, exactly the way the hint mask is: the client
-- reads them to send the checks, and writes the server's own answer back into
-- SHOP_SOLD_BASE. Two separate addresses rather than one shared byte, so the
-- client's authoritative rewrite can never erase a claim that has not been
-- confirmed yet.
shop_bought_masks = {}
shop_patch_warned = {}
-- Token checks collected, one byte per hover_id (7-20). Bits: 1=Hamm's,
-- 2=Missing Toys, 4=Race, 8=Hidden, 16=Boss. Lua writes, client reads.
local SHARED_TOKENS_COLLECTED = {
    [7]=0x1FE9F0,[8]=0x1FE9F1,[9]=0x1FE9F2,[10]=0x1FE9F3,
    [11]=0x1FE9F4,[12]=0x1FE9F5,[13]=0x1FE9F6,[14]=0x1FE9F7,
    [15]=0x1FE9F8,[16]=0x1FE9F9,[17]=0x1FE9FA,[18]=0x1FE9FB,
    [19]=0x1FE9FC,[20]=0x1FE9FD,[21]=0x1FE9FE,
}
local SHARED_TOY_COLLECTED = {
    [1]=0x1FE9A1,[2]=0x1FE9A2,[4]=0x1FE9A3,[5]=0x1FE9A4,
    [7]=0x1FE9A5,[8]=0x1FE9A6,[10]=0x1FE9A7,[11]=0x1FE9A8,
    [13]=0x1FE9A9,[14]=0x1FE9AA,
}
local SHARED_TOY_RECEIVED = {
    [1]=0x1FE9AB,[2]=0x1FE9AC,[4]=0x1FE9AD,[5]=0x1FE9AE,
    [7]=0x1FE9AF,[8]=0x1FE9B0,[10]=0x1FE9B1,[11]=0x1FE9B2,
    [13]=0x1FE9B3,[14]=0x1FE9B4,
}
local SHARED_BATTERY = {
    [1]=0x1FE9B5,[2]=0x1FE9B6,[6]=0x1FE9B7,[4]=0x1FE9B8,
    [5]=0x1FE9B9,[7]=0x1FE9BA,[8]=0x1FE9BB,[9]=0x1FE9BC,
    [11]=0x1FE9BD,[13]=0x1FE9BE,[14]=0x1FE9BF,
}
local SHARED_LIFE = {
    [1]=0x1FE9D9,[2]=0x1FE9DA,[4]=0x1FE9DB,[5]=0x1FE9DC,
    [7]=0x1FE9DD,[8]=0x1FE9DE,[11]=0x1FE9DF,[14]=0x1FE9E0,
}
local SHARED_LASER_SANITY = {
    [1]=0x1FE9C8,[2]=0x1FE9C9,[3]=0x1FE9CA,[4]=0x1FE9CB,
    [5]=0x1FE9CC,[7]=0x1FE9CD,[8]=0x1FE9CE,[10]=0x1FE9CF,
    [11]=0x1FE9D0,[13]=0x1FE9D1,[14]=0x1FE9D2,
}

-- ============================================================
-- GAME ADDRESSES (table to stay under local limit)
-- ============================================================
local A = {
    LEVEL=0x0A16A8, INPUT=0x0A3DDB, HOVER=0x0C26B4, MAP_TOKEN=0x1FFF18,
    SPIN=0x0A14EC, STOMP=0x0A115C, JUMP=0x0B2214, LEDGE=0x04C310,
    POLE=0x0A1244, VAULT=0x04B000, PUSH=0x048AC4, ROPE=0x04BD48,
    LASER_PROG=0x04A636, LASER_SUPER=0x0A15E0, LASER_UI=0x0C2AD1,
    BOSS_HP=0x0C2F1A, PROSP2=0x0C2FB2, PROSP3=0x0C304A,
    NARROW_VIS=0x0A1398, FREEZE=0x0A10A0, INVINCE=0x06D610,
    DISC=0x0A15C4, GRAPPLE=0x0A1368, PAUSE=0x0A10F4,
    BUZZ_X=0x0B2188, BUZZ_Y=0x0B2189, BUZZ_HP=0x0B221E,
    BUZZ_POS=0x0B2191, LEVEL_READY=0x0A1044,
    BUZZ_LIVES=0x0B2222, BUZZ_IFRAME=0x0B221C,
    COIN=0x0B2226, COIN_ANIM=0x0CD404, LIVES_UI=0x0CD400,
    HEALTH_UI=0x0CD402, COIN_UI=0x0C2ACD, BUZZ_STATE=0x0A155C,
    MUSIC=0x0A1530, REX_TEXT=0x0CDD28, DIALOG_OPEN=0x0A1328,
    LOCKED_MSG=0x1FFF08, LIFE=0x0B2222, POTATO_UI=0x0A13BB,
    TOY_UI=0x0A11F8, DIALOG=0x0CDD28, FALL_ANIM=0x0A1320,
}

-- ============================================================
-- CONSTANTS
-- ============================================================

local MAP_LEVEL_ID = 16
local MIN_LEVEL    = 1
local MAX_LEVEL    = 15

local BITS = {SPIN=0,STOMP=1,DBL_JUMP=2,VISOR=3,LEDGE=4,POLE=5,VAULT=6,PUSH=7,ROPE=0}

local LZ = {SQUARE_BIT=128, PROG_DEFAULT=141442, PROG_VAL=140288, SUPER_VAL=1200, VISOR_L1_BIT=4}

local MV = {
    LEDGE_LOCKED=0x00000000, LEDGE_UNLOCKED=0x8E020004,
    POLE_LOCKED=0xFFFFFFFF,  POLE_UNLOCKED=0x00000000,
    VAULT_LOCKED=0x00000000, VAULT_UNLOCKED=0x00431023,
    PUSH_LOCKED=0x00000000,  PUSH_UNLOCKED=0x8663000E,
    ROPE_LOCKED=0x00000000,  ROPE_UNLOCKED=0x00431023,
}

-- ── Move gates patched as CODE, not as game state ───────────────────────────
-- All verified by disassembling a MainRAM dump of SLUS-00893 (see 2.1.3 notes).
-- GLOBAL, not local: the main chunk is at the 200-local ceiling (see header).
--
-- VISOR: the activation block is INLINED TWICE, once per player-state handler.
-- Both copies read the button word at 0x0A12B4 (1500($gp)), mask it with
-- 0x000FFF7F, compare to 1, and on a match set visor state 0x0A11F4 = 3 and
-- zero the player's three velocity fields at +104/+108/+112 -- that zeroing is
-- what reads as a mid-air "double jump". ts2.lua only ever patched 0x04CD00,
-- so the 0x04A474 copy kept firing and kept granting the L1 double jump with no
-- Visor owned. A whole-executable scan found exactly these two copies.
VISOR_OP_A, VISOR_OP_A_REAL = 0x04CD00, 0x00831824   -- and $v1, $a0, $v1
VISOR_OP_B, VISOR_OP_B_REAL = 0x04A474, 0x00A31824   -- and $v1, $a1, $v1
--
-- POLE: 0x0A1244 is NOT a permission flag. It is the game's live "attached to a
-- pole" state (0 = free, -1 = attached) and the game writes it in 12 places
-- inside the pole routine at 0x04B3A8. Lock the grab GATE instead:
--   0x04B3FC unlocked = bne $v0,$zero,0x04B4E0  (scan for a pole if not attached)
--            locked   = beq $zero,$zero,...     (unconditionally skip the scan)
-- The routine has exactly one caller (jal 0x04B3A8 at 0x04CD9C) and this is its
-- only gate, so patching it is a complete lock that never touches live state.
POLE_GATE, POLE_GATE_UNLOCKED, POLE_GATE_LOCKED = 0x04B3FC, 0x14400038, 0x10000038
--
-- DOUBLE JUMP: blocked in the game's own code now, not at the input.
-- The jump handler runs:
--   0x049794  lhu  $v0, 0x15BC($v0)     ; the button word at 0x0A15BC
--   0x04979C  andi $v0, $v0, 0x4000     ; 0x4000 = Cross/X  (0x0400 = L1, which is
--                                       ;   what the visor gate tests -- same word)
--   0x0497A0  beq  $v0, $zero, 0x049A2C ; X not held -> leave the handler entirely
--   0x0497B0  lh   $v1, 140($s0)        ; the jump state machine (A.JUMP)
--   0x0497B8  bne  $v1, $v0(2), 0x049814 ; state != 2 -> the NORMAL jump path
--                                        ; state == 2 (first jump FALLING) falls
--                                        ; through to the second-jump body at
--                                        ; 0x049860 (velocity, sound 16, state 5)
-- 0x0497B8 is the divergence, so that is what we force. A grounded press has
-- state 0 and ALREADY takes this branch, so first jumps are untouched; only the
-- state==2 fall-through disappears.
-- (0x0497A0 is NOT the right anchor -- it gates the whole handler, so forcing it
-- removes every jump. Learned the hard way.)
--
-- This replaces the old input suppression, which could never be reliable: it
-- wrote A.INPUT (0x0A3DDB), and NONE of the button words the game actually tests
-- -- 0x0A15BC here, 0x0A12B4 for the visor -- are that byte. Suppression was
-- racing the game's own pad copy every frame, which is why spamming X leaked a
-- second jump through, and why it needed a special case to stop eating pole
-- leaps. A code patch has no timing to lose.
DJ_GATE, DJ_GATE_UNLOCKED, DJ_GATE_LOCKED = 0x0497B8, 0x14620016, 0x10000016
-- Repair for builds that briefly patched 0x0497A0 instead: that value can be
-- baked into a savestate, and a stuck 0x100000A2 there means Buzz cannot jump at
-- all. Re-assert the vanilla instruction every frame; it is never patched now.
DJ_XGATE, DJ_XGATE_VANILLA = 0x0497A0, 0x104000A2
-- Legacy input-suppression path. The gate above supersedes it; flip this to true
-- only if the code patch ever needs backing up.
DJ_INPUT_FALLBACK = false

local TOKEN_ADDR = {
    [7]=0x0C1618,[8]=0x0C1619,[9]=0x0C161A,[10]=0x0C161B,
    [11]=0x0C161C,[12]=0x0C161D,[13]=0x0C161E,[14]=0x0C161F,
    [15]=0x0C1620,[16]=0x0C1621,[17]=0x0C1622,[18]=0x0C1623,
    [19]=0x0C1624,[20]=0x0C1625,
}
local BOSS_HOVER_IDS={[9]=true,[12]=true,[15]=true,[18]=true}
local HOVER_TO_LEVEL={
    [7]=1,[8]=2,[9]=6,[10]=4,[11]=5,[12]=3,
    [13]=7,[14]=8,[15]=9,[16]=10,[17]=11,[18]=12,
    [19]=13,[20]=14,[21]=15,
}
local LEVEL_TO_HOVER={}
for h,l in pairs(HOVER_TO_LEVEL) do LEVEL_TO_HOVER[l]=h end
local HOVER_TO_BIT={
    [7]=0,[8]=1,[9]=2,[10]=3,[11]=4,[12]=5,[13]=6,[14]=7,
    [15]=0,[16]=1,[17]=2,[18]=3,[19]=4,[20]=5,[21]=6,
}
local COIN_LEVEL_IDS={
    [1]=true,[2]=true,[4]=true,[5]=true,[7]=true,
    [8]=true,[10]=true,[11]=true,[13]=true,[14]=true,
}
local COIN_MAX={
    [1]=93,[2]=99,[4]=72,[5]=103,[7]=71,
    [8]=89,[10]=63,[11]=72,[13]=72,[14]=88,
}
local CUTSCENE_ADDRS={
    0x0C1628,0x0C1629,0x0C162A,0x0C162B,0x0C162C,0x0C162D,
    0x0C162E,0x0C162F,0x0C1630,0x0C1631,0x0C1632,0x0C1633,
    0x0C1637,0x0C1634,0x0C1635,
}
local AREA_LEVELS={
    [0]={regular={7,8},boss={9},locked={10,11,12,13,14,15,16,17,18,19,20,21}},
    [1]={regular={7,8,10,11},boss={12},special={9},locked={13,14,15,16,17,18,19,20,21}},
    [2]={regular={7,8,10,11,13,14},boss={9,12,15},keep_zero={15},locked={16,17,18,19,20,21}},
    [3]={regular={7,8,10,11,13,14,16,17},boss={9,12,15,18},keep_zero={18},locked={19,20,21}},
    [4]={regular={7,8,10,11,13,14,16,17,19,20},boss={9,12,15,18},locked={}},
}
local AREA_UNLOCKED={
    [0]={7,8},[1]={7,8,10,11},[2]={7,8,10,11,13,14},
    [3]={7,8,10,11,13,14,16,17},[4]={7,8,10,11,13,14,16,17,19,20},
}
local BOSS_GATE={[9]=1,[12]=2,[15]=3,[18]=4,[21]=5}
local BOSS_HOVER_GATE={[9]=SHARED_GATE_1,[12]=SHARED_GATE_2,[15]=SHARED_GATE_3,[18]=SHARED_GATE_4}
local BIT_TO_NAME={[1]="Hamm's 50 Coins Token",[2]="Missing Toys Token",[4]="Race Token",[8]="Hidden Token",[16]="Boss Token"}


-- ============================================================
-- SETTINGS READERS (from shared memory, written by Python)
-- ============================================================
GM_LATCH = {}  -- global (no local-limit cost): game-mode latch state
function get_game_mode()
    -- Read the game mode from the mirror (0x1FE97D) the client writes, tagged
    -- 0xA0=open / 0xA1=linear. We only trust (and latch) a magic-tagged value, so
    -- random RAM garbage can't be mistaken for a real mode (a bare 0/1 could, and
    -- that broke linear after the first level). The real settings byte (0x1FFFD1)
    -- is in the top-of-RAM region the game corrupts during transitions, so it's
    -- only a last-resort fallback before the client's first write.
    if GM_LATCH.cached ~= nil then return GM_LATCH.cached end
    local m = mainmemory.read_u8(0x1FE97D)
    if m == 0xA0 or m == 0xA1 then
        GM_LATCH.cached = m - 0xA0
        return GM_LATCH.cached
    end
    -- Mirror not written yet: fall back to the raw settings byte.
    return mainmemory.read_u8(SHARED_GAME_MODE)
end
function get_checks_bundle_size()
    -- Coins-per-CHECK. 0 means ALL (handled by callers as one whole-level check).
    return mainmemory.read_u8(SHARED_BUNDLE_SIZE)
end
function get_recv_bundle_size()
    -- Coins granted per received Coin Bundle ITEM. Never 'all'.
    local s = mainmemory.read_u8(0x1FFFD4)
    return s == 0 and 5 or s
end
function get_token_pool()       return mainmemory.read_u8(SHARED_TOKEN_POOL) end
function get_tickets_req()
    local v = mainmemory.read_u8(SHARED_TICKETS_REQ)
    return v == 0 and 4 or v
end
function get_gate(n)
    local addrs = {SHARED_GATE_1,SHARED_GATE_2,SHARED_GATE_3,SHARED_GATE_4,SHARED_GATE_5}
    local defaults = {10,20,30,40,50}
    local v = mainmemory.read_u8(addrs[n] or SHARED_GATE_5)
    return v == 0 and defaults[n] or v
end
function get_ap_tokens()        return mainmemory.read_u8(SHARED_TOKENS) end
function get_tickets()          return mainmemory.read_u8(SHARED_TICKETS) end
-- 4.0.0: Progressive Laser and Spin have 4 levels. The client writes the raw
-- count (0-4). Level 1 is the laser/spin WITHOUT charging; 2-4 are what 1-3 were
-- before (2 = the game's normal charge). get_laser_level()/get_spin_level() give
-- the old 0-3 scale everything else in this script was written for, so 1 and 2
-- both read as 1; laser_raw()/spin_raw() say whether it's the no-charge level.
function laser_raw()            return math.min(mainmemory.read_u8(SHARED_LASER_LEVEL), 4) end
function spin_raw()             return math.min(mainmemory.read_u8(0x1FFFEC), 4) end  -- SHARED_SPIN_LEVEL
function get_laser_level()      local r = laser_raw(); return (r <= 1) and r or (r - 1) end
function get_spin_level()       local r = spin_raw();  return (r <= 1) and r or (r - 1) end
-- No charging (level 1). The game counts a charge up while the button is held
-- and caps it (laser 64, spin 60); only a full charge fires the big move, and
-- the glow and sound start at 13. Capping it at 0 instead stops all of that and
-- nothing else (tested on the real game: the quick laser and quick spin still
-- fire every time, and the spin meter stays hidden). Two instructions each, in
-- the main game code, identical in every level. For the slti the opcode half of
-- the word is not ours to check -- the laser levels rewrite it (LASER_PROG) --
-- so only its number is touched, and only when it holds one of our two values.
NOCHARGE = {
    laser = { {0x04A634, 0x0040, 0x0001},                -- slti v0,a0,0x40 -> 1 (number only)
              {0x04A63C, 0x24020040, 0x24020000} },      -- addiu v0,zero,0x40 -> 0
    spin  = { {0x04AD1C, 0x003D, 0x0001},                -- slti v0,v0,0x3D -> 1 (number only)
              {0x04AD24, 0x2402003C, 0x24020000} },      -- addiu v0,zero,0x3C -> 0
}
function nocharge_patch(which, on)
    for _, p in ipairs(NOCHARGE[which]) do
        local want = on and p[3] or p[2]
        if p[2] <= 0xFFFF then
            local cur = mainmemory.read_u16_le(p[1])
            if cur ~= want and (cur == p[2] or cur == p[3]) then mainmemory.write_u16_le(p[1], want) end
        else
            local cur = mainmemory.read_u32_le(p[1])
            if cur ~= want and (cur == p[2] or cur == p[3]) then mainmemory.write_u32_le(p[1], want) end
        end
    end
end
if event and event.onexit then
    event.onexit(function() pcall(nocharge_patch, "laser", false); pcall(nocharge_patch, "spin", false) end,
                 "ts2_nocharge")
end
-- Progressive Spin level 3 ("super spin") + Dizzy Buzz trap state. Globals (not
-- local) to stay clear of the main-chunk 200-local limit.
SPIN_SUPER       = 0xFFFFFED2   -- written every frame while super spin is ON
SPIN_DIZZY       = 0xFFFFFF87   -- Dizzy Buzz value (triggers Buzz's dizzy animation)
SPIN_UI_ADDR     = 0x0C2ACF     -- spin UI element (re-hidden during dizzy w/o spin)
SPIN_HOLD_FRAMES = 15           -- frames the spin button must be held for the big move (3.1.2)
SPIN_PAD_WORD    = 0x0A15BC     -- the game's own pad state; it charges the spin on 0x2000
SPIN_PAD_BTN     = 0x2000
SPIN_L2_BYTE     = 0x04AD22     -- pre-3.1.2 instant charge wrote 0 here; vanilla is 0x40
SPIN_DIZZY_CLEAR = 1            -- frames to hold 0x0A139C at 0 before the dizzy value
SPIN_UI_HOLD     = 180          -- keep hiding the spin UI 3s (60fps) after dizzy ends
spin3_on = false                -- super-spin toggle
spin_streak = 0                 -- frames the spin button has been held
spin_consumed = false           -- current hold already flipped the toggle
dizzy_seq = 0                   -- >0 while the clear-then-dizzy write sequence runs
dizzy_active = false            -- dizzy live; hands off 0x0A139C until the game zeroes it
spin_ui_hidden = nil            -- learned value of the spin UI while it is hidden
spin_ui_hold = 0                -- frames left to keep hiding the spin UI post-dizzy
-- Progressive Spin level 2 (3.1.2): no dizzy, then a cooldown. From spin_probe:
-- a full spin runs 0x0A139C from -300 up to -121 (spinning), then -121 to 0 is
-- the dizzy.
SPIN2_COOLDOWN   = 180          -- frames (3s) with no spin after an L2 spin ends
SPIN2_DIZZY_FROM = -121         -- 0x0A139C at/above this (after a spin) is dizzy
spin2_live = false              -- an L2 spin is running (0x0A139C seen at -200 or lower)
spin2_cooldown = 0              -- frames left with the spin switched off
-- The cooldown on the spin meter (3.1.2). The game's HUD code reads the spin
-- value 0x0A139C twice: at 0x80074FE8, where nonzero keeps the box on screen,
-- and at 0x80075DBC, where it draws the bar (a charge v of 0..60 fills v/2 of
-- 30 notches; while spinning, below -119, it drains with (-(v+120))/6). Writing
-- 0x0A139C ourselves shows nothing, because the game's spin code resets it
-- before the HUD looks. So both reads are pointed at SPIN_MIRROR_ADDR, a word
-- in our shared block. Every frame it copies 0x0A139C, so the meter looks
-- exactly as it always has, except during the L2 cooldown, when it counts 59
-- down to 1 and the bar drains over the 3 seconds. The code is main-executable
-- code, identical in every level, and is put back when the script closes.
SPIN_MIRROR_ADDR = 0x1FEC28
SPIN_HUD_PATCHES = {
    {0x074FE4, 0x3C02800A, 0x3C028020},   -- lui v0,0x800A    -> lui v0,0x8020
    {0x074FE8, 0x8C42139C, 0x8C42EC28},   -- lw v0,0x139C(v0) -> lw v0,-0x13D8(v0): 0x801FEC28
    {0x075DB8, 0x3C04800A, 0x3C048020},   -- lui a0,0x800A    -> lui a0,0x8020
    {0x075DBC, 0x8C84139C, 0x8C84EC28},   -- lw a0,0x139C(a0) -> lw a0,-0x13D8(a0)
}
function spin_hud_patch(on)
    for _, p in ipairs(SPIN_HUD_PATCHES) do
        local cur = mainmemory.read_u32_le(p[1])
        local want = on and p[3] or p[2]
        -- Only ever swap the two known forms: anything else isn't this code.
        if cur ~= want and (cur == p[2] or cur == p[3]) then mainmemory.write_u32_le(p[1], want) end
    end
end
function spin_meter_tick()
    if spin2_cooldown > 0 then
        local v = math.ceil(60 * spin2_cooldown / SPIN2_COOLDOWN)
        mainmemory.write_u32_le(SPIN_MIRROR_ADDR, math.max(1, math.min(59, v)))
    else
        mainmemory.write_u32_le(SPIN_MIRROR_ADDR, mainmemory.read_u32_le(0x0A139C))
    end
    spin_hud_patch(true)   -- mirror first, so the HUD never reads it stale
end
if event and event.onexit then
    event.onexit(function() pcall(spin_hud_patch, false) end, "ts2_spin_meter")
end
function clear_spin3()
    mainmemory.write_u32_le(0x0A139C, 0)   -- zeroes 0x0A139C..0x0A139F
end
function is_move_unlocked(bit, is_rope)
    if is_rope then return (mainmemory.read_u8(SHARED_MOVE_UNLOCKS_HIGH) & 1) ~= 0 end
    return (mainmemory.read_u8(SHARED_MOVE_UNLOCKS_LOW) & (1 << bit)) ~= 0
end
function is_level_unlocked(hover_id)
    local bit = HOVER_TO_BIT[hover_id]
    if not bit then return false end
    local byte = hover_id <= 14
        and mainmemory.read_u8(SHARED_UNLOCKS_LOW)
        or  mainmemory.read_u8(SHARED_UNLOCKS_HIGH)
    return (byte & (1 << bit)) ~= 0
end
function set_level_unlocked(hover_id, unlocked)
    local bit = HOVER_TO_BIT[hover_id]
    if not bit then return end
    local addr = hover_id <= 14 and SHARED_UNLOCKS_LOW or SHARED_UNLOCKS_HIGH
    local cur  = mainmemory.read_u8(addr)
    mainmemory.write_u8(addr, unlocked and (cur | (1<<bit)) or (cur & ~(1<<bit)))
end

-- Sanity settings (bit flags in a settings byte — we read SHARED_GAME_MODE area)
-- The Python client writes slot_data settings; we read them from fixed addresses
-- We use dedicated addresses just above our shared map for sanity toggles
local SHARED_SETTINGS = 0x1FE9D3  -- 1 byte: bit0=coinsanity, bit1=lifesanity, bit2=batterysanity, bit3=laser_sanity, bit4=rexsanity, bit5=movesanity, bit6=hintsanity, bit7=coin_wallet
local SHARED_MUSIC_MODE   = 0x1FE9D4  -- 0=off, 1=normal, 2=chaos, 3=oops
local SHARED_MUSIC_TRACK  = 0x1FE9D5  -- oops all bangers track
local SHARED_SKIP_SONG    = 0x1FE9D6  -- 1=enabled
local SHARED_QOL          = 0x1FE9D7  -- bit0=RETIRED, bit1=disc-fill, bit2=fallAnim, bit3=skipCutscenes, bit4=autocoins
local SHARED_DEATH_LINK_ON= 0x1FE9D8  -- 1=death link enabled

function setting(byte_addr, bit)
    return (mainmemory.read_u8(byte_addr) & (1 << bit)) ~= 0
end

function is_coinsanity()    return setting(SHARED_SETTINGS, 0) end
function is_lifesanity()    return setting(SHARED_SETTINGS, 1) end
function is_batterysanity() return setting(SHARED_SETTINGS, 2) end
function is_lasersanity()   return setting(SHARED_SETTINGS, 3) end
function is_rexsanity()     return setting(SHARED_SETTINGS, 4) end
function is_hintsanity()    return setting(SHARED_SETTINGS, 6) end
-- Bit 7: keep physical coins between visits and stop them respawning. Set for
-- every Coinsanity-off seed; meaningless (and never set) with Coinsanity on,
-- where the coin counter is driven by the items AP sent instead.
function is_coin_wallet()   return setting(SHARED_SETTINGS, 7) end
-- bit0 was the Auto Save option. The option is gone and the client now holds
-- this bit at 0 for every seed, so is_auto_save() is always false and the
-- savestate.saveslot(10) call in update_map never runs. Kept, not deleted, so
-- the feature can be turned back on from the client side alone.
function is_auto_save()     return setting(SHARED_QOL, 0) end
function is_autocoins()     return setting(SHARED_QOL, 4) end
function is_disc_fill()     return setting(SHARED_QOL, 1) end
function is_no_fall_anim()  return setting(SHARED_QOL, 2) end
function is_skip_cutscenes()return setting(SHARED_QOL, 3) end
function is_start_full_health() return setting(SHARED_QOL, 5) end
function is_never_game_over()  return setting(SHARED_QOL, 6) end
function is_death_link()    return mainmemory.read_u8(SHARED_DEATH_LINK_ON) == 1 end
function music_mode()       return mainmemory.read_u8(SHARED_MUSIC_MODE) end
function oops_track()       return mainmemory.read_u8(SHARED_MUSIC_TRACK) end
function skip_song_enabled()return mainmemory.read_u8(SHARED_SKIP_SONG) == 1 end

-- ============================================================
-- GLOBAL STATE
-- ============================================================
local script_initialized = false
local last_level        = -1
local buzz_moved        = false
-- Level-lock failsafe: one eject per visit, and the level it was armed for.
-- Globals rather than locals: this file is already at Lua's 200-local ceiling for
-- a main chunk, and two more would not load at all.
eject_done  = false
eject_level = -1
eject_seq   = 0
local last_buzz_x       = -1
local last_buzz_y       = -1
local buzz_baseline_set = false
local buzz_spawn = {started=false, base=0, cand=-1, stable=0, gadget_applied={},
                    move_x=nil, move_y=nil, move_frames=0, lr_frames=0, lr_snapshot=nil}
local on_map            = false
local map_was_on        = false
local map_saved         = false

-- ============================================================
-- MOVES STATE
-- ============================================================
local spin_restored  = false
local pole_restored  = false
local vault_restored = false
local push_restored  = false
local rope_restored  = false
local visor_restored = false
local dbljump_restored = false

-- Double-jump input suppression state. GLOBAL, not local: the main chunk is at
-- the 200-local ceiling (see header), so new module state must not be a local.
DJ_SUPPRESSING = false   -- currently killing an in-air jump press
DJ_PAD_PREV    = false   -- real controller X last frame (for edge detection)
DJ_LATCHED     = false   -- debounced "airborne" latch
DJ_GROUND_RUN  = 0       -- consecutive frames the jump state has read grounded
DJ_PREV_PAUSED = false   -- pause menu was open last frame
DJ_X_AT_PAUSE  = false   -- was X already held when the pause menu opened?
DJ_GROUND_HOLD = 6       -- grounded frames required to clear the latch
local stomp_nudged   = false
local circle_was_up  = true

-- ============================================================
-- BOSS STATE
-- ============================================================
local boss_defeated       = false
local boss_started = {slime=false, toybarn=false, zurg=false, bombs=false}
-- TBE: confirm the real fight via the first downward HP step (26->25), which the
-- load flicker (26<->0 only) can never produce. GLOBALS, not locals: the main
-- chunk is at the 200-local ceiling, so new module state must be global.
toybarn_real_hit = false
toybarn_last_hp = -1
-- Bombs Away (2.3.2): same "a real hit happened" gate as Toy Barn Encounter.
bombs_real_hit = false
bombs_last_hp = -1
local prosp_loading       = false

-- ============================================================
-- COIN SANITY STATE
-- ============================================================
local coins_checked   = {}
local last_ap_coins = {}
local coins_this_visit = {}
local coin_load_timer = 0
local coin_baseline_set = false
local COIN_LOAD_WAIT  = 120
local coin_reassert = 0
COIN_REASSERT_FRAMES = 60   -- frames to re-assert the coin baseline after entry (bridges the game's post-load counter reset)
local sanity_load_timer = 0
local SANITY_LOAD_WAIT  = 120
local LEVEL_READY_HOLD  = 180  -- frames (~3s) 0x0A1044 must hold >=21 before arming
local suppress_coin_ui= 0
for lid, _ in pairs(COIN_MAX) do
    coins_checked[lid]   = 0
    last_ap_coins[lid] = 0
    coins_this_visit[lid] = 0
end

-- ============================================================
-- REX STATE
-- ============================================================
local rex_state       = {}
local rex_lua_mask    = {lo=0, hi=0}
local was_dialog_open = false
local rex_triggered   = false
-- Connection generation: the client bumps SHARED_CONN_GEN each connect. When it
-- changes we clear the rex mask/state so talks from a previous seed (still held in
-- this running Lua) aren't asserted into a newly-connected seed.
SHARED_CONN_GEN       = 0x1FE96A
conn_gen_seen         = nil   -- global (200-local limit)

-- ── BOSS DEFEAT LATCH (3.0.0) ──────────────────────────────
-- A defeat is detected ONCE (boss_defeated latches), and used to be written to
-- SHARED_BOSS_DEFEATS once. The client re-asserts that byte every tick as
-- read -> OR the server's bits -> write, a few frames apart; a defeat landing
-- between its read and its write was overwritten with the stale value and never
-- set again, so the reward never sent ("beat Toy Barn Encounter, nothing
-- happened"). Every defeat this session detects is now remembered here and
-- re-ORed into the byte every frame, so a clobbered bit is back on the next one.
-- Cleared when the client connects anew (a different seed must not inherit it),
-- like the rex mask. Globals: the main chunk is at the 200-local ceiling.
boss_lua_mask = 0
boss_lua_gen  = nil
function boss_latch_tick()
    local gen = mainmemory.read_u8(SHARED_CONN_GEN)
    if boss_lua_gen == nil then
        boss_lua_gen = gen
    elseif gen ~= boss_lua_gen then
        boss_lua_gen = gen
        boss_lua_mask = 0
    end
    if boss_lua_mask ~= 0 then
        local d = mainmemory.read_u8(SHARED_BOSS_DEFEATS)
        if (d & boss_lua_mask) ~= boss_lua_mask then
            mainmemory.write_u8(SHARED_BOSS_DEFEATS, d | boss_lua_mask)
        end
    end
end

-- ============================================================
-- TRAP STATE
-- ============================================================
local narrow_active      = false
local narrow_frames      = 0
local NARROW_DURATION    = 30 * 60
local freeze_active      = false
local freeze_frames      = 0
local FREEZE_DURATION    = 10 * 60
local invince_active     = false
local invince_frames     = 0
-- QOL / filler cross-function state (global to avoid the 200-local main-chunk
-- limit, matching DEATH_PHASE et al.)
buzz_invince_frames = 0      -- Invincible Buzz filler: player i-frames remaining
INVINCE_BUZZ_FRAMES = 900    -- 15 seconds @ 60fps
full_health_frames  = 0      -- QOL: assert full health for a window after level entry
ngo_armed           = true   -- QOL Never Game Over: one-shot guard (re-armed when HP>0)
ngo_prev_anim       = 0      -- 4.0.0: last frame's death/exit byte (0x0A136E)
ngo_last_lives      = 255    -- 4.0.0: lives on the last frame before a death began
local INVINCE_DURATION   = 30 * 60
local COIN_LEVELS_SET    = COIN_LEVEL_IDS
-- Cutscene trap state machine (consolidated into one table to stay under Lua's
-- 200-local limit). Faithful port of the original ts2_traps.lua state machine.
local CS = {
    active=false, phase=0, trigger_timer=0, level_changed=false, pending=false,
    saw_boss_defeat=false, zurg_saw_64=false, zurg_first_done=false, cycles=0,
    post_pending=false, post_timer=0, saved={}, entered_level=nil,
}
CUTSCENE_TRIGGER_WAIT = 180   -- globals (no local-limit cost)
CUTSCENE_STATE_ADDR   = 0x00E065
CS_START_ADDR         = 0x0A3DDA
POST_CS_WAIT          = 180
DEATH_PHASE           = 0      -- death-link sequence: 0=idle, 1=dying
DEATH_A_FRAMES        = 0      -- frames elapsed while dying (safety backstop)
CS_PLAYING            = false  -- true only while a cutscene is actively on screen
local BOSS_DEFEAT_SCREENS= {[35]=true,[38]=true,[41]=true,[44]=true}

-- ============================================================
-- DEATH LINK STATE
-- ============================================================
local death_sent = false

-- ============================================================
-- MUSIC STATE
-- ============================================================
local music_last_level    = -1
local music_natural       = -1
local music_our_write     = -1
local music_current       = -1
local music_display_timer = 0
local MUSIC_DISPLAY_FRAMES= 5 * 60
local skip_r2_was_up      = true
local skip_l2_was_up      = true
local normal_map          = {}
local NORMAL_POOL = {0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,18,19}
local CHAOS_POOL  = {0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21}
local TRACK_NAMES = {
    [0]="Andy's House",[1]="Andy's Neighborhood",[2]="Bombs Away!",
    [3]="Construction Yard",[4]="Alleys and Gullies",[5]="Slime Time",
    [6]="Al's Toy Barn",[7]="Al's Space Land",[8]="Toy Barn Encounter",
    [9]="Elevator Hop",[10]="Al's Penthouse",[11]="The Evil Emperor Zurg",
    [12]="Airport Infiltration",[13]="Tarmac Trouble",[14]="Prospector Showdown",
    [15]="Miniboss Theme",[16]="Minigame Theme",[17]="Game Over",
    [18]="Credits",[19]="You've Got a Friend in Me",[20]="Title Screen",[21]="Level Complete",
}

function shuffle(t)
    local s = {} for i=1,#t do s[i]=t[i] end
    for i=#s,2,-1 do local j=math.random(i); s[i],s[j]=s[j],s[i] end
    return s
end

-- Seed-locked normal-mode music map, written by the client from slot_data.
-- SHARED_MUSIC_MAP_VALID is 1 once the 22 bytes at SHARED_MUSIC_MAP_BASE hold a
-- real map (index = natural track id, value = track to play instead).
-- GLOBAL, not local: the main chunk is at the 200-local ceiling (see header).
SHARED_MUSIC_MAP_VALID = 0x1FEB00
SHARED_MUSIC_MAP_BASE  = 0x1FEB01

-- Preferred path: the map was rolled at GENERATION time with the seed's own RNG
-- and shipped via slot_data, so it is identical on every reconnect. Returns true
-- once that map has been read in.
function read_shared_music_map()
    if mainmemory.read_u8(SHARED_MUSIC_MAP_VALID) ~= 1 then return false end
    for t = 0, 21 do
        normal_map[t] = mainmemory.read_u8(SHARED_MUSIC_MAP_BASE + t)
    end
    return true
end

-- Fallback for seeds generated before the map was shipped in slot_data (valid
-- flag never becomes 1). math.random is not seeded here, so this re-rolls on
-- every script load -- which is exactly the drift the shared map fixes. Built at
-- most once per run so the music at least stays stable within a session.
function build_normal_map()
    local shuffled, has_fp
    repeat
        shuffled = shuffle(NORMAL_POOL); has_fp = false
        for i,orig in ipairs(NORMAL_POOL) do
            if orig == shuffled[i] then has_fp=true; break end
        end
    until not has_fp
    for i,orig in ipairs(NORMAL_POOL) do normal_map[orig]=shuffled[i] end
    normal_map[17]=17; normal_map[20]=20; normal_map[21]=21
end

-- 3.2.0: what the music mode makes of a natural track (level songs, 15 miniboss,
-- 16 minigame, 19 level select). Off: the track itself. Normal: the seed map
-- (built on the first level entry, see on_level_change). Chaos: a fresh pick.
function music_pick(t)
    local mm_ = music_mode()
    if mm_==1 then return normal_map[t] or t
    elseif mm_==2 then return CHAOS_POOL[math.random(#CHAOS_POOL)]
    elseif mm_==3 then return oops_track() end
    return t
end



-- ============================================================
-- POTATO HEAD DATA
-- ============================================================
local MODEL_ADDRS = {
    [1]  = {{addr=0x0AD602,val=1}},
    [4]  = {{addr=0x0ABF3A,val=1}},
    [7]  = {{addr=0x0AB7A2,val=1},{addr=0x0ABBDA,val=1},{addr=0x0ABC46,val=1},{addr=0x0ABD8A,val=1}},
    [10] = {{addr=0x0AA8DE,val=1}},
    [13] = {{addr=0x0AAF9E,val=1}},
}

local PARTS = {
    [1]  = { received_flag=SHARED_EAR_RECEIVED,   collected_flag=SHARED_EAR_COLLECTED,   exchanged_flag=SHARED_EAR_EXCHANGED,
             hitbox={{addr=0x0C7A39,uncollected=13}},
             objects={{addr=0x150723,uncollected=16},{addr=0x15071F,uncollected=16},{addr=0x150721,uncollected=16}} },
    [4]  = { received_flag=SHARED_EYE_RECEIVED,   collected_flag=SHARED_EYE_COLLECTED,   exchanged_flag=SHARED_EYE_EXCHANGED,
             hitbox={{addr=0x0C7888,uncollected=116},{addr=0x0C7889,uncollected=195},{addr=0x0C788A,uncollected=255}},
             objects={{addr=0x13C4FA,uncollected=51},{addr=0x13C4FB,uncollected=19},{addr=0x13C4FC,uncollected=51},{addr=0x13C4FD,uncollected=19},{addr=0x13C4FE,uncollected=51},{addr=0x13C4FF,uncollected=19}} },
    [7]  = { received_flag=SHARED_ARM_RECEIVED,   collected_flag=SHARED_ARM_COLLECTED,   exchanged_flag=SHARED_ARM_EXCHANGED,
             hitbox={{addr=0x0C789A,uncollected=255}},
             objects={{addr=0x0C7899,uncollected=249}} },
    [10] = { received_flag=SHARED_FOOT_RECEIVED,  collected_flag=SHARED_FOOT_COLLECTED,  exchanged_flag=SHARED_FOOT_EXCHANGED,
             hitbox={{addr=0x0C788A,uncollected=255}},
             objects={{addr=0x0C7889,uncollected=241}} },
    [13] = { received_flag=SHARED_MOUTH_RECEIVED, collected_flag=SHARED_MOUTH_COLLECTED, exchanged_flag=SHARED_MOUTH_EXCHANGED,
             hitbox={{addr=0x0C7889,uncollected=236},{addr=0x0C788A,uncollected=236}},
             objects={{addr=0x14905B,uncollected=16},{addr=0x14905D,uncollected=16},{addr=0x14905F,uncollected=16}} },
}
-- Gadget-unlock bitfield (0x0A1154): which gadgets the game considers unlocked,
-- same bit layout as the token byte. When Potato Head gives you a part in his
-- gadget level, the game marks that gadget unlocked here AND tears down the world
-- part-pickup (vanilla treats collect+give as one object). To keep the separate
-- AP "Missing Part" pickup collectable, we clear that gadget's bit while in the
-- level until its Missing check is collected, which makes the game re-spawn the
-- pickup. Map: level -> gadget bit Potato Head grants there.
GADGET_UNLOCK_ADDR = 0x0A1154
PART_GADGET_BIT = {
    [1]  = 1,   -- Andy's House        -> Shield
    [4]  = 4,   -- Construction Yard    -> Disc Launcher
    [7]  = 2,   -- Al's Toy Barn        -> Rocket Boots
    [10] = 16,  -- Elevator Hop         -> Grappling Hook
    [13] = 8,   -- Airport Infiltration -> Hover Boots
}
-- Ownership flag (shared byte, 1 == you own the randomized item) for each
-- level's NATIVE Potato-Head gadget. The game would natively grant these via the
-- Potato flow; we only let that happen if you actually own the matching item.
NATIVE_GADGET_OWN = {
    [1]  = 0x1FE993,  -- Cosmic Shield - Andy's House
    [4]  = 0x1FE995,  -- Disc Launcher - Construction Yard
    [7]  = 0x1FE999,  -- Rocket Boots - Al's Toy Barn
    [10] = 0x1FE99D,  -- Grappling Hook - Elevator Hop
    [13] = 0x1FE99F,  -- Hover Boots - Airport Infiltration
}
-- Server-published seed: bit set when that level's "Missing X" pickup check is
-- collected. While the bit is CLEAR (pickup not yet collected) we clear the
-- gadget-unlock bit so the game re-spawns the world pickup.
SHARED_DESPAWN_PART = 0x1FE9C0
PART_SEED_BIT = {
    [1]=1, [4]=2, [7]=4, [10]=8, [13]=16,  -- bits 0..4
}
SHARED_DESPAWN_PART_EXCH = 0x1FE9C1
-- Potato/sanity/map state (compact)
local gadgets_written, part_watched, part_exchanged, toys_written = false, false, false, false
local part_seen_present = {}
local life_seen_present = {}
local battery_seen_present = {}
local laser_seen_present = {}
local dialog_was_open, hamm_uncollected_idx = false, 1
local toy_received_counts = {[1]=0,[2]=0,[4]=0,[5]=0,[7]=0,[8]=0,[10]=0,[11]=0,[13]=0,[14]=0}
local toy_collected_masks = {[1]=0,[2]=0,[4]=0,[5]=0,[7]=0,[8]=0,[10]=0,[11]=0,[13]=0,[14]=0}
-- Once we have seen a part turned in (exchanged flag set, from the client's
-- persistent restore or an in-game exchange), latch it per-level so a single
-- corrupted-RAM frame can't make the "give me my part" UI reappear.
local potato_exchanged_latch = {}
-- Once a part PICKUP has been detected as collected (check sent), latch it for
-- the session. Without this, returning to the level after giving the part to
-- Potato Head re-detects collection (the pickup is legitimately gone from the
-- world AND the shared collected flag can be reset/corrupted during the level
-- reload), which re-fired the part's location check on every re-entry.
local potato_collected_latch = {}
-- Debounce for part-collection detection: is_part_collected() can read TRUE for
-- a few frames during a level load (the part object isn't initialised yet, so its
-- hitbox byte reads 0 = "gone"). Requiring the collected read to HOLD for several
-- consecutive frames rejects that transient and prevents a phantom check the
-- instant you enter a level. Reset on level change. (Globals to stay under the
-- 200-local limit in main.)
potato_collect_streak = {}
POTATO_COLLECT_HOLD = 20
local potato_collected2_idx = {}
local items_written, last_life_count = false, -1
local battery_masks, life_masks, laser_masks = {}, {}, {}
local token_checks_sent = {}
local map_entry_timer, MAP_ENTRY_FRAMES = 0, 180
local last_unlocks_low, last_unlocks_high = -1, -1
local msg_playing, we_triggered_msg = false, false
local last_hovered = -1
local map_select_settle = 0
-- Frames the hovered level must stay put AND X must stay released before a press
-- is honoured. Was 10 (~1/6s), which players beat by flicking the cursor onto a
-- level and mashing X on the same frames the game was still settling the lock
-- state. 45 frames (~0.75s) is long enough that a deliberate press still feels
-- instant but a flick-and-mash can't land inside the window.
local MAP_SELECT_SETTLE = 45
local x_was_down = false
local last_tickets, last_tokens_linear = -1, -1
for lvl,_ in pairs(PARTS) do potato_collected2_idx[lvl]=1 end

local GADGETS = {
    [0x1FE993] = { level=1,
        containers={{addr=0x14F797,uncollected=16},{addr=0x14F799,uncollected=16},{addr=0x14F79B,uncollected=16},{addr=0x1B6619,uncollected=16},{addr=0x1B661D,uncollected=16},{addr=0x1B6622,uncollected=7},{addr=0x149B6A,uncollected=76},{addr=0x1B6621,uncollected=240}},
        hitboxes={{addr=0x0CA0D0,uncollected=8}},
        sizes={{addr=0x14F7B7,collected=32},{addr=0x14F7B9,collected=32},{addr=0x14F7BB,collected=32}},
        usability={0x0C78F1} },
    [0x1FE994] = { level=2,
        containers={{addr=0x13ED2B,uncollected=16},{addr=0x13ED2D,uncollected=16},{addr=0x13ED2F,uncollected=16},{addr=0x13FFAB,uncollected=16},{addr=0x13FFAD,uncollected=16},{addr=0x13FFAF,uncollected=16},{addr=0x13FFCB,uncollected=16},{addr=0x13FFCD,uncollected=16},{addr=0x13FFCF,uncollected=16},{addr=0x16CFA9,uncollected=16},{addr=0x16CFB1,uncollected=16},{addr=0x16CFB9,uncollected=16},{addr=0x16CFD1,uncollected=240},{addr=0x16AE11,uncollected=240},{addr=0x16AE19,uncollected=16},{addr=0x16AE1A,uncollected=7},{addr=0x16AE1E,uncollected=7},{addr=0x16AE21,uncollected=240},{addr=0x16B016,uncollected=3},{addr=0x16CFD9,uncollected=16},{addr=0x16CFE1,uncollected=240},{addr=0x13B4EE,uncollected=73},{addr=0x13C5BA,uncollected=73},{addr=0x13C5CE,uncollected=73}},
        hitboxes={{addr=0x0C9D90,uncollected=8},{addr=0x0C9DC4,uncollected=8},{addr=0x0C9DF8,uncollected=8}},
        sizes={}, usability={0x0C7A41,0x0C7A51,0x0C7A61} },
    [0x1FE995] = { level=4,
        containers={{addr=0x187A44,uncollected=224},{addr=0x187A45,uncollected=251},{addr=0x187A49,uncollected=16},{addr=0x187A4C,uncollected=32},{addr=0x187A4D,uncollected=4},{addr=0x187A50,uncollected=117},{addr=0x187A51,uncollected=15},{addr=0x187D10,uncollected=51},{addr=0x187D11,uncollected=19},{addr=0x187D18,uncollected=51},{addr=0x187D19,uncollected=19},{addr=0x187A40,uncollected=117},{addr=0x187A41,uncollected=15},{addr=0x1393DA,uncollected=9},{addr=0x1395E2,uncollected=9},{addr=0x187E55,uncollected=16},{addr=0x187E59,uncollected=16},{addr=0x187E5D,uncollected=240}},
        hitboxes={{addr=0x0C9D28,uncollected=8},{addr=0x0C9F30,uncollected=8}},
        sizes={}, usability={0x0C7881,0x0C7871} },
    [0x1FE996] = { level=5,
        -- 0x19E9CC/0x19E9CD were previously listed here too, but they belong to
        -- Rocket Boots (0x1FE998) -- they are the tail of its contiguous
        -- 0x19E9BC-0x19E9CD block. Having them in BOTH lists made the two gadgets
        -- fight over the same bytes: owning Grappling Hook but not Rocket Boots
        -- meant unlock_gadget wrote 0 over the 28/243 that write_gadget had just
        -- written, and since these writes are edge-triggered on ownership change,
        -- whichever ran last (pairs() order is undefined) stuck for the whole
        -- level visit. Rocket Boots owns them now; do not re-add them here.
        containers={{addr=0x19E9E4,uncollected=248},{addr=0x19E9E5,uncollected=244},{addr=0x19E9E8,uncollected=150},{addr=0x19E9E9,uncollected=11},{addr=0x19E9EA,uncollected=6},{addr=0x19E9ED,uncollected=16},{addr=0x19E9EE,uncollected=5},{addr=0x19E9F0,uncollected=106},{addr=0x19E9F1,uncollected=244},{addr=0x13AEA6,uncollected=73},{addr=0x13FE73,uncollected=12,collected=16},{addr=0x13FE75,uncollected=12,collected=16},{addr=0x13FE77,uncollected=12,collected=16},{addr=0x19E9F4,uncollected=248},{addr=0x19E9F5,uncollected=244}},
        hitboxes={{addr=0x0C9C58,uncollected=8}},
        sizes={}, usability={0x0C7961} },
    [0x1FE997] = { level=5,
        containers={{addr=0x19E69D,uncollected=252},{addr=0x19E6C2,uncollected=2},{addr=0x19E73D,uncollected=240},{addr=0x19E745,uncollected=16},{addr=0x19E746,uncollected=7},{addr=0x19E74A,uncollected=7},{addr=0x19E74D,uncollected=240},{addr=0x13AD52,uncollected=73}},
        hitboxes={{addr=0x0C9C24,uncollected=8}},
        sizes={}, usability={0x0C79F1} },
    [0x1FE998] = { level=5,
        containers={{addr=0x19E9BC,uncollected=140},{addr=0x19E9BD,uncollected=241},{addr=0x19E9BE,uncollected=194},{addr=0x19E9BF,uncollected=255},{addr=0x19E9C0,uncollected=221},{addr=0x19E9C1,uncollected=6},{addr=0x19E9C2,uncollected=168},{addr=0x19E9C3,uncollected=252},{addr=0x19E9C4,uncollected=54},{addr=0x19E9C5,uncollected=14},{addr=0x19E9C6,uncollected=120},{addr=0x19E9C7,uncollected=249},{addr=0x19E9C9,uncollected=250},{addr=0x19E9CA,uncollected=169},{addr=0x19E9CB,uncollected=248},{addr=0x19E9CC,uncollected=28},{addr=0x19E9CD,uncollected=243},{addr=0x13FEF3,uncollected=16},{addr=0x13FEF5,uncollected=16},{addr=0x13FEF7,uncollected=16},{addr=0x140093,uncollected=16},{addr=0x140095,uncollected=16},{addr=0x140097,uncollected=16},{addr=0x13AE56,uncollected=73},{addr=0x13AE92,uncollected=73}},
        hitboxes={{addr=0x0C9B54,uncollected=8},{addr=0x0C9B88,uncollected=8}},
        sizes={}, usability={0x0C7AB1,0x0C7951} },
    [0x1FE999] = { level=7,
        containers={{addr=0x168EA5,uncollected=16},{addr=0x168EA9,uncollected=240},{addr=0x137D13,uncollected=16},{addr=0x137D15,uncollected=16},{addr=0x137D17,uncollected=16},{addr=0x168EA1,uncollected=16},{addr=0x168EB7,uncollected=128},{addr=0x168EB6,uncollected=10},{addr=0x13458A,uncollected=73}},
        hitboxes={{addr=0x0C9C8C,uncollected=8}},
        sizes={}, usability={0x0C7881} },
    [0x1FE99A] = { level=7,
        containers={{addr=0x16A38C,uncollected=224},{addr=0x16A38D,uncollected=254},{addr=0x16A38E,uncollected=9},{addr=0x16A390,uncollected=245},{addr=0x16A391,uncollected=15},{addr=0x16A392,uncollected=7},{addr=0x16A394,uncollected=1},{addr=0x16A395,uncollected=16},{addr=0x16A396,uncollected=248},{addr=0x16A397,uncollected=255},{addr=0x16A398,uncollected=9},{addr=0x16A399,uncollected=240},{addr=0x16A39A,uncollected=6},{addr=0x16A39C,uncollected=224},{addr=0x16A39D,uncollected=254},{addr=0x16A3A4,uncollected=36},{addr=0x16A3A5,uncollected=75},{addr=0x135002,uncollected=73}},
        hitboxes={{addr=0x0C9D28,uncollected=8}},
        sizes={}, usability={0x0C78B1} },
    [0x1FE99B] = { level=7,
        containers={{addr=0x169AA8,uncollected=231},{addr=0x169AA9,uncollected=252},{addr=0x169AAD,uncollected=16},{addr=0x169AB0,uncollected=25},{addr=0x169AB1,uncollected=3},{addr=0x169AB4,uncollected=178},{addr=0x169AB5,uncollected=15},{addr=0x134B8E,uncollected=73},{addr=0x169AA5,uncollected=15}},
        hitboxes={{addr=0x0C9CC0,uncollected=8}},
        sizes={}, usability={0x0C7891} },
    [0x1FE99C] = { level=8,
        containers={{addr=0x170739,uncollected=254},{addr=0x17073C,uncollected=240},{addr=0x17073D,uncollected=15},{addr=0x17073E,uncollected=7},{addr=0x170741,uncollected=16},{addr=0x170742,uncollected=1},{addr=0x170744,uncollected=16},{addr=0x170745,uncollected=240},{addr=0x170746,uncollected=7},{addr=0x170748,uncollected=155},{addr=0x170749,uncollected=254},{addr=0x13661E,uncollected=73}},
        hitboxes={{addr=0x0C97E0,uncollected=8}},
        sizes={{addr=0x13A1B7,collected=32},{addr=0x13A1B9,collected=32},{addr=0x13A1BB,collected=32}},
        usability={0x0C7811} },
    [0x1FE99D] = { level=10,
        containers={{addr=0x13BE73,uncollected=16},{addr=0x13BE75,uncollected=16},{addr=0x13BE77,uncollected=16},{addr=0x1393F2,uncollected=73}},
        hitboxes={{addr=0x0C9CF4,uncollected=8}},
        sizes={}, usability={0x0C77A1} },
    [0x1FE99E] = { level=11,
        containers={{addr=0x14532F,uncollected=16},{addr=0x145331,uncollected=16},{addr=0x145333,uncollected=16},{addr=0x13FD22,uncollected=73}},
        hitboxes={{addr=0x0C9D5C,uncollected=8}},
        sizes={{addr=0x144EFF,collected=32},{addr=0x144F01,collected=32},{addr=0x144F03,collected=32}},
        usability={0x0C7841} },
    [0x1FE99F] = { level=13,
        containers={{addr=0x19643D,uncollected=16},{addr=0x196441,uncollected=16},{addr=0x1977ED,uncollected=240},{addr=0x1977F0,uncollected=1},{addr=0x1977F1,uncollected=16},{addr=0x1448AA,uncollected=73},{addr=0x145282,uncollected=73},{addr=0x1488EB,uncollected=16},{addr=0x1488ED,uncollected=16},{addr=0x1488EF,uncollected=16},{addr=0x148FD3,uncollected=16},{addr=0x148FD5,uncollected=16},{addr=0x148FD7,uncollected=16},{addr=0x195F5E,uncollected=129},{addr=0x196445,uncollected=240},{addr=0x1977F5,uncollected=16}},
        hitboxes={{addr=0x0C99B4,uncollected=8},{addr=0x0C9980,uncollected=8}},
        sizes={}, usability={0x0C7871,0x0C7881} },
    [0x1FE9A0] = { level=14,
        containers={{addr=0x186C40,uncollected=250},{addr=0x186C41,uncollected=255},{addr=0x186C45,uncollected=16},{addr=0x186C46,uncollected=7},{addr=0x186C49,uncollected=16},{addr=0x187191,uncollected=15},{addr=0x187194,uncollected=251},{addr=0x187195,uncollected=250},{addr=0x187199,uncollected=16},{addr=0x1871A1,uncollected=15},{addr=0x187190,uncollected=49},{addr=0x18719C,uncollected=5},{addr=0x18719D,uncollected=5},{addr=0x186D80,uncollected=87},{addr=0x186D81,uncollected=249},{addr=0x186D82,uncollected=3},{addr=0x186D84,uncollected=116},{addr=0x186D85,uncollected=241},{addr=0x186D86,uncollected=1},{addr=0x186D88,uncollected=1},{addr=0x186D89,uncollected=16},{addr=0x186D8A,uncollected=3},{addr=0x186D8C,uncollected=140},{addr=0x186D8D,uncollected=14},{addr=0x186CE1,uncollected=241},{addr=0x186CE4,uncollected=182},{addr=0x186CE5,uncollected=5},{addr=0x186CE6,uncollected=3},{addr=0x186CE9,uncollected=16},{addr=0x186CEA,uncollected=7},{addr=0x186CEC,uncollected=74},{addr=0x186CED,uncollected=250},{addr=0x186CEE,uncollected=7},{addr=0x186CF1,uncollected=241},{addr=0x186EC1,uncollected=15},{addr=0x186EC4,uncollected=94},{addr=0x186EC5,uncollected=5},{addr=0x186EC9,uncollected=16},{addr=0x186ECC,uncollected=162},{addr=0x186ECD,uncollected=250},{addr=0x186ED0,uncollected=18},{addr=0x186ED1,uncollected=15},{addr=0x186BC9,uncollected=14},{addr=0x186BCC,uncollected=94},{addr=0x186BCD,uncollected=7},{addr=0x186BD1,uncollected=16},{addr=0x186BD4,uncollected=162},{addr=0x186BD5,uncollected=248},{addr=0x186BD8,uncollected=51},{addr=0x186BD9,uncollected=14},{addr=0x186F39,uncollected=13},{addr=0x186F3C,uncollected=28},{addr=0x186F3D,uncollected=247},{addr=0x186F41,uncollected=16},{addr=0x186F44,uncollected=228},{addr=0x186F45,uncollected=8},{addr=0x186DD1,uncollected=5},{addr=0x186DD4,uncollected=14},{addr=0x186DD5,uncollected=241},{addr=0x186DD9,uncollected=16},{addr=0x186DDC,uncollected=242},{addr=0x186DDD,uncollected=14},{addr=0x186DE0,uncollected=182},{addr=0x186DE1,uncollected=5},{addr=0x186FB1,uncollected=5},{addr=0x186FB4,uncollected=10},{addr=0x186FB5,uncollected=15},{addr=0x186FB9,uncollected=16},{addr=0x186FBC,uncollected=246},{addr=0x186FBD,uncollected=240},{addr=0x186FC0,uncollected=117},{addr=0x186FC1,uncollected=5},{addr=0x186D31,uncollected=241},{addr=0x186D32,uncollected=7},{addr=0x186D34,uncollected=132},{addr=0x186D35,uncollected=249},{addr=0x186D36,uncollected=5},{addr=0x186D38,uncollected=1},{addr=0x186D39,uncollected=16},{addr=0x186D3A,uncollected=7},{addr=0x186D3C,uncollected=124},{addr=0x186D3D,uncollected=6},{addr=0x186D30,uncollected=96},{addr=0x187000,uncollected=255},{addr=0x187001,uncollected=14},{addr=0x187004,uncollected=109},{addr=0x187005,uncollected=250},{addr=0x187009,uncollected=16},{addr=0x18700C,uncollected=147},{addr=0x18700D,uncollected=5},{addr=0x187010,uncollected=255},{addr=0x187011,uncollected=14},{addr=0x186C95,uncollected=12},{addr=0x186C96,uncollected=6},{addr=0x186C99,uncollected=16},{addr=0x186C9A,uncollected=5},{addr=0x186C9C,uncollected=65},{addr=0x186C9D,uncollected=243},{addr=0x186C9E,uncollected=7},{addr=0x186CA0,uncollected=85},{addr=0x186CA1,uncollected=246},{addr=0x186C4D,uncollected=240},{addr=0x186C91,uncollected=246},{addr=0x186D41,uncollected=241},{addr=0x186D91,uncollected=249},{addr=0x186F49,uncollected=13},{addr=0x186BA1,uncollected=9},{addr=0x186BA5,uncollected=12},{addr=0x186BA9,uncollected=16},{addr=0x186BAD,uncollected=243},{addr=0x186BB1,uncollected=9}},
        hitboxes={{addr=0x0C987C,uncollected=8},{addr=0x0C9744,uncollected=8},{addr=0x0C9918,uncollected=8},{addr=0x0C98B0,uncollected=8},{addr=0x0C9980,uncollected=8},{addr=0x0C97AC,uncollected=8},{addr=0x0C9710,uncollected=8},{addr=0x0C98E4,uncollected=8},{addr=0x0C97E0,uncollected=8},{addr=0x0C9848,uncollected=8},{addr=0x0C994C,uncollected=8},{addr=0x0C9814,uncollected=8},{addr=0x0C9778,uncollected=8}},
        sizes={},
        usability={0x0C77E1,0x0C78B1,0x0C7801,0x0C78A1,0x0C77D1,0x0C77A1,0x0C7811,0x0C77F1,0x0C7871,0x0C77B1,0x0C7881,0x0C7821,0x0C77C1} },
}

local TOYS = {
    [1]  = {{addr=0x0C3244,uncollected=6},{addr=0x0C32DC,uncollected=6},{addr=0x0C3114,uncollected=6},{addr=0x0C307C,uncollected=6},{addr=0x0C31AC,uncollected=6}},
    [2]  = {{addr=0x0C3114,uncollected=13},{addr=0x0C2FE4,uncollected=13},{addr=0x0C31AC,uncollected=13},{addr=0x0C2F4C,uncollected=13},{addr=0x0C307C,uncollected=13}},
    [4]  = {{addr=0x0C3834,uncollected=19},{addr=0x0C3D8C,uncollected=19},{addr=0x0C379C,uncollected=19},{addr=0x0C39FC,uncollected=19},{addr=0x0C3BC4,uncollected=19}},
    [5]  = {{addr=0x0C3CF4,uncollected=43},{addr=0x0C3D8C,uncollected=43},{addr=0x0C3C5C,uncollected=43},{addr=0x0C3B2C,uncollected=43},{addr=0x0C3E24,uncollected=43}},
    [7]  = {{addr=0x0C3244,uncollected=28},{addr=0x0C3114,uncollected=28},{addr=0x0C31AC,uncollected=28},{addr=0x0C2FE4,uncollected=28},{addr=0x0C307C,uncollected=28}},
    [8]  = {{addr=0x0C31AC,uncollected=38},{addr=0x0C3244,uncollected=38},{addr=0x0C307C,uncollected=38},{addr=0x0C32DC,uncollected=38},{addr=0x0C3114,uncollected=38}},
    [10] = {{addr=0x0C2F4C,uncollected=23},{addr=0x0C31AC,uncollected=23},{addr=0x0C307C,uncollected=23},{addr=0x0C2FE4,uncollected=23},{addr=0x0C3114,uncollected=23}},
    [11] = {{addr=0x0C307C,uncollected=40},{addr=0x0C3244,uncollected=40},{addr=0x0C31AC,uncollected=40},{addr=0x0C32DC,uncollected=40},{addr=0x0C3114,uncollected=40}},
    [13] = {{addr=0x0C3114,uncollected=50},{addr=0x0C2EB4,uncollected=50},{addr=0x0C2FE4,uncollected=52},{addr=0x0C307C,uncollected=51},{addr=0x0C2F4C,uncollected=51}},
    [14] = {{addr=0x0C483C,uncollected=59},{addr=0x0C470C,uncollected=59},{addr=0x0C48D4,uncollected=59},{addr=0x0C47A4,uncollected=59},{addr=0x0C496C,uncollected=59}},
}

local DIALOG_SIGNATURES = {
    potato_uncollected = {
        [1]={0x68,0x65,0x79,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x79,0x6F,0x75,0x20,0x6E},
        [4]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x79,0x6F,0x75,0x20,0x6E,0x65},
        [7]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x79,0x6F,0x75,0x20,0x6E,0x65},
        [10]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x79,0x6F,0x75,0x20,0x6E,0x65},
        [13]={0x6D,0x6D,0x6D,0x2E,0x2E,0x20,0x6D,0x75,0x6D,0x70,0x66,0x21,0x20,0x6D,0x6D},
    },
    potato_collected1 = {0x77,0x6F,0x77,0x21,0x20,0x74,0x68,0x61,0x6E,0x6B,0x73,0x20,0x62,0x75,0x7A},
    potato_collected2 = {
        [1]={0x74,0x68,0x65,0x20,0x5E,0x63,0x6F,0x73,0x6D,0x69,0x63,0x20,0x73,0x68,0x69},
        [4]={0x74,0x68,0x65,0x20,0x5E,0x64,0x69,0x73,0x6B,0x20,0x6C,0x61,0x75,0x6E,0x63},
        [7]={0x74,0x68,0x65,0x20,0x5E,0x72,0x6F,0x63,0x6B,0x65,0x74,0x20,0x62,0x6F,0x6F},
        [10]={0x77,0x69,0x74,0x68,0x20,0x74,0x68,0x65,0x20,0x5E,0x67,0x72,0x61,0x70,0x70},
        [13]={0x77,0x69,0x74,0x68,0x20,0x74,0x68,0x65,0x20,0x5E,0x68,0x6F,0x76,0x65,0x72},
    },
    hamm_uncollected={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x62,0x72,0x69,0x6E,0x67,0x20,0x6D,0x65,0x20,0x5E,0x66,0x69,0x66,0x74,0x79,0x5E},
    hamm_collected={0x77,0x65,0x6C,0x6C,0x20,0x64,0x6F,0x6E,0x65,0x20,0x62,0x75,0x7A,0x7A,0x21},
    -- First 24 bytes of each missing-toy offer. Compared case-insensitively
    -- (match_sig_ci): these came from a transcription, and losing a
    -- replacement to one capital letter would be a silly way to fail.
    toys = {
        [1]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x70,0x6C,0x65,0x61,0x73,0x65,0x20,0x66,0x69,0x6E,0x64,0x20,0x6D,0x79,0x20},   -- AH
        [2]={0x69,0x20,0x6E,0x65,0x65,0x64,0x20,0x79,0x6F,0x75,0x72,0x20,0x68,0x65,0x6C,0x70,0x2C,0x20,0x73,0x70,0x61,0x63,0x65,0x20},   -- AN
        [4]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x66,0x69,0x6E,0x64,0x20,0x6D,0x79,0x20},   -- CY
        [5]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x69,0x20,0x68,0x61,0x76,0x65,0x20,0x6C,0x6F,0x73,0x74,0x20,0x61,0x6C,0x6C},   -- AaG
        [7]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x66,0x69,0x6E,0x64,0x20,0x6D,0x79,0x20},   -- ATB
        [8]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x66,0x69,0x6E,0x64,0x20,0x6D,0x79,0x20},   -- ASL
        [10]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x66,0x69,0x6E,0x64,0x20,0x6D,0x79,0x20},   -- EH
        [11]={0x68,0x6F,0x77,0x64,0x79,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x61,0x6C,0x6C,0x20,0x6D,0x79,0x20,0x5E,0x63,0x72,0x69,0x74},   -- AP
        [13]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x66,0x69,0x6E,0x64},   -- AI
        [14]={0x68,0x69,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x69,0x20,0x68,0x61,0x76,0x65,0x20,0x6C,0x6F,0x73,0x74,0x20,0x5E,0x66,0x69},   -- TT
    },
}

-- ============================================================
-- MISSING TOY REWARD DIALOG  (2.3.1)
-- ============================================================
-- The character who wants five toys offers "a pizza planet token". In a
-- randomizer that is never what you get, so the offer is rewritten to name the
-- reward -- who it is for and what it is -- exactly as Hamm's page does.
--
-- Composed at runtime rather than stored, because the reward is the client's to
-- publish and its length varies: TOY_PREFIX is everything up to the offer, and
-- toy_wrap re-flows the result to the box's 36 columns. Wrapping rather than
-- hand-padding is the point -- a hand-padded string is only correct for one
-- player name.
--
-- One caret was unbalanced in the vanilla Al's Penthouse line ("^five of them",
-- no closing caret), which turned the rest of that box green. Balanced here.
TOY_PREFIX = {
    [1] = "hi buzz! please find my ^five^ missing ^sheep^. when you find them come back and see me for ",
    [2] = "i need your help, space ranger! ^five^ of my ^troops^ are lost. look for the ^flares^ they are using to signal to you. locate them for me and i will give you ",
    [4] = "hi buzz! if you find my ^five^ missing ^little tikes^ and come back and find me, i will give you ",
    [5] = "hi buzz! i have lost all my ^baby ducklings^! if you can find all ^five^ of them and come and see me, i will give you ",
    [7] = "hi buzz! if you find my ^five^ missing ^chicks^ and come back and find me, i will give you ",
    [8] = "hi buzz! if you find my ^five^ missing ^aliens^ and come back and find me, i will give you ",
    [10] = "hi buzz! if you find my ^five^ missing ^baby mice^ and come back and find me, i will give you ",
    [11] = "howdy buzz! all my ^critters^ have escaped! if you can find all ^five^ of them and come and see me, i will give you ",
    [13] = "hi buzz! if you can find ^five little toke passengers^ for my next flight i will give you ",
    [14] = "hi buzz! i have lost ^five^ pieces of ^luggage^. if you can find them for me, i will give you ",
}

-- Greedy wrap to TOY_WIDTH VISIBLE columns. '^' is a zero-width colour toggle,
-- so it must not count against the width -- shop_visible_len already knows that.
TOY_WIDTH = 36
function toy_wrap(text)
    local out, line = {}, ""
    for word in text:gmatch("%S+") do
        local cand = (line == "") and word or (line .. " " .. word)
        if shop_visible_len(cand) <= TOY_WIDTH then
            line = cand
        else
            out[#out+1] = shop_pad_line(line)
            line = word
        end
    end
    if line ~= "" then out[#out+1] = line end
    return table.concat(out)
end

-- What the client last published for this level, as "owner|item". Returns nil
-- when it has not caught up (the player sprinted to the character on entry), and
-- the caller then leaves the vanilla line alone rather than showing a blank.
function toy_reward_label(level)
    return reward_label(TOY_NAME_LVL, TOY_NAME_BASE, level)
end

-- Shared by the missing toy and Potato Head offers: "owner|item" out of a
-- level-tagged buffer, or nil. 3.2.0: "owner|item|M" when the check is also a
-- Star Command Mission; the third value says so, and the offer then names the
-- Mission Star too.
function reward_label(lvl_addr, base, level)
    if mainmemory.read_u8(lvl_addr) ~= level then return nil end
    local b = {}
    for i = 0, 35 do
        local c = mainmemory.read_u8(base + i)
        if c == 0 then break end
        b[#b+1] = string.char(c)
    end
    local s = table.concat(b)
    if s == "" then return nil end
    local owner, item = s:match("^(.-)|(.*)$")
    if not owner or owner == "" or item == "" then return nil end
    local base_item, flag = item:match("^(.*)|(%a)$")
    if base_item and base_item ~= "" then return owner, base_item, flag == "M" end
    return owner, item, false
end

-- "owner's ^item^", plus "and a ^mission star^" when the check is a mission.
function reward_words(owner, item, star)
    return owner .. "'s ^" .. item .. "^" .. (star and " and a ^mission star^" or "")
end

-- The whole rewritten line, or nil to leave the vanilla text in place.
function toy_dialog_for(level)
    local prefix = TOY_PREFIX[level]; if not prefix then return nil end
    local owner, item, star = toy_reward_label(level)
    if not owner then return nil end
    return toy_wrap(prefix .. reward_words(owner, item, star) .. ".")
end

-- ============================================================
-- POTATO HEAD REWARD DIALOG  (3.0.0)
-- ============================================================
-- Potato Head says what he will give for his part, the same way the missing
-- toy owners do: who it is for, and the item (or its class). The client
-- publishes it to POTATO_NAME_*; until it has, the fixed "^ap item^" lines in
-- NEW_DIALOG are used, so a fast player never sees a blank.
POTATO_PART_WORD = { [1] = "ear", [4] = "eye", [7] = "arm", [10] = "foot", [13] = "mouth" }
function potato_reward(level)
    return reward_label(POTATO_NAME_LVL, POTATO_NAME_BASE, level)
end
-- "find my missing part" offer, or nil for the fixed line.
function potato_offer_for(level)
    local part = POTATO_PART_WORD[level]; if not part then return nil end
    local owner, item, star = potato_reward(level)
    if not owner then return nil end
    local r = reward_words(owner, item, star)
    if level == 13 then   -- no mouth yet: he can only mumble it
        return toy_wrap("mmm.. mumph! mmmmu mo mmmme " .. r .. " mmmm mub ^mouth^ mmum mi mo mmmump!")
    end
    return toy_wrap("hey buzz! find my missing ^" .. part .. "^ and i'll give you " .. r .. "!")
end
-- "thanks for my part" line, or nil for the fixed line.
function potato_thanks_for(level)
    local part = POTATO_PART_WORD[level]; if not part then return nil end
    local owner, item, star = potato_reward(level)
    if not owner then return nil end
    return toy_wrap("wow! thanks buzz! in return for finding my ^" .. part ..
                    "^ i'll let you have " .. reward_words(owner, item, star) .. "!")
end

local NEW_DIALOG = {
    potato_uncollected = {
        [1]="hey buzz! you need an ^ap item^? find my missing ^ear^ and i'll give you    one!",
        [4]="hey buzz! you need an ^ap item^? find my missing ^eye^ and i'll give you    one!",
        [7]="hey buzz! you need an ^ap item^? find my missing ^arm^ and i'll give you    one!",
        [10]="hey buzz! you need an ^ap item^? find my missing ^foot^ and i'll give you   one!",
        [13]="mmm.. mumph! mmmmu mo mmmme ^ap item^ mmmm mub ^mouth^ mmum mi mo mmmump!",
    },
    potato_collected1 = {
        [1]="wow! thanks buzz! in return for     finding my ^ear^ i'll let you have    this ^ap item^!",
        [4]="wow! thanks buzz! in return for     finding my ^eye^ i'll let you have    this ^ap item^!",
        [7]="wow! thanks buzz! in return for     finding my ^arm^ i'll let you have    this ^ap item^!",
        [10]="wow! thanks buzz! in return for     finding my ^foot^ i'll let you have   this ^ap item^!",
        [13]="wow! thanks buzz! in return for     finding my ^mouth^ i'll let you have  this ^ap item^!",
    },
    potato_collected2 = {
        "sorry, buzz. i only had one! but    hey, if you help me out again, i mayhave something ^special^ for you.",
        "hey uh... buzz. don't tell the mrs. i gave you that... she'd be real    cross with me and i don't really    want to hear it today...",
        "please...",
    },
    hamm_uncollected1="^useful^, ^filler^, ^progressive^? you    want it? it's yours, my friend.     as long as you have enough ^coinage^.",
    hamm_uncollected2="sorry, buzz. i can't give ^credit^!   come back when you're a little...   mmmmmmm... ^richer^!",
    hamm_collected="well done buzz! here is your ^ap     item^!",
}

-- ============================================================
-- SANITY DATA
-- ============================================================
local BATTERIES = {
    [1]={{addr=0x146596,uncollected=73},{addr=0x148D46,uncollected=73},{addr=0x149B56,uncollected=73},{addr=0x146EBA,uncollected=73},{addr=0x147CCA,uncollected=73},{addr=0x147DF6,uncollected=73}},
    [2]={{addr=0x13B7FA,uncollected=73},{addr=0x13BF8E,uncollected=73},{addr=0x13B4DA,uncollected=73},{addr=0x13C5F6,uncollected=73},{addr=0x13C5E2,uncollected=73}},
    [6]={{addr=0x107CD6,uncollected=73},{addr=0x107CEA,uncollected=73},{addr=0x107CFE,uncollected=73},{addr=0x107D12,uncollected=73}},
    [4]={{addr=0x139736,uncollected=73},{addr=0x1395A6,uncollected=73},{addr=0x1395BA,uncollected=73},{addr=0x1395CE,uncollected=73}},
    [5]={{addr=0x13ADB6,uncollected=73},{addr=0x13ADCA,uncollected=73},{addr=0x13ADA2,uncollected=73}},
    [7]={{addr=0x1344AE,uncollected=73},{addr=0x1344C2,uncollected=73},{addr=0x135516,uncollected=73},{addr=0x134B7A,uncollected=73},{addr=0x134C2E,uncollected=73}},
    [8]={{addr=0x135A52,uncollected=73},{addr=0x135A3E,uncollected=73},{addr=0x135A16,uncollected=73},{addr=0x135A2A,uncollected=73},{addr=0x135A02,uncollected=73}},
    [9]={{addr=0x11F12E,uncollected=73},{addr=0x11F106,uncollected=73},{addr=0x11F11A,uncollected=73},{addr=0x11F0F2,uncollected=73}},
    [11]={{addr=0x13CFFA,uncollected=73},{addr=0x13F99E,uncollected=73},{addr=0x13F0F2,uncollected=73},{addr=0x13E7CE,uncollected=73},{addr=0x13DD92,uncollected=73}},
    [13]={{addr=0x14477E,uncollected=73},{addr=0x144DFA,uncollected=73},{addr=0x144792,uncollected=73}},
    [14]={{addr=0x13A6A6,uncollected=73},{addr=0x13A732,uncollected=73},{addr=0x13A6CE,uncollected=73},{addr=0x13A6BA,uncollected=73},{addr=0x13A692,uncollected=73}},
}
local LIVES = {
    [1]={{addr=0x146532,uncollected=73},{addr=0x147DCE,uncollected=73},{addr=0x1470D6,uncollected=73}},
    [2]={{addr=0x13C60A,uncollected=73}},
    [4]={{addr=0x1397AE,uncollected=9},{addr=0x1393B2,uncollected=9}},
    [5]={{addr=0x13AD66,uncollected=73},{addr=0x13AD8E,uncollected=73},{addr=0x13AD7A,uncollected=73}},
    [7]={{addr=0x13543A,uncollected=73}},
    [8]={{addr=0x1359EE,uncollected=73}},
    [11]={{addr=0x13CFE6,uncollected=73}},
    [14]={{addr=0x13A796,uncollected=73}},
}
local LASERS_SANITY = {
    [1]={{addr=0x14719E,uncollected=73}},
    [2]={{addr=0x13C02E,uncollected=73}},
    [3]={{addr=0x10AF02,uncollected=73}},
    [4]={{addr=0x139592,uncollected=9}},
    [5]={{addr=0x13BE5A,uncollected=73}},
    [7]={{addr=0x1345DA,uncollected=73}},
    [8]={{addr=0x136B5A,uncollected=73}},
    [10]={{addr=0x138B5A,uncollected=73}},
    [11]={{addr=0x13CF96,uncollected=73}},
    [13]={{addr=0x145372,uncollected=73}},
    [14]={{addr=0x13A836,uncollected=73}},
}
for lvl,_ in pairs(BATTERIES) do battery_masks[lvl]=0 end
for lvl,_ in pairs(LIVES)     do life_masks[lvl]=0 end
for lvl,_ in pairs(LASERS_SANITY) do laser_masks[lvl]=0 end

-- ============================================================
-- REX DATA
-- ============================================================
local REX_LEVEL_TO_BIT = {
    [1]={addr=0x1FE9C4,bit=0},[2]={addr=0x1FE9C4,bit=1},
    [4]={addr=0x1FE9C4,bit=2},[5]={addr=0x1FE9C4,bit=3},
    [7]={addr=0x1FE9C4,bit=4},[8]={addr=0x1FE9C4,bit=5},
    [10]={addr=0x1FE9C5,bit=0},[11]={addr=0x1FE9C5,bit=1},
    [13]={addr=0x1FE9C5,bit=2},[14]={addr=0x1FE9C5,bit=3},
}

function make_text(bytes, len)
    local r={}
    for i=1,len do
        if i<=#bytes then r[i]=bytes[i]
        elseif i==#bytes+1 then r[i]=0x00
        else r[i]=0x20 end
    end
    return r
end
local TEXT_LENGTH=280
local TEXT_AP_ITEM=make_text({0x63,0x6F,0x6E,0x67,0x72,0x61,0x74,0x75,0x6C,0x61,0x74,0x69,0x6F,0x6E,0x73,0x20,0x6F,0x6E,0x20,0x66,0x69,0x6E,0x64,0x69,0x6E,0x67,0x20,0x6D,0x65,0x20,0x62,0x75,0x7A,0x7A,0x21,0x20,0x68,0x61,0x76,0x65,0x20,0x61,0x6E,0x20,0x5E,0x61,0x70,0x20,0x69,0x74,0x65,0x6D,0x5E,0x21},TEXT_LENGTH)
local TEXT_SORRY=make_text({0x73,0x6F,0x72,0x72,0x79,0x20,0x62,0x75,0x7A,0x7A,0x2C,0x20,0x74,0x68,0x61,0x74,0x20,0x77,0x61,0x73,0x20,0x61,0x6C,0x6C,0x20,0x69,0x20,0x68,0x61,0x64,0x21,0x20,0x20,0x20,0x20,0x20,0x66,0x69,0x6E,0x64,0x20,0x6D,0x65,0x20,0x69,0x6E,0x20,0x61,0x6E,0x6F,0x74,0x68,0x65,0x72,0x20,0x6C,0x65,0x76,0x65,0x6C,0x21},TEXT_LENGTH)
local TEXT_BUSY=make_text({0x62,0x75,0x7A,0x7A,0x20,0x63,0x61,0x6E,0x27,0x74,0x20,0x79,0x6F,0x75,0x20,0x73,0x65,0x65,0x20,0x69,0x27,0x6D,0x20,0x62,0x75,0x73,0x79,0x20,0x73,0x74,0x61,0x6E,0x64,0x69,0x6E,0x67,0x61,0x72,0x6F,0x75,0x6E,0x64,0x20,0x73,0x68,0x6F,0x75,0x74,0x69,0x6E,0x67,0x20,0x61,0x74,0x20,0x79,0x6F,0x75,0x21,0x20,0x67,0x6F,0x20,0x62,0x6F,0x74,0x68,0x65,0x72,0x20,0x20,0x20,0x5E,0x68,0x61,0x6D,0x6D,0x5E,0x20,0x6F,0x72,0x20,0x73,0x6F,0x6D,0x65,0x74,0x68,0x69,0x6E,0x67,0x2E,0x2E,0x2E},TEXT_LENGTH)
local TEXT_BKD=make_text({0x62,0x75,0x7A,0x7A,0x20,0x61,0x72,0x65,0x20,0x79,0x6F,0x75,0x20,0x5E,0x62,0x6B,0x27,0x64,0x5E,0x3F,0x20,0x69,0x73,0x20,0x74,0x68,0x61,0x74,0x20,0x77,0x68,0x79,0x20,0x79,0x6F,0x75,0x20,0x20,0x6B,0x65,0x65,0x70,0x20,0x74,0x61,0x6C,0x6B,0x69,0x6E,0x67,0x20,0x74,0x6F,0x20,0x6D,0x65,0x3F},TEXT_LENGTH)
local TEXT_DOTS=make_text({0x2E,0x2E,0x2E},TEXT_LENGTH)
local EVERY_TOKEN_SIG={0x68,0x65,0x79,0x21,0x20,0x79,0x6F,0x75,0x20,0x68}
local LEVEL_SIGNATURES = {
    [1]={{0x5E,0x62,0x6F,0x20,0x70,0x65,0x65,0x70,0x5E,0x20},{0x5E,0x72,0x2E,0x63,0x2E,0x20,0x63,0x61,0x72,0x5E},{0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x6D,0x6F},{0x74,0x68,0x65,0x20,0x5E,0x74,0x69,0x6E,0x20,0x72},{0x5E,0x68,0x61,0x6D,0x6D,0x5E,0x20,0x69,0x73,0x20}},
    [2]={{0x5E,0x73,0x61,0x72,0x67,0x65,0x5E,0x20,0x68,0x61},{0x5E,0x72,0x2E,0x63,0x2E,0x20,0x63,0x61,0x72,0x5E},{0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x69,0x6E},{0x74,0x68,0x65,0x20,0x5E,0x6B,0x69,0x74,0x65,0x20},{0x5E,0x68,0x61,0x6D,0x6D,0x5E,0x20,0x69,0x73,0x20}},
    [4]={{0x69,0x20,0x74,0x68,0x69,0x6E,0x6B,0x20,0x69,0x20},{0x74,0x68,0x65,0x20,0x5E,0x66,0x6F,0x72,0x65,0x6D},{0x5E,0x73,0x6C,0x69,0x6E,0x6B,0x79,0x5E,0x20,0x69},{0x74,0x68,0x65,0x72,0x65,0x20,0x69,0x73,0x20,0x61},{0x74,0x68,0x65,0x20,0x5E,0x6A,0x61,0x63,0x6B,0x68}},
    [5]={{0x74,0x68,0x65,0x72,0x65,0x20,0x69,0x73,0x20,0x61},{0x74,0x68,0x65,0x20,0x5E,0x63,0x6C,0x6F,0x77,0x6E},{0x69,0x20,0x73,0x61,0x77,0x20,0x5E,0x68,0x61,0x6D},{0x74,0x68,0x65,0x20,0x5E,0x6D,0x6F,0x74,0x68,0x65},{0x5E,0x73,0x6C,0x69,0x6E,0x6B,0x79,0x5E,0x20,0x68}},
    [7]={{0x74,0x68,0x65,0x20,0x5E,0x72,0x6F,0x6F,0x73,0x74},{0x74,0x68,0x65,0x72,0x65,0x20,0x69,0x73,0x20,0x61},{0x74,0x68,0x65,0x20,0x5E,0x64,0x69,0x6E,0x6F,0x73},{0x69,0x20,0x73,0x61,0x77,0x20,0x5E,0x68,0x61,0x6D},{0x74,0x68,0x65,0x20,0x5E,0x63,0x68,0x69,0x63,0x6B}},
    [8]={{0x74,0x68,0x65,0x72,0x65,0x20,0x69,0x73,0x20,0x61},{0x74,0x68,0x65,0x20,0x5E,0x62,0x75,0x7A,0x7A,0x20},{0x69,0x20,0x73,0x61,0x77,0x20,0x5E,0x68,0x61,0x6D},{0x74,0x68,0x65,0x20,0x5E,0x6D,0x6F,0x74,0x68,0x65},{0x74,0x68,0x65,0x72,0x65,0x20,0x69,0x73,0x20,0x61}},
    [10]={{0x5E,0x6D,0x6F,0x74,0x68,0x65,0x72,0x20,0x6D,0x6F},{0x5E,0x66,0x61,0x74,0x68,0x65,0x72,0x20,0x6D,0x6F},{0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x61,0x63},{0x74,0x68,0x65,0x20,0x5E,0x73,0x70,0x69,0x64,0x65},{0x5E,0x68,0x61,0x6D,0x6D,0x5E,0x20,0x69,0x73,0x20}},
    [11]={{0x5E,0x62,0x75,0x6C,0x6C,0x73,0x65,0x79,0x65,0x5E},{0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x67,0x65},{0x74,0x68,0x65,0x20,0x5E,0x67,0x75,0x6E,0x73,0x6C},{0x5E,0x68,0x61,0x6D,0x6D,0x5E,0x20,0x69,0x73,0x20},{0x5E,0x6A,0x65,0x73,0x73,0x65,0x5E,0x20,0x68,0x61}},
    [13]={{0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x67,0x65},{0x74,0x68,0x65,0x20,0x5E,0x70,0x72,0x6F,0x73,0x70},{0x5E,0x68,0x61,0x6D,0x6D,0x5E,0x20,0x69,0x73,0x20},{0x74,0x68,0x65,0x20,0x5E,0x6C,0x69,0x74,0x74,0x6C},{0x5E,0x72,0x6F,0x63,0x6B,0x79,0x20,0x67,0x69,0x6C}},
    [14]={{0x74,0x68,0x65,0x72,0x65,0x20,0x69,0x73,0x20,0x61},{0x74,0x68,0x65,0x20,0x5E,0x62,0x6C,0x61,0x63,0x6B},{0x69,0x20,0x74,0x68,0x69,0x6E,0x6B,0x20,0x69,0x20},{0x74,0x68,0x65,0x20,0x5E,0x61,0x69,0x72,0x70,0x6F},{0x5E,0x73,0x6C,0x69,0x6E,0x6B,0x79,0x5E,0x20,0x68}},
}
for lid,_ in pairs(LEVEL_SIGNATURES) do rex_state[lid]=0 end

-- ============================================================
-- HINT BLOCK SANITY
-- ============================================================
-- Hint blocks work exactly like Rex: when the player touches one, the game opens
-- a dialog (same buffer as Rex, A.REX_TEXT). We match the block's unique text
-- signature, send its check, and rewrite the dialog with our own text including a
-- running per-level found counter. They do NOT despawn — re-touching shows the
-- "already found" dialog. Signatures are 28 bytes (10 was not enough; two blocks
-- in a level can share a long prefix, e.g. Al's Penthouse Bathtub/Train Bed).
-- Current-level scoped shared bytes (1 byte each, like the despawn seeds):
--   HINT_MASK_ADDR : Lua -> client (u16). Bit i set = block i of the CURRENT
--                    level was touched this session. The client maps bits to the
--                    current level's hint locations and sends the checks, deduped
--                    against its checked_locations. u16 because Andy's House has 9
--                    blocks (bit 8 would be truncated by a byte). Kept in the safe
--                    Lua-managed 0x1FF9xx region (the only region the Lua zeroes on
--                    init/entry; an address above the feed buffer held game garbage
--                    on load and fired phantom checks).
-- No separate server "seed" feeds the published mask. The client dedups hint
-- sends against checked_locations, so re-touching an already-checked block can't
-- double-send. A read-only SEED (client -> Lua, published every tick from
-- checked_locations) is used ONLY for the dialog wording and the found counter so
-- they stay correct across resets. Because the seed never feeds the published
-- mask, a stale/garbage read of it can never cause a phantom check (worst case is
-- briefly-wrong dialog text, which the client's per-tick rewrite corrects).
HINT_MASK_ADDR = 0x1FE9C2
HINT_SEED_ADDR = 0x1FEA83
HINT_BLOCKS = {
    [1] = {
        {name="Andy's Room Bookshelf", sig={0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x73,0x65,0x65,0x20,0x74,0x68,0x65,0x20,0x5E,0x70,0x75,0x73,0x68,0x5E,0x20,0x69,0x63,0x6F,0x6E,0x20,0x79}},
        {name="Andy's Room Bed", sig={0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x70,0x72,0x65,0x73,0x73,0x20,0x74,0x68,0x65,0x20,0x6A,0x75,0x6D,0x70,0x20,0x62,0x75,0x74,0x74,0x6F,0x6E}},
        {name="Andy's Room Dresser Shelf", sig={0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x6A,0x75,0x6D,0x70,0x20,0x6F,0x6E,0x74,0x6F,0x20,0x7A,0x69,0x70,0x20,0x6C,0x69,0x6E,0x65,0x73,0x20}},
        {name="Andy's Room Crib", sig={0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x74,0x61,0x72,0x67,0x65,0x74,0x20,0x79,0x6F,0x75,0x72,0x20,0x6C,0x61,0x73,0x65,0x72,0x20,0x62,0x79}},
        {name="Top of Stairs", sig={0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x67,0x72,0x61,0x62,0x20,0x6F,0x6E,0x74,0x6F,0x20,0x70,0x6F,0x6C,0x65,0x73,0x2E,0x20,0x77,0x68,0x65}},
        {name="Attic", sig={0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x70,0x72,0x65,0x73,0x73,0x20,0x74,0x68,0x65,0x20,0x66,0x69,0x72,0x65,0x20,0x62,0x75,0x74,0x74,0x6F,0x6E}},
        {name="Bottom of Stairs", sig={0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x63,0x68,0x61,0x6E,0x67,0x65,0x20,0x63,0x61,0x6D,0x65,0x72,0x61,0x20,0x6D,0x6F,0x64,0x65,0x20,0x75}},
        {name="Top of Garage", sig={0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x6A,0x75,0x6D,0x70,0x20,0x61,0x74,0x20,0x61,0x20,0x68,0x6F,0x72,0x69,0x7A,0x6F,0x6E,0x74,0x61,0x6C,0x20}},
        {name="Living Room Recliner", sig={0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x66,0x6F,0x6F,0x74,0x20,0x5E,0x73,0x74,0x6F,0x6D,0x70,0x5E,0x20,0x77,0x68,0x65,0x72,0x65,0x20,0x79}},
    },
    [2] = {
        {name="Lawnmower Yard", sig={0x74,0x68,0x65,0x20,0x73,0x6F,0x6C,0x64,0x69,0x65,0x72,0x20,0x77,0x69,0x6C,0x6C,0x20,0x73,0x75,0x72,0x72,0x65,0x6E,0x64,0x65,0x72,0x20,0x69}},
    },
    [4] = {
        {name="Paint Can Room", sig={0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x63,0x61,0x6E,0x20,0x6D,0x69,0x78,0x20,0x74,0x68,0x65,0x20,0x74,0x68,0x65,0x20,0x70,0x61,0x69,0x6E,0x74}},
    },
    [7] = {
        {name="Hay Bale Ride", sig={0x74,0x68,0x65,0x20,0x5E,0x68,0x61,0x79,0x20,0x62,0x61,0x6C,0x65,0x20,0x72,0x69,0x64,0x65,0x5E,0x20,0x77,0x69,0x6C,0x6C,0x20,0x62,0x75,0x63}},
    },
    [10] = {
        {name="East Shortcut Fan", sig={0x74,0x68,0x65,0x20,0x73,0x77,0x69,0x74,0x63,0x68,0x20,0x61,0x74,0x20,0x74,0x68,0x65,0x20,0x74,0x6F,0x70,0x20,0x6F,0x66,0x20,0x74,0x68,0x65}},
        {name="West Shortcut Fan", sig={0x74,0x68,0x65,0x20,0x73,0x77,0x69,0x74,0x63,0x68,0x20,0x69,0x6E,0x20,0x74,0x68,0x65,0x20,0x63,0x6F,0x6E,0x74,0x72,0x6F,0x6C,0x20,0x72,0x6F}},
        {name="Control Room", sig={0x69,0x66,0x20,0x79,0x6F,0x75,0x20,0x6C,0x69,0x6E,0x65,0x20,0x75,0x70,0x20,0x74,0x68,0x65,0x20,0x5E,0x77,0x69,0x72,0x65,0x5E,0x20,0x79,0x6F}},
    },
    [11] = {
        {name="Bathtub", sig={0x5E,0x73,0x74,0x6F,0x6D,0x70,0x5E,0x20,0x74,0x68,0x65,0x20,0x62,0x75,0x74,0x74,0x6F,0x6E,0x73,0x20,0x74,0x6F,0x20,0x72,0x61,0x69,0x73,0x65}},
        {name="Train Bed", sig={0x5E,0x73,0x74,0x6F,0x6D,0x70,0x5E,0x20,0x74,0x68,0x65,0x20,0x62,0x75,0x74,0x74,0x6F,0x6E,0x73,0x20,0x74,0x6F,0x20,0x63,0x68,0x61,0x6E,0x67}},
    },
    [14] = {
        {name="Light Puzzle", sig={0x75,0x73,0x65,0x20,0x74,0x68,0x65,0x20,0x5E,0x62,0x75,0x74,0x74,0x6F,0x6E,0x73,0x5E,0x20,0x74,0x6F,0x20,0x63,0x68,0x61,0x6E,0x67,0x65,0x20}},
    },
}
-- In-session per-level found mask (bit i-1 = block i touched). Reset on init.
hint_lua_mask = {}
hint_triggered = false
was_hint_dialog_open = false

-- ============================================================
-- LEVEL LOCKING DATA
-- ============================================================
local LEVEL_NAME_DATA = {
    [7]={start=0x0E272C,original={0x61,0x6E,0x64,0x79,0x27,0x73,0x20,0x68,0x6F,0x75,0x73,0x65},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00}},
    [8]={start=0x0E273C,original={0x61,0x6E,0x64,0x79,0x27,0x73,0x20,0x6E,0x65,0x69,0x67,0x68,0x62,0x6F,0x72,0x68,0x6F,0x6F,0x64},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [9]={start=0x0E2750,original={0x62,0x6F,0x6D,0x62,0x73,0x20,0x61,0x77,0x61,0x79},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00}},
    [10]={start=0x0E275C,original={0x63,0x6F,0x6E,0x73,0x74,0x72,0x75,0x63,0x74,0x69,0x6F,0x6E,0x20,0x79,0x61,0x72,0x64},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [11]={start=0x0E2770,original={0x61,0x6C,0x6C,0x65,0x79,0x73,0x20,0x61,0x6E,0x64,0x20,0x67,0x75,0x6C,0x6C,0x69,0x65,0x73},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [12]={start=0x0E2784,original={0x73,0x6C,0x69,0x6D,0x65,0x20,0x74,0x69,0x6D,0x65},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00}},
    [13]={start=0x0E2790,original={0x61,0x6C,0x27,0x73,0x20,0x74,0x6F,0x79,0x20,0x62,0x61,0x72,0x6E},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [14]={start=0x0E27A0,original={0x61,0x6C,0x27,0x73,0x20,0x73,0x70,0x61,0x63,0x65,0x20,0x6C,0x61,0x6E,0x64},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [15]={start=0x0E27B0,original={0x74,0x6F,0x79,0x20,0x62,0x61,0x72,0x6E,0x20,0x65,0x6E,0x63,0x6F,0x75,0x6E,0x74,0x65,0x72},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [16]={start=0x0E27C4,original={0x65,0x6C,0x65,0x76,0x61,0x74,0x6F,0x72,0x20,0x68,0x6F,0x70},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00}},
    [17]={start=0x0E27D4,original={0x61,0x6C,0x27,0x73,0x20,0x70,0x65,0x6E,0x74,0x68,0x6F,0x75,0x73,0x65},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [18]={start=0x0E27E4,original={0x74,0x68,0x65,0x20,0x65,0x76,0x69,0x6C,0x20,0x65,0x6D,0x70,0x65,0x72,0x6F,0x72,0x20,0x7A,0x75,0x72,0x67},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [19]={start=0x0E27FC,original={0x61,0x69,0x72,0x70,0x6F,0x72,0x74,0x20,0x69,0x6E,0x66,0x69,0x6C,0x74,0x72,0x61,0x74,0x69,0x6F,0x6E},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [20]={start=0x0E2814,original={0x74,0x61,0x72,0x6D,0x61,0x63,0x20,0x74,0x72,0x6F,0x75,0x62,0x6C,0x65},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
    [21]={start=0x0E2824,original={0x66,0x69,0x6E,0x61,0x6C,0x20,0x73,0x68,0x6F,0x77,0x64,0x6F,0x77,0x6E,0x00,0x00},locked={0x6C,0x6F,0x63,0x6B,0x45,0x64,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00}},
}
local TEXT_YOU_NEED_TOKENS={[0x0E2834]=0x79,[0x0E2835]=0x6F,[0x0E2836]=0x75,[0x0E2837]=0x20,[0x0E2838]=0x6E,[0x0E2839]=0x65,[0x0E283A]=0x65,[0x0E283B]=0x64,[0x0E283C]=0x20,[0x0E283D]=0x6D,[0x0E283E]=0x6F,[0x0E283F]=0x72,[0x0E2840]=0x65,[0x0E2841]=0x20,[0x0E2842]=0x74,[0x0E2843]=0x6F,[0x0E2844]=0x6B,[0x0E2845]=0x65,[0x0E2846]=0x6E,[0x0E2847]=0x73,[0x0E2848]=0x00,[0x0E2849]=0x00,[0x0E284A]=0x00}
local TEXT_MISSING_UNLOCK={[0x0E2834]=0x6D,[0x0E2835]=0x69,[0x0E2836]=0x73,[0x0E2837]=0x73,[0x0E2838]=0x69,[0x0E2839]=0x6E,[0x0E283A]=0x67,[0x0E283B]=0x20,[0x0E283C]=0x6C,[0x0E283D]=0x65,[0x0E283E]=0x76,[0x0E283F]=0x65,[0x0E2840]=0x6C,[0x0E2841]=0x20,[0x0E2842]=0x75,[0x0E2843]=0x6E,[0x0E2844]=0x6C,[0x0E2845]=0x6F,[0x0E2846]=0x63,[0x0E2847]=0x6B,[0x0E2848]=0x00,[0x0E2849]=0x00,[0x0E284A]=0x00}
local TEXT_MISSING_GOAL={[0x0E2834]=0x6D,[0x0E2835]=0x69,[0x0E2836]=0x73,[0x0E2837]=0x73,[0x0E2838]=0x69,[0x0E2839]=0x6E,[0x0E283A]=0x67,[0x0E283B]=0x20,[0x0E283C]=0x67,[0x0E283D]=0x6F,[0x0E283E]=0x61,[0x0E283F]=0x6C,[0x0E2840]=0x20,[0x0E2841]=0x63,[0x0E2842]=0x6F,[0x0E2843]=0x6E,[0x0E2844]=0x64,[0x0E2845]=0x69,[0x0E2846]=0x74,[0x0E2847]=0x69,[0x0E2848]=0x6F,[0x0E2849]=0x6E,[0x0E284A]=0x73}

-- Linear mode area definitions
local AREA_LEVELS = {
    [0]={regular={7,8},boss={9},locked={10,11,12,13,14,15,16,17,18,19,20,21}},
    [1]={regular={7,8,10,11},boss={12},special={9},locked={13,14,15,16,17,18,19,20,21}},
    [2]={regular={7,8,10,11,13,14},boss={9,12,15},keep_zero={15},locked={16,17,18,19,20,21}},
    [3]={regular={7,8,10,11,13,14,16,17},boss={9,12,15,18},keep_zero={18},locked={19,20,21}},
    [4]={regular={7,8,10,11,13,14,16,17,19,20},boss={9,12,15,18},locked={}},
}
local AREA_UNLOCKED = {
    [0]={7,8},[1]={7,8,10,11},[2]={7,8,10,11,13,14},
    [3]={7,8,10,11,13,14,16,17},[4]={7,8,10,11,13,14,16,17,19,20},
}
local BOSS_GATE = {[9]=1,[12]=2,[15]=3,[18]=4,[21]=5}
local BOSS_HOVER_GATE = {[9]=SHARED_GATE_1,[12]=SHARED_GATE_2,[15]=SHARED_GATE_3,[18]=SHARED_GATE_4}
local BIT_TO_NAME = {[1]="Hamm's 50 Coins Token",[2]="Missing Toys Token",[4]="Race Token",[8]="Hidden Token",[16]="Boss Token"}

-- ============================================================
-- HELPER FUNCTIONS
-- ============================================================

function write_gadget(gadget)
    for _,c in ipairs(gadget.containers) do mainmemory.write_u8(c.addr,c.uncollected) end
    for _,h in ipairs(gadget.hitboxes)   do mainmemory.write_u8(h.addr,h.uncollected) end
    for _,s in ipairs(gadget.sizes)      do mainmemory.write_u8(s.addr,16) end
    for _,u in ipairs(gadget.usability)  do mainmemory.write_u8(u,0) end
end

-- The level has built this gadget's pickup: one of its hitboxes reads its
-- "present" value (3.2.0, see update_potato).
function gadget_present(gadget)
    for _,h in ipairs(gadget.hitboxes) do
        if mainmemory.read_u8(h.addr)==h.uncollected then return true end
    end
    return false
end

function unlock_gadget(gadget)
    for _,c in ipairs(gadget.containers) do mainmemory.write_u8(c.addr,c.collected or 0) end
    for _,h in ipairs(gadget.hitboxes)   do mainmemory.write_u8(h.addr,0) end
    for _,s in ipairs(gadget.sizes)      do mainmemory.write_u8(s.addr,s.collected) end
    for _,u in ipairs(gadget.usability)  do mainmemory.write_u8(u,159) end
end

-- Re-assert ONLY the usability byte(s) to 159. The game resets gadget usability
-- to locked when a level loads, and our ownership-change cache wouldn't re-write
-- it (it already thinks the gadget is owned), so an owned gadget could show up
-- but be unusable. Writing usability every frame is safe — it was the container
-- and hitbox writes that corrupted Hamm's room, NOT these usability addresses.
function assert_gadget_usable(gadget)
    for _,u in ipairs(gadget.usability) do mainmemory.write_u8(u,159) end
end

-- Inverse of assert_gadget_usable: force a gadget you do NOT own to stay locked.
-- Re-asserting the usability byte(s) to 0 EVERY frame stops the game from
-- re-enabling a gadget after our one-time entry lock -- e.g. Al's Toy Barn's
-- native Potato-Head gadget (Rocket Boots) being re-opened by the Potato flow
-- once you've received that level's Missing part item. Usability-only writes are
-- safe every frame (it was the container/hitbox writes that corrupted Hamm's
-- room, never these).
function assert_gadget_unusable(gadget)
    for _,u in ipairs(gadget.usability) do mainmemory.write_u8(u,0) end
end

function restore_part(level)
    local part=PARTS[level]; if not part then return end
    for _,h in ipairs(part.hitbox)   do mainmemory.write_u8(h.addr,h.uncollected) end
    for _,o in ipairs(part.objects)  do mainmemory.write_u8(o.addr,o.uncollected) end
end

-- Keep an ALREADY-COLLECTED part hidden. restore_part writes the "present in
-- world" (uncollected) values which RE-SPAWNS the pickup; to hide a collected
-- part we write the collected/gone state the game uses when you pick it up
-- (hitbox byte 0).
-- 3.2.0: the model bytes too. Giving Potato Head his part in the same visit
-- makes the game set the gadget-unlock bit, update_potato clears it again, and
-- the game re-spawns the pickup: with only the hitbox at 0 that left a "ghost"
-- piece you could see but not collect. Gone is 0 for the model bytes as well
-- (RAM dumps of Andy's House and Construction Yard after the piece is gone).
-- Only a byte still holding its uncollected value is touched, since these
-- addresses hold other data when the piece isn't spawned.
function hide_part(level)
    local part=PARTS[level]; if not part then return end
    for _,h in ipairs(part.hitbox) do mainmemory.write_u8(h.addr,0) end
    for _,o in ipairs(part.objects) do
        if mainmemory.read_u8(o.addr)==o.uncollected then mainmemory.write_u8(o.addr,0) end
    end
end

function is_part_collected(level)
    local part=PARTS[level]; if not part then return false end
    for _,h in ipairs(part.hitbox) do if mainmemory.read_u8(h.addr)==0 then return true end end
    return false
end

function update_model(level)
    local addrs=MODEL_ADDRS[level]; if not addrs then return end
    for _,e in ipairs(addrs) do mainmemory.write_u8(e.addr,e.val) end
end

-- 3.3.0: the "all 5 missing toys" jingle. It isn't one of the 218 sound ids:
-- the HUD (0x80075A6C) queues multi-sound -5 when the toy count 0x0A11F8 reads
-- 5 and its own copy from last frame (gp+0x454 = 0x0A112C) doesn't. The count
-- is the toys AP has sent (write_toys), so picking up the 5th toy LOCATION with
-- 4 received made it 5 for a frame and played the jingle for a check. Holding
-- the HUD's copy at 5 while fewer than 5 have been received silences that; when
-- the 5th really arrives in the level, its copy is set to 4 once so the jingle
-- plays for it.
TOY_HUD_LAST = 0x0A112C
toy_jingle_rc = {}            -- level -> received count last frame (this visit)
function toy_jingle(level, rc)
    local prev = toy_jingle_rc[level]
    if rc < 5 or prev == nil then          -- (nor on entering a level you already have all 5 of)
        if mainmemory.read_s32_le(TOY_HUD_LAST) ~= 5 then mainmemory.write_s32_le(TOY_HUD_LAST, 5) end
    elseif prev < 5 then
        mainmemory.write_s32_le(TOY_HUD_LAST, 4)      -- the real 5th: let it play
    end
    toy_jingle_rc[level] = rc
end

function write_toys(level)
    local toys=TOYS[level]; if not toys then return end
    local count=toy_received_counts[level] or 0
    local mask=toy_collected_masks[level] or 0
    mainmemory.write_u8(A.TOY_UI,count)
    -- Only re-hide toys we've ALREADY collected (write 0). Do NOT write
    -- 'uncollected' to toys we haven't collected — doing so every frame forced
    -- them to respawn and clobbered the game's own "picked up" write (addr==0)
    -- before our collection detection could see it, so no check ever fired.
    for i,toy in ipairs(toys) do
        local bit=2^(i-1)
        if (mask & bit)~=0 then mainmemory.write_u8(toy.addr,0) end
    end
end

function read_dialog_bytes(n)
    local b={}
    for i=0,n-1 do b[i+1]=mainmemory.read_u8(A.DIALOG+i) end
    return b
end

function match_sig(bytes,sig)
    for i,v in ipairs(sig) do if v~=0x00 and bytes[i]~=v then return false end end
    return true
end

-- Case-insensitive variant, for signatures taken from a transcription rather
-- than from the ROM. Only the missing-toy offers use it: their text was typed
-- out by hand, and losing a replacement to one capital letter would be a silly
-- way to fail.
function match_sig_ci(bytes,sig)
    for i,v in ipairs(sig) do
        if v~=0x00 then
            local a,b = bytes[i] or 0, v
            if a>=0x41 and a<=0x5A then a=a+0x20 end
            if b>=0x41 and b<=0x5A then b=b+0x20 end
            if a~=b then return false end
        end
    end
    return true
end

function write_dialog(text)
    for i=1,#text do mainmemory.write_u8(A.DIALOG+i-1,string.byte(text,i)) end
    mainmemory.write_u8(A.DIALOG+#text,0x00)
end

function is_rex_checked(level_id)
    local e=REX_LEVEL_TO_BIT[level_id]; if not e then return false end
    -- Check our own Lua-side mask OR a confirmed bit the client wrote. We do NOT
    -- trust raw garbage bits: the client only ever writes server-confirmed rex
    -- bits, and our mask holds in-session talks.
    local m = (e.addr==SHARED_REX_LOW) and rex_lua_mask.lo or rex_lua_mask.hi
    return (m & (1<<e.bit))~=0
end

function set_rex_checked(level_id)
    local e=REX_LEVEL_TO_BIT[level_id]; if not e then return end
    if e.addr==SHARED_REX_LOW then
        rex_lua_mask.lo = rex_lua_mask.lo | (1<<e.bit)
    else
        rex_lua_mask.hi = rex_lua_mask.hi | (1<<e.bit)
    end
    mainmemory.write_u8(e.addr, mainmemory.read_u8(e.addr)|(1<<e.bit))
end

function read_rex_bytes()
    local b={}
    for i=0,9 do b[i+1]=mainmemory.read_u8(A.REX_TEXT+i) end
    return b
end

function write_rex_text(t)
    for i,v in ipairs(t) do mainmemory.write_u8(A.REX_TEXT+i-1,v) end
end

function is_rex_talking(level,bytes)
    local function ms(b,s) for i,v in ipairs(s) do if b[i]~=v then return false end end return true end
    if ms(bytes,EVERY_TOKEN_SIG) then return true end
    local sigs=LEVEL_SIGNATURES[level]; if not sigs then return false end
    for _,sig in ipairs(sigs) do if ms(bytes,sig) then return true end end
    return false
end

function get_rex_replacement(level_id)
    if not is_rex_checked(level_id) then return TEXT_AP_ITEM end
    local s=rex_state[level_id] or 1
    if s<=1 then return TEXT_SORRY      -- first collected line (0 normalises here too)
    elseif s==2 then return TEXT_BUSY
    elseif s==3 then return TEXT_BKD
    else return TEXT_DOTS end
end

-- The name field that begins immediately after each linear boss-gate slot. A
-- gate label like "10/14 tokens" is 12 characters and those slots are exactly 12
-- bytes, so its terminator has to live in the FOLLOWING field's first byte.
-- That byte is not spare -- write_all_level_names() repaints every hover through
-- pairs(), so the neighbour would put its own text straight back and the game
-- would render both fields as one string again ("10/14 TOKENSLOCKED").
-- Both sides therefore have to agree on that byte: the gate writes the
-- terminator, and the neighbour paints nothing but a terminator. Then the result
-- is the same whichever order pairs() happens to visit them in.
-- Safe because in LINEAR the level behind a closed gate is closed too, so its
-- name is never on screen; it repaints normally the moment the gate opens.
GATE_BEFORE = {[10]=9, [13]=12}
function gate_label_fills_slot(h)
    if get_game_mode()~=1 then return false end
    if not LINEAR_GATE_NUM[h] then return false end
    if is_level_unlocked(h) then return false end
    local cap=LABEL_CAP[h]; if not cap then return false end
    local s=boss_gate_label(h)
    return s ~= nil and #s >= cap
end

function write_level_name(hover_id,use_locked)
    local d=LEVEL_NAME_DATA[hover_id]; if not d then return end
    -- 4.0.0: with the card status on screen (TS2Q) every card keeps its real
    -- name; "locked", the gate counts and the goal shorthand are all said
    -- under the token icons instead. The clearing below still wipes any label
    -- an earlier frame (or an older ts2.lua in a savestate) left behind.
    if TS2Q and TS2Q.cards_on() then
        use_locked=false
    else
    local prev=GATE_BEFORE[hover_id]
    if prev and gate_label_fills_slot(prev) then
        mainmemory.write_u8(d.start, 0x00)   -- yield our first byte to its terminator
        return
    end
    -- OPEN mode: the final-showdown (hover 21) name shows the goal-condition
    -- shorthand whenever the GOAL is unmet, independent of whether the level is
    -- enterable. In open mode 21 can be unlocked (a received Final Showdown Unlock
    -- item, or a satisfied level-condition) while tokens/bosses are still
    -- outstanding -- gating this on use_locked left the name unchanged in that case.
    -- goal_label_text() returns nil once the goal is fully met, so we then fall
    -- through to the normal name.
    --
    -- The goal shorthand can be long enough to spill out of the 16-byte name field
    -- (0x0E2824) into the SHARED flash-message buffer (0x0E2834). So while a flash is
    -- playing we do NOT paint the shorthand -- we fall through to the short "locked"
    -- name, leaving the message buffer to the popup. start_lock_flash repaints to
    -- "locked"; the flash-end repaint restores the shorthand.
    if hover_id==21 and get_game_mode()==0 and not lock_flash then
        local g=goal_label_text()
        if g then write_label(hover_id, g); return end
    end
    -- 3.4.0 Souls: an open Final Showdown whose fight still waits for souls
    -- says how many are missing (the level can be entered; nothing starts).
    if hover_id==21 and not use_locked and not lock_flash and TS2S then
        local n=TS2S.tfs_missing()
        if n>0 then write_label(hover_id, "missing "..n..(n==1 and " soul" or " souls")); return end
    end
    if use_locked then
        -- Linear boss gates show "have/need tokens".
        if get_game_mode()==1 and LINEAR_GATE_NUM[hover_id] then
            write_label(hover_id, boss_gate_label(hover_id)); return
        end
    end
    end -- not TS2Q.cards_on()
    local bytes=use_locked and d.locked or d.original
    -- Restore the real name, clearing the FULL label width so a previously shown
    -- "##/## tokens" / goal label leaves no stale tail (e.g. "Slime Time" picking up
    -- the trailing 's' from "tokens" -> "Slime Times"). For the boss/goal gates the
    -- prior label may be longer than the name, so we zero-pad up to that label's cap.
    -- Hover 21 is capped at its 16-byte name field so we never wipe the abutting
    -- flash-message buffer (0x0E2834).
    local clearw = #bytes
    if hover_id==21 then
        clearw = 16
    elseif LINEAR_GATE_NUM[hover_id] then
        clearw = math.max(#bytes, LABEL_CAP[hover_id] or #bytes)
    end
    for i=1,clearw do mainmemory.write_u8(d.start+i-1, bytes[i] or 0x00) end
end

function write_all_level_names()
    for hover_id,_ in pairs(LEVEL_NAME_DATA) do
        write_level_name(hover_id, not is_level_unlocked(hover_id))
    end
end

function write_lock_text(t)
    for addr,val in pairs(t) do mainmemory.write_u8(addr,val) end
end

function get_lock_msg_type(hover_id)
    if get_game_mode()==1 and LINEAR_GATE_NUM[hover_id] then return "tokens" end
    if hover_id==21 then return "goal" end
    return "unlock"
end

function get_active_lock_text(msg_type)
    if msg_type=="goal" then return TEXT_MISSING_GOAL
    elseif msg_type=="tokens" then return TEXT_YOU_NEED_TOKENS
    else return TEXT_MISSING_UNLOCK end
end

-- ============================================================
-- #12  DYNAMIC LOCKED-GATE / MISSING-GOAL MESSAGES
-- ============================================================
-- The locked-gate popup renders the 23-byte buffer at LOCK_BUF. We no longer write
-- 200 once and let the game animate; instead we write 193 (LOCK_MSG_SHOW) every
-- frame the text should be visible and 0 every frame it should be blank, driving
-- the flash ourselves. Numbers (token/boss counts) are built live, so these are
-- functions writing ASCII, not the old fixed byte tables.
LOCK_BUF, LOCK_BUF_LEN = 0x0E2834, 23
LOCK_MSG_SHOW = 193

-- Goal breakdown published by the Python client (it owns goal_conditions + boss
-- tracking). Bitmask: b0 = tokens unmet, b1 = bosses unmet, b2 = level-unlock unmet.
-- Goal breakdown published by the Python client (it owns goal_conditions + boss
-- tracking). Bitmask: b0 = tokens unmet, b1 = bosses unmet, b2 = level-unlock unmet,
-- b3 = Star Command Missions unmet (3.0.0).
-- These live in the SAFE low-shared region (with the game-mode mirror). They were
-- at 0x1FFFF3-F6, past the validated shared map (ends 0x1FFFF2) in the top-of-RAM
-- the game corrupts -- so they read 0 in-game and the goal label/popup fell back to
-- "locked" / "missing goal conditions".
GOAL_FLAGS_ADDR    = 0x1FE96C
GOAL_BOSS_DEF_ADDR = 0x1FE96D   -- bosses defeated
GOAL_BOSS_REQ_ADDR = 0x1FE96E   -- bosses required
GOAL_TOK_REQ_ADDR  = 0x1FE96F   -- tokens required for the goal

-- hover_id -> linear boss-gate number (1..5). 21 = linear final showdown (gate 5),
-- which in LINEAR mode is a plain token gate; in OPEN mode 21 is the goal gate.
LINEAR_GATE_NUM = {[9]=1,[12]=2,[15]=3,[18]=4,[21]=5}

-- Max bytes we may write into each special label (string + a null terminator). 21
-- sits just before the message buffer (0x0E2834); the goal shorthand may use the
-- full 21 chars and spill into that buffer, so we allow 22 (21 + a terminating 0)
-- on hover. While a flash plays, write_level_name paints the short "locked" name
-- instead, so the popup owns the buffer; the flash-end repaint restores the label.
LABEL_CAP = {[9]=12,[12]=12,[15]=20,[18]=24,[21]=22}

function lock_char_byte(ch)
    local b = string.byte(ch)
    if b >= 65 and b <= 90 then b = b + 32 end   -- A-Z -> a-z (UI font is lowercase)
    return b
end

-- Write ASCII s into `len` bytes at addr, zero-padding the remainder (clears any
-- longer text previously there). Truncates s to len.
function write_ascii(addr, s, len)
    s = string.sub(s, 1, len)
    for i = 0, len - 1 do
        local b = (i < #s) and lock_char_byte(string.sub(s, i+1, i+1)) or 0x00
        mainmemory.write_u8(addr + i, b)
    end
end
function write_lock_string(s) write_ascii(LOCK_BUF, s, LOCK_BUF_LEN) end
function write_label(hover_id, s)
    local d = LEVEL_NAME_DATA[hover_id]; if not d then return end
    local cap = LABEL_CAP[hover_id] or #d.original
    -- Clear one byte PAST the text (#s + 1) so the game's null-terminated name render
    -- stops at our string. Without this a label as long as (or longer than) the
    -- original name left no terminator and the render ran on into stale/adjacent
    -- buffer bytes -- e.g. the goal shorthand showing a garbage tail.
    local clr = math.max(#s + 1, #d.original); if clr > cap then clr = cap end
    write_ascii(d.start, s, clr)
    -- ...except when the text EXACTLY fills the cap, because every LABEL_CAP equals
    -- its slot size, so the clamp above eats the terminator and the render runs
    -- straight into the NEXT level's name field. That is the linear boss gate:
    -- "10/14 tokens" is 12 characters and hovers 9 and 12 have 12-byte slots, which
    -- rendered as "10/14 TOKENSLOCKED". Terminate one byte past the text.
    -- That byte belongs to the following name field (0x0E275C Construction Yard,
    -- 0x0E2790 Al's Toy Barn), which is safe HERE and only here: this label only
    -- shows while that gate is closed, and in linear the level behind it is closed
    -- too, so its name is never on screen. Both are repainted when the gate opens.
    if #s >= clr then mainmemory.write_u8(d.start + #s, 0x00) end
end

-- Star Command Missions (3.0.0): true while the seed has missions and the
-- client says the stars are not all in. Gates the LINEAR Final Showdown; in
-- OPEN mode the client already folds missions into the goal flag it publishes.
function missions_blocked()
    local v = mainmemory.read_u8(MISSIONS_ADDR)
    if (v & 0xF0) ~= 0xD0 then return false end
    return (v & 0x01) ~= 0 and (v & 0x02) == 0
end
function missions_needed() return mainmemory.read_u8(MISSIONS_NEED_ADDR) end

-- ── CHALLENGE (3.1.0) ────────────────────────────────────────────────────
-- Globals only: the main chunk is at Lua's 200-local limit.
BATTERY_CAPS       = { 3, 6, 9, 12, 14 }
BATTERY_CAPS_EXTRA = { 3, 6, 9, 12, 14, 17, 20 }
function challenge_flag(bit)
    local v = mainmemory.read_u8(CHALLENGE_ADDR)
    if (v & 0xE0) ~= 0xA0 then return false end
    return (v & (1 << bit)) ~= 0
end
-- Buzz's current health cap, or nil when Progressive Battery Capacity is off.
-- Item count 0 is the first cap (3); counts past the last cap stay on it.
function battery_cap()
    if not challenge_flag(0) then return nil end
    local caps = challenge_flag(1) and BATTERY_CAPS_EXTRA or BATTERY_CAPS
    local n = mainmemory.read_u8(BATTERY_CAP_COUNT_ADDR)
    return caps[math.min(n + 1, #caps)]
end
-- Rechargeable: the item AFTER the last cap makes Buzz invincible.
function battery_invincible()
    if not (challenge_flag(0) and challenge_flag(2)) then return false end
    local caps = challenge_flag(1) and BATTERY_CAPS_EXTRA or BATTERY_CAPS
    return mainmemory.read_u8(BATTERY_CAP_COUNT_ADDR) >= #caps
end
-- "Full health": the cap when there is one, the game's 14 otherwise. Used by
-- Start Every Level With Full Health, the Extra Battery filler, the Never Game
-- Over rescue and respawns.
function full_hp() return battery_cap() or 14 end

-- 3.3.1: Buzz's health (0x0B221E) is a SIGNED 16-bit number, so it is read and
-- written as one. Everything here used to use its low byte only.
function hp_read() return mainmemory.read_s16_le(A.BUZZ_HP) end
function hp_write(v) mainmemory.write_s16_le(A.BUZZ_HP, v) end

-- 3.3.1: the "dead Buzz" fix. When Buzz dies his health goes to -1 and the
-- respawn puts it back. Quitting from the pause menu DURING the death skips the
-- respawn, so -1 was carried into every later level (health carries between
-- levels), and while it is below zero the game skips Buzz's collision routine
-- (0x8006B2BC): no talking to anyone, no enemies, no pickups, quitting costs a
-- life, and the HUD shows a huge number. Only an emulator reset cleared it.
-- The low-byte writes made it stick even harder: writing 3 into -1 gave -253.
-- So: in a level, with no death going on, health that stays below 0 (or above
-- 255) for half a second is put back to full.
hp_bad_frames = 0
function hp_repair(level)
    if level < 1 or level > 15 or not buzz_moved or DEATH_PHASE ~= 0
       or mainmemory.read_s16_le(0x0A136E) ~= 0 then hp_bad_frames = 0; return end
    local hp = hp_read()
    if hp >= 0 and hp <= 255 then hp_bad_frames = 0; return end
    hp_bad_frames = hp_bad_frames + 1
    if hp_bad_frames < 30 then return end
    hp_bad_frames = 0
    hp_write(full_hp())
    mainmemory.write_u8(A.HEALTH_UI, 88)
    ts2_debug(string.format("Buzz's health was %d with no death going on (quit during a death?): put back to %d in level %d",
        hp, full_hp(), level))
end

ch_prev_anim   = 0      -- last frame's 0x0A136E (2 = death animation)
ch_dead        = false  -- Buzz died in this level and hasn't been booted yet
ch_dead_link   = false  -- ...and that death came from a received death link
ch_boot_wait   = 0      -- frames left before booting after the respawn
ch_last_hp     = 0
ch_level       = -1
dl_kill_applied = false -- set where a received death link kills Buzz
ch_cap_count   = -1     -- Progressive Battery Capacity count last frame
ch_gen         = -1     -- connection generation that count belongs to
ch_gen_quiet   = 0      -- frames after a (re)connect when increases are ignored

function challenge_reset()
    ch_prev_anim, ch_dead, ch_dead_link, ch_boot_wait, ch_last_hp = 0, false, false, 0, 0
    ch_hud, ch_lhud, ch_hud_rose, ch_lives_rose = 255, 255, false, false
    dl_kill_applied = false
end

-- A Progressive Battery Capacity found while in a level fills Buzz up to the
-- new cap straight away. Runs on every frame, in or out of a level, so an item
-- that arrived on the map doesn't count as "new" on the next level entry. The
-- count the client writes right after a (re)connect is not a pickup, so
-- increases are ignored for two seconds after the connection changes.
function battery_cap_pickup(level)
    local n = mainmemory.read_u8(BATTERY_CAP_COUNT_ADDR)
    local gen = mainmemory.read_u8(SHARED_CONN_GEN)
    if gen ~= ch_gen then ch_gen = gen; ch_gen_quiet = 120 end
    if ch_gen_quiet > 0 then ch_gen_quiet = ch_gen_quiet - 1; ch_cap_count = n; return end
    local grew = ch_cap_count >= 0 and n > ch_cap_count
    ch_cap_count = n
    if not grew or level < 1 or level > 15 then return end
    local cap = battery_cap()
    if not cap or DEATH_PHASE ~= 0 or mainmemory.read_u8(0x0A136E) == 2 then return end
    local hp = hp_read()
    if hp > 0 and hp < cap then
        hp_write(cap)
        mainmemory.write_u8(A.HEALTH_UI, 88)
    end
end

function challenge_tick(level)
    if level ~= ch_level then ch_level = level; challenge_reset() end
    if level < 1 or level > 15 then return end
    local anim  = mainmemory.read_u8(0x0A136E)
    local hp    = hp_read()
    local cap   = battery_cap()
    local dying = DEATH_PHASE ~= 0 or anim == 2 or hp <= 0 or hp == 255

    -- A death starts: remember it, and whether a received death link did it.
    if anim == 2 and ch_prev_anim ~= 2 then
        ch_dead = true
        ch_dead_link = dl_kill_applied
        dl_kill_applied = false
    end
    -- Respawn: back to full (the cap), and arm the Lives Carry More Weight boot.
    if ch_prev_anim == 2 and anim == 0 then
        if cap then hp_write(cap); hp = cap; dying = false end
        if ch_dead and challenge_flag(3) and not (ch_dead_link and challenge_flag(4)) then
            ch_boot_wait = 30
        end
        ch_dead, ch_dead_link = false, false
    end
    ch_prev_anim = anim

    -- Lives Carry More Weight: send Buzz to the Level Select half a second
    -- after he respawns. 3.2.0: in a normal level he leaves the way a token
    -- sends him off (zoom in, "To infinity and beyond", fly out). Boss levels
    -- keep the old exit: forcing that one there counts as winning the fight.
    -- Result 5 is the same exit the Never Game Over rescue uses.
    if ch_boot_wait > 0 then
        ch_boot_wait = ch_boot_wait - 1
        if ch_boot_wait == 0 and anim == 0 then
            if not (TS2X and TS2X.zoom_exit(level)) then
                mainmemory.write_u8(0x0A135E, 1)
                mainmemory.write_u8(0x0A136E, 5)
            end
        end
    end

    -- The health and lives counters jumping up this frame (see the pickup
    -- rule below). Read every frame so "rose" is about this frame only.
    local hud, lhud = mainmemory.read_u8(A.HEALTH_UI), mainmemory.read_u8(A.LIVES_UI)
    ch_hud_rose = hud > (ch_hud or 0) + 16
    ch_lives_rose = lhud > (ch_lhud or 0) + 16
    ch_hud, ch_lhud = hud, lhud
    if cap and not dying then
        local dl_incoming = is_death_link() and mainmemory.read_u8(SHARED_DEATH_LINK) > 0
        if hp > cap then
            hp_write(cap); hp = cap
        elseif cap > 14 and hp == 14 and ch_last_hp >= 10
               and mainmemory.read_u8(A.BUZZ_IFRAME) == 0 then
            -- The game's battery pickup gives 4 but never past its own 14. With
            -- a higher cap (Extra Battery Capacity) that has to be finished here
            -- (3.2.0: it used to only put back what he had):
            --   10-13 -> the game says 14: a pickup, make it last + 4.
            --   15+   -> the game says 14: a pickup clamped him down, make it
            --            last + 4 if the health counter just popped up (the
            --            game showing the pickup), else put back what he had.
            --   14    -> nothing changes, so only the health counter popping
            --            up (and not the lives one, which R1 shows too) says so.
            local hud_up = ch_hud_rose and not ch_lives_rose
            local want = hp
            if ch_last_hp < 14 then want = ch_last_hp + 4
            elseif ch_last_hp > 14 then want = hud_up and ch_last_hp + 4 or ch_last_hp
            elseif hud_up then want = 18 end
            want = math.min(want, cap)
            if want ~= hp then hp = want; hp_write(hp) end
        end
        -- Rechargeable: any damage is put straight back. Never against a
        -- death link (DEATH_PHASE / queued link are checked above and here).
        if battery_invincible() and hp < cap and not dl_incoming then
            hp_write(cap); hp = cap
        end
    end
    ch_last_hp = dying and 0 or hp
end
-- Popup line for missing stars. The popup buffer is LOCK_BUF_LEN (23)
-- characters, so a two-digit count drops the word "mission".
function missions_msg()
    local n = missions_needed()
    local t = "missing " .. n .. " mission star" .. (n == 1 and "" or "s")
    if #t > 23 then t = "missing " .. n .. " stars" end
    return t
end

-- "have/need tokens" for a linear boss gate (live token count vs that gate).
-- The linear Final Showdown (gate 5) says what the stars still need once the
-- tokens are in.
function boss_gate_label(hover_id)
    local gn = LINEAR_GATE_NUM[hover_id]; if not gn then return nil end
    if gn == 5 and get_ap_tokens() >= get_gate(5) and missions_blocked() then
        local n = missions_needed()
        return "need " .. n .. " mission star" .. (n == 1 and "" or "s")
    end
    return get_ap_tokens() .. "/" .. get_gate(gn) .. " tokens"
end

-- Goal-condition shorthand for the goal level's label (hover 21), or nil if met.
function goal_label_text()
    local f = mainmemory.read_u8(GOAL_FLAGS_ADDR)
    local t,b,l = (f&1)~=0, (f&2)~=0, (f&4)~=0
    -- b3 (3.0.0): Star Command Missions unmet, with the number of stars still
    -- short (client byte). The label has 21 characters: alone it reads
    -- "req 3 mission stars", next to one other condition "req tokens/3 stars",
    -- and with two or more others it falls back to "req goal conditions" (the
    -- popup still lists every one, stars included).
    if (f&8)~=0 then
        local n = missions_needed()
        local stars = n .. " star" .. (n == 1 and "" or "s")
        if not (t or b or l) then return "req " .. n .. " mission " .. (n == 1 and "star" or "stars") end
        if (t and b) or (t and l) or (b and l) then return "req goal conditions" end
        if t then return "req tokens/" .. stars end
        if b then return "req bosses/" .. stars end
        return "req level/" .. stars
    end
    if not (t or b or l) then return nil end
    if t and b and l then return "req tokens/bosses/lvl" end
    if t and b then return "req tokens/bosses" end
    if t and l then return "req tokens/level" end
    if b and l then return "req bosses/level" end
    if t then return "req tokens" end
    if b then return "req bosses" end
    return "req level"
end

-- Ordered list of popup messages for a locked gate. 3.4.0: the Final Showdown
-- adds how many souls its fight still waits for (a separate message, so the
-- popup cycles through them like the goal conditions).
function build_lock_msgs(hover_id, kind)
    local m = build_lock_msgs_base(hover_id, kind)
    if hover_id == 21 and TS2S then
        local n = TS2S.tfs_missing()
        if n > 0 then m[#m+1] = "missing " .. n .. (n == 1 and " soul" or " souls") end
    end
    return m
end
function build_lock_msgs_base(hover_id, kind)
    if kind == "tokens" then
        local gn = LINEAR_GATE_NUM[hover_id] or 5
        local miss = get_gate(gn) - get_ap_tokens(); if miss < 0 then miss = 0 end
        if gn == 5 and miss == 0 and missions_blocked() then
            return { missions_msg() }
        end
        return { "missing " .. miss .. " tokens" }
    elseif kind == "goal" then
        local f = mainmemory.read_u8(GOAL_FLAGS_ADDR)
        local m = {}
        if (f&1)~=0 then
            local miss = mainmemory.read_u8(GOAL_TOK_REQ_ADDR) - get_ap_tokens()
            if miss < 0 then miss = 0 end
            m[#m+1] = "missing " .. miss .. " tokens"
        end
        if (f&2)~=0 then
            m[#m+1] = mainmemory.read_u8(GOAL_BOSS_DEF_ADDR) .. " of "
                   .. mainmemory.read_u8(GOAL_BOSS_REQ_ADDR) .. " bosses defeated"
        end
        if (f&4)~=0 then m[#m+1] = "missing level unlock" end
        if (f&8)~=0 then
            m[#m+1] = missions_msg()
        end
        if #m == 0 then m[1] = "missing goal conditions" end
        return m
    end
    return { "missing level unlock" }
end

-- Flash state machine. A single message (unlock/tokens) shows 100 frames then
-- blank+stop; the goal kind, and any gate with more than one message (a linear
-- Final Showdown short on tokens AND souls), cycles 75-show / 10-blank through
-- every message once.
SHOW_SINGLE, SHOW_CYCLE, BLANK_CYCLE = 100, 75, 10
lock_flash = nil   -- {kind, msgs, idx, phase, timer}
function start_lock_flash(hover_id, kind)
    lock_flash = { kind=kind, msgs=build_lock_msgs(hover_id, kind), idx=1, phase="show", timer=0 }
end
function tick_lock_flash()
    local lf = lock_flash; if not lf then return end
    if lf.phase == "show" then
        write_lock_string(lf.msgs[lf.idx] or "")
        mainmemory.write_u8(A.LOCKED_MSG, LOCK_MSG_SHOW)
        lf.timer = lf.timer + 1
        local cycle = (lf.kind == "goal") or #lf.msgs > 1
        local dur = cycle and SHOW_CYCLE or SHOW_SINGLE
        if lf.timer >= dur then
            if cycle and lf.idx < #lf.msgs then
                lf.phase = "blank"; lf.timer = 0
            else
                mainmemory.write_u8(A.LOCKED_MSG, 0); lock_flash = nil
            end
        end
    else
        mainmemory.write_u8(A.LOCKED_MSG, 0)
        lf.timer = lf.timer + 1
        if lf.timer >= BLANK_CYCLE then lf.idx = lf.idx + 1; lf.phase = "show"; lf.timer = 0 end
    end
end

-- ── PAD BUFFER GUARD (2.3.1 hotfix) ─────────────────────────────────────────
-- 0x0A3DD8.. is the game's raw controller buffer: [ID][0x5A][buttons lo][buttons
-- hi], plus four stick bytes in analog mode. The bytes at 0x0A3DDA/DB are only
-- BUTTONS while the pad is answering a normal poll -- ID 0x41 (digital), 0x73
-- (DualShock analog) or 0x53 (analog stick).
--
-- When a player presses ANALOG, the game takes the pad into CONFIGURATION mode
-- (ID 0xF3) to set it up, and for that exchange those same bytes carry config
-- replies, not buttons. Every move lock here reads A.INPUT, sees a "pressed" bit
-- in that config data, and writes it "released" -- and a pad buffer being written
-- under the game mid-handshake never finishes the handshake. The pad stays in
-- config mode, so the game never polls buttons again: every input dead, and back
-- the instant the script closes. Self-sustaining, too: stuck in config mode, the
-- bytes keep looking pressed, so the locks keep writing.
--
-- Only seen without Laser or Visor, because those are the locks that write when
-- their bit reads clear. Any pad write could do it, so all of them come here.
PAD_ID_ADDR, PAD_SYNC_ADDR = 0x0A3DD8, 0x0A3DD9
PAD_POLL_IDS = { [0x41] = true, [0x73] = true, [0x53] = true }

function pad_report_ok()
    return PAD_POLL_IDS[mainmemory.read_u8(PAD_ID_ADDR)] == true
       and mainmemory.read_u8(PAD_SYNC_ADDR) == 0x5A
end

-- The ONLY way this script writes the pad buffer. Returns whether it wrote.
-- Skipping a write costs one frame of a move lock -- which is not even the real
-- lock (the game tests 0x0A15BC / 0x0A12B4) -- so declining is always safe.
function pad_write(addr, value)
    if not pad_report_ok() then return false end
    mainmemory.write_u8(addr, value)
    return true
end

function is_x_pressed(input)
    -- X (cross) is bit 6 (0x40), active-low: pressed when the bit is CLEAR.
    return (input & 0x40) == 0
end

function block_x(input)
    -- Release X by setting bit 6 back to 1, leaving all other bits intact.
    pad_write(A.INPUT, input | 0x40)
end

function dj_pad_x()
    -- Read the REAL controller, not A.INPUT. A.INPUT is the byte we overwrite to
    -- block the jump, so detecting the press edge from it would see our own
    -- writes and a second tap would never look "new". Core-agnostic scan, the
    -- same approach select_is_pressed() uses. Falls back to the RAM byte if the
    -- joypad table is unavailable.
    local ok, pad = pcall(joypad.get)
    if ok and type(pad) == "table" then
        for name, val in pairs(pad) do
            if type(name) == "string" and type(val) == "boolean" and dj_is_cross_name(name) then
                return val
            end
        end
    end
    return is_x_pressed(mainmemory.read_u8(A.INPUT))
end

-- BUGFIX: Nymashock labels the face buttons with the PlayStation GLYPHS --
-- "P1 X", "P1 O", "P1 []", "P1 /\" -- not "Cross". The old name:find("Cross")
-- therefore never matched on the core we actually ship on, and dj_pad_x() fell
-- through to the A.INPUT byte every single time: precisely the unreliable path
-- its own comment warns against. Because A.INPUT is the byte the suppressor
-- writes, the edge detector saw its own writes, so suppression toggled on and
-- off frame to frame and mid-air jumps leaked through. Match both spellings so
-- other PSX cores (which do say "Cross") keep working. Anchored to the end so
-- nothing else in the pad table -- "Disk Index", "P1 Analog" -- can collide.
function dj_is_cross_name(n)
    -- Never an analog axis: "P1 LStick X" also ends in " X". (2.3.2: Quick
    -- Loads found X by this name and could land on the stick axis instead.)
    if n:find("Stick", 1, true) or n:find("Analog", 1, true) or n:find("Axis", 1, true) then
        return false
    end
    return n:find("Cross", 1, true) ~= nil or n == "X" or n:sub(-2) == " X"
end

function check_token_collection(level_id,hover_id)
    local addr=TOKEN_ADDR[hover_id]; if not addr then return end
    local value=mainmemory.read_u8(addr); if value==0 then return end
    if not token_checks_sent[level_id] then token_checks_sent[level_id]=0 end
    for bit_val,_ in pairs(BIT_TO_NAME) do
        if bit_val~=16 then
            local already=(token_checks_sent[level_id] & bit_val)~=0
            local collected=(value & bit_val)~=0
            if collected and not already then
                token_checks_sent[level_id]=token_checks_sent[level_id]|bit_val
            end
        end
    end
    -- Publish collected token bits to shared memory so the client can send the
    -- corresponding location checks. We ACCUMULATE (OR) the bits into the shared
    -- byte so they survive re-zeroing the in-game token byte below.
    local sa=SHARED_TOKENS_COLLECTED[hover_id]
    if sa then mainmemory.write_u8(sa, mainmemory.read_u8(sa) | (value & 0x1F)) end
    -- Immediately re-zero the in-game token byte (it was zeroed on level entry).
    -- Leaving it set after an in-level pickup can pop the game's "Save Screen",
    -- which has softlocked players on coin levels. The check is preserved in the
    -- shared byte above; per-level dedup lives in token_checks_sent. (4.0.0:
    -- the map keeps it at 0 too; it no longer needs a 1 there.) Boss hovers
    -- are left alone (their byte drives separate boss/unlock logic).
    if not BOSS_HOVER_IDS[hover_id] then
        mainmemory.write_u8(addr, 0)
    end
end

-- 4.0.0: regular levels' bytes are 0 now, not 1. The 1 was only ever there so
-- the map's "last card you may scroll to" (the first level with no token)
-- reached every card; TS2Q answers that question itself now, and the 1 showed
-- a Pizza Planet token icon on every card.
function set_all_token_addresses()
    for hover_id,addr in pairs(TOKEN_ADDR) do
        mainmemory.write_u8(addr, BOSS_HOVER_IDS[hover_id] and 128 or 0)
    end
end

-- Pure computation of the linear-mode unlock bitmask (low byte = hovers 7-14,
-- high byte = 15-21). Mirrors the unlock decisions in apply_linear_area exactly,
-- WITHOUT touching memory, so reconcile_map_state_from_shared can compare the
-- intended unlocks against what's live and only rewrite on a real mismatch. If
-- the two ever drift, this is the function to re-sync with apply_linear_area.
function compute_linear_unlocks(area, tickets, tokens)
    local low, high = 0, 0
    local function unlock(h)
        local bit = HOVER_TO_BIT[h]; if not bit then return end
        if h <= 14 then low = low | (1<<bit) else high = high | (1<<bit) end
    end
    for _,h in ipairs(AREA_UNLOCKED[area] or {}) do unlock(h) end
    local data = AREA_LEVELS[area]
    if data then
        for _,h in ipairs(data.special or {}) do unlock(h) end
        for _,h in ipairs(data.boss or {}) do
            local gn = BOSS_GATE[h]
            if gn and tokens >= get_gate(gn) then unlock(h) end
        end
    end
    if tokens >= get_gate(5) and tickets >= 4 and not missions_blocked() then unlock(21) end
    return low, high
end

function check_prospector_unlock()
    -- The client computes whether the player's chosen GOAL CONDITIONS are met
    -- (tokens / bosses / level unlocks / combos) and writes the result here. We
    -- just honor it, instead of hard-requiring tokens AND tickets regardless of
    -- the selected goal (which left non-token/boss goals never unlocking).
    set_level_unlocked(21, mainmemory.read_u8(SHARED_PROSP_ITEM)==1)
end

-- Force the game-side map state to agree with the client-authored shared region.
-- Called every frame WHILE ON THE MAP. The individual apply_* paths only run on a
-- change, so a savestate load (which reverts everything at once, producing no
-- change) can leave the derived unlock/token state stale -- most dangerously a
-- final-level unlock the player has not earned. This re-derives that state
-- unconditionally, but only WRITES when something is actually wrong, so a normal
-- frame with no desync costs a handful of reads and no writes.
function reconcile_map_state_from_shared()
    -- The on-map token counter (A.MAP_TOKEN) is already reconciled every frame by
    -- the token-display block in the map handler, so it is not repeated here. This
    -- function's job is the UNLOCK bitmask, which nothing else re-derives on a
    -- no-change frame.
    if get_game_mode()==0 then
        -- OPEN mode: the final showdown is governed entirely by the client's
        -- goal-condition flag. Re-assert it so a reverted bitmask bit can't leave
        -- hover 21 open (or closed) against the shared truth.
        local want = mainmemory.read_u8(SHARED_PROSP_ITEM)==1
        if is_level_unlocked(21) ~= want then set_level_unlocked(21, want) end
    else
        -- LINEAR mode: unlocks are a pure function of tickets + tokens, so
        -- recompute the authoritative bitmask and only rewrite the game-side
        -- unlock bytes if they differ. apply_linear_area already encodes that
        -- function; call it when the derived unlocks don't match what's live.
        local tickets = get_tickets()
        local area = math.min(tickets, 4)
        local want_low, want_high = compute_linear_unlocks(area, tickets, get_ap_tokens())
        if mainmemory.read_u8(SHARED_UNLOCKS_LOW)  ~= want_low
        or mainmemory.read_u8(SHARED_UNLOCKS_HIGH) ~= want_high then
            apply_linear_area(tickets)
            last_tickets = tickets
            last_tokens_linear = get_ap_tokens()
        end
    end
end

function apply_linear_area(tickets)
    local area=math.min(tickets,4)
    local data=AREA_LEVELS[area]
    local tokens=get_ap_tokens()
    if not data then return end
    for _,h in ipairs(data.regular or {}) do     -- 4.0.0: 0, see set_all_token_addresses
        local a=TOKEN_ADDR[h]; if a then mainmemory.write_u8(a,0) end
    end
    for _,h in ipairs(data.boss or {}) do
        local a=TOKEN_ADDR[h]; if a then mainmemory.write_u8(a,128) end
    end
    for _,h in ipairs(data.keep_zero or {}) do
        local a=TOKEN_ADDR[h]; if a then mainmemory.write_u8(a,0) end
    end
    for _,h in ipairs(data.special or {}) do
        local a=TOKEN_ADDR[h]; if a then mainmemory.write_u8(a,0) end
    end
    for _,h in ipairs(data.locked or {}) do
        local a=TOKEN_ADDR[h]; if a then mainmemory.write_u8(a,0) end
    end
    mainmemory.write_u8(SHARED_UNLOCKS_LOW,0)
    mainmemory.write_u8(SHARED_UNLOCKS_HIGH,0)
    for _,h in ipairs(AREA_UNLOCKED[area] or {}) do set_level_unlocked(h,true) end
    -- Already-beaten bosses (special) keep their TOKEN_ADDR at 0 for the area
    -- unlock quirk, but should stay ENTERABLE — force them unlocked in the bitmask
    -- so a defeated boss like Bombs Away doesn't re-lock after you advance to the
    -- next area. (keep_zero bosses are the CURRENT area's boss and stay gated by
    -- the token check below, so they are NOT force-unlocked here.)
    for _,h in ipairs(data.special or {}) do set_level_unlocked(h,true) end
    for _,h in ipairs(data.boss or {}) do
        local gn=BOSS_GATE[h]
        if gn and tokens>=get_gate(gn) then set_level_unlocked(h,true) end
    end
    local final_gate=get_gate(5)
    -- Star Command Missions (3.0.0) gate it too. reconcile_map_state_from_shared
    -- re-runs this as soon as the client's missions byte changes.
    if tokens>=final_gate and tickets>=4 and not missions_blocked() then set_level_unlocked(21,true) end
end

-- Per-level last-known-good bundle count + a short debounce counter, so a brief
-- 0 written by the client during item-sync doesn't drop the spendable coins, but
-- a SUSTAINED 0 (genuinely no bundles) is honored. NOT a monotonic latch (that
-- permanently locked any high garbage read as max coins).
coin_items_good = {}   -- last valid nonzero count seen
coin_items_zero = {}   -- consecutive frames we've read 0 while good was nonzero
COIN_ZERO_DEBOUNCE = 15
function get_coin_ap_amount(level_id)
    local addr=SHARED_COIN_ITEMS[level_id]; if not addr then return 0 end
    local items_raw=mainmemory.read_u8(addr)
    -- The AP total, not the physical one: under Uniform 99 a 63-coin level is
    -- sent 99 coins' worth of bundles, and clamping to 63 here would have
    -- silently thrown a third of the player's money away (and made every shop
    -- slot priced above 63 unbuyable).
    local maxc=coin_total_for(level_id)
    local recv=get_recv_bundle_size()
    local max_bundles = maxc and math.ceil(maxc/recv) or 255

    local good = coin_items_good[level_id] or 0
    local items

    if items_raw > max_bundles then
        -- Impossible-real (more bundles than the level holds) => RAM garbage in the
        -- load window. Use the last known-good value, never promote to max.
        items = good
    elseif items_raw == 0 then
        -- Could be the client's sync-blip (transient) or a real 0. Hold the last
        -- nonzero value for a few frames; if 0 persists past the debounce, accept it.
        local z = (coin_items_zero[level_id] or 0) + 1
        coin_items_zero[level_id] = z
        if good > 0 and z <= COIN_ZERO_DEBOUNCE then
            items = good            -- transient blip: keep the known-good amount
        else
            items = 0               -- sustained 0: genuinely no bundles
            coin_items_good[level_id] = 0
        end
    else
        -- Valid nonzero read: trust it directly and record as known-good.
        items = items_raw
        coin_items_good[level_id] = items_raw
        coin_items_zero[level_id] = 0
    end

    local amount = items*recv
    if maxc and amount>maxc then amount=maxc end
    -- Nothing is deducted here any more. A shop price is a THRESHOLD -- Hamm
    -- counts your coins and hands the item over, he never takes them -- so what
    -- AP granted is what you are holding, for the rest of the seed. The
    -- subtraction that used to live here was the spending model, and the
    -- spending model is what let a player strand their own progression items by
    -- claiming slots in an order the logic never allowed for.
    return amount
end

-- The Coinsanity-OFF wallet: how many of this level's coins the player has
-- picked up. The client owns the number -- it keeps the collected set in AP
-- DataStorage and despawns what has been taken, so walking out and back in
-- cannot refill the level.
--
-- Nothing is subtracted for the shop. Claiming a slot costs no coins, so this
-- only ever goes up, which is also why re-entering a level now shows you the
-- running total you built rather than resetting to zero.
function get_coin_wallet_amount(level_id)
    local amount = shop_wallet_collected(level_id)
    if amount < 0 then amount = 0 end
    return amount
end

function get_coin_next_threshold(level_id)
    local checked=coins_checked[level_id] or 0
    local maxc=COIN_MAX[level_id]; if not maxc then return nil end
    local bundle=get_checks_bundle_size()
    if bundle==0 then
        -- ALL: a single check for the whole level's coins.
        if checked<1 then return maxc end
        return nil
    end
    local next_t=(checked+1)*bundle
    if next_t>maxc then
        if checked*bundle<maxc then return maxc end
        return nil
    end
    return next_t
end

-- ============================================================
-- HAMM'S SHOP — runtime
-- ============================================================

function shop_mode()
    -- Magic-tagged the same way the game-mode mirror is. Before the client
    -- writes settings this address holds whatever the game left there, and a
    -- bare 0/1/2 could easily match RAM garbage — 0xB0-0xB2 will not.
    local v = mainmemory.read_u8(SHOP_MODE_ADDR)
    if v < 0xB0 or v > 0xB2 then return 0 end
    return v - 0xB0
end

function is_hamm_shop()    return shop_mode() == 2 end
function is_hamm_vanilla() return shop_mode() == 1 end

function shop_slot_count()
    local n = mainmemory.read_u8(SHOP_ITEMS_ADDR)
    if n < 1 or n > SHOP_MAX_SLOTS then return 0 end
    return n
end

function shop_price(level, slot)
    local li = SHOP_LEVEL_INDEX[level]
    if not li then return 0 end
    return mainmemory.read_u8(SHOP_PRICES_BASE + li * SHOP_MAX_SLOTS + (slot - 1))
end

-- Sold = bought this session (ours) OR checked on the server (theirs). ORing
-- the two is what makes a claim show immediately AND survive a reconnect,
-- and it is why the two masks live at different addresses.
function shop_sold_mask(level)
    local li = SHOP_LEVEL_INDEX[level]
    if not li then return 0 end
    local server = mainmemory.read_u16_le(SHOP_SOLD_BASE + li * 2)
    return (shop_bought_masks[level] or 0) | server
end

function shop_is_sold(level, slot)
    return (shop_sold_mask(level) & (1 << (slot - 1))) ~= 0
end

-- Coins COLLECTED in this level, for seeds where physical coins are the
-- currency (shop on, Coinsanity off). The client owns this number: it watches
-- each coin's own address, keeps the collected set in AP DataStorage and
-- despawns what has been taken, so leaving and re-entering cannot refill the
-- level. Lua reads it as-is -- claiming a slot costs nothing.
function shop_wallet_collected(level)
    local li = SHOP_LEVEL_INDEX[level]
    if not li then return 0 end
    local v = mainmemory.read_u8(SHOP_WALLET_BASE + li)
    -- Two ceilings, and they are different things. COIN_MAX is how many coins
    -- the level physically contains, so a reading above it is load-window
    -- garbage and worth discarding outright. coin_total_for is how many the
    -- ECONOMY recognises -- Alleys and Gullies holds 103 but the counter is two
    -- digits, so 99 is the most anyone can be carrying, and a real count above
    -- that is simply clamped rather than thrown away.
    local phys = COIN_MAX[level] or 255
    if v > phys then return 0 end
    local cap = coin_total_for(level)
    if cap > 0 and v > cap then v = cap end
    return v
end

-- What this level is worth in coins, per the Coin Total Per Level option. Falls
-- back to the level's real coin count, which is also what the client publishes
-- for a Vanilla seed, so a stale or unwritten byte behaves like 2.2.0 did.
function coin_total_for(level)
    local li = SHOP_LEVEL_INDEX[level]
    if not li then return COIN_MAX[level] or 0 end
    local v = mainmemory.read_u8(COIN_TOTAL_BASE + li)
    if v == 0 or v > 200 then return COIN_MAX[level] or 0 end
    return v
end

function shop_publish_bought(level)
    local li = SHOP_LEVEL_INDEX[level]
    if not li then return end
    mainmemory.write_u16_le(SHOP_BOUGHT_BASE + li * 2, shop_bought_masks[level] or 0)
end

-- ── The 50-coin suppression ─────────────────────────────────
-- Idempotent, every frame, and it will not touch a word it does not recognise.
function shop_assert_patch(site)
    local cur = mainmemory.read_u32_le(site.addr)
    if cur == SHOP_PATCH_PATCHED then return end
    if cur ~= SHOP_PATCH_VANILLA then
        if not shop_patch_warned[site.name] then
            shop_patch_warned[site.name] = true
            print(string.format(
                "[TS2] *** Hamm's Shop: site %s at 0x%06X holds 0x%08X, expected 0x%08X or 0x%08X.",
                site.name, site.addr, cur, SHOP_PATCH_VANILLA, SHOP_PATCH_PATCHED))
            print("[TS2] That is not the code this patch was written against — leaving it alone.")
            print("[TS2] Hamm may still award his vanilla token. Check your ROM is SLUS-00893.")
        end
        return
    end
    shop_patch_warned[site.name] = false
    mainmemory.write_u32_le(site.addr, SHOP_PATCH_PATCHED)
end

function shop_assert_patches()
    if not is_hamm_shop() then return end
    for _, site in ipairs(SHOP_PATCH_SITES) do shop_assert_patch(site) end
    -- Site A is a reading of the disassembly, not something anyone has watched
    -- fail. Until it is verified, also hold the Hamm UI timer at 0xFFFF so the
    -- prompt cannot appear even if that patch is doing nothing.
    if mainmemory.read_u8(A.COIN) >= 50 then
        mainmemory.write_u16_le(SHOP_HAMM_UI, 0xFFFF)
    end
end

-- ── The page ────────────────────────────────────────────────
-- 36 visible characters per line, 14 lines render, and the box auto-sizes to
-- its text. '^' is a zero-width colour toggle and MUST be paired — an odd count
-- leaves the span open and bleeds into whatever follows.

function shop_visible_len(s)
    return #((s:gsub("%^", "")))
end

function shop_pad_line(s)
    local v = shop_visible_len(s)
    if v < SHOP_WIDTH then s = s .. string.rep(" ", SHOP_WIDTH - v) end
    return s
end

function shop_fit(s, w)
    if #s <= w then return s end
    if w <= 3 then return s:sub(1, w) end
    return s:sub(1, w - 3) .. "..."
end

-- The item in a slot, as the client last published it. The name buffer only
-- ever holds ONE level's worth, so it carries the level it describes; if the
-- client has not caught up yet (the player sprinted to Hamm on entry) the page
-- still renders, just with a generic label. Prices are always right regardless,
-- because those are published for every level at once.
-- The client packs two fields into the one 36-byte slot as "owner|item". A
-- separator rather than a second buffer because the two share a budget anyway --
-- the recipient is capped at 8 columns and the item keeps the rest -- and a
-- second buffer would mean another 216 bytes out of a shared block whose tail is
-- still unprobed. '|' never reaches the dialog: the client strips it from both
-- halves before packing.
function shop_slot_text(level, slot)
    if mainmemory.read_u8(SHOP_NAME_LVL) ~= level then return nil end
    local base = SHOP_NAMES_BASE + (slot - 1) * SHOP_NAME_W
    local out = {}
    for i = 0, SHOP_NAME_W - 1 do
        local b = mainmemory.read_u8(base + i)
        if b == 0 then break end
        out[#out + 1] = string.char(b)
    end
    local s = table.concat(out):gsub("%s+$", "")
    if s == "" then return nil end
    return s
end

function shop_item_name(level, slot)
    local s = shop_slot_text(level, slot)
    if not s then return "ap item " .. slot end
    local sep = s:find("|", 1, true)
    if not sep then return s end
    local item = s:sub(sep + 1):gsub("^%s+", "")
    if item == "" then return "ap item " .. slot end
    return item
end

-- Who the item in this slot belongs to. Empty when the client has not caught up
-- yet, in which case the page simply leaves that column blank rather than
-- printing a stand-in that looks like a player name.
-- Does this slot read as a progressive item? Shares SHOP_NAME_LVL with the
-- names, so a stale mask can never be paired with the current page.
function shop_slot_is_prog(level, slot)
    if mainmemory.read_u8(SHOP_NAME_LVL) ~= level then return false end
    return (mainmemory.read_u8(SHOP_PROG_MASK) & (1 << (slot - 1))) ~= 0
end

function shop_item_owner(level, slot)
    local s = shop_slot_text(level, slot)
    if not s then return "" end
    local sep = s:find("|", 1, true)
    if not sep then return "" end
    return (s:sub(1, sep - 1):gsub("%s+$", ""))
end

-- Centre a line inside the 36 columns. A name that fills the width is left
-- alone, which is the common case for a long item plus a recipient.
function shop_centre(s)
    local v = shop_visible_len(s)
    if v >= SHOP_WIDTH then return s end
    local left = (SHOP_WIDTH - v) // 2
    return string.rep(" ", left) .. s .. string.rep(" ", SHOP_WIDTH - v - left)
end

function shop_write_page(level)
    local n = shop_slot_count()
    local t = {}

    -- Claimed slots are dropped from the page entirely rather than greyed out.
    -- There is nothing left to decide about them and nothing left to press, so
    -- a row for one is just a line the player has to read past every time they
    -- talk to Hamm -- and on a full shop those lines are the scarcest thing on
    -- the page. Pressing the button of a slot that is gone still gets an answer
    -- from the client, which is what makes removing
    -- the row safe: the player cannot silently wonder whether the press landed.
    local left = {}
    for i = 1, n do
        if not shop_is_sold(level, i) then left[#left + 1] = i end
    end

    if #left == 0 then
        t[#t+1] = shop_pad_line("sorry, buzz! that's all i got!")
    else
        -- The greeting has one job beyond saying hello: tell the player the
        -- coins are not going anywhere. Everything about the page reads as a
        -- shop, and a shop that does not charge you is the sort of thing you
        -- have to be told outright or you will hoard against a bill that never
        -- comes.
        t[#t+1] = shop_pad_line("hi buzz! got ^ap items^ here. gather")
        t[#t+1] = shop_pad_line("enough coins and they're ^no charge^!")

        for _, i in ipairs(left) do
            local price = shop_price(level, i)
            local name  = shop_item_name(level, i)
            local owner = shop_item_owner(level, i)

            -- Line 1: what it costs on the left, whose it is on the right.
            --
            -- The right-hand column used to be a button prompt. Nothing is
            -- pressed any more, so the space went to the one thing the page
            -- could not say before: who the item belongs to. In a multiworld
            -- that is half of what you want to know about a shop slot, and it
            -- was previously crammed onto the end of the name line where a long
            -- item swallowed it.
            --
            -- Everything on this page is by definition unaffordable -- talking
            -- to Hamm already took everything the player qualified for -- so
            -- the COST is never highlighted. "Affordable" had no way to show
            -- here: a slot you could pay for was claimed before the page was
            -- drawn. Colour is spent on the item instead (see line 2).
            local cost  = string.format("%d coin%s", price, price == 1 and "" or "s")
            local whose = (owner ~= "") and (owner .. "'s") or ""
            local gap = SHOP_WIDTH - #cost - #whose
            if gap < 1 then gap = 1 end
            t[#t+1] = shop_pad_line(cost .. string.rep(" ", gap) .. whose)

            -- Line 2: the item name, centred, with the whole width to itself.
            -- Green when the slot reads as a PROGRESSIVE item, so the page says
            -- at a glance which rows are worth combing the level for. A trap is
            -- green too -- shop_class_name calls one "progressive item" on
            -- purpose, and the highlight follows the lie rather than the truth.
            --
            -- Fitted one character shorter when highlighted, so the centred line
            -- always keeps a trailing space. A line that ENDS on a toggle trips
            -- the guard below, which appends a whole blank line -- and on a full
            -- six-slot shop that is a fifteenth line in a box that renders
            -- fourteen.
            if shop_slot_is_prog(level, i) then
                t[#t+1] = shop_pad_line(shop_centre(
                    "^" .. shop_fit(name, SHOP_NAME_W - 1) .. "^"))
            else
                t[#t+1] = shop_pad_line(shop_centre(shop_fit(name, SHOP_NAME_W)))
            end
        end
    end

    local text = table.concat(t)
    -- Close an unbalanced span rather than trusting the loop above: an odd
    -- number of toggles leaves the colour open and it bleeds into whatever
    -- follows.
    if select(2, text:gsub("%^", "")) % 2 == 1 then text = text .. "^" end
    -- A line ending on a colour toggle prints garbage if the string terminates
    -- right after it. With this layout the last line of a page is always an item
    -- name -- centred, so it ends in spaces, and item names never contain a
    -- toggle because the client strips everything the font cannot draw. So the
    -- blank guard line the old layout always carried is only appended in the
    -- case it actually guards against, which is what buys the sixth slot: two
    -- header lines plus six slots is exactly the 14 lines a box renders, and an
    -- unconditional guard line would push a full shop to 15.
    if text:sub(-1) == "^" then text = text .. string.rep(" ", SHOP_WIDTH) end
    if #text > 1023 then text = text:sub(1, 1023) end
    -- Clear the WHOLE field first. A shorter page otherwise leaves the tail of
    -- a longer previous page sitting past our terminator, which prints as
    -- garbage on the next talk -- and this page gets SHORTER every time the
    -- player claims something, so that is now the normal case rather than an
    -- edge one.
    for i = 0, 1023 do mainmemory.write_u8(A.DIALOG + i, 0x00) end
    for i = 1, #text do mainmemory.write_u8(A.DIALOG + i - 1, string.byte(text, i)) end
    mainmemory.write_u8(A.DIALOG + #text, 0x00)
end


-- Why the player walked away from Hamm with nothing. Packed into the HIGH
-- NIBBLE of the slot byte rather than given an address of its own: slots only
-- ever run 1-6, so the top four bits of that byte were already dead space.
--
-- A price is a THRESHOLD, not a cost: Hamm counts the coins and hands the item
-- over, and the player keeps every one of them. Nothing is deducted here, and
-- that single fact is what makes the shop safe. While coins really were spent,
-- claiming a slot took coins that the logic had already promised to a different
-- slot -- so a player who claimed in an order the generator had not assumed
-- could put a progression item permanently out of reach, in a currency there is
-- no way to earn more of. With nothing consumed there is no order to get wrong.
--
-- And once there is no order to get wrong, there is nothing left to decide: if
-- the player is holding the coins the item is already theirs, and if they are
-- not, no button press changes that. So talking to Hamm takes everything they
-- qualify for at once. Called on the rising edge of his dialog, immediately
-- before the page is written, so the page the player reads is what is LEFT.
function shop_claim_all(level, coins)
    local n = shop_slot_count()
    local got = 0
    for i = 1, n do
        if not shop_is_sold(level, i) then
            local price = shop_price(level, i)
            if price > 0 and coins >= price then
                shop_bought_masks[level] = (shop_bought_masks[level] or 0) | (1 << (i - 1))
                got = got + 1
                ts2_debug(string.format("hamm shop: claimed level %d slot %d at %d coins (kept %d)",
                    level, i, price, coins))
            end
        end
    end
    if got > 0 then shop_publish_bought(level) end
    -- Nothing is said when the player qualifies for nothing. There is no refusal
    -- to report: they did not try to buy anything, prices are thresholds, and the
    -- page in front of them already lists every one of them.
    return got
end

-- How long the counter may sit ABOVE the client's recorded total before Lua
-- pulls it back down. This is a race, not a policy: the game raises the counter
-- on the frame you touch a coin, and the client cannot possibly know yet.
--
-- The old value was 60 -- one second, which sounds generous and is not. The
-- client ticks about twice a second, and recording a pickup takes a poll that
-- sees the coin's address turn collected, then the wallet write on that same
-- tick, then a Lua read. Two ticks is the ordinary case, which put the deadline
-- exactly on top of the answer: the counter went up on pickup, got yanked down
-- when the window expired, and went straight back up a frame later when the
-- client's number finally arrived. Up, down, up -- the flicker reported in play,
-- and it lands on whichever pickups happen to run slow. Enemy-drop coins are the
-- usual victims: their byte has to be seen alive before it can be seen taken, so
-- they need the extra tick more often than a coin lying on the floor does.
--
-- Four seconds is eight ticks of headroom, and it is nearly free: while nothing
-- is spent, a counter that is briefly one too high can only let a threshold be
-- met a moment early, and the next level entry re-floors it from the client's
-- record anyway.
COIN_WALLET_GRACE = 240
coin_wallet_grace = 0
coin_wallet_want  = -1   -- last `want` seen, to notice the client catching up
coin_wallet_level = -1   -- level the two above belong to

-- Holds the in-game counter at the player's wallet when physical coins are the
-- currency (shop on, Coinsanity off). Only a floor and a ceiling: the game
-- zeroes the coin counter on every level load, and without the floor the player
-- would walk back into a level to find their savings gone.
function update_coin_wallet(level)
    -- Runs for EVERY Coinsanity-off seed, whatever Hamm is set to. Coins that
    -- respawn every time you walk out and back in are the old behaviour, not a
    -- feature; the shop is simply where it stopped being cosmetic.
    if is_coinsanity() or not is_coin_wallet() then return end
    if not COIN_LEVEL_IDS[level] then return end

    -- The window belongs to one visit to one level. Carrying a half-spent one
    -- across a level change would let a fresh pickup be snapped back almost
    -- immediately.
    if level ~= coin_wallet_level then
        coin_wallet_level = level
        coin_wallet_grace = 0
        coin_wallet_want  = -1
    end

    local want = get_coin_wallet_amount(level)
    local live = mainmemory.read_u8(A.COIN)

    -- The client's number moving at all means it is still working through what
    -- the player just did, so the window restarts. This is what covers a burst
    -- of pickups: each one the client records pushes the deadline out again,
    -- instead of the burst as a whole racing a single fixed timer.
    if want ~= coin_wallet_want then
        coin_wallet_want  = want
        coin_wallet_grace = 0
    end

    if live < want then
        mainmemory.write_u8(A.COIN, want)
        coin_wallet_grace = 0
    elseif live > want then
        -- A pickup the client has not recorded yet. If it is STILL unaccounted
        -- for after the window -- with the client's number sitting perfectly
        -- still that whole time -- then nothing is going to account for it, and
        -- the wallet wins. That case is a coin the despawn missed being
        -- collected a second time, which is the farming hole this exists to
        -- close; it is not a slow pickup.
        coin_wallet_grace = coin_wallet_grace + 1
        if coin_wallet_grace > COIN_WALLET_GRACE then
            mainmemory.write_u8(A.COIN, want)
            coin_wallet_grace = 0
        end
    else
        coin_wallet_grace = 0
    end
end

-- ── Per-frame ───────────────────────────────────────────────
function update_hamm_shop(level)
    -- All that is left of this is keeping the client's copy of what has been
    -- claimed up to date. The claiming itself happens on the dialog edge, where
    -- the page is written.
    if not is_hamm_shop() or not SHOP_LEVEL_INDEX[level] then return end
    shop_publish_bought(level)
end

-- ── SERVER-SEEDED DESPAWN (2.3.1) ───────────────────────────
-- Hide what the SERVER already says you collected, from the frame the level
-- starts rather than from the frame you start moving.
--
-- The settle timer and buzz_moved exist to protect DETECTION: during the load
-- these pickup addresses transiently read 5 ("collected"), and acting on that
-- read is where phantom checks came from. This function never reads them. Its
-- only input is SHARED_DESPAWN_*, which the client derives from
-- checked_locations -- server truth that load garbage cannot corrupt -- so the
-- reason for those gates simply does not apply to it.
--
-- It writes ONLY the collected value, never `uncollected`. That asymmetry is
-- what makes it safe to run this early: it can hide a pickup but never reveal
-- one, never fights the game's own spawn logic (which is why lasers are
-- write-collected-only in write_sanity_items too), and cannot cause a check --
-- check_sanity_pickups already ORs this same seed into its mask, so every bit
-- written here was going to be set anyway.
--
-- Called every frame from level entry, because a write that lands before the
-- game has placed the pickup is simply overwritten; re-asserting means it takes
-- effect on the first frame the object actually exists.
function apply_despawn_seeds(level)
    if is_batterysanity() and BATTERIES[level] then
        local seed = mainmemory.read_u8(SHARED_DESPAWN_BATTERY)
        for i,item in ipairs(BATTERIES[level]) do
            if (seed & (1<<(i-1))) ~= 0 then mainmemory.write_u8(item.addr,5) end
        end
    end
    if is_lifesanity() and LIVES[level] then
        local seed = mainmemory.read_u8(SHARED_DESPAWN_LIFE)
        for i,item in ipairs(LIVES[level]) do
            if (seed & (1<<(i-1))) ~= 0 then mainmemory.write_u8(item.addr,5) end
        end
    end
    if is_lasersanity() and LASERS_SANITY[level] then
        local seed = mainmemory.read_u8(SHARED_DESPAWN_LASER)
        for i,item in ipairs(LASERS_SANITY[level]) do
            if (seed & (1<<(i-1))) ~= 0 then mainmemory.write_u8(item.addr,5) end
        end
    end
end

function write_sanity_items(level)
    if is_batterysanity() and BATTERIES[level] then
        local mask=battery_masks[level] or 0
        for i,item in ipairs(BATTERIES[level]) do
            local bit=2^(i-1)
            mainmemory.write_u8(item.addr,(mask&bit)~=0 and 5 or item.uncollected)
        end
    end
    if is_lifesanity() and LIVES[level] then
        local mask=life_masks[level] or 0
        for i,item in ipairs(LIVES[level]) do
            local bit=2^(i-1)
            mainmemory.write_u8(item.addr,(mask&bit)~=0 and 5 or item.uncollected)
        end
    end
    if is_lasersanity() and LASERS_SANITY[level] then
        local mask=laser_masks[level] or 0
        for i,item in ipairs(LASERS_SANITY[level]) do
            local bit=2^(i-1)
            -- Only enforce the COLLECTED state (write 5). For uncollected lasers we
            -- leave the address alone: forcing it to `uncollected` (73 = "present")
            -- made phase-gated lasers (e.g. Slime Time's, which only spawns in the
            -- last phase and reads 5 until then) appear/read as present on load,
            -- which both revealed it early and falsely tripped the "seen present"
            -- detection gate. Letting the game own spawn/presence avoids both.
            if (mask&bit)~=0 then
                mainmemory.write_u8(item.addr,5)
            end
        end
    end
end

function check_sanity_pickups(level)
    -- Detection is only reached after the level-ready gate, so load transients
    -- are excluded. A pickup is collected when its address reads EXACTLY 5. We
    -- also AUTHORITATIVELY write each shared mask every frame (from our own mask,
    -- not the game's memory) so that game RAM garbage at the shared addresses can
    -- never leak through to the client as a phantom collected pickup.
    --
    -- DESPAWN SEEDS: the client publishes the current level's server-confirmed
    -- collected mask (derived from checked_locations) to the SHARED_DESPAWN_*
    -- bytes every tick. We OR those into our local mask so anything the server
    -- already has checked is hidden — surviving resets/reconnects. This is safe
    -- (no phantom checks) because the client only WRITES these seeds and never
    -- reads them back; they are pure server->Lua truth.
    if is_batterysanity() and BATTERIES[level] then
        local mask=(battery_masks[level] or 0) | mainmemory.read_u8(SHARED_DESPAWN_BATTERY)
        for i,item in ipairs(BATTERIES[level]) do
            local bit=2^(i-1)
            if (mask&bit)==0 and mainmemory.read_u8(item.addr)==5 then
                mask=mask|bit
                mainmemory.write_u8(item.addr,item.uncollected)
            end
        end
        battery_masks[level]=mask
        mainmemory.write_u8(SHARED_BATTERY[level] or 0,mask)
    end
    if is_lifesanity() and LIVES[level] then
        local mask=(life_masks[level] or 0) | mainmemory.read_u8(SHARED_DESPAWN_LIFE)
        local cur_lives=mainmemory.read_u8(A.LIFE)
        for i,item in ipairs(LIVES[level]) do
            local bit=2^(i-1)
            if (mask&bit)==0 and mainmemory.read_u8(item.addr)==5 then
                mask=mask|bit
                mainmemory.write_u8(item.addr,item.uncollected)
                if cur_lives>last_life_count and last_life_count>=0 then
                    mainmemory.write_u8(A.LIFE,last_life_count)
                end
                mainmemory.write_u8(0x0CD400,0)
            end
        end
        life_masks[level]=mask
        mainmemory.write_u8(SHARED_LIFE[level] or 0,mask)
    end
    if is_lasersanity() and LASERS_SANITY[level] then
        local mask=(laser_masks[level] or 0) | mainmemory.read_u8(SHARED_DESPAWN_LASER)
        for i,item in ipairs(LASERS_SANITY[level]) do
            local bit=2^(i-1)
            local val=mainmemory.read_u8(item.addr)
            -- The laser address reads `uncollected` (e.g. 73) when the laser is
            -- PRESENT but not grabbed, and 5 once COLLECTED. But it ALSO reads 5
            -- before the laser has spawned (e.g. Slime Time, where it only appears
            -- in the last phase: 5 -> 73 -> 5). So 5 alone can't distinguish
            -- "collected" from "never spawned" and was firing the check on load.
            -- Gate: only accept 5 as collected once we've SEEN the laser present
            -- (== uncollected value) this entry.
            local key=level*16+i
            if val==item.uncollected then laser_seen_present[key]=true end
            if (mask&bit)==0 and laser_seen_present[key] and val==5 then
                mask=mask|bit
                mainmemory.write_u8(item.addr,item.uncollected)
            end
        end
        laser_masks[level]=mask
        mainmemory.write_u8(SHARED_LASER_SANITY[level] or 0,mask)
    end
end

-- ============================================================
-- SUBSYSTEM FUNCTIONS
-- ============================================================

function update_moves()
    local input=mainmemory.read_u8(A.INPUT)
    local LASER_LEVEL=get_laser_level()
    -- 4.0.0: level 1 of each can't charge (see NOCHARGE).
    nocharge_patch("laser", laser_raw()==1)
    nocharge_patch("spin",  spin_raw()==1)
    local HAS_SPIN    =is_move_unlocked(BITS.SPIN)
    local HAS_STOMP   =is_move_unlocked(BITS.STOMP)
    local HAS_DBL_JUMP=is_move_unlocked(BITS.DBL_JUMP)
    local HAS_VISOR   =is_move_unlocked(BITS.VISOR)
    local HAS_LEDGE   =is_move_unlocked(BITS.LEDGE)
    local HAS_POLE    =is_move_unlocked(BITS.POLE)
    local HAS_VAULT   =is_move_unlocked(BITS.VAULT)
    local HAS_PUSH    =is_move_unlocked(BITS.PUSH)
    local HAS_ROPE    =is_move_unlocked(BITS.ROPE,true)
    local jump=mainmemory.read_u8(A.JUMP)
    local stomp=mainmemory.read_u8(A.STOMP)

    if not HAS_SPIN  then spin_restored=false end
    if not HAS_POLE  then pole_restored=false end
    if not HAS_VAULT then vault_restored=false end
    if not HAS_PUSH  then push_restored=false end
    if not HAS_ROPE  then rope_restored=false end

    -- Laser
    local laser_shut = false
    if LASER_LEVEL==0 then
        local disc_ammo=mainmemory.read_u8(0x0A15C4)
        local visor_1=mainmemory.read_u8(0x0A11F4)
        local visor_2=mainmemory.read_u8(0x0A1368)
        local hook_ready=mainmemory.read_u8(0x0BEA20)
        local using_hook=visor_1~=0 and visor_2~=0 and hook_ready~=255
        if not (disc_ammo>0 or using_hook) then
            -- 4.0.0: the gun's own code refuses to start a shot (TS2Q's laser
            -- gate) instead of holding Square down in the pad byte.
            laser_shut = true
            mainmemory.write_u32_le(A.LASER_PROG,LZ.PROG_DEFAULT)
            mainmemory.write_u32_le(A.LASER_SUPER,0)
            mainmemory.write_u8(0x0A10E0,0)
            if mainmemory.read_u8(0x0A1368)==0 then
                mainmemory.write_u8(0x0C2AD1,0)
            end
        end
        local visor_active=mainmemory.read_u8(0x0A11F4)
        -- 0x06D610 is shared with the invincibility TRAP (update_traps). Both want
        -- the NOP (0x00000000 = damage-immune) while their effect is on, and the
        -- real opcode (0xA602007A) otherwise. Writing based only on visor state
        -- here would yank the patch back to the real opcode while the trap is still
        -- active, leaving 0x06D610 flickering frame-to-frame. So restore the real
        -- opcode only when NEITHER the visor is open NOR the trap is active.
        mainmemory.write_u32_le(0x06D610,
            (visor_active~=0 or invince_active) and 0x00000000 or 0xA602007A)
    elseif LASER_LEVEL==1 then
        mainmemory.write_u32_le(A.LASER_PROG,LZ.PROG_DEFAULT)
    elseif LASER_LEVEL==2 then
        mainmemory.write_u32_le(A.LASER_PROG,LZ.PROG_VAL)
    elseif LASER_LEVEL==3 then
        mainmemory.write_u32_le(A.LASER_PROG,0)
        mainmemory.write_u32_le(A.LASER_SUPER,LZ.SUPER_VAL)
        -- Laser 3 is the Disc Launcher: show the laser UI while the player has
        -- discs (the count rises on pickup), and hide it again once it hits 0.
        -- The Grappling Hook shares this same UI element, so hooks must keep it
        -- visible too -- otherwise picking up a hook at Laser 3 left the count
        -- hidden. A.GRAPPLE is a global 1-byte count that reads 0 in levels
        -- without the hook, so the zero-check alone covers the "only grappling-
        -- hook levels" case and no per-level gate is needed. (The LASER_LEVEL==0
        -- branch above already applies the same rule.)
        if mainmemory.read_u8(A.DISC)==0 and mainmemory.read_u8(A.GRAPPLE)==0 then
            mainmemory.write_u8(A.LASER_UI,0)
        end
    end

    if TS2Q then TS2Q.laser_shut(laser_shut) end

    -- Re-read input after potential laser modification
    input=mainmemory.read_u8(A.INPUT)

    -- ── Progressive Spin ──────────────────────────────────
    -- L1 = base spin (move bit). L2 = holding the button charges to full at
    -- once, no dizzy, then a cooldown. L3 = "super spin": HOLD the button to
    -- toggle FFFFFED2 -> 0x0A139C. At L2 and L3 a TAP is still the game's normal
    -- quick spin (3.1.2): the big move needs SPIN_HOLD_FRAMES of holding. Native
    -- spin is suppressed without the move, while super spin is on, and during the
    -- L2 cooldown. The Dizzy Buzz trap (update_traps) drives the same address and
    -- OUTRANKS the spin: once a dizzy is live we hand off until the game itself
    -- zeroes 0x0A139C.
    local SPIN_LEVEL = get_spin_level()

    -- The spin button, read the way the game's charge code reads it (A.INPUT
    -- gives idle/garbage reads in-level).
    local spin_held = (mainmemory.read_u16_le(SPIN_PAD_WORD) & SPIN_PAD_BTN) ~= 0
    if spin_held then spin_streak = math.min(spin_streak + 1, 255) else spin_streak = 0; spin_consumed = false end

    -- L2 (3.1.2): end the spin where the dizzy would start, then a cooldown.
    -- Whether the spin finishes or a hit cuts it short, the moment 0x0A139C
    -- leaves the spin range is the end: zero it (no dizzy) and switch the spin
    -- off for SPIN2_COOLDOWN frames of unpaused play. A Dizzy Buzz trap owns
    -- 0x0A139C while it runs, so it is never cancelled.
    if SPIN_LEVEL==2 and dizzy_seq==0 and not dizzy_active then
        local sv = mainmemory.read_u32_le(0x0A139C)
        if sv >= 0x80000000 then sv = sv - 0x100000000 end
        if sv <= -200 then
            spin2_live = true
        elseif spin2_live and sv >= SPIN2_DIZZY_FROM then
            spin2_live = false
            if sv < 0 then mainmemory.write_u32_le(0x0A139C, 0) end
            spin2_cooldown = SPIN2_COOLDOWN
        end
    else
        spin2_live = false
    end
    -- The pause menu stops the clock.
    if spin2_cooldown > 0 and mainmemory.read_u8(A.PAUSE) == 0 then
        spin2_cooldown = spin2_cooldown - 1
    end

    -- Native spin enable (A.SPIN): blocked w/o the move, while super on, or during
    -- the L2 cooldown. (Not at L3 any more: a tap there is the quick spin.)
    if (not HAS_SPIN) or spin3_on or spin2_cooldown>0 then
        mainmemory.write_u32_le(A.SPIN, 0xFFFFFFFF); spin_restored=false
    elseif not spin_restored then
        mainmemory.write_u32_le(A.SPIN, 0x00000000); spin_restored=true
    end

    -- L2: the game charges normally (a tap lets go below full, which the game
    -- turns into the quick spin); once the button has been held for
    -- SPIN_HOLD_FRAMES, jump the charge to full. Before 3.1.2 this was a code
    -- patch at 0x04AD22 that filled it on the very first frame, so put that
    -- byte back if an older script or a savestate left it patched.
    if mainmemory.read_u32_le(0x04AD20) == 0x14000002 then mainmemory.write_u8(SPIN_L2_BYTE, 0x40) end
    if SPIN_LEVEL==2 and spin_streak>=SPIN_HOLD_FRAMES and not spin_consumed
       and spin2_cooldown==0 and dizzy_seq==0 and not dizzy_active then
        local cv = mainmemory.read_u32_le(0x0A139C)
        if cv > 0 and cv < 60 then mainmemory.write_u32_le(0x0A139C, 60) end
        spin_consumed = true
    end

    -- L3: HOLD the button for SPIN_HOLD_FRAMES to flip the super-spin toggle.
    if SPIN_LEVEL>=3 then
        if spin_streak>=SPIN_HOLD_FRAMES and not spin_consumed then
            if spin3_on then spin3_on=false
            -- Only ACTIVATE super spin while grounded (0x0B2214 == 0). It can be
            -- toggled off anytime, and once on it keeps running in the air (see the
            -- write block below) -- you just can't start it mid-jump.
            elseif mainmemory.read_u32_le(0x0A139C) ~= SPIN_DIZZY
                   and mainmemory.read_u8(0x0B2214) == 0 then spin3_on=true end
            spin_consumed = true
        end
    end

    -- Address ownership: dizzy sequence -> dizzy hands-off -> normal spin driving.
    if dizzy_seq>0 then
        if dizzy_seq>1 then mainmemory.write_u32_le(0x0A139C, 0)
        else mainmemory.write_u32_le(0x0A139C, SPIN_DIZZY); dizzy_active=true end
        dizzy_seq = dizzy_seq-1
    elseif dizzy_active then
        if mainmemory.read_u32_le(0x0A139C)==0 then dizzy_active=false end
    else
        -- Super spin runs whenever the toggle is on -- in the air too. Activation is
        -- gated to the ground in the toggle block above, so this only ever continues
        -- a ground-started spin; it never starts one mid-air. While the toggle is off
        -- at L3 the value is held at 0 so airborne Stomp isn't overridden.
        if spin3_on then
            mainmemory.write_u32_le(0x0A139C, SPIN_SUPER)
        elseif SPIN_LEVEL>=3 then
            mainmemory.write_u32_le(0x0A139C, 0)
        end
    end

    -- Spin UI: hidden when the player has no spin. A dizzy pops it and the UI
    -- lingers ~3s past the animation, so re-assert the learned hidden value while a
    -- dizzy is live AND for SPIN_UI_HOLD frames after it clears.
    if not HAS_SPIN then
        if dizzy_active or dizzy_seq>0 then
            spin_ui_hold = SPIN_UI_HOLD                         -- top up the tail
            if spin_ui_hidden ~= nil then mainmemory.write_u8(SPIN_UI_ADDR, spin_ui_hidden) end
        elseif spin_ui_hold > 0 then
            spin_ui_hold = spin_ui_hold - 1                     -- drain the 3s tail
            if spin_ui_hidden ~= nil then mainmemory.write_u8(SPIN_UI_ADDR, spin_ui_hidden) end
        else
            spin_ui_hidden = mainmemory.read_u8(SPIN_UI_ADDR)   -- learn hidden value
        end
    end

    -- Double jump
    --
    -- 0x049A04 is `lh $v0, 0x8E($s0)` -- a LOAD, not a branch. NOPing it (the old
    -- approach) disabled nothing; it just left a stale value in $v0, so whatever
    -- test followed ran on leftovers. That worked most of the time and leaked
    -- whenever timing or a different code path left a different value there,
    -- which is why mashing the jump button, or jumping near angled geometry,
    -- still produced a second jump. The instruction is now left intact.
    --
    -- The move is blocked at the INPUT instead, and only for a jump press that
    -- BEGINS in mid-air. That matters on three counts:
    --   * a press carried over from the ground is never touched, so the normal
    --     variable-height jump is unaffected. Holding X released for the whole
    --     airborne period reads as "player let go" and gives a short hop.
    --   * the jump state is never forced. Writing 0x0B2214 back to 0 was the
    --     original approach and it also cancelled Stomp's mid-air launch.
    --   * while the pause menu is open nothing is suppressed, so menu input works
    --     normally. A press made INSIDE the menu is then swallowed on resume,
    --     because by then it is only "held" and has no rising edge left to catch.
    -- Block (or restore) the double jump in the GAME'S code. Asserted every frame
    -- in both directions, like ledge grab and the visor, so nothing can strand it.
    if not HAS_DBL_JUMP then mainmemory.write_u32_le(DJ_GATE, DJ_GATE_LOCKED)
    else                     mainmemory.write_u32_le(DJ_GATE, DJ_GATE_UNLOCKED) end
    -- Always vanilla: see DJ_XGATE above. Repairs a savestate that captured the
    -- short-lived wrong patch, which otherwise blocks jumping outright.
    mainmemory.write_u32_le(DJ_XGATE, DJ_XGATE_VANILLA)

    if not HAS_DBL_JUMP and DJ_INPUT_FALLBACK then
        -- BUGFIX (could not jump off poles while owning Pole Climb): hanging on a
        -- pole is not "grounded", so jump~=0, and the fresh X press used to leap
        -- off looked exactly like a mid-air double jump and got swallowed. It only
        -- bit players who owned Pole Climb but NOT Double Jump, which is why it
        -- read as a pole-climb bug rather than a double-jump one.
        -- 0x0A1244 is the game's live pole-attachment state (0 = free, non-zero =
        -- attached; confirmed by disassembling the pole routine at 0x04B3A8), so
        -- use it to exempt pole jumps. The real double jump is still blocked: by
        -- the time Buzz is airborne the press is only HELD, so it has no rising
        -- edge left to catch -- the same reason a jump from the ground is safe.
        local on_pole = mainmemory.read_u32_le(A.POLE) ~= 0
        local dj_air = (jump ~= 0) and not on_pole
        local dj_pad = dj_pad_x()

        -- Debounced airborne latch. The raw jump state can flick back to 0 for a
        -- frame on sloped ground, which was one of the ways a second jump slipped
        -- through; the latch only clears after DJ_GROUND_HOLD consecutive
        -- grounded frames, so a one-frame flicker cannot reopen the window.
        if dj_air then DJ_GROUND_RUN = 0 else DJ_GROUND_RUN = DJ_GROUND_RUN + 1 end
        if dj_air then DJ_LATCHED = true
        elseif DJ_GROUND_RUN >= DJ_GROUND_HOLD then DJ_LATCHED = false end
        -- Drop the latch the instant Buzz grabs a pole, rather than waiting out
        -- DJ_GROUND_HOLD: otherwise a leap off within the first few frames of
        -- attaching would still be treated as a mid-air press and swallowed.
        if on_pole then DJ_LATCHED = false; DJ_SUPPRESSING = false end

        if mainmemory.read_u8(A.PAUSE) ~= 0 then
            -- Paused. Record whether X was ALREADY held when the menu opened, so
            -- a press carried in from before the pause is not mistaken for a menu
            -- press on resume. Let all menu input through untouched.
            if not DJ_PREV_PAUSED then DJ_X_AT_PAUSE = dj_pad end
            DJ_SUPPRESSING = false
            DJ_PREV_PAUSED = true
        else
            if DJ_PREV_PAUSED and dj_pad and (not DJ_X_AT_PAUSE)
               and (dj_air or DJ_LATCHED) then
                DJ_SUPPRESSING = true      -- X pressed in the menu, still held
            end
            DJ_PREV_PAUSED = false
            if dj_pad and (not DJ_PAD_PREV) and (dj_air or DJ_LATCHED) then
                DJ_SUPPRESSING = true      -- fresh press that began in mid-air
            end
            if not dj_pad then DJ_SUPPRESSING = false end
            if DJ_SUPPRESSING then
                -- Re-read: earlier blocks this frame may have written A.INPUT.
                local dj_in = mainmemory.read_u8(A.INPUT)
                if (dj_in & 0x40) == 0 then
                    pad_write(A.INPUT, dj_in | 0x40)
                end
            end
        end
        DJ_PAD_PREV = dj_pad
    else
        DJ_SUPPRESSING = false; DJ_PAD_PREV = false; DJ_LATCHED = false
        DJ_GROUND_RUN = 0; DJ_PREV_PAUSED = false; DJ_X_AT_PAUSE = false
    end

    -- The old NOP is gone, so make sure the real instruction is in place. This
    -- also repairs it if an older build of this script NOPed it earlier in the
    -- same session.
    if not dbljump_restored then
        mainmemory.write_u32_le(0x049A04,0x8602008E)
        dbljump_restored=true
    end

    -- Stomp
    if not HAS_STOMP then
        if jump~=0 and stomp>0 then mainmemory.write_u8(A.STOMP,0) end
    else
        if input~=223 then circle_was_up=true end
        if jump==0 then stomp_nudged=false end
        if jump~=0 and input==223 and circle_was_up and not stomp_nudged then
            mainmemory.write_u8(A.STOMP,1); stomp_nudged=true; circle_was_up=false
        end
    end

    -- Visor
    -- BUGFIX: the visor-activation gate is inlined TWICE (VISOR_OP_A/B above).
    -- Only copy A was ever patched, so copy B kept running and kept zeroing the
    -- player's velocity fields on an L1 press -- which is the "L1 double jump
    -- without the Visor" players reported. Both copies are patched now.
    -- NOTE: the A.INPUT suppression below cannot influence this path at all --
    -- the gate reads the button word at 0x0A12B4, not A.INPUT (0x0A3DDB). It is
    -- left in place because other code may still consume A.INPUT.
    if not HAS_VISOR then
        -- BUGFIX (L1 + X gave a double jump): this used to write
        -- `input + VISOR_L1_BIT`, where `input` is the copy taken at the TOP of
        -- update_moves. The double-jump block runs BEFORE this one and releases X
        -- by setting bit 0x40 in A.INPUT -- and this write then stamped the stale
        -- pre-suppression byte straight back down, un-releasing X. So holding L1
        -- while pressing X in mid-air cancelled the double-jump block every
        -- frame. Read-modify-write, and only ever touch our own bit.
        local cur = mainmemory.read_u8(A.INPUT)
        if (cur & LZ.VISOR_L1_BIT) == 0 then
            pad_write(A.INPUT, cur | LZ.VISOR_L1_BIT)
        end
        mainmemory.write_u32_le(VISOR_OP_A, 0x00000000)
        mainmemory.write_u32_le(VISOR_OP_B, 0x00000000)
        visor_restored=false
    else
        -- Asserted EVERY frame in BOTH directions (the ledge-grab pattern) so
        -- nothing -- a savestate load, an overlay reload -- can strand a NOP
        -- here and leave the Visor permanently dead. Two u32 writes is nothing.
        mainmemory.write_u32_le(VISOR_OP_A, VISOR_OP_A_REAL)
        mainmemory.write_u32_le(VISOR_OP_B, VISOR_OP_B_REAL)
        visor_restored=true
    end

    -- Ledge grab
    if not HAS_LEDGE then
        mainmemory.write_u32_le(A.LEDGE,MV.LEDGE_LOCKED)
        mainmemory.write_u32_le(0x04C31C,0x00000000)
        mainmemory.write_u32_le(0x04C308,0x00000000)
        mainmemory.write_u32_le(0x04C324,0x00000000)
    else
        mainmemory.write_u32_le(A.LEDGE,MV.LEDGE_UNLOCKED)
        mainmemory.write_u32_le(0x04C31C,0x02421023)
        mainmemory.write_u32_le(0x04C308,0x00431023)
        mainmemory.write_u32_le(0x04C324,0x0C01852F)
    end

    -- Pole climb
    -- BUGFIX: this used to write A.POLE (0x0A1244) directly -- FFFFFFFF to lock,
    -- 00000000 to unlock. But that address is the game's LIVE "attached to a
    -- pole" state, not a permission flag (see POLE_GATE above). The lock worked
    -- by accident; the unlock was the problem. A bare write of 0 means "not on a
    -- pole", so whenever that one-shot write landed while the player actually
    -- WAS on one -- any frame where HAS_POLE briefly read false and re-armed
    -- pole_restored -- it detached them mid-climb and left them stuck: unable to
    -- jump off. Patch the grab gate instead. Code, not live state, so it is safe
    -- to assert every frame in both directions and A.POLE is never touched.
    if not HAS_POLE then mainmemory.write_u32_le(POLE_GATE, POLE_GATE_LOCKED)
    else                 mainmemory.write_u32_le(POLE_GATE, POLE_GATE_UNLOCKED)
                         pole_restored=true end

    -- Pole vault
    if not HAS_VAULT then
        mainmemory.write_u32_le(A.VAULT,MV.VAULT_LOCKED)
        mainmemory.write_u32_le(0x04AFF4,0x00000000)
    elseif not vault_restored then
        mainmemory.write_u32_le(A.VAULT,MV.VAULT_UNLOCKED)
        mainmemory.write_u32_le(0x04AFF4,0x8E420008)
        vault_restored=true
    end

    -- Push
    if not HAS_PUSH then mainmemory.write_u32_le(A.PUSH,MV.PUSH_LOCKED)
    elseif not push_restored then mainmemory.write_u32_le(A.PUSH,MV.PUSH_UNLOCKED); push_restored=true end

    -- Rope sliding
    if not HAS_ROPE then mainmemory.write_u32_le(A.ROPE,MV.ROPE_LOCKED)
    elseif not rope_restored then mainmemory.write_u32_le(A.ROPE,MV.ROPE_UNLOCKED); rope_restored=true end
end

-- ── CUTSCENE TRAP (faithful port of ts2_traps.lua state machine) ──────────
function cs_save_states()
    CS.saved = {}
    for _,addr in ipairs(CUTSCENE_ADDRS) do
        CS.saved[addr] = mainmemory.read_u8(addr)
    end
end

function cs_restore_states()
    for _,addr in ipairs(CUTSCENE_ADDRS) do
        local orig = CS.saved[addr]
        if orig ~= nil then mainmemory.write_u8(addr, orig) end
    end
    if mainmemory.read_u8(SHARED_TRAP_CUTSCENE)==0 and not CS.pending then
        CS.saved = {}
    end
end

function cs_reset_flags()
    CS.active=false; CS.phase=0; CS.saw_boss_defeat=false; CS.zurg_saw_64=false
    CS.zurg_first_done=false; CS.cycles=0; CS.post_pending=false; CS.post_timer=0
    CS.armed_on_map=false; CS.entered_level=nil
    cs_unlock_speed()   -- restore the player's emulator speed
end

function cs_complete()
    cs_restore_states()
    cs_reset_flags()
    -- Dequeue the next pending cutscene trap (if any) so they chain.
    local q=mainmemory.read_u8(SHARED_TRAP_CUTSCENE)
    if q>0 then mainmemory.write_u8(SHARED_TRAP_CUTSCENE,q-1); CS.pending=true end
    -- 3.3.0: a Cutscene Trap plays as you enter a level, BEFORE the level loads,
    -- so the quick load (which never starts while a cutscene is up) missed the
    -- load entirely. Start it now if that's where we are: in a quick-load level
    -- and Buzz not in control yet. (A boss win's cutscene comes after Buzz has
    -- been playing, so it doesn't start one.)
    -- During a coin level's cutscene the level id is held at 0 (cs_force_level),
    -- so the level usually only reads as the real one again once the load after
    -- the cutscene starts: qs_update picks that up (qs.after_cs).
    if not CS.pending and qs_start and qs_enabled() and not qs.phase then
        local lv = mainmemory.read_u8(A.LEVEL)
        if (QS_COIN[lv] or QS_BOSS[lv]) and not buzz_moved then
            qs_start("enter"); qs.late = true; qs.last = lv
            ts2_debug("quick load: started after a cutscene")
        else
            qs.after_cs = true
        end
    end
end

function cs_trigger()
    cs_save_states()
    for _,addr in ipairs(CUTSCENE_ADDRS) do mainmemory.write_u8(addr,0) end
    CS.phase=1; CS.active=true; CS.trigger_timer=CUTSCENE_TRIGGER_WAIT
    CS.saw_boss_defeat=false; CS.zurg_saw_64=false; CS.zurg_first_done=false
    CS.cycles=0; CS.post_pending=false; CS.post_timer=0
end

function cs_freeze_input()
    pad_write(A.INPUT,255)
    pad_write(CS_START_ADDR,255)
end

-- ── CUTSCENE SPEED LOCK (Option C) ──────────────────────────────────────────
-- During a cutscene, hold the emulator at 100% speed. We only call
-- client.speedmode(100) when the speed is NOT already 100, so BizHawk's
-- "Speed: 100%" OSD message appears only if the player actually tries to change
-- it mid-cutscene — not every frame (which would spam the message on screen).
-- Reading the current speed isn't guaranteed across BizHawk versions, so the read
-- is defensive: if it fails, we fall back to setting 100% once per cutscene.
cs_speed_locked   = false   -- have we engaged the lock this cutscene?
cs_speed_prev     = nil     -- player's speed before the cutscene (to restore)
cs_speed_readable = nil     -- nil=unknown, true/false once probed

function cs_read_speed()
    -- Returns the current speed percent, or nil if it can't be read.
    local ok, cfg = pcall(client.getconfig)
    if ok and cfg ~= nil then
        local v = cfg.SpeedPercent
        if type(v)=="number" then return v end
    end
    return nil
end

function cs_lock_speed()
    if not cs_speed_locked then
        -- First frame of the lock: remember the player's speed so we can restore it.
        cs_speed_prev = cs_read_speed()
        cs_speed_readable = (cs_speed_prev ~= nil)
        cs_speed_locked = true
        if not cs_speed_readable then
            -- Speed isn't readable on this build: set 100% ONCE and don't re-assert
            -- (avoids OSD spam). Degrades to "set once" behaviour.
            pcall(client.speedmode, 100)
            return
        end
    end
    if cs_speed_readable then
        -- Only correct when it's drifted off 100 — keeps the OSD message away unless
        -- the player tries to change speed.
        local cur = cs_read_speed()
        if cur ~= nil and cur ~= 100 then
            pcall(client.speedmode, 100)
        end
    end
end

function cs_unlock_speed()
    if not cs_speed_locked then return end
    -- Restore the player's pre-cutscene speed if we know it and it wasn't 100.
    if cs_speed_readable and cs_speed_prev and cs_speed_prev ~= 100 then
        pcall(client.speedmode, cs_speed_prev)
    end
    cs_speed_locked = false
    cs_speed_prev = nil
end

-- Force A.LEVEL to the correct "cutscene level" value during a cutscene, per the
-- user's spec, so the game doesn't redirect the post-cutscene load to a wrong
-- level. Keyed by CS.entered_level (the real level captured at cutscene start).
--   Coin level        -> 0
--   Bomb's Away  (6)   -> 6   (boss, cutscene after fight)
--   Slime Time   (3)   -> 3   (boss, cutscene after fight)
--   Toy Barn Enc (9)   -> 9   (boss, cutscene after fight)
--   Zurg        (12)   -> 0 pre-fight, 12 post-fight (after saw_boss_defeat)
CUTSCENE_FORCE_BOSS = {
    [6] = 6,   -- Bomb's Away
    [3] = 3,   -- Slime Time
    [9] = 9,   -- Toy Barn Encounter
}
function cs_force_level()
    local el = CS.entered_level
    if el == nil then return end
    local forced
    if el == 12 then
        -- Zurg: 0 during the pre-fight cutscene, 12 during the post-fight cutscene.
        forced = CS.saw_boss_defeat and 12 or 0
    elseif CUTSCENE_FORCE_BOSS[el] then
        forced = CUTSCENE_FORCE_BOSS[el]   -- a boss (cutscene after fight)
    elseif COIN_LEVEL_IDS[el] then
        forced = 0                          -- coin level (cutscene before)
    end
    if forced ~= nil then
        mainmemory.write_u8(A.LEVEL, forced)
    end
end

-- Called on every level change (level is the NEW level id).
function cs_on_level_change(level)
    if BOSS_DEFEAT_SCREENS[level] and CS.active then
        CS.saw_boss_defeat = true
    end
    -- Once a real gameplay level loads, the trap is no longer "waiting on the map"
    -- — clear the guard so the normal map-cancel behaviour resumes afterward. Also
    -- zero the trigger_timer: it's a post-trigger settle for IN-LEVEL triggering,
    -- but a map-armed trap's cutscene plays right on entry, so we must be ready to
    -- detect cs_state immediately instead of ignoring it for up to 3 seconds.
    if CS.active and level>=1 and level<=15 then
        if CS.armed_on_map then CS.trigger_timer=0 end
        CS.armed_on_map = false
        -- Record the real entered level for cs_force_level. Captured here (on the
        -- level-change into a real 1-15 level) rather than at cutscene-start,
        -- because Zurg's pre-fight cutscene plays right at entry when A.LEVEL may
        -- still read the 0 transition value — which made the capture miss Zurg.
        CS.entered_level = level
    end
    if CS.active then
        local hover = mainmemory.read_u8(A.HOVER) or 0
        if CS.trigger_timer>0 then
            -- Still loading — don't run the cancellation checks.
        elseif level==MAP_LEVEL_ID and CS.saw_boss_defeat then
            CS.level_changed = true  -- keep trap alive across the defeat screen
        elseif level==MAP_LEVEL_ID and hover>=7 and CS.zurg_first_done and not CS.saw_boss_defeat then
            cs_restore_states(); cs_reset_flags()  -- left Zurg after pre-fight cs
        elseif level==MAP_LEVEL_ID and hover>=7 then
            if CS.pending then
                CS.pending=false; cs_reset_flags(); CS.saved={}
                mainmemory.write_u8(SHARED_TRAP_CUTSCENE,0)
            elseif CS.phase==1 or CS.phase==2 then
                cs_restore_states(); cs_reset_flags()  -- exited mid-cutscene
            end
        end
    end
end

-- Per-frame cutscene processing.
function update_cutscene(level)
    -- Publish whether a cutscene is ACTIVELY PLAYING (phases 1-2: input frozen,
    -- player watching) so both the client and the Lua's own detection pause.
    -- Earlier this also flagged the pending/queued state, which paused checks too
    -- broadly (checks stopped even when no cutscene was on screen). It is the
    -- Publish whether a cutscene is ACTUALLY ON SCREEN so the client (and our own
    -- collectible detection) pause only during real playback. This must be gated
    -- on the GAME's cutscene-state byte (0x00E065 reads 32 or 64 while a cutscene
    -- plays, 0 otherwise) — NOT on our phase machine. Phase 1 is the "waiting for
    -- a cutscene to start" state (input isn't even frozen yet), so flagging it
    -- paused all client code for the entire, possibly indefinite, wait — which is
    -- what froze checks/coinsanity/Rex the instant a cutscene trap was received.
    local cs_now = mainmemory.read_u8(CUTSCENE_STATE_ADDR)
    CS_PLAYING = CS.active and (cs_now==32 or cs_now==64)
    mainmemory.write_u8(0x1FE97E, CS_PLAYING and 1 or 0)

    -- Decrement the load-settle trigger timer.
    if CS.trigger_timer>0 then CS.trigger_timer=CS.trigger_timer-1 end

    -- Post-cutscene level-ID check timer.
    if CS.post_pending then
        if CS.post_timer>0 then
            CS.post_timer=CS.post_timer-1
        else
            CS.post_pending=false
            -- Only Zurg pre-fight reaches here now. Mark it done and wait for the
            -- post-fight cutscene (which fires after saw_boss_defeat). Re-zero the
            -- flags so the post-fight cutscene's seen-flag is 0 when the game checks
            -- it — otherwise the second Zurg cutscene is treated as already-seen and
            -- skipped.
            if CS.entered_level==12 then
                CS.zurg_first_done=true
                for _,addr in ipairs(CUTSCENE_ADDRS) do mainmemory.write_u8(addr,0) end
            else
                cs_complete()
            end
        end
    end

    if not CS.active then
        local q=mainmemory.read_u8(SHARED_TRAP_CUTSCENE)
        if CS.pending or q>0 then
            -- Fire only on the map (16) AND once the cursor is settled on a real
            -- level (hover>=7). In-level firing, or firing at hover==0 on map
            -- arrival, both warp. cs_trigger zeros only the selected level's flag.
            if level==MAP_LEVEL_ID and (mainmemory.read_u8(A.HOVER) or 0) >= 7 then
                if not CS.pending and q>0 then mainmemory.write_u8(SHARED_TRAP_CUTSCENE,q-1) end
                CS.pending=false
                cs_trigger()
            end
        end
    else
        local cs_state=mainmemory.read_u8(CUTSCENE_STATE_ADDR)
        if CS.phase==1 then
            -- Zurg inter-cutscene window: after the pre-fight cutscene (zurg_first_done)
            -- and before the post-fight one (saw_boss_defeat), keep the seen-flags
            -- zeroed so the post-fight cutscene isn't treated as already-seen. A
            -- one-shot zero can be clobbered by the game re-setting the flag, so
            -- re-assert every frame. zurg_first_done is set only in the Zurg path.
            -- Guarded to NOT run on the map (level 16) — zeroing flags on the map
            -- warps; if the player leaves Zurg to the map, the cancel branch handles it.
            if CS.zurg_first_done and not CS.saw_boss_defeat and level~=MAP_LEVEL_ID then
                for _,addr in ipairs(CUTSCENE_ADDRS) do mainmemory.write_u8(addr,0) end
            end
            if CS.trigger_timer==0 and (cs_state==32 or cs_state==64) then
                cs_freeze_input(); CS.phase=2
            end
        elseif CS.phase==2 then
            cs_freeze_input()
            cs_lock_speed()   -- hold emulator at 100% during the cutscene (Option C)
            -- Force the level ID to the correct value DURING the cutscene so the
            -- game doesn't redirect the post-cutscene load to the wrong level.
            cs_force_level()
            if CS.level_changed then
                CS.level_changed=false
            else
                if cs_state==64 then CS.zurg_saw_64=true end
                if cs_state==0 and CS.zurg_saw_64 then
                    CS.zurg_saw_64=false
                    CS.cycles=CS.cycles+1
                    if CS.saw_boss_defeat then
                        -- Boss cutscene (after defeat): complete.
                        cs_complete()
                    elseif CS.entered_level==12 and CS.cycles==1 then
                        -- Zurg pre-fight (first of two cutscenes): wait for the
                        -- second via post_pending. Only Zurg legitimately has a
                        -- two-cutscene sequence with a level transition between.
                        -- (Use entered_level, not level — level is forced during
                        -- the cutscene.)
                        CS.post_pending=true; CS.post_timer=POST_CS_WAIT; CS.phase=1
                    else
                        -- Normal/coin-level single cutscene: complete IMMEDIATELY.
                        cs_complete()
                    end
                end
            end
        end
    end
end

function update_traps(level)
    -- Narrow vision
    local narrow_q=mainmemory.read_u8(SHARED_TRAP_NARROW)
    if narrow_q>0 and not narrow_active then
        mainmemory.write_u8(SHARED_TRAP_NARROW,narrow_q-1)
        narrow_active=true; narrow_frames=NARROW_DURATION
    end
    if narrow_active then
        -- Write the narrow-vision (letterbox) value EVERY frame, not just once.
        -- The game reuses this same letterbox when talking to NPCs (e.g. Rex),
        -- which would otherwise reset it and cancel the trap early. Re-asserting
        -- it each frame keeps the trap going through any dialog until its timer
        -- expires.
        mainmemory.write_u8(A.NARROW_VIS,115)
        narrow_frames=narrow_frames-1
        if narrow_frames<=0 then narrow_active=false end
    end

    -- Freeze buzz
    local freeze_q=mainmemory.read_u8(SHARED_TRAP_FREEZE)
    if freeze_q>0 and not freeze_active then
        mainmemory.write_u8(SHARED_TRAP_FREEZE,freeze_q-1)
        freeze_active=true; freeze_frames=FREEZE_DURATION
    end
    if freeze_active then
        -- Re-assert the freeze value EVERY frame (the original trap module does
        -- this too). Writing once let the game clear it and unfreeze early. Also
        -- freeze the controller input (255 = no buttons) like the original, so the
        -- player genuinely can't act during the freeze.
        mainmemory.write_u8(A.FREEZE,2)
        pad_write(A.INPUT,255)
        freeze_frames=freeze_frames-1
        if freeze_frames<=0 then mainmemory.write_u8(A.FREEZE,0); freeze_active=false end
    end

    -- Invincible enemies
    local invince_q=mainmemory.read_u8(SHARED_TRAP_INVINCIBLE)
    if invince_q>0 and not invince_active then
        mainmemory.write_u8(SHARED_TRAP_INVINCIBLE,invince_q-1)
        mainmemory.write_u32_le(A.INVINCE,0x00000000)
        invince_active=true; invince_frames=INVINCE_DURATION
    end
    if invince_active then
        invince_frames=invince_frames-1
        if invince_frames<=0 then
            mainmemory.write_u32_le(A.INVINCE,0xA602007A)
            invince_active=false
        end
    end

    -- Damage Buzz trap
    local damage_q=mainmemory.read_u8(SHARED_TRAP_DAMAGE)
    if damage_q>0 then
        mainmemory.write_u8(SHARED_TRAP_DAMAGE,damage_q-1)
        local health=hp_read()
        if health>1 then
            hp_write(math.max(1,health-3))
            mainmemory.write_u8(A.BUZZ_IFRAME,0)
            mainmemory.write_u8(A.HEALTH_UI,88)
            -- 3.3.0: and it sounds like a hit (sfx 26, Buzz taking damage).
            if TS2X then pcall(TS2X.play, 26) end
        end
    end

    -- Dizzy Buzz trap: cancel super spin, then run the clear-then-dizzy sequence
    -- (driven by the spin block in update_moves). Dizzy outranks spin level 3.
    -- Queue byte 0x1FFFD2 (SHARED_TRAP_DIZZY); client pushes, we consume here.
    local dizzy_q = mainmemory.read_u8(0x1FFFD2)
    if dizzy_q > 0 then
        mainmemory.write_u8(0x1FFFD2, dizzy_q - 1)
        spin3_on = false
        spin_consumed = true
        dizzy_seq = SPIN_DIZZY_CLEAR + 1
    end

    -- Cutscene trap state machine runs every frame in the main loop (it must run
    -- on the map and boss-defeat screens too), not here.

    -- Death link RECEIVE only. The client detects our own death by reading
    -- Buzz's health directly and sends the Bounce; it writes SHARED_DEATH_LINK
    -- only when ANOTHER player dies. The Lua must NOT write this address on our
    -- own death — doing so created a self-kill loop. We only consume incoming
    -- deaths here.
    local dl_q = mainmemory.read_u8(SHARED_DEATH_LINK)
    if dl_q>0 and is_death_link() and DEATH_PHASE==0 and level>=1 and level<=15 then
        -- Kill Buzz: HP(0x0B221E)=255, state(0x0A155C)=255, death-anim(0x0A136E)=2.
        -- Gated to a playable level so a death arriving on the map/Level Select
        -- stays queued and applies once the player is back in gameplay.
        mainmemory.write_u8(SHARED_DEATH_LINK, dl_q-1)
        -- If Never Game Over is on and Buzz is out of lives, a normal kill here
        -- would force a Game Over (death link bypassing the QOL). Instead run the
        -- NGO rescue: boot to the map (0x0A135E=1) with 5 lives + full health and
        -- write 5 to the result byte 0x0A136E. No death-freeze is needed since
        -- Buzz isn't actually dying.
        if is_never_game_over() and mainmemory.read_u8(A.BUZZ_LIVES)==0 then
            mainmemory.write_u8(0x0A135E, 1)
            mainmemory.write_u8(0x0A136E, 5)
            mainmemory.write_u8(A.BUZZ_LIVES, 5)
            hp_write(full_hp())
        else
            hp_write(255)
            mainmemory.write_u8(0x0A155C, 255)
            mainmemory.write_u8(0x0A136E, 2)
            if TS2X then TS2X.play(21) end   -- 3.2.0: Buzz's death cry
            dl_kill_applied = true   -- Lives Carry More Weight may spare this one
            DEATH_PHASE    = 1
            DEATH_A_FRAMES = 0
        end
    end

    -- Death sequence. While the death animation plays (0x0A136E==2) we freeze Buzz
    -- (freeze flag + movement input 0x0A3DDA) and hold his i-frame timer (0x0B221C)
    -- at 255 so nothing can damage him mid-death. The instant he comes back
    -- (0x0A136E returns to 0) we release the freeze and write the i-frame timer to
    -- 90 once, then let the game decay it naturally. Freeze writes are gated to
    -- playable levels so we never block input on the map or a loading screen; the
    -- backstop bails out if the anim byte somehow never clears.
    if DEATH_PHASE==1 then
        if mainmemory.read_u8(0x0A136E)==0 then
            mainmemory.write_u8(A.FREEZE, 0)
            mainmemory.write_u8(0x0B221C, 90)
            DEATH_PHASE = 0
        else
            if level>=1 and level<=15 then
                mainmemory.write_u8(A.FREEZE, 2)
                pad_write(0x0A3DDA, 255)
                mainmemory.write_u8(0x0B221C, 255)
            end
            DEATH_A_FRAMES = DEATH_A_FRAMES + 1
            if DEATH_A_FRAMES >= 600 then
                mainmemory.write_u8(A.FREEZE, 0)
                DEATH_PHASE = 0
            end
        end
    end

    -- Filler: Invincible Buzz (15 seconds of i-frames). Only ticks inside a
    -- playable level. Death link takes PRIORITY: if a death is being processed
    -- (DEATH_PHASE~=0) or an incoming death-link is queued, cancel invincibility
    -- so the death lands.
    if level>=1 and level<=15 then
        local dl_incoming = is_death_link() and mainmemory.read_u8(SHARED_DEATH_LINK) > 0
        if DEATH_PHASE~=0 or dl_incoming then
            buzz_invince_frames = 0
        else
            if buzz_invince_frames<=0 then
                local q = mainmemory.read_u8(SHARED_INVINCIBLE_BUZZ)
                if q>0 then
                    mainmemory.write_u8(SHARED_INVINCIBLE_BUZZ, q-1)
                    buzz_invince_frames = INVINCE_BUZZ_FRAMES
                end
            end
            if buzz_invince_frames>0 then
                mainmemory.write_u8(A.BUZZ_IFRAME, 10)
                buzz_invince_frames = buzz_invince_frames - 1
            end
        end
    else
        buzz_invince_frames = 0
    end

    -- QOL: Start every level with full health. on_level_change arms a short
    -- window (full_health_frames); we assert HP=14 across it so the write lands
    -- AFTER the level finishes loading (a single write on the change frame is
    -- overwritten by the load). Yields to a death-link death so it can't revive.
    if full_health_frames>0 then
        if level>=1 and level<=15 then
            full_health_frames = full_health_frames - 1
            if is_start_full_health() and DEATH_PHASE==0 then
                hp_write(full_hp())
            end
        else
            full_health_frames = 0
        end
    end

    -- QOL: Never Game Over. In a playable level, if Buzz is out of lives and his
    -- health hits 0, boot him to the map (0x0A135E=1) with 5 lives and full
    -- health instead of a game over. One-shot per drain (re-armed when HP>0).
    -- 4.0.0 (#40): a death that doesn't empty the health first -- falling off
    -- the elevator in The Evil Emperor Zurg costs a life at once -- never reads
    -- health 0, so it is caught when the death animation starts (0x0A136E turns
    -- 2) instead. The lives are taken from the frame BEFORE it started, in case
    -- the game takes the life on the same frame, so a death on any other life
    -- still respawns normally. A DeathLink kill has its own rescue above.
    if is_never_game_over() and level>=1 and level<=15 then
        local ngo_lives  = mainmemory.read_u8(A.BUZZ_LIVES)
        local ngo_health = hp_read()
        local ngo_anim   = mainmemory.read_u8(0x0A136E)
        local ngo_fall   = ngo_anim==2 and ngo_prev_anim~=2 and ngo_last_lives==0
                           and DEATH_PHASE==0
        ngo_prev_anim = ngo_anim
        if ngo_anim~=2 then ngo_last_lives = ngo_lives end
        if (ngo_lives==0 and ngo_health==0) or ngo_fall then
            if ngo_armed then
                ngo_armed = false
                mainmemory.write_u8(0x0A135E, 1)
                -- Write 5 (not 1) to the result byte: 5 is safe in every level
                -- type incl. bosses and coin levels, whereas 1 made a boss fight
                -- register as WON.
                mainmemory.write_u8(0x0A136E, 5)
                mainmemory.write_u8(A.BUZZ_LIVES, 5)
                hp_write(full_hp())
            end
        else
            ngo_armed = true
        end
    end

    -- Challenge (3.1.0): health cap, Rechargeable invincibility, Lives Carry
    -- More Weight. After the death link and NGO blocks so it sees their writes.
    challenge_tick(level)

    -- Filler: Extra life
    local life_q=mainmemory.read_u8(SHARED_EXTRA_LIFE)
    if life_q>0 then
        mainmemory.write_u8(SHARED_EXTRA_LIFE,life_q-1)
        local lives=mainmemory.read_u8(A.BUZZ_LIVES)
        mainmemory.write_u8(A.BUZZ_LIVES,math.min(9,lives+1))
        mainmemory.write_u8(A.LIVES_UI,88)
    end

    -- Filler: Health up
    local hp_q=mainmemory.read_u8(SHARED_HEALTH_UP)
    if hp_q>0 then
        mainmemory.write_u8(SHARED_HEALTH_UP,hp_q-1)
        local health=hp_read()
        local full=full_hp()
        if health>0 and health<full then
            hp_write(math.min(full,health+4))
            mainmemory.write_u8(A.BUZZ_IFRAME,30)
            mainmemory.write_u8(A.HEALTH_UI,88)
        end
    end
end

function update_boss(level)
    local hp=mainmemory.read_u8(A.BOSS_HP)
    local defeats=mainmemory.read_u8(SHARED_BOSS_DEFEATS)
    if level==6 then
        -- Bombs Away (2.3.2): armed the way Toy Barn Encounter is -- by a REAL HIT.
        --
        -- Probe runs (ts2_bombs_probe.lua, three fights) settled it: 0x0C2F1A IS
        -- Bombs Away's HP. It reads 0 through the load, jumps to 20 about 5.7 s in
        -- (before Buzz can move), then only ever steps DOWN as the boss is hit --
        -- by however much that attack does (20->19, 20->16, 19->15, 14->10 ...) --
        -- and finally to 0. "Seen above 0, then 0" was not enough: anything that
        -- reads 0 after a non-zero flicker fired the defeat, which is how the
        -- rewards went out the moment the boss spawned.
        --
        -- Now: after Buzz has moved, HP must step down between two live readings
        -- (positive -> smaller positive) before a 0 counts. Load garbage snaps
        -- between 0 and a value; it never makes that step. Any attack, any damage.
        if hp>0 then bombs_seen_alive=true end
        if (defeats&(1<<0))==0 and buzz_moved then
            if hp>0 then boss_started.bombs=true end
            if boss_started.bombs and bombs_last_hp>0 and hp>0 and hp<bombs_last_hp then
                bombs_real_hit=true
            end
            bombs_last_hp=hp
            if boss_started.bombs and bombs_real_hit and hp==0 and not boss_defeated then
                boss_defeated=true
                mainmemory.write_u8(SHARED_BOSS_DEFEATS, defeats|(1<<0))
                boss_lua_mask = boss_lua_mask | (1<<0)
                ts2_debug("boss defeat detected: Bombs Away (bit 0) at level="..level..", hp="..hp)
            end
        end
    elseif level==3 then
        -- Slime Time: arm on a CONFIDENT-alive reading AND only once the level has
        -- actually started (buzz_moved). Slime's HP jumps straight 99 -> 0, and the
        -- game shows HP transients during the load before Buzz spawns; requiring
        -- buzz_moved (real gameplay) plus a clearly-high value (>=50) keeps a
        -- load-window transient from arming and firing a false early defeat.
        if (defeats&(1<<1))==0 and buzz_moved then
            if hp>=50 then boss_started.slime=true end
            if boss_started.slime and hp==0 and not boss_defeated then
                boss_defeated=true
                mainmemory.write_u8(SHARED_BOSS_DEFEATS, defeats|(1<<1))
                boss_lua_mask = boss_lua_mask | (1<<1)
                ts2_debug("boss defeat detected: Slime Time (bit 1) at level="..level..", hp="..hp)
            end
        end
    elseif level==9 then
        -- Toy Barn Encounter: THE boss that sent early. Its HP byte snaps 26 <-> 0
        -- during the load, before Buzz spawns, and 26 is ALSO the real spawn HP --
        -- so a plain "saw high, then saw 0" gate (Slime's approach) fired on the
        -- load flicker instead of the real kill.
        --
        -- The clean signal: confirm the real fight the way the player does. The
        -- first hit always steps HP DOWN by one (26 -> 25), no matter the attack,
        -- and every subsequent phase steps down too (trace showed 26 -> ... -> 17
        -- -> 13 -> 9 -> 0, each value held for hundreds of frames). The load
        -- garbage only ever snaps 26 -> 0 or 0 -> 26; it can NEVER produce a
        -- positive-to-smaller-positive step. So a single such step is proof the
        -- fight is genuinely underway, and only then does hp==0 count as a defeat.
        -- This arms instantly on the first hit and needs no timing threshold.
        if (defeats&(1<<2))==0 and buzz_moved then
            if hp>=20 then boss_started.toybarn=true end
            if boss_started.toybarn and toybarn_last_hp>0 and hp>0
               and hp<toybarn_last_hp then
                toybarn_real_hit=true          -- HP stepped down between two live reads
            end
            toybarn_last_hp=hp
            if boss_started.toybarn and toybarn_real_hit and hp==0 and not boss_defeated then
                boss_defeated=true
                mainmemory.write_u8(SHARED_BOSS_DEFEATS, defeats|(1<<2))
                boss_lua_mask = boss_lua_mask | (1<<2)
                ts2_debug("boss defeat detected: Toy Barn Encounter (bit 2) at level="..level..", hp="..hp)
            end
        end
    elseif level==12 then
        -- Evil Emperor Zurg: defeat is hp<=9 (not hp==0). Arm via the level-load
        -- system (buzz_moved) rather than an HP reading: Zurg's HP always reaches
        -- <=9 before the post-fight cutscene, and arming on a clean hp>9 frame was
        -- unreliable around the entry/cutscene window (the 'missed first time' bug).
        -- buzz_moved means the load finished and gameplay started, so the load-window
        -- HP garbage is over and Zurg reads his real HP (starts at 29); from then on
        -- any hp<=9 is the real defeat.
        if (defeats&(1<<3))==0 then
            if buzz_moved then boss_started.zurg=true end
            if boss_started.zurg and hp<=9 and not boss_defeated then
                boss_defeated=true
                mainmemory.write_u8(SHARED_BOSS_DEFEATS, defeats|(1<<3))
                boss_lua_mask = boss_lua_mask | (1<<3)
                ts2_debug("boss defeat detected: Zurg (bit 3) at level="..level..", hp="..hp)
            end
        end
    elseif level==15 then
        local hp2=mainmemory.read_u8(A.PROSP2)
        local hp3=mainmemory.read_u8(A.PROSP3)
        if not boss_defeated then
            if hp<=28 and hp>0 and hp2<=28 and hp2>0 and hp3<=28 and hp3>0 then
                prosp_loading=true
            end
            if prosp_loading and hp<=9 and hp2<=9 and hp3<=9 then
                boss_defeated=true
            end
        end
    end
end

function update_potato(level)
    if buzz_moved and not gadgets_written then
        gadgets_written=true
        if PARTS[level] then
            part_watched=true
        end
    end

    -- Apply gadget state only when its ownership CHANGES (not every frame).
    -- Writing the gadget container/hitbox addresses every single frame corrupted
    -- game memory when Hamm's room in Al's Toy Barn loaded (those addresses get
    -- reused there) and crashed the game. Applying on entry and again only when
    -- the client flips the "you own this" flag gives the same result (usability
    -- written when the item arrives) without the constant writes.
    if buzz_moved then
        for shared_addr,gadget in pairs(GADGETS) do
            if gadget.level==level then
                local owned = mainmemory.read_u8(shared_addr)==1 and 1 or 0
                -- 3.2.0: an owned gadget's boxes are only taken away once the
                -- level has actually built the pickup (a hitbox reads its
                -- "present" value), the same wait the luggage has. Done earlier
                -- (a load that ran long), the level built the boxes again
                -- afterwards and they stayed for the whole visit. Until then
                -- this simply tries again next frame.
                local ready = owned==0 or gadget_present(gadget)
                if ready and buzz_spawn.gadget_applied[shared_addr] ~= owned then
                    buzz_spawn.gadget_applied[shared_addr] = owned
                    if owned==1 then unlock_gadget(gadget) else write_gadget(gadget) end
                end
                -- Re-assert usability EVERY frame: owned gadgets stay usable
                -- (the game resets usability on level load), and UN-owned gadgets
                -- stay locked (the game can re-open a level's native Potato-Head
                -- gadget after entry -- our one-time entry lock isn't enough).
                if owned==1 then assert_gadget_usable(gadget)
                else assert_gadget_unusable(gadget) end
            end
        end
    end

    -- Potato Head's MODEL (3.0.0): once his part has been given back he should
    -- wear it. The game only remembers that for the visit you gave it in, so on
    -- any later visit he stood there without it until you talked to him (which
    -- is the only place update_model ran). Put it back as soon as the level is
    -- live. Written only when the byte differs, so this is one read a frame.
    if buzz_moved and PARTS[level] and MODEL_ADDRS[level] then
        local given = potato_exchanged_latch[level] or
            ((mainmemory.read_u8(SHARED_DESPAWN_PART_EXCH) & (PART_SEED_BIT[level] or 0)) ~= 0)
        if given then
            for _,e in ipairs(MODEL_ADDRS[level]) do
                if mainmemory.read_u8(e.addr) ~= e.val then mainmemory.write_u8(e.addr, e.val) end
            end
        end
    end

    -- Potato Head UI: show the "give me my part" prompt ONLY when the player
    -- actually HAS the part (received it) AND hasn't given it back yet
    -- (exchanged). Otherwise force it off. We read the persistent flags every
    -- frame so it's correct on entry, on receipt, and after exchanging — and so
    -- a stale UI the game turns on gets cleared when we don't have the part or
    -- already turned it in.
    if buzz_moved and PARTS[level] then
        local part=PARTS[level]
        -- KEEP THE MISSING-PART PICKUP COLLECTABLE: giving Potato Head a part makes
        -- the game mark his level's gadget unlocked (bit in 0x0A1154) and tear down
        -- the world pickup. The "Missing X" pickup is a SEPARATE AP check, so while
        -- it hasn't been collected yet we clear that gadget's unlock bit, which
        -- makes the game re-spawn the pickup. "Collected" is read from the server
        -- seed (survives resets) OR our session latch — never the garbage-prone
        -- collected_flag. Once the Missing check is done we leave the bit alone.
        local gbit = PART_GADGET_BIT[level]
        if gbit then
            local seed = mainmemory.read_u8(SHARED_DESPAWN_PART)
            local missing_done = ((seed & (PART_SEED_BIT[level] or 0)) ~= 0)
                or potato_collected_latch[level]
            local own_addr = NATIVE_GADGET_OWN[level]
            local own_native = own_addr and mainmemory.read_u8(own_addr)==1
            -- Clear the native gadget-unlock bit UNLESS you both own this level's
            -- gadget item AND have collected its Missing pickup. Keeps the Missing
            -- pickup spawnable AND stops the game natively granting the gadget when
            -- you don't own the item (the Rocket-Boots-in-Toy-Barn leak). Owned
            -- gadgets stay usable via the apply loop regardless of this bit.
            if not (own_native and missing_done) then
                local cur = mainmemory.read_u8(GADGET_UNLOCK_ADDR)
                if (cur & gbit) ~= 0 then
                    mainmemory.write_u8(GADGET_UNLOCK_ADDR, cur & (~gbit & 0xFF))
                end
            end
        end
        local received  = mainmemory.read_u8(part.received_flag)==1
        local seedbit_e = PART_SEED_BIT[level] or 0
        local exchanged = part_exchanged or potato_exchanged_latch[level]
            or (mainmemory.read_u8(SHARED_DESPAWN_PART_EXCH) & seedbit_e) ~= 0
        -- Latch the exchanged state for the session once seen, so a corrupted
        -- read on a later frame can't turn the prompt back on.
        if exchanged then potato_exchanged_latch[level]=true end
        -- "Collected" comes from our session latch OR the server seed (both
        -- reliable) — NOT the garbage-prone collected_flag. When collected, keep
        -- the pickup hidden AND re-assert collected_flag=1 every frame so the
        -- client reliably reads it (game RAM can overwrite that byte with garbage).
        local seedbit2 = PART_SEED_BIT[level] or 0
        local is_collected = potato_collected_latch[level]
            or (mainmemory.read_u8(SHARED_DESPAWN_PART) & seedbit2) ~= 0
        if is_collected then
            mainmemory.write_u8(part.collected_flag,1)
            hide_part(level)
        end
        if received and not exchanged then
            mainmemory.write_u8(A.POTATO_UI,255)
        else
            mainmemory.write_u8(A.POTATO_UI,0)
        end
    end

    -- Toy COLLECTION detection FIRST (before write_toys re-hides anything): when
    -- the player picks up a toy the game sets its addr to 0; we latch that into
    -- our mask and write the shared collected mask so the client sends the check.
    if buzz_moved and TOYS[level] then
        -- OR in the server's despawn seed (collected toys from checked_locations,
        -- published one-direction by the client) so prior-session toys stay hidden
        -- across resets. Safe: the client never reads this seed back.
        toy_collected_masks[level]=(toy_collected_masks[level] or 0)
            | mainmemory.read_u8(SHARED_DESPAWN_TOY)
        for i,toy in ipairs(TOYS[level]) do
            local bit=2^(i-1)
            local already=(toy_collected_masks[level]&bit)~=0
            -- 3.2.0: a toy only counts as picked up once it has been seen in
            -- the level this visit (non-zero), so a level that isn't fully
            -- loaded yet (every toy reading 0) can't send them all.
            TS2_TOY_SEEN = TS2_TOY_SEEN or {}
            if TS2_TOY_SEEN.level ~= level or TS2_TOY_SEEN.gen ~= ts2_level_visit then
                TS2_TOY_SEEN = { level = level, gen = ts2_level_visit }
            end
            if mainmemory.read_u8(toy.addr)~=0 then TS2_TOY_SEEN[i]=true end
            local lab_ok = TS2_TOY_SEEN[i] == true
            -- Logic Lab: it loads savestates where a toy is already gone, so
            -- "seen" also carries across its loads.
            if TS2_LOGIC_LAB then
                LAB_TOY_SEEN = LAB_TOY_SEEN or {}
                if mainmemory.read_u8(toy.addr)~=0 then LAB_TOY_SEEN[level*16+i]=true end
                lab_ok = lab_ok or LAB_TOY_SEEN[level*16+i] == true
            end
            if not already and lab_ok and mainmemory.read_u8(toy.addr)==0 then
                toy_collected_masks[level]=toy_collected_masks[level]|bit
                mainmemory.write_u8(SHARED_TOY_COLLECTED[level],toy_collected_masks[level])
            end
        end
    end

    if buzz_moved and TOYS[level] and SHARED_TOY_RECEIVED[level] then
        -- Refresh the received-toy count EVERY frame (not once on entry): the
        -- client may write it after we enter, or you may receive a toy while
        -- already standing in the level. Clamp obvious garbage (a received count
        -- can't exceed the level's toy count).
        local rc=mainmemory.read_u8(SHARED_TOY_RECEIVED[level])
        if rc>#TOYS[level] then rc=0 end
        toy_received_counts[level]=rc
        if not toys_written then toys_written=true end
        write_toys(level)
        toy_jingle(level, rc)
    end

    if part_watched and buzz_moved and PARTS[level] and not potato_collected_latch[level]
       and sanity_load_timer >= SANITY_LOAD_WAIT then
        local part=PARTS[level]
        -- Already collected per the SERVER (survives resets)? Then never re-detect.
        local seedbit = PART_SEED_BIT[level] or 0
        local server_collected = (mainmemory.read_u8(SHARED_DESPAWN_PART) & seedbit) ~= 0
        -- A genuine physical-pickup collection happens during FREE MOVEMENT, never
        -- while a dialog is open. Giving Potato Head the part happens inside his
        -- dialog; the dialog guard keeps that from being seen as a pickup.
        local dialog_now = mainmemory.read_u32_le(A.DIALOG_OPEN)~=0
        -- SEEN-PRESENT guard: only believe a "collected" (hitbox==0) reading if we
        -- first observed the part actually PRESENT (a hitbox byte non-zero) this
        -- visit, so a hitbox that merely reads 0 (not spawned / reused addr) can't
        -- false-fire a phantom check.
        if not part_seen_present[level] then
            for _,h in ipairs(part.hitbox) do
                if mainmemory.read_u8(h.addr)~=0 then part_seen_present[level]=true break end
            end
        end
        -- NOTE: we deliberately do NOT gate on part.collected_flag / exchanged_flag
        -- here — those RAM addresses read garbage (128/255), which was BLOCKING
        -- legitimate collection. Reliable signals only: seen-present, not in a
        -- dialog, not already collected (server seed), and the hitbox going to 0.
        -- Debounce so a transient 0 during load can't fire.
        if part_seen_present[level] and not dialog_now and not server_collected
           and is_part_collected(level) then
            potato_collect_streak[level]=(potato_collect_streak[level] or 0)+1
        else
            potato_collect_streak[level]=0
        end
        if (potato_collect_streak[level] or 0) >= POTATO_COLLECT_HOLD then
            mainmemory.write_u8(part.collected_flag,1)
            potato_collected_latch[level]=true
            mainmemory.write_u8(A.POTATO_UI,0)
            hide_part(level)
        end
    end


    local dialog_open2=mainmemory.read_u32_le(A.DIALOG_OPEN)~=0
    if dialog_open2 and not dialog_was_open then
        local bytes=read_dialog_bytes(40)
        -- Is this part already turned in? Trust the session latch and the
        -- server-restored exchanged flag (the client rewrites it from checked
        -- "Give Potato Head His X" locations on connect), NOT the game's own
        -- state — the game forgets the exchange on reload and would re-show the
        -- "find my missing part" offer.
        local already_given = PARTS[level] and (potato_exchanged_latch[level] or
            ((mainmemory.read_u8(SHARED_DESPAWN_PART_EXCH) & (PART_SEED_BIT[level] or 0)) ~= 0))
        if PARTS[level] then
            local sig=DIALOG_SIGNATURES.potato_uncollected[level]
            if sig and match_sig(bytes,sig) then
                if already_given then
                    -- Already gave him the part: show the post-gift dialog instead
                    -- of re-offering. Mark the latch so it stays consistent.
                    potato_exchanged_latch[level]=true
                    local idx=potato_collected2_idx[level]
                    write_dialog(NEW_DIALOG.potato_collected2[idx])
                    update_model(level)
                    mainmemory.write_u8(A.POTATO_UI,0)
                else
                    local line = potato_offer_for(level)
                    write_dialog(line or NEW_DIALOG.potato_uncollected[level])
                    -- Tell the client whose offer was just read, as the toy
                    -- owners do. It decides whether that becomes a hint.
                    if line then mainmemory.write_u8(POTATO_HINT_LVL, level) end
                end
            end
        end
        if PARTS[level] and match_sig(bytes,DIALOG_SIGNATURES.potato_collected1) then
            write_dialog(potato_thanks_for(level) or NEW_DIALOG.potato_collected1[level])
            update_model(level)
            part_exchanged=true
            -- Mark this part as turned in so the client sends the
            -- "Give Potato Head His X" check.
            if PARTS[level].exchanged_flag then
                mainmemory.write_u8(PARTS[level].exchanged_flag, 1)
            end
            for shared_addr,gadget in pairs(GADGETS) do
                if gadget.level==level then
                    if mainmemory.read_u8(shared_addr)==1 then unlock_gadget(gadget)
                    else write_gadget(gadget) end
                end
            end
            mainmemory.write_u8(A.POTATO_UI,0)
        end
        if PARTS[level] then
            local sig2=DIALOG_SIGNATURES.potato_collected2[level]
            if sig2 and match_sig(bytes,sig2) then
                local idx=potato_collected2_idx[level]
                write_dialog(NEW_DIALOG.potato_collected2[idx])
                if idx<#NEW_DIALOG.potato_collected2 then
                    potato_collected2_idx[level]=idx+1
                end
            end
        end
        -- ── MISSING TOY OFFER ────────────────────────────
        -- Rewrite "a pizza planet token" into what the reward actually is. Runs
        -- in every seed; the Missing Toy Reward Hint option only decides whether
        -- the client publishes the item's NAME or its CLASS, and whether the
        -- stamp below turns into a real multiworld hint.
        --
        -- Same one-shot timing as the shop: the game blits the dialog to VRAM on
        -- the rising edge of the open tween and ignores the buffer afterwards.
        if DIALOG_SIGNATURES.toys[level]
           and match_sig_ci(bytes, DIALOG_SIGNATURES.toys[level]) then
            local line = toy_dialog_for(level)
            if line then
                write_dialog(line)
                -- Tell the client whose offer was just read. It decides what to
                -- do with that -- a hint, or nothing at all.
                mainmemory.write_u8(TOY_HINT_LVL, level)
                ts2_debug("missing toy offer rewritten in level "..level)
            end
        end

        if match_sig(bytes,DIALOG_SIGNATURES.hamm_uncollected) then
            -- Shopsanity: this is the ONLY moment the page can be written. The
            -- game blits the dialog to VRAM once, on the rising edge of the open
            -- tween, and ignores the buffer from then on -- which is also why
            -- there is one page per talk and no scrolling menu.
            if is_hamm_shop() and SHOP_LEVEL_INDEX[level] then
                -- Claim FIRST. The page is a list of what the player still has
                -- to save for, so anything they just qualified for must already
                -- be off it by the time it is written.
                local coins = mainmemory.read_u8(A.COIN)
                shop_claim_all(level, coins)
                shop_write_page(level)
                -- Tell the client the shop was opened here. It hints this
                -- level's slots the first time it sees a given level, so
                -- walking up to Hamm reveals his stock to the whole multiworld
                -- rather than only to the page in front of you.
                mainmemory.write_u8(SHOP_HINT_LVL, level)
            else
                write_dialog(hamm_uncollected_idx==1 and NEW_DIALOG.hamm_uncollected1 or NEW_DIALOG.hamm_uncollected2)
                hamm_uncollected_idx=(hamm_uncollected_idx%2)+1
            end
        end
        if match_sig(bytes,DIALOG_SIGNATURES.hamm_collected) then
            write_dialog(NEW_DIALOG.hamm_collected)
        end
    end
    dialog_was_open=dialog_open2
end

-- ============================================================================
-- EASIER BATTERY PLACEMENT (3.0.0)
-- ============================================================================
-- Two batteries sit somewhere awkward enough to be a chore with Batterysanity:
-- Alleys and Gullies' boss-arena battery (lowered, X/Z unchanged) and Andy's
-- Neighborhood's Top of Tree battery (moved to a reachable spot). The logic does
-- not change for either -- the new spots are no harder than the old ones.
--
-- Each pickup's position is held in four RAM copies; all four are found once per
-- visit and only a copy still holding the VANILLA position is rewritten, so a
-- savestate taken after the move is left alone. Verified with
-- battery_move_test.lua: no other battery or life moves.
-- Globals only: the main chunk is at Lua's 200-local ceiling.
-- rec = sanity record base (state-byte address in BATTERIES minus 0x12).
-- to  = target position; a nil axis keeps the vanilla value.
MOVED_BATTERIES = {
    [2] = { {rec = 0x13C5D0, name = "Andy's Neighborhood - Battery - Top of Tree",   -- state 0x13C5E2
             to = {x = 8792, y = -15391, z = 7372}} },
    [5] = { {rec = 0x13AD90, name = "Alleys and Gullies - Battery - Boss Arena",     -- state 0x13ADA2
             to = {x = nil,  y = -21731, z = nil}} },
}
MOVED_RANGES = { {0x0C7000, 0x0C8000}, {0x100000, 0x1C0000} }   -- where the copies live
moved_cache  = { level = -1, entries = {} }                      -- per-visit search results

-- Easier Battery Placement option: one FEATURE_ADDR bit per level.
MOVED_BIT = { [5] = 0x01, [2] = 0x02 }
function moved_batteries_enabled(level)
    local v = mainmemory.read_u8(FEATURE_ADDR)
    if (v & 0xF0) ~= 0xB0 then return false end
    return (v & (MOVED_BIT[level] or 0)) ~= 0
end

function moved_rec_valid(base)
    local p  = mainmemory.read_u32_le(base)
    local st = mainmemory.read_u8(base + 0x12)
    return ((p >= 0x80000000 and p <= 0x801FFFFF) or (p >= 0xA0000000 and p <= 0xA01FFFFF))
       and (st == 73 or st == 5)
end

-- Every 4-aligned spot in MOVED_RANGES where x,y,z sit back to back as s32.
function moved_find_xyz(x, y, z)
    local pat = {}
    for _, v in ipairs({x, y, z}) do
        v = v & 0xFFFFFFFF
        pat[#pat+1] = v & 0xFF;         pat[#pat+1] = (v >> 8) & 0xFF
        pat[#pat+1] = (v >> 16) & 0xFF; pat[#pat+1] = (v >> 24) & 0xFF
    end
    local hits, CH = {}, 0x10000
    for _, r in ipairs(MOVED_RANGES) do
        for base = r[1], r[2] - 1, CH do
            local scan = math.min(CH, r[2] - base)
            local arr  = mainmemory.read_bytes_as_array(base, scan + 12)
            for i = 0, scan - 1, 4 do
                if arr[i+1] == pat[1] then
                    local ok = true
                    for k = 2, 12 do if arr[i+k] ~= pat[k] then ok = false; break end end
                    if ok then hits[#hits+1] = base + i end
                end
            end
        end
    end
    return hits
end

function moved_reads(a, p)
    return mainmemory.read_s32_le(a) == p.x and mainmemory.read_s32_le(a + 4) == p.y
       and mainmemory.read_s32_le(a + 8) == p.z
end

function moved_batteries_tick(level)
    if moved_cache.level ~= level then moved_cache = { level = level, entries = {} } end
    local list = MOVED_BATTERIES[level]
    if not list or not moved_batteries_enabled(level) then return end
    for i, e in ipairs(list) do
        local c = moved_cache.entries[i]
        if not c and moved_rec_valid(e.rec) then
            local cur = { x = mainmemory.read_s32_le(e.rec + 4),
                          y = mainmemory.read_s32_le(e.rec + 8),
                          z = mainmemory.read_s32_le(e.rec + 12) }
            local to  = { x = e.to.x or cur.x, y = e.to.y or cur.y, z = e.to.z or cur.z }
            -- Already at the target (e.g. a savestate taken after the move): track
            -- the target copies and leave them alone.
            local from = (cur.x == to.x and cur.y == to.y and cur.z == to.z) and nil or cur
            c = { from = from, to = to, copies = moved_find_xyz(cur.x, cur.y, cur.z) }
            moved_cache.entries[i] = c
        end
        if c and c.from then
            for _, a in ipairs(c.copies) do
                -- Only touch a copy that still holds the vanilla position.
                if moved_reads(a, c.from) then
                    mainmemory.write_s32_le(a,     c.to.x)
                    mainmemory.write_s32_le(a + 4, c.to.y)
                    mainmemory.write_s32_le(a + 8, c.to.z)
                end
            end
        end
    end
end

function update_sanity(level)
    -- Server-seeded despawn first, and ungated: see apply_despawn_seeds. This is
    -- the part that used to wait for the player to start moving, which is what
    -- made already-collected pickups visibly pop out from under them.
    apply_despawn_seeds(level)
    moved_batteries_tick(level)

    -- Wait for the level to settle after load before reading pickup state.
    -- During the load animation the pickup addresses can transiently read as
    -- collected (value 5), which would fire phantom life/battery/laser checks.
    if sanity_load_timer < SANITY_LOAD_WAIT then
        sanity_load_timer = sanity_load_timer + 1
        return
    end
    if buzz_moved then
        -- Detection (which merges the server despawn-seed into the local mask)
        -- runs every frame. Re-apply the despawn write whenever the merged mask
        -- CHANGES (a server-restored collection arrived, or a fresh pickup was
        -- detected) — and once on entry. Running write_sanity_items unconditionally
        -- every frame would clobber the game's "just collected" (==5) marker before
        -- detection sees it, so we only write when the mask changed.
        local before = (battery_masks[level] or 0)..","..(life_masks[level] or 0)..","..(laser_masks[level] or 0)
        check_sanity_pickups(level)
        local after = (battery_masks[level] or 0)..","..(life_masks[level] or 0)..","..(laser_masks[level] or 0)
        if not items_written or before~=after then
            write_sanity_items(level)
            items_written=true
        end
        last_life_count=mainmemory.read_u8(A.LIFE)
    end
end

-- ============================================================
-- AUTO COIN COLLECTOR (QOL)
-- Enemy-dropped coins live in the object block COIN_BLOCK_LO..HI. A coin's marker
-- byte reads 0x10; the reliable fingerprint (from hex-editor analysis) is:
--   marker==0x10, byte[-6]==byte[-4] (nonzero, the matching "identity" pair),
--   byte[-5]==0 (between the pair), byte[-3]==0 (just after it).
-- To collect: zero a wide window (-16..+2) around the marker (the proven despawn),
-- and bump the raw coin counter by 1. The increment then flows through the normal
-- coin handling:
--   * Coinsanity ON  -> update_coins() CASE 2 sees the raw rise this same frame,
--     converts it to bundle progress, and SUPPRESSES the pickup UI (coins are
--     checks, so they must not show as spendable). We do NOT write the UI here.
--   * Coinsanity OFF -> the +1 stands as a real spendable coin; we write 0x88 to
--     A.COIN_ANIM (0x0CD404) once so the pickup UI shows, matching a normal grab.
-- Gated on is_autocoins() + a settle wait so we never act on load-window garbage.
COIN_BLOCK_LO   = 0x0CE150
COIN_BLOCK_HI   = 0x0CF0EF
COIN_MARKER     = 0x10
COIN_DESPAWN_LO = -16
COIN_DESPAWN_HI = 2
COIN_UI_VALUE   = 0x88   -- written to A.COIN_ANIM on collect (non-coinsanity)
autocoin_load_timer = 0
AUTOCOIN_LOAD_WAIT  = 120

AC_LOOKBACK     = 6      -- ac_is_coin inspects bytes [m-6 .. m]

-- Bulk block reader, probed ONCE so the per-frame path stays a single call.
-- read_bytes_as_array is 1-indexed; readbyterange is the older 0-indexed
-- spelling and is present on every BizHawk we support. Returns
-- (table, index_of_base) so the caller's arithmetic is identical either way.
-- GLOBAL, not local: the main chunk is at the 200-local ceiling (see header).
ac_block_reader = nil
function ac_get_block_reader()
    if ac_block_reader then return ac_block_reader end
    if mainmemory.read_bytes_as_array then
        ac_block_reader = function(base, len)
            return mainmemory.read_bytes_as_array(base, len), 1
        end
    else
        ac_block_reader = function(base, len)
            return mainmemory.readbyterange(base, len), 0
        end
    end
    return ac_block_reader
end

function ac_is_coin(buf, base, first, m)
    -- Identical fingerprint to the old per-byte version, read out of the block
    -- snapshot instead of five separate emulator calls. buf[first] holds the
    -- byte at `base`, so the byte at address x is buf[(x - base) + first].
    -- An out-of-range index yields nil, which fails the marker test safely.
    local i = (m - base) + first
    if buf[i] ~= COIN_MARKER then return false end
    if m-6 < 0 then return false end
    local b6 = buf[i-6]
    if b6 == nil or b6 == 0 then return false end
    if b6 ~= buf[i-4] then return false end   -- identity pair equal
    if buf[i-5] ~= 0 then return false end    -- zero between pair
    if buf[i-3] ~= 0 then return false end    -- zero after pair
    return true
end

function update_auto_coins(level)
    if not is_autocoins() then return end
    -- Coin levels ONLY. The scan-and-wide-zero below operates on 0x0CE150-0x0CF0EF,
    -- which on BOSS levels holds boss/projectile object data — zeroing it there
    -- corrupted the Bombs Away fight and crashed the game on defeat. Coins only
    -- exist on coin levels anyway, so gating here costs nothing. (Mirrors the
    -- COIN_LEVEL_IDS guard in update_coins.)
    if not COIN_LEVEL_IDS[level] then return end
    -- Settle gate: don't scan/collect during the load window (object RAM there is
    -- uninitialised on entry; acting on it could despawn/garbage-collect wrongly).
    if not buzz_moved then autocoin_load_timer = 0; return end
    if autocoin_load_timer < AUTOCOIN_LOAD_WAIT then
        autocoin_load_timer = autocoin_load_timer + 1
        return
    end

    -- 3.2.0: every 3rd frame, not every frame. The block read below hands back a
    -- 4,000-entry table each time; at 60 a second that was the biggest source of
    -- the throwaway memory BizHawk stops to clean up (the ~0.1 s hitches). A coin
    -- an enemy drops sits there for seconds, so collecting it up to two frames
    -- later changes nothing -- and one Buzz touches first is the game's own pickup.
    ac_frame = (ac_frame or 0) + 1
    if ac_frame % 3 ~= 0 then return end

    -- PERF: snapshot the whole object block in ONE emulator call. The old loop
    -- made a mainmemory.read_u8 call per byte -- 4,000 NLua round trips EVERY
    -- FRAME (240k/second) just to find, usually, nothing. On a slower machine
    -- that is a serious slice of the 16.7ms frame budget, and this runs on every
    -- coin level whenever the QOL option is on.
    -- Behaviour is unchanged. The despawn below MUTATES memory as it scans, and
    -- the old code's later reads saw those zeroes -- so a marker sitting within
    -- the despawn window of a coin just collected could not match. The same
    -- zeroes are mirrored into the snapshot below, which preserves that exactly.
    local base = COIN_BLOCK_LO - AC_LOOKBACK
    local blen = COIN_BLOCK_HI - base + 1
    local buf, first = ac_get_block_reader()(base, blen)

    local collected = 0
    for a = COIN_BLOCK_LO, COIN_BLOCK_HI do
        if ac_is_coin(buf, base, first, a) then
            -- Despawn: wide zero around the marker (proven to remove the coin).
            for o = COIN_DESPAWN_LO, COIN_DESPAWN_HI do
                local x = a + o
                if x >= 0 then
                    mainmemory.write_u8(x, 0)
                    local bi = (x - base) + first
                    if bi >= first and bi < first + blen then buf[bi] = 0 end
                end
            end
            -- Bump the raw coin counter by 1 (u8 ceiling guard).
            local c = mainmemory.read_u8(A.COIN)
            if c < 255 then mainmemory.write_u8(A.COIN, c + 1) end
            collected = collected + 1
        end
    end

    -- Non-coinsanity: show the pickup UI for the coins we just grabbed. In
    -- coinsanity, update_coins() handles (and suppresses) the UI instead.
    if collected > 0 and not is_coinsanity() then
        mainmemory.write_u8(A.COIN_ANIM, COIN_UI_VALUE)
    end
end

-- Coin UI overrides (3.1.2). With Coinsanity on, a pickup hides the coin UI for
-- a few seconds, because the picked-up coins are checks, not money. Two things
-- now beat that: pressing R1 (the game's "show the HUD" button) and receiving a
-- Coin Bundle for the level you're in. R1 is read from joypad.get(), the
-- emulated controller, not from A.INPUT: that byte gives idle/garbage reads
-- in-level, which is why the old code refused to look at R1 at all.
--
-- How long it stays: each HUD element has a show timer (0x0CD400 lives,
-- 0x0CD402 health, 0x0CD404 coins); R1 sets all three to 0x5A, and every
-- coin pickup puts the coin timer back up to 0xB4. Left alone, pickups would
-- keep the coin UI up long after the rest of the HUD went. So during an R1
-- override the coin timer is never allowed above the lives timer, and the
-- coin UI leaves together with the lives UI. After a received bundle it may
-- only count down from where it started.
COIN_UI_OVERRIDE_MAX = 600   -- frames; a safety cap in case the UI never reads as hidden
coin_ui_override = 0         -- frames left while R1/a bundle has the coin UI showing
coin_ui_seen = false         -- the UI has been seen up during this override
coin_ui_follow_lives = false -- R1: the coin UI goes when the lives UI goes
coin_ui_cap = 0              -- received bundle: the highest the coin timer may be
coin_r1_was_down = false
function r1_is_pressed()
    local ok, pad = pcall(joypad.get)
    if not ok or type(pad) ~= "table" then return false end
    for name, val in pairs(pad) do
        if val == true and type(name) == "string" and (name == "R1" or name:sub(-3) == " R1") then
            return true
        end
    end
    return false
end
function coin_ui_override_start(follow_lives)
    coin_ui_override = COIN_UI_OVERRIDE_MAX
    coin_ui_seen = false
    coin_ui_follow_lives = follow_lives and true or false
    coin_ui_cap = 0xFFFF
end

-- A Coin Bundle for this level arrived (3.1.2): pop the coin UI the way a
-- normal pickup does, and keep a pickup's suppression from hiding it again.
function coin_ui_show_received()
    mainmemory.write_u16_le(A.COIN_ANIM, COIN_UI_VALUE)
    suppress_coin_ui = 0
    coin_ui_override_start(false)
    coin_ui_cap = COIN_UI_VALUE       -- counts down from here, whatever a pickup does
end

-- 3.3.0: the "50 coins" jingle (sfx 79). The game plays it when a coin PICKUP
-- takes the counter to exactly 50 (0x8006DE00 / 0x80076DC4). With Coinsanity
-- the counter is the coins AP has sent, so at 49 every coin picked up (a check,
-- not money) played it before we put the counter back. TS2X holds 79 silent
-- with Coinsanity on, and this plays it when a Coin Bundle really brings the
-- level to 50.
function coin_fifty_jingle(old, new)
    if old < 50 and new >= 50 and TS2X then pcall(TS2X.play, 79) end
end

function update_coins(level)
    if not is_coinsanity() or not COIN_LEVEL_IDS[level] then return end
    coin_load_timer=coin_load_timer+1
    if coin_load_timer<COIN_LOAD_WAIT then return end

    -- R1 / received-bundle override (see coin_ui_override above). Handled
    -- before the cases below because several of them return early.
    local r1 = r1_is_pressed()
    if r1 and not coin_r1_was_down then coin_ui_override_start(true) end
    coin_r1_was_down = r1
    if coin_ui_override > 0 then
        coin_ui_override = coin_ui_override - 1
        suppress_coin_ui = 0
        local t = mainmemory.read_u16_le(A.COIN_ANIM)
        local cap
        if coin_ui_follow_lives then
            cap = mainmemory.read_u16_le(A.LIVES_UI)
        else
            if t < coin_ui_cap then coin_ui_cap = t end
            cap = coin_ui_cap
        end
        if t > cap then mainmemory.write_u16_le(A.COIN_ANIM, cap); t = cap end
        if t > 0 then coin_ui_seen = true
        elseif coin_ui_seen then coin_ui_override = 0 end   -- gone, with the rest of the HUD
    end

    -- ADOPT SERVER BASELINE — the client's _restore_from_server writes the highest
    -- Coin Bundle already checked on the server into SHARED_COINS[level] on (re)connect.
    -- coins_checked only inits to 0 at Lua load, so after a BizHawk/Lua reload a return
    -- visit would re-derive bundles from 1 as the player re-collects, overwrite the
    -- restored value with a lower count, and re-send (auto-release) bundles already
    -- checked. Seed coins_checked from the restored count (raise only, capped at the
    -- level's real bundle count so RAM garbage can't seed) so re-collection starts
    -- ABOVE the baseline and checked bundles can never re-fire.
    do
        local sc_addr = SHARED_COINS[level]
        if sc_addr then
            local cb   = get_checks_bundle_size()
            local maxc = COIN_MAX[level]
            local maxb = (cb and cb > 0 and maxc) and math.ceil(maxc / cb) or 255
            local server_checked = mainmemory.read_u8(sc_addr)
            if server_checked > (coins_checked[level] or 0) and server_checked <= maxb then
                coins_checked[level] = server_checked
            end
        end
    end

    -- BASELINE — force the in-game coin counter to the AP-granted spendable amount
    -- as soon as the level has settled. This is SAFE to do before the player has
    -- moved: it only WRITES the correct amount, it doesn't read coin gains, so it
    -- can't fire a phantom check. Gating this on buzz_moved was the "coin maximum
    -- not set on load (fixed by leaving and coming back)" bug — when buzz_moved
    -- failed to arm on first entry, the spendable coins were never set this visit.
    if not coin_baseline_set then
        local ap0=get_coin_ap_amount(level)
        mainmemory.write_u8(A.COIN, ap0)
        last_ap_coins[level]=ap0
        coin_baseline_set=true
        coin_reassert=COIN_REASSERT_FRAMES   -- keep re-asserting through the game's post-load counter reset
        return
    end

    -- Baseline re-assert window: for a short time after the baseline, the game can
    -- still reset the coin counter to 0 as the level finishes loading. On a RE-ENTRY
    -- buzz_moved is already true, so the not-buzz_moved hold branch below is skipped
    -- and that reset would stick (counter stuck at 0). Re-assert ap_coins every
    -- frame during this window to bridge the reset. (Only active right after entry,
    -- so it can't interfere with later coin spending.)
    if coin_reassert>0 then
        local apr=get_coin_ap_amount(level)
        mainmemory.write_u8(A.COIN, apr)
        last_ap_coins[level]=apr
        coins_this_visit[level]=0   -- ignore any 'gain' during the load window
        coin_reassert=coin_reassert-1
        return
    end

    -- Coin-GAIN / collection detection below DOES read the live counter, where a
    -- stale/garbage value on entry could look like a huge gain and fire every
    -- bundle at once. So keep this gated on genuine movement.
    if not buzz_moved then
        -- Hold the counter at the current AP-granted amount while we wait for
        -- movement, so any transient garbage in A.COIN can't be mistaken for a
        -- gain once we start reading it, the player sees the correct spendable
        -- amount, and a bundle received before moving still reflects immediately.
        -- Keep last_ap_coins synced so arming doesn't read a false gain.
        local ap_now=get_coin_ap_amount(level)
        mainmemory.write_u8(A.COIN, ap_now)
        last_ap_coins[level]=ap_now
        return
    end

    local ap_coins=get_coin_ap_amount(level)
    local raw_coins=mainmemory.read_u8(A.COIN)

    -- CASE 0 — the live counter is BELOW the AP-granted spendable amount. The game
    -- resets the coin counter (to 0) on level start, and on a RE-ENTRY it keeps
    -- doing so for a while after our baseline write. A value below ap is NEVER a
    -- collection (collecting raises raw ABOVE ap), so any shortfall is the game's
    -- reset — restore the counter to the spendable amount. This is the permanent
    -- floor that fixes "coins start at 0 on re-entry".
    if raw_coins < ap_coins then
        mainmemory.write_u8(A.COIN, ap_coins)
        -- A Coin Bundle received in this level also lands here (it raises ap
        -- above the counter), and is the one case where ap itself went up.
        if ap_coins > (last_ap_coins[level] or 0) then
            coin_ui_show_received()
            coin_fifty_jingle(last_ap_coins[level] or 0, ap_coins)
        end
        last_ap_coins[level]=ap_coins
        return
    end

    -- CASE 1 — received a Coin Bundle ITEM while in the level: ap_coins (the
    -- AP-granted spendable amount) has increased since last frame. Let the
    -- counter rise to the new amount WITH its normal pickup animation, so the
    -- player actually receives spendable coins. We do NOT suppress the UI here.
    if ap_coins > (last_ap_coins[level] or 0) then
        mainmemory.write_u8(A.COIN, ap_coins)
        coin_fifty_jingle(last_ap_coins[level] or 0, ap_coins)
        last_ap_coins[level]=ap_coins
        coin_ui_show_received()
        return
    end
    last_ap_coins[level]=ap_coins

    -- CASE 2 — player physically collected a coin in-level (raw climbed above
    -- ap_coins). Coins are CHECKS, not currency: accumulate the gain toward this
    -- visit's bundle thresholds, SUPPRESS the pickup UI, and reset the counter
    -- back to ap_coins so collected coins never show on the meter. Per-visit
    -- counting + persistent coins_checked means re-collecting on a return visit
    -- can't advance past bundles already checked.
    if raw_coins>ap_coins then
        local gained=raw_coins-ap_coins
        coins_this_visit[level]=(coins_this_visit[level] or 0)+gained
        local total=coins_this_visit[level]
        local next_t=get_coin_next_threshold(level)
        while next_t~=nil and total>=next_t do
            coins_checked[level]=coins_checked[level]+1
            local addr=SHARED_COINS[level]
            if addr then mainmemory.write_u8(addr,coins_checked[level]) end
            next_t=get_coin_next_threshold(level)
        end
        mainmemory.write_u8(A.COIN, ap_coins)
        -- Suppress the pickup animation -- unless R1 or a received bundle
        -- already has the UI up, in which case the pickup just shows.
        if coin_ui_override == 0 then suppress_coin_ui=180 end
    end
    -- Keep the coin pickup UI suppressed for the duration. Suppress BOTH the
    -- coin counter UI and the coin pickup ANIMATION address; hiding only the
    -- counter still let the pickup animation play.
    if suppress_coin_ui>0 then
        mainmemory.write_u8(A.COIN_UI,0)
        mainmemory.write_u8(A.COIN_ANIM,0)
        suppress_coin_ui=suppress_coin_ui-1
    end

    -- Hamm "give 50 coins" UI suppression. The game re-shows the prompt whenever
    -- the player has >=50 coins, even after they've already done this level's
    -- "Hamm's 50 Coins Token" check. The client writes SHARED_HAMM_DONE for this
    -- level (1) authoritatively from AP's checked_locations, so this is correct
    -- across reconnects. When done AND the player has >=50 coins, suppress the prompt
    -- by writing 0xFFFF over the 2-byte UI field at 0x0C2ADA (cleaner than zeroing
    -- the single byte at 0x0C2ADB, which made the UI jitter).
    -- Shopsanity has its own, unconditional version of this in
    -- shop_assert_patches (the prompt must never appear, checked or not), so
    -- only the vanilla token needs the "already turned in" test.
    local hamm_addr = SHARED_HAMM_DONE[level]
    if not is_hamm_shop() and hamm_addr
       and mainmemory.read_u8(hamm_addr)~=0 and mainmemory.read_u8(A.COIN)>=50 then
        mainmemory.write_u16_le(0x0C2ADA, 0xFFFF)
    end
end

function update_rex(level)
    if not is_rexsanity() or not LEVEL_SIGNATURES[level] then return end
    local dialog_val=mainmemory.read_u32_le(A.DIALOG_OPEN)
    local dialog_open=dialog_val~=0
    if dialog_open and not was_dialog_open then rex_triggered=false end
    if not dialog_open and was_dialog_open then rex_triggered=false end
    if dialog_open and not rex_triggered then
        local bytes=read_rex_bytes()
        if is_rex_talking(level,bytes) then
            local replacement=get_rex_replacement(level)
            write_rex_text(replacement)
            rex_triggered=true
            if not is_rex_checked(level) then
                set_rex_checked(level)
                rex_state[level]=1
            else
                if (rex_state[level] or 1)<4 then
                    rex_state[level]=(rex_state[level] or 1)+1
                end
            end
        end
    end
    was_dialog_open=dialog_open
end

-- Convert an ASCII string to the dialog byte array, padded to TEXT_LENGTH (same
-- format make_text produces: text, a 0x00 terminator, then 0x20 fill). The dialog
-- text is plain ASCII; '^' (0x5E) is the game's highlight toggle, used verbatim.
function hint_str_to_text(s)
    local b={}
    for i=1,#s do b[i]=string.byte(s,i) end
    return make_text(b, TEXT_LENGTH)
end

-- Read the first 28 bytes of the dialog buffer for hint-block signature matching
-- (10 bytes, as Rex uses, is not enough to tell some blocks apart).
function read_hint_bytes()
    local b={}
    for i=0,27 do b[i+1]=mainmemory.read_u8(A.REX_TEXT+i) end
    return b
end

-- Build the four hint-block dialog variants per spec. `remaining` is how many
-- blocks in this level are still unfound AFTER accounting for the current one.
function build_hint_text(is_new, remaining, total)
    if is_new then
        if remaining<=0 then
            -- Last one collecting
            return hint_str_to_text("you found me buzz! have an ^ap item^!")
        else
            local noun = (remaining==1) and "hint block" or "hint blocks"
            return hint_str_to_text(string.format(
                "you found me buzz! have an ^ap item^! only ^%d^ more %s to go!",
                remaining, noun))
        end
    else
        if remaining<=0 then
            -- Already collected AND all found in this level
            return hint_str_to_text("you've already found ^all^ of us in   ^this level^ buzz!")
        else
            local noun = (remaining==1) and "hint block" or "hint blocks"
            return hint_str_to_text(string.format(
                "you already found me buzz! you're   still missing ^%d^ %s.",
                remaining, noun))
        end
    end
end

-- Count set bits in n (number of blocks found this level).
function hint_popcount(n)
    local c=0
    while n>0 do c=c+(n&1); n=n>>1 end
    return c
end

function update_hints(level)
    local blocks = HINT_BLOCKS[level]
    if not is_hintsanity() or not blocks then return end
    -- Only act once the level has settled (same gate the sanity systems use), so
    -- the client never reads the mask address during the load window when game RAM
    -- there is uninitialised. Before settle we hold the published mask at our known
    -- session value (0 on a fresh entry), overwriting any load garbage.
    local session = hint_lua_mask[level] or 0   -- touched THIS session only
    mainmemory.write_u16_le(HINT_MASK_ADDR, session)
    if not buzz_moved or sanity_load_timer < SANITY_LOAD_WAIT then return end
    -- Read-only server seed (already-checked blocks) for dialog/counter accuracy
    -- across resets. NEVER written to HINT_MASK_ADDR, so it can't cause a send.
    local seed = mainmemory.read_u16_le(HINT_SEED_ADDR)

    local dialog_open = mainmemory.read_u32_le(A.DIALOG_OPEN)~=0
    if dialog_open and not was_hint_dialog_open then hint_triggered=false end
    if not dialog_open and was_hint_dialog_open then hint_triggered=false end
    if dialog_open and not hint_triggered then
        local bytes = read_hint_bytes()
        for i,blk in ipairs(blocks) do
            if match_sig(bytes, blk.sig) then
                hint_triggered = true
                local bit = 1 << (i-1)
                local total = #blocks
                -- Already found = touched this session OR already checked (seed).
                local already = ((session | seed) & bit) ~= 0
                if not already then
                    session = session | bit
                    hint_lua_mask[level] = session
                    mainmemory.write_u16_le(HINT_MASK_ADDR, session)
                end
                local found = hint_popcount(session | seed)
                local remaining = total - found
                write_rex_text(build_hint_text(not already, remaining, total))
                break
            end
        end
    end
    was_hint_dialog_open = dialog_open
end

-- 3.3.0: which song the game is choosing right now (0x8007335C): the
-- miniboss theme while a miniboss fight is on, the minigame theme in a
-- minigame, else the level's own. Skip Song changes the one that's playing.
function music_kind()
    if mainmemory.read_s16_le(0x0CD40E) ~= 0 then return "boss" end
    if mainmemory.read_s16_le(0x0CD40C) ~= 0 and mainmemory.read_s32_le(0x0A10C8) >= 2 then return "mini" end
    return "level"
end
music_shown = nil   -- the track the "Now Playing" line names

function music_skip(step)
    local kind = music_kind()
    -- 3.4.1: Bombs Away's song is the level's own even mid-fight
    if kind ~= "level" and TS2X and TS2X.music_direct_level and TS2X.music_direct_level() then kind = "level" end
    if kind == "level" then
        local nt = (music_current + step) % 22
        if TS2X then pcall(TS2X.music_set_level, nt) end; music_current = nt; music_shown = nt
    else
        -- the track playing now (0x0A1040) is where the miniboss / minigame song is
        local cur = mainmemory.read_s32_le(0x0A1040)
        if cur < 0 or cur > 21 then cur = (kind == "boss") and 15 or 16 end
        local nt = (cur + step) % 22
        if TS2X then pcall(TS2X.music_set_special, kind, nt) end; music_shown = nt
    end
    music_display_timer = MUSIC_DISPLAY_FRAMES
end

function update_music()
    local input=mainmemory.read_u8(A.INPUT)
    if skip_song_enabled() and music_mode()~=3 then
        if input==237 and skip_r2_was_up then
            skip_r2_was_up=false
            music_skip(1)
        elseif input~=237 then skip_r2_was_up=true end
        if input==238 and skip_l2_was_up then
            skip_l2_was_up=false
            music_skip(-1)
        elseif input~=238 then skip_l2_was_up=true end
    end
    if music_display_timer>0 then
        music_display_timer=music_display_timer-1
        gui.text(10,20,"Now Playing: "..(TRACK_NAMES[music_shown or music_current] or "?"),"white","black")
    end
end

-- ============================================================
-- ON-SCREEN ITEM FEED
-- ============================================================
-- The client writes a sequence byte at 0x1FEA00 and a message at 0x1FEA01,
-- encoded as alternating text|color|text|color... segments separated by '|'.
-- Color codes: w=white, g=green(items), c=cyan(players), y=yellow(locations),
-- r=red. New messages STACK vertically and each fades out on its own timer
-- (newest at the bottom). Anchored to the BOTTOM-LEFT: left-anchored x (like the
-- "Now Playing" text) is the only position that stays put regardless of window
-- size / fullscreen, because right-edge coords depend on the render width.
local feed = {seq=-1, msgs={}, CHAR_W=10, LIFE=360}

-- Select-button mode cycle for the on-screen feed.
--
-- 0x0A3DDA is an ACTIVE-LOW button bitmask (the d-pad + Select/Start/L3/R3 half of
-- the pad word; its partner byte A.INPUT=0x0A3DDB holds the face/shoulder buttons,
-- where cross is bit6 active-low). "Active-low" means a button is PRESSED when its
-- bit is CLEAR; at rest the byte reads 0xFF (nothing pressed). The earlier code
-- treated byte==0xFF as "Select held", but that's actually "nothing pressed" — so
-- it fired on every d-pad RELEASE (the byte returning to 0xFF). Select is bit0
-- (0x01): pressed when (byte & 0x01)==0. We edge-detect the press.
--
-- cs_freeze_input writes 0xFF to this byte during a cutscene trap (all released),
-- so that can't look like a Select press; we still gate on not CS.active for safety.
--
-- The MODE lives in the Python client (it decides what messages to send). On each
-- press the Lua bumps a one-direction counter at FEED_CYCLE_ADDR; the client
-- watches it and advances the mode (announcing it on screen) when it changes.
-- NOTE: this counter must NOT share a byte with anything the game/Lua writes during
-- play, or that write looks like a Select press. It originally sat at 0x1FE9C3,
-- which is the HIGH BYTE of the u16 hint mask (0x1FE9C2): writing the hint mask on
-- Andy's House entry, and the Living Room Recliner block (bit 8 -> high byte),
-- spuriously cycled the feed. It now lives at 0x1FE970, clear of all other shared
-- bytes.
--
-- IMPORTANT: we read the Select button from joypad.get() (the emulated controller
-- state), NOT from game RAM. The pad-state RAM byte 0x0A3DDA gives garbage/idle
-- reads in-level (the same problem the codebase already documented for its partner
-- byte A.INPUT at update_coins: spurious bit-clear reads), which made bit0 flicker
-- and randomly cycled the feed during the Bombs Away boss fight. joypad.get reads
-- the actual host->emulator input, so it's stable everywhere.
FEED_CYCLE_ADDR = 0x1FE970
feed_select_was_down = false

function select_is_pressed()
    -- Core-agnostic: scan the joypad table for any "Select" key being true. Works
    -- whether the core reports "Select" or "P1 Select" etc. Returns false safely
    -- if joypad.get is unavailable or returns nothing.
    local ok, pad = pcall(joypad.get)
    if not ok or type(pad) ~= "table" then return false end
    for name, val in pairs(pad) do
        if val and type(name) == "string" and name:find("Select") then
            return true
        end
    end
    return false
end

function update_item_feed()
    -- 4.0.1: the feed's mode is picked in the pause menu's RANDOMIZER page
    -- (TS2Q, "item feed"), not with Select any more; the client remembers it.

    local seq = mainmemory.read_u8(0x1FEA00)
    if seq ~= feed.seq then
        feed.seq = seq
        local chars = {}
        for i = 0, 119 do
            local b = mainmemory.read_u8(0x1FEA01 + i)
            if b == 0 then break end
            chars[#chars+1] = string.char(b)
        end
        local text = table.concat(chars)
        if text ~= "" then
            local parts = {}
            for tok in (text.."|"):gmatch("(.-)|") do parts[#parts+1]=tok end
            local pairs_list = {}
            for i=1,#parts,2 do
                pairs_list[#pairs_list+1] = {seg=parts[i], col=parts[i+1] or "w"}
            end
            -- Newest at the bottom: append.
            feed.msgs[#feed.msgs+1] = {pairs=pairs_list, timer=feed.LIFE}
            while #feed.msgs > 5 do table.remove(feed.msgs, 1) end
        end
    end

    -- Tick timers / drop expired (front = oldest).
    local i = 1
    while i <= #feed.msgs do
        feed.msgs[i].timer = feed.msgs[i].timer - 1
        if feed.msgs[i].timer <= 0 then table.remove(feed.msgs, i)
        else i = i + 1 end
    end
    if #feed.msgs == 0 then return end

    -- Top-left anchor: left-anchored x and a small fixed y are the only reliably
    -- positioned coordinates (bottom/right depend on the render buffer size,
    -- which doesn't track the window). Newest lowest, stacking downward; placed
    -- below the "Now Playing" line so they don't overlap.
    local COLORS = {w="white", g="lime", c="cyan", y="yellow", r="red", p="magenta", b="aqua"}
    local n = #feed.msgs
    for idx = 1, n do
        local m = feed.msgs[idx]
        -- Oldest (idx 1) on top, newest (idx n) at the bottom of the stack.
        local y = 40 + (idx - 1) * 16
        local x = 10
        for _,p in ipairs(m.pairs) do
            gui.text(x, y, p.seg, COLORS[p.col] or "white", "black")
            x = x + #p.seg*feed.CHAR_W + 4
        end
    end
end


function on_init()
    -- Music map is built lazily on first level entry (music_mode isn't known yet
    -- at init — the client writes settings after the Lua's first frame).

    -- Zero out all our shared scratch memory so the Python client never reads
    -- uninitialised garbage as "collected" before real gameplay begins.
    -- On-screen item feed buffer (in the safe scratch region; the 0x1FFFxx top
    -- of RAM is used by the game stack during load and writing there crashed the
    -- game when the script loaded together with it).
    mainmemory.write_u8(0x1FEA00, 0)
    for i = 0, 127 do mainmemory.write_u8(0x1FEA01 + i, 0) end
    -- Debug on/off byte (3.1.2): only the client may set it.
    mainmemory.write_u8(DEBUG_ADDR, 0)
    -- Feed mode cycle counter (Select button -> client advances mode)
    mainmemory.write_u8(FEED_CYCLE_ADDR, 0)
    -- Coin bundle counters
    for _,addr in pairs(SHARED_COINS) do mainmemory.write_u8(addr, 0) end
    for _,addr in pairs(SHARED_COIN_ITEMS) do mainmemory.write_u8(addr, 0) end
    for _,addr in pairs(SHARED_HAMM_DONE) do mainmemory.write_u8(addr, 0) end
    for _,addr in pairs(SHARED_TOKENS_COLLECTED) do mainmemory.write_u8(addr, 0) end
    -- Toy collected masks + received counts
    for _,addr in pairs(SHARED_TOY_COLLECTED) do mainmemory.write_u8(addr, 0) end
    for _,addr in pairs(SHARED_TOY_RECEIVED)  do mainmemory.write_u8(addr, 0) end
    -- Battery / life / laser sanity masks
    for _,addr in pairs(SHARED_BATTERY)      do mainmemory.write_u8(addr, 0) end
    for _,addr in pairs(SHARED_LIFE)         do mainmemory.write_u8(addr, 0) end
    for _,addr in pairs(SHARED_LASER_SANITY) do mainmemory.write_u8(addr, 0) end
    -- Despawn seeds (client re-publishes these every tick from checked_locations)
    mainmemory.write_u8(SHARED_DESPAWN_BATTERY, 0)
    mainmemory.write_u8(SHARED_DESPAWN_LIFE, 0)
    mainmemory.write_u8(SHARED_DESPAWN_LASER, 0)
    mainmemory.write_u8(SHARED_DESPAWN_TOY, 0)
    mainmemory.write_u8(SHARED_DESPAWN_PART, 0)
    mainmemory.write_u8(SHARED_DESPAWN_PART_EXCH, 0)
    -- Hint blocks
    mainmemory.write_u16_le(HINT_MASK_ADDR, 0)
    mainmemory.write_u16_le(HINT_SEED_ADDR, 0)
    hint_lua_mask = {}
    hint_triggered = false
    was_hint_dialog_open = false
    -- Parts collected / received
    mainmemory.write_u8(SHARED_EAR_COLLECTED, 0)
    mainmemory.write_u8(SHARED_EYE_COLLECTED, 0)
    mainmemory.write_u8(SHARED_ARM_COLLECTED, 0)
    mainmemory.write_u8(SHARED_FOOT_COLLECTED, 0)
    mainmemory.write_u8(SHARED_MOUTH_COLLECTED, 0)
    mainmemory.write_u8(SHARED_EAR_RECEIVED, 0)
    mainmemory.write_u8(SHARED_EYE_RECEIVED, 0)
    mainmemory.write_u8(SHARED_ARM_RECEIVED, 0)
    mainmemory.write_u8(SHARED_FOOT_RECEIVED, 0)
    mainmemory.write_u8(SHARED_MOUTH_RECEIVED, 0)
    -- Parts exchanged (turned in)
    mainmemory.write_u8(SHARED_EAR_EXCHANGED, 0)
    mainmemory.write_u8(SHARED_EYE_EXCHANGED, 0)
    mainmemory.write_u8(SHARED_ARM_EXCHANGED, 0)
    mainmemory.write_u8(SHARED_FOOT_EXCHANGED, 0)
    mainmemory.write_u8(SHARED_MOUTH_EXCHANGED, 0)
    -- Rex masks
    mainmemory.write_u8(SHARED_REX_LOW, 0)
    mainmemory.write_u8(SHARED_REX_HIGH, 0)
    mainmemory.write_u8(SHARED_CONN_GEN, 0)
    mainmemory.write_u8(0x1FE97B, 0)
    mainmemory.write_u8(0x1FE97C, 0)
    mainmemory.write_u8(0x1FE97D, 0)  -- game-mode mirror (client writes mode+1)
    mainmemory.write_u8(0x1FE97E, 0)  -- cutscene-active flag (pauses client checks)
    -- Boss defeats
    mainmemory.write_u8(SHARED_BOSS_DEFEATS, 0)
    -- Player progress state (unlocks, tokens, tickets, moves, laser).
    -- These accumulate from received items; the client ORs new bits onto the
    -- current value, so they MUST start at 0 or boot garbage unlocks levels.
    mainmemory.write_u8(SHARED_UNLOCKS_LOW, 0)
    mainmemory.write_u8(SHARED_UNLOCKS_HIGH, 0)
    mainmemory.write_u8(SHARED_MOVE_UNLOCKS_LOW, 0)
    mainmemory.write_u8(SHARED_MOVE_UNLOCKS_HIGH, 0)
    mainmemory.write_u8(SHARED_TOKENS, 0)
    mainmemory.write_u8(SHARED_TICKETS, 0)
    mainmemory.write_u8(SHARED_LASER_LEVEL, 0)
    -- Gadgets received (addresses 0x1FE993-0x1FE9A0)
    for addr=0x1FE993,0x1FE9A0 do mainmemory.write_u8(addr, 0) end

    -- Write sentinel LAST so the client only validates once everything is zeroed
    mainmemory.write_u8(0x1FFFD0, 0xAB)
end

-- ============================================================
-- ON LEVEL CHANGE
-- ============================================================
-- Did A.BOSS_HP ever read non-zero during THIS visit to Bombs Away? Global, not
-- local: the main chunk is at Lua's 200-local ceiling.
bombs_seen_alive = false

function reset_boss_detection()
    -- Volatile per-fight detection state. These are LUA variables, which a BizHawk
    -- savestate does NOT revert (it only reverts game RAM). So after a savestate
    -- load they can be left set from a previous fight while the RAM they describe
    -- has reverted -- e.g. toybarn_real_hit still true, so a single transient
    -- hp==0 re-sets the TBE defeat bit and the client sends the reward again.
    -- Resetting them on level change AND on savestate load keeps them in sync with
    -- the RAM they are supposed to track.
    boss_defeated=false
    boss_started.slime=false; boss_started.toybarn=false
    boss_started.bombs=false; boss_started.zurg=false
    prosp_loading=false
    toybarn_real_hit=false; toybarn_last_hp=-1
    bombs_real_hit=false; bombs_last_hp=-1
    bombs_seen_alive=false
end

function on_level_change(new_level, prev_level)
    ts2_debug(string.format("level change: %d -> %d", prev_level, new_level))

    -- ── BOMBS AWAY DEFEAT FALLBACK ───────────────────────
    -- Reaching a boss's defeat screen is the game's own statement that the boss
    -- was beaten. Bombs Away's is level 38 -- the probe logged 6 -> 38 after all
    -- three kills. (2.3.1 looked for 35, so this fallback never once fired.)
    --
    -- The in-fight gate above is the primary signal and normally sets the bit a
    -- few seconds earlier. This is the safety net for a fight it could not see:
    -- a single hit big enough to take 20 straight to 0 never shows the
    -- "stepped down" reading the gate arms on.
    --   prev_level==6   -- we were in Bombs Away
    --   new_level==38   -- ITS defeat screen, not another boss's
    --   buzz_moved      -- the level was actually played
    -- Runs BEFORE reset_boss_detection(), which clears buzz_moved's companions.
    -- 4.0.0: with Quick Loads the results screen is skipped (TS2Q) and the boss
    -- goes straight to the map; the level's result (0x0A136E) is still 1, the
    -- game's "completed", there (a pause-menu exit is 5, a game over 2-4).
    local won_to_map = new_level==MAP_LEVEL_ID and mainmemory.read_u8(0x0A136E)==1
    if prev_level==6 and (new_level==38 or won_to_map) and buzz_moved then
        local d = mainmemory.read_u8(SHARED_BOSS_DEFEATS)
        if (d & (1<<0))==0 then
            mainmemory.write_u8(SHARED_BOSS_DEFEATS, d|(1<<0))
            boss_lua_mask = boss_lua_mask | (1<<0)
            ts2_debug("boss defeat detected: Bombs Away (bit 0) via its defeat screen (38)"
                .. (bombs_seen_alive and "" or " -- HP never read alive"))
        end
    end

    -- ── TOY BARN ENCOUNTER DEFEAT FALLBACK (3.0.0) ──────
    -- The same safety net for Toy Barn Encounter, whose in-fight gate also needs
    -- to SEE a hit step its HP down. Its defeat screen is 41: the four victory
    -- screens are 35/38/41/44 for levels 3/6/9/12 (each is the boss level + 32,
    -- confirmed for Bombs Away's 6 -> 38). Pairing the boss level with ITS screen
    -- means a wrong guess could only ever fail to fire, never fire falsely.
    if prev_level==9 and (new_level==41 or won_to_map) and buzz_moved then
        local d = mainmemory.read_u8(SHARED_BOSS_DEFEATS)
        if (d & (1<<2))==0 then
            mainmemory.write_u8(SHARED_BOSS_DEFEATS, d|(1<<2))
            boss_lua_mask = boss_lua_mask | (1<<2)
            ts2_debug("boss defeat detected: Toy Barn Encounter (bit 2) via its defeat screen (41)")
        end
    end

    -- Cutscene trap: run its level-change state machine FIRST (it inspects the
    -- new level + hover to decide whether to cancel, keep alive, or chain).
    cs_on_level_change(new_level)

    -- QOL: arm the start-of-level full-health window (asserted in update_traps
    -- so it lands after the level finishes loading).
    if new_level>=1 and new_level<=15 then
        full_health_frames = 180
    else
        full_health_frames = 0
    end

    -- Moves
    -- Migration from the old A.POLE-squatting lock: versions up to 2.1.2 left
    -- 0xFFFFFFFF ("attached to a pole") sitting in 0x0A1244. If a player carries
    -- that in from an older session or savestate while owning Pole Climb, the
    -- grab scan at 0x04B3FC never runs and poles stay dead. Clearing it here is
    -- always safe -- a level transition is never mid-climb -- and the game also
    -- zeroes it itself at 0x049388/0x049470 on level init.
    if is_move_unlocked(BITS.POLE) and mainmemory.read_u32_le(A.POLE)==0xFFFFFFFF then
        mainmemory.write_u32_le(A.POLE, 0)
    end
    buzz_moved=false; last_buzz_x=-1; last_buzz_y=-1
    ts2_level_visit = (ts2_level_visit or 0) + 1   -- a new visit: toys must be seen again
    toy_jingle_rc = {}                              -- and the 5-toy jingle starts over
    buzz_baseline_set=false
    buzz_spawn.started=false; buzz_spawn.base=0; buzz_spawn.cand=-1; buzz_spawn.stable=0; buzz_spawn.disc=nil
    buzz_spawn.move_x=nil; buzz_spawn.move_y=nil; buzz_spawn.move_frames=0; buzz_spawn.lr_frames=0
    -- Progressive Spin level 3: clear the "super spin" state on every level change
    -- so it never carries across an exit/entry (the spec clears 0x0A139C-0x0A139F on
    -- exit). It only re-arms via an O press once back in a level at spin level 3.
    spin3_on = false
    spin_streak = 0
    spin_consumed = false
    dizzy_seq = 0
    dizzy_active = false
    spin_ui_hold = 0
    spin2_live = false
    spin2_cooldown = 0
    clear_spin3()
    -- Snapshot the free-running counter at a MAP(16) -> LEVEL(1..15) transition.
    -- (Only that transition; other entries use the movement/timeout fallbacks.)
    if prev_level==16 and new_level>=1 and new_level<=15 then
        buzz_spawn.lr_snapshot = mainmemory.read_u8(A.LEVEL_READY)
    else
        buzz_spawn.lr_snapshot = nil
    end
    if not is_move_unlocked(BITS.SPIN)  then spin_restored=false end
    if not is_move_unlocked(BITS.POLE)  then pole_restored=false end
    if not is_move_unlocked(BITS.VAULT) then vault_restored=false end
    if not is_move_unlocked(BITS.PUSH)  then push_restored=false end
    if not is_move_unlocked(BITS.ROPE,true) then rope_restored=false end
    if not is_move_unlocked(BITS.VISOR) then visor_restored=false end
    if not is_move_unlocked(BITS.DBL_JUMP) then dbljump_restored=false end

    -- Boss
    reset_boss_detection()

    -- Coin sanity
    coin_load_timer=0
    coin_ui_override=0; suppress_coin_ui=0
    coin_baseline_set=false
    coin_reassert=0
    coins_this_visit[new_level]=0
    autocoin_load_timer=0
    sanity_load_timer=0
    -- Authoritatively write the sanity shared masks from our own masks on entry,
    -- so any game RAM garbage at those shared addresses is cleared before the
    -- client can read it (otherwise a phantom life/battery/laser check can fire
    -- on load, before the detection gate even arms).
    if SHARED_BATTERY[new_level] then mainmemory.write_u8(SHARED_BATTERY[new_level], battery_masks[new_level] or 0) end
    if SHARED_LIFE[new_level] then mainmemory.write_u8(SHARED_LIFE[new_level], life_masks[new_level] or 0) end
    if SHARED_LASER_SANITY[new_level] then mainmemory.write_u8(SHARED_LASER_SANITY[new_level], laser_masks[new_level] or 0) end

    -- Pizza Planet tokens: the map sets every token byte to 1 (boss=128) for
    -- Open-mode access control, but that makes the Hamm bit read as "collected"
    -- the instant a level loads. Zero the incoming level's token byte (and our
    -- published shared byte + per-level sent tracking) so detection only fires
    -- on genuine in-level collection. (4.0.0: the map keeps regular bytes at 0.)
    if new_level>=1 and new_level<=15 then
        local hv=LEVEL_TO_HOVER[new_level]
        if hv then
            local ta=TOKEN_ADDR[hv]
            if ta then mainmemory.write_u8(ta,0) end
            local sa=SHARED_TOKENS_COLLECTED[hv]
            if sa then mainmemory.write_u8(sa,0) end
            token_checks_sent[new_level]=0
        end
    end

    -- Rex
    was_dialog_open=false; rex_triggered=false
    if LEVEL_SIGNATURES[new_level] then
        rex_state[new_level]=is_rex_checked(new_level) and 1 or 0
    end

    -- Hint blocks: reset the dialog trigger and publish the NEW level's current
    -- in-session found mask (so the client's current-level byte is correct on
    -- entry, not the previous level's bits). The client also re-derives the seed.
    was_hint_dialog_open=false; hint_triggered=false
    mainmemory.write_u16_le(HINT_MASK_ADDR, hint_lua_mask[new_level] or 0)

    -- Hamm's Shop: republish the new level's claims straight away, so the
    -- client's per-level view is right on entry rather than one tick late.
    coin_wallet_grace = 0
    if SHOP_LEVEL_INDEX[new_level] then shop_publish_bought(new_level) end

    -- Potato/gadgets
    gadgets_written=false; part_watched=false; part_exchanged=false; toys_written=false
    potato_collect_streak={}
    buzz_spawn.gadget_applied={}
    part_seen_present={}
    life_seen_present={}
    battery_seen_present={}
    laser_seen_present={}

    -- Sanity
    items_written=false
    last_life_count=mainmemory.read_u8(A.LIFE)

    -- Dialog
    dialog_was_open=false

    -- Map state
    if new_level==MAP_LEVEL_ID then
        map_saved=false
    else
        on_map=false
    end

    -- (Collected parts are kept hidden by hide_part() in update_potato every
    -- frame based on the server seed / session latch; no exit-time re-spawn.)

    -- Restore toys on level exit
    if SHARED_TOY_COLLECTED[prev_level] and TOYS[prev_level] then
        local collected_count=mainmemory.read_u8(SHARED_TOY_COLLECTED[prev_level])
        if collected_count>0 then
            for _,toy in ipairs(TOYS[prev_level]) do
                mainmemory.write_u8(toy.addr,toy.uncollected)
            end
            mainmemory.write_u8(SHARED_TOY_COLLECTED[prev_level],0)
        end
    end

    -- Music
    if new_level>=1 and new_level<=15 then
        local raw=mainmemory.read_u8(A.MUSIC)
        if raw~=255 then music_natural=raw end
        local mm=music_mode()
        local mapped
        if mm==1 then
            -- Build the map lazily: music_mode isn't known at on_init (the
            -- client writes settings after the Lua's first frame), so the map
            -- would otherwise stay empty and no randomization would happen.
            -- Keep looking for the seed's shared map until it arrives, and
            -- adopt it even if we already fell back to a local shuffle. The
            -- local shuffle itself is only ever built ONCE, so music never
            -- re-rolls mid-session on old seeds.
            if not buzz_spawn.nmap_shared then
                if read_shared_music_map() then
                    buzz_spawn.nmap_shared=true; buzz_spawn.nmap=true
                elseif not buzz_spawn.nmap then
                    build_normal_map(); buzz_spawn.nmap=true
                end
            end
            mapped=normal_map[music_natural] or music_natural
        elseif mm==2 then mapped=CHAOS_POOL[math.random(#CHAOS_POOL)]
        elseif mm==3 then mapped=oops_track()
        else mapped=music_natural end
        -- mapped>=0: music_natural is -1 until the first level entry where
        -- A.MUSIC reads something other than 255 (see the raw~=255 filter above),
        -- and -1 is TRUTHY in Lua, so on that first entry the bare `if mapped`
        -- let a negative track id through to write_u8 -- which BizHawk silently
        -- truncates, giving a garbage track and a bogus music_current. In mm==1
        -- the same thing happens via normal_map[-1] being nil. The else-branch
        -- below already guarded for exactly this; this matches it.
        -- 3.2.0: the stage number (A.MUSIC, 0x0A1530) is only read now. The
        -- game also uses it for cutscenes, boss wins and saves, and writing it
        -- was what stopped Zurg's post-fight cutscene. TS2X rewrites the one
        -- instruction that loads the level's track instead, and randomizes the
        -- miniboss / minigame songs the same way.
        if mapped and mapped>=0 then
            music_current=mapped; music_shown=nil
            if TS2X then pcall(TS2X.music_enter_level, (mm~=0) and mapped or nil,
                               (mm~=0) and music_pick(15) or 15, (mm~=0) and music_pick(16) or 16) end
        end
    else
        -- Back to the game's own music logic, and the level select song for the
        -- seed (installed before the map screen opens and asks for it).
        if TS2X then pcall(TS2X.music_leave_level, (music_mode()~=0) and music_pick(19) or 19) end
    end
end

-- ============================================================
-- TITLE SCREEN BRANDING
-- ============================================================
-- The title/menu strings are plain null-terminated ASCII in a packed table.
-- Each one lives in a fixed-size slot, so a replacement must be no LONGER than
-- the original (all three below are shorter) and the leftover tail has to be
-- zeroed or the old ending shows through ("start apme").
--
-- These addresses are only menu text while the menu exists -- during gameplay
-- the same memory holds unrelated data. So we only ever write when the slot
-- currently holds the EXACT vanilla string plus its terminator. That means we
-- rewrite each time the game re-populates the menu, and we never touch the
-- addresses at any other time.
--
-- NOTE ON "v 2 2 0": in this font the digits 1-4 are BUTTON GLYPHS, not digits
-- -- the game's own strings "2 select", "1  fire", "2  jump", "3  spin" are how
-- it draws the square/cross/circle/triangle icons. So a literal 2 here will
-- probably render as the X button. TITLE_STRINGS is deliberately easy to edit:
-- change the `new` values, reload ts2.lua, and look at the title screen.
TITLE_BLOCK_LO  = 0x0E2648
TITLE_BLOCK_LEN = 0x4C          -- covers 0x0E2648 .. 0x0E2693 (all three slots)

-- The menu font is NOT ASCII for digits. 0x30-0x39 are the controller-button
-- icons -- that is not our quirk, it is what the vanilla string "2 select" is
-- asking for, and it draws as "(circle) select". The real digit glyphs start at
-- 0xA3, so '0'=0xA3 .. '9'=0xAC. Verified on hardware in this exact slot:
-- 76 20 A5 20 A5 20 A3 draws "v 2 2 0", while ASCII 76 20 32 20 32 20 30 draws
-- button icons where the numbers should be.
TITLE_FONT_DIGIT0 = 0xA3

-- `room` is the number of bytes before the NEXT string in the table begins, so a
-- replacement plus its terminator has to fit inside it. ("options" sits directly
-- behind two of these three.) The neighbour checks in title_test.lua are what
-- catch a wrong value here.
TITLE_STRINGS = {
    { addr = 0x0E2648, orig = "start game",    text = "start ap",    room = 12 },
    { addr = 0x0E2668, orig = "continue game", text = "continue ap", room = 16 },
    { addr = 0x0E2688, orig = "2 select",      text = nil,           room = 12 },
}

function ts2_title_encode(s)
    local out = {}
    for i = 1, #s do
        local c = string.byte(s, i)
        if c >= 0x30 and c <= 0x39 then c = TITLE_FONT_DIGIT0 + (c - 0x30) end
        out[i] = c
    end
    return out
end

-- "2.2.0" -> "v 2 2 0". Spaces stand in for the dots because the menu font has
-- no '.' glyph. Anything that is not three dotted numbers returns nil and the
-- slot keeps its vanilla text -- a half-drawn version number is worse than none.
function ts2_title_version_text(v)
    local maj, min, pat = tostring(v or ""):match("^(%d+)%.(%d+)%.(%d+)$")
    if not maj then return nil end
    return "v " .. maj .. " " .. min .. " " .. pat
end

-- Encode once at load, so bumping TS2_VERSION is the ONLY edit a release needs.
function ts2_title_init()
    TITLE_STRINGS[3].text = ts2_title_version_text(TS2_VERSION)
    for _, t in ipairs(TITLE_STRINGS) do
        t.new = nil
        if t.text then
            if #t.text + 1 <= t.room then
                t.new = ts2_title_encode(t.text)
            else
                -- Overrunning would eat the next menu entry, so drop the whole
                -- replacement rather than truncate it into nonsense.
                ts2_debug(string.format(
                    "title: %q needs %d bytes, slot at 0x%06X holds %d -- skipped",
                    t.text, #t.text + 1, t.addr, t.room))
            end
        end
    end
end
ts2_title_init()

function update_title_text()
    -- Hold the vanilla menu until the CLIENT has been heard from, so the
    -- rebranded title doubles as a handshake light: "start ap" and the version
    -- only appear once ts2.lua is running AND the Python client has connected
    -- and written settings. A player who loaded the Lua but never started the
    -- client sees the stock menu, which is the truth -- nothing is tracking.
    -- SETTINGS_SEEN latches on the game-mode magic tag (see ts2_main) and is
    -- never cleared, so a later disconnect does not flicker the menu back.
    if not SETTINGS_SEEN then return end
    local buf, first = ac_get_block_reader()(TITLE_BLOCK_LO, TITLE_BLOCK_LEN)
    for _, t in ipairs(TITLE_STRINGS) do
        local base  = (t.addr - TITLE_BLOCK_LO) + first
        local match = t.new ~= nil
        for i = 1, #t.orig do
            if buf[base + i - 1] ~= string.byte(t.orig, i) then match = false; break end
        end
        -- Require the terminator too, so a coincidental byte run cannot trigger.
        if match and buf[base + #t.orig] ~= 0 then match = false end
        if match then
            for i = 1, #t.new do
                mainmemory.write_u8(t.addr + i - 1, t.new[i])
            end
            -- Terminate, and clear any tail of the old string left behind.
            for i = #t.new, math.max(#t.orig, #t.new) do
                mainmemory.write_u8(t.addr + i, 0)
            end
        end
    end
end

-- ============================================================
-- MAIN LOOP
-- ============================================================
function update_map(input, hovered)
    -- QOL: Auto Save
    if is_auto_save() and not map_saved then
        savestate.saveslot(10); map_saved=true
    end

    -- QOL: Skip cutscenes. Re-assert the "seen" flags EVERY frame on the map
    -- (not a one-shot), so that a Game Over — which resets every cutscene flag to
    -- "never seen" — doesn't make cutscenes start replaying when the player heads
    -- back in. We SKIP this while a Cutscene Trap is queued or actively playing,
    -- because the trap deliberately zeroes these flags to force a replay; writing
    -- them back to "seen" would cancel the trap.
    if is_skip_cutscenes() then
        local trap_busy = CS.active or CS.pending
            or mainmemory.read_u8(SHARED_TRAP_CUTSCENE) > 0
        if not trap_busy then
            for _,addr in ipairs(CUTSCENE_ADDRS) do mainmemory.write_u8(addr,1) end
        end
    end

    -- Token display
    local ap_tokens=get_ap_tokens()
    if mainmemory.read_u8(A.MAP_TOKEN)~=ap_tokens then
        mainmemory.write_u8(A.MAP_TOKEN,ap_tokens)
    end
    mainmemory.write_u8(0x1FFF20,0)

    -- Re-prime the level-name rewrite window on every map entry. Setting this
    -- only from the in-level branch missed the boss path (boss level -> defeated
    -- screen (level 0) -> map): the game rewrites the original level names after
    -- boss completion, after our window had already expired, so the custom names
    -- reverted. Detect the transition into the map here and restart the window.
    if not map_was_on then
        map_entry_timer=MAP_ENTRY_FRAMES
        map_was_on=true
        -- Force the level-select grace period on arrival too. Without this, a
        -- savestate or fast boss-return could land the player on the map with the
        -- cursor ALREADY on an unlocked level and last_hovered already matching,
        -- so the hover-change reset below never fires and a held/mashed X enters
        -- instantly. Arm it here so every fresh arrival waits out the window.
        map_select_settle = MAP_SELECT_SETTLE
        last_hovered = -1
    end

    -- Open / Linear mode
    if get_game_mode()==0 then
        if not on_map then set_all_token_addresses(); on_map=true end
        check_prospector_unlock()
    else
        local tickets=get_tickets()
        local tokens=get_ap_tokens()
        if not on_map or tickets~=last_tickets or tokens~=last_tokens_linear then
            apply_linear_area(tickets)
            last_tickets=tickets; last_tokens_linear=tokens; on_map=true
        end
    end

    -- SAVESTATE DESYNC GUARD (map only)
    --
    -- The client re-writes the shared region (0x1FFFxx: tokens, unlocks, tickets)
    -- authoritatively every frame, so THOSE bytes always heal. But the game-side
    -- copies the game actually reads to decide entry -- the on-map token count and
    -- the unlock bitmask -- are only refreshed when a value CHANGES: linear mode
    -- reapplies on a ticket/token delta, open mode via the prospector flag. Load a
    -- savestate and every one of those bytes reverts together, so no delta is seen
    -- and the stale game-side state (e.g. a final-level unlock the player hasn't
    -- actually earned) sticks. Players used this to make the game think the final
    -- level was beatable.
    --
    -- Reconcile the derived state against the shared source every frame while on
    -- the map, and only when it is actually wrong. This is deliberately NOT done
    -- in-level: the shared region is stable there, savestates mid-level don't
    -- touch level-select entry, and rewriting every frame in-level would be
    -- pointless churn. On the map it is cheap and it is the only place the stale
    -- unlock can be acted on.
    reconcile_map_state_from_shared()

    -- Level locking / names
    if hovered>=7 then
        if map_entry_timer>0 then
            write_all_level_names(); map_entry_timer=map_entry_timer-1
        end
        local cur_low=mainmemory.read_u8(SHARED_UNLOCKS_LOW)
        local cur_high=mainmemory.read_u8(SHARED_UNLOCKS_HIGH)
        if cur_low~=last_unlocks_low or cur_high~=last_unlocks_high then
            last_unlocks_low=cur_low; last_unlocks_high=cur_high
            write_all_level_names()
        end
        local unlocked=is_level_unlocked(hovered)

        -- Keep the boss-gate "have/need tokens" labels current as the token count
        -- changes (receiving a token should tick the number on the gate).
        local tok_now=get_ap_tokens()
        if tok_now~=last_gate_tokens then last_gate_tokens=tok_now; write_all_level_names() end

        -- Open-mode goal label: refresh the final-showdown name when the client's
        -- published goal breakdown changes (e.g. a boss defeat that doesn't move the
        -- token count), so the shorthand on hover 21 stays current.
        if get_game_mode()==0 then
            -- The star count is part of the label too (3.0.0), so a star coming
            -- in repaints it even when the flags themselves stay the same.
            local gf_now=mainmemory.read_u8(GOAL_FLAGS_ADDR)*256+mainmemory.read_u8(MISSIONS_NEED_ADDR)
            if gf_now~=last_goal_flags then last_goal_flags=gf_now; write_all_level_names() end
        else
            -- Linear Final Showdown label: "need N mission stars" ticks down as
            -- stars come in, which moves no token count and no unlock bit.
            -- (Global: the main chunk is at the 200-local ceiling.)
            local ms_now=mainmemory.read_u8(MISSIONS_ADDR)*256+mainmemory.read_u8(MISSIONS_NEED_ADDR)
            if ms_now~=last_missions_state then last_missions_state=ms_now; write_all_level_names() end
        end
        -- 3.4.0: the Final Showdown's "missing N souls" label. (Global: the
        -- main chunk is at the 200-local ceiling.)
        souls_label_now = TS2S and TS2S.tfs_missing() or 0
        if souls_label_now~=last_souls_missing then last_souls_missing=souls_label_now; write_all_level_names() end

        -- Block X if: (a) the hovered level is locked, OR (b) we just arrived on
        -- the map / just changed which level is hovered and haven't settled yet.
        -- This stops players from spamming X through the lock during the brief
        -- window before the lock state is evaluated. We require X to be released
        -- and re-pressed (edge detection) and the hover to be stable for a few
        -- frames before a press is honoured.
        if hovered ~= last_hovered then
            last_hovered = hovered
            map_select_settle = MAP_SELECT_SETTLE
            if lock_flash then
                -- A flash message was mid-play (player had pressed X). Moving to a
                -- different level must KILL it and zero the on-screen animation
                -- instantly -- not leave the last 'show' frame lingering until the
                -- next gate's flash overwrites it.
                lock_flash = nil
                mainmemory.write_u8(A.LOCKED_MSG, 0)
                write_all_level_names()   -- repaint labels so no popup tail remains
            end
        elseif map_select_settle > 0 then
            map_select_settle = map_select_settle - 1
        end

        local x_now = is_x_pressed(input)
        local fresh_press = x_now and not x_was_down
        x_was_down = x_now

        local must_block = (not unlocked) or (map_select_settle > 0) or (not fresh_press and x_now)

        if x_now and must_block then
            block_x(input)
            -- 4.0.0: not with the card status on screen (TS2Q): it already
            -- says all of it, all the time.
            if (not unlocked) and not lock_flash and not (TS2Q and TS2Q.cards_on()) then
                start_lock_flash(hovered, get_lock_msg_type(hovered))
                -- Repaint now that a flash is active: write_level_name suppresses the
                -- (possibly buffer-spilling) goal shorthand while lock_flash is set, so
                -- hover 21 reverts to the short "locked" name and the popup owns the
                -- shared message buffer. The flash-end repaint below restores it.
                write_all_level_names()
            end
        end
        -- Drive the flash: writes 193 (show) / 0 (blank) to LOCKED_MSG every frame.
        -- One-shot 100-frame show for unlock/tokens; a single 75/10 cycle through
        -- every unmet condition for the goal gate.
        local was_flashing = lock_flash ~= nil
        if lock_flash then tick_lock_flash() end
        -- The goal label can extend into the message buffer; once a flash finishes,
        -- repaint the labels so the popup text never leaves a stale tail on the gate.
        if was_flashing and not lock_flash then write_all_level_names() end
        if unlocked then lock_flash=nil; mainmemory.write_u8(A.LOCKED_MSG,0) end
    end

    -- 4.0.0: the card status (TS2Q), now that the unlocks above are settled,
    -- and each card's token icons: the tokens you've actually got there.
    if TS2Q then pcall(TS2Q.token_icons); pcall(TS2Q.card_tick, MAP_LEVEL_ID) end

    -- Music skip on map
    update_music()
end

-- ── QUICK LOADS (2.3.2) ─────────────────────────────────────────────────────
-- Fast-forwards the loading screens between the level select and a COIN level,
-- both ways, and presses X for the player where the game waits for it. Toggled
-- from the client with /speedup (on by default).
--
-- What a load looks like (ts2_load_probe.lua, four trips): the load counter
-- A.LEVEL_READY climbs by a fixed step per screen, then the game waits.
--   ENTER  map(16) -> coin level      counter +6, then waits for X; Buzz flies in
--   LEAVE  coin level -> 0            counter +4, then waits for X
--          0 -> map(16)               counter +4, then the map is usable (no X)
-- So: speed up on the level change, press X once the counter has climbed and
-- the game is waiting, and put the speed back once the game took the press (on
-- the way in) or the map has finished its +4 (on the way out).
--
-- Bosses: on the way IN only (2.3.2 follow-up). Leaving a boss goes through its
-- defeat screen and the rewards, which are left alone. Never while a cutscene is playing
-- or queued (the cutscene trap holds 100% speed and must not inherit 6400% as
-- the speed to return to), and never past QS_MAX_FRAMES of game time -- whatever
-- happens, the player's own speed comes back.
--
-- X goes through BizHawk's controller input (joypad.set), NOT the pad buffer in
-- RAM: writing that buffer is what broke analog controllers in 2.3.1.
-- Globals: the main chunk is at Lua's 200-local ceiling.
QS_ADDR       = 0x1FEC20   -- client -> lua: 0xC0 = off, 0xC1 = on. Anything else = on
QS_SPEED      = 6400
QS_MAX_FRAMES = 1800       -- 30 s of game time, worst case, before giving up
-- 3.3.0: the way INTO a level waits longer. Some loads are just slow (a
-- Tarmac Trouble entry sat on its load for ~25 s), and giving up handed the
-- player 100% speed in the middle of a load that then looked like a freeze.
-- It still ends the moment Buzz is in control, a cutscene starts, or the
-- player turns quick loads off.
QS_ENTER_MAX_FRAMES = 7200 -- 2 minutes of game time
QS_COIN       = {[1]=true,[2]=true,[4]=true,[5]=true,[7]=true,[8]=true,
                 [10]=true,[11]=true,[13]=true,[14]=true}
QS_BOSS       = {[3]=true,[6]=true,[9]=true,[12]=true,[15]=true}   -- entry only
-- The load is "done" at +6 (measured on coin levels). If a load climbs by some
-- other amount, the counter simply stops: QS_STILL frames without a change after
-- it has moved at all counts as done too, so a different-shaped load can never
-- leave the level itself running at 6400%. The probe's slowest step was 108.
QS_STILL      = 240
-- After a boss WIN (not Prospector): boss -> its victory screen (35/38/41/44,
-- counter +1, waits for X) -> level 16 shows the SAVE screen (+6, waits for
-- Right then X -- Right moves to "don't save"; the cursor does not wrap, so extra
-- Rights are harmless) -> level select (+4 more). A pause-menu exit from a boss
-- goes straight to 16 with +6 and needs no button at all. (ts2_load_probe.lua,
-- Bombs Away and Zurg.)
QS_WIN_BOSS   = {[3]=true,[6]=true,[9]=true,[12]=true}       -- never Prospector
QS_VICTORY    = {[35]=true,[38]=true,[41]=true,[44]=true}
-- 0x0A12F4 reads 128 while the game waits on a prompt and 0 once it takes the
-- press -- every victory-screen and save-screen X in the probe did exactly that.
-- Nothing on the save screen is pressed until it reads 128.
QS_PROMPT     = 0x0A12F4
QS_SAVE_SETTLE = 60        -- frames after the save screen is up before touching it
-- Entering: both of these flip on the frame the game takes the X (probe: 2 of 2
-- entries, and on no gameplay press). Either one ends the pressing.
QS_TOOK_A, QS_TOOK_B = 0x0A12F4, 0x0A1701   -- 128 -> 0, 64 -> 0
qs = {phase=nil, last=-1, snap=0, frames=0, sped=false, prev=nil, pulse=0,
      pulses=0, a0=nil, b0=nil, cross=nil}

function qs_enabled() return mainmemory.read_u8(QS_ADDR) ~= 0xC0 end
function qs_cutscene_busy()
    return CS.active or CS.pending or CS_PLAYING or mainmemory.read_u8(SHARED_TRAP_CUTSCENE) > 0
end
-- Why quick loads are (not) running right now -- for the test script's panel.
function qs_status()
    if qs.phase then return "RUNNING: "..qs.phase end
    local r = {}
    if not qs_enabled() then r[#r+1] = "switched off" end
    if CS.active then r[#r+1] = "cutscene active" end
    if CS.pending then r[#r+1] = "cutscene pending" end
    if CS_PLAYING then r[#r+1] = "cutscene playing" end
    local q = mainmemory.read_u8(SHARED_TRAP_CUTSCENE)
    if q > 0 then r[#r+1] = "cutscene trap queued ("..q..")" end
    if #r == 0 then return "ready (into any level; out of coin levels; out of bosses but Prospector)" end
    return "BLOCKED: "..table.concat(r, ", ")
end
-- BizHawk versions differ on the top speed client.speedmode accepts; ask for the
-- most and step down until one sticks (checked where the speed is readable).
QS_SPEED_TRIES = {6400, 6399, 3200, 1600, 800}
function qs_speed_up()
    for _, v in ipairs(QS_SPEED_TRIES) do
        pcall(client.speedmode, v)
        local now = cs_read_speed()
        if now == nil or now == v then return v end
    end
    return nil
end
-- Sound: muted for the fast-forward (6400% audio is noise), and put back to
-- exactly what the player had -- someone who plays muted stays muted. Guarded:
-- older BizHawk builds have no sound switch for scripts, and then sound is just
-- left alone.
function qs_mute()
    if qs.muted then return end
    if not (client.GetSoundOn and client.SetSoundOn) then return end
    local ok, on = pcall(client.GetSoundOn)
    if not ok then return end
    qs.sound_prev = on and true or false
    if qs.sound_prev then pcall(client.SetSoundOn, false) end
    qs.muted = true
end
function qs_unmute()
    if not qs.muted then return end
    if qs.sound_prev and client.SetSoundOn then pcall(client.SetSoundOn, true) end
    qs.muted, qs.sound_prev = false, nil
end
function qs_restore(why)
    if qs.sped then
        pcall(client.speedmode, qs.prev or 100)
        qs.sped = false
    end
    qs_unmute()
    if qs.phase then ts2_debug("quick load: done ("..tostring(why)..") after "..qs.frames.." frames") end
    qs.why = why
    qs.phase, qs.frames, qs.pulse, qs.pulses = nil, 0, 0, 0
end
function qs_start(phase)
    qs.phase, qs.frames, qs.pulse, qs.pulses = phase, 0, 0, 0
    qs.snap = mainmemory.read_u8(A.LEVEL_READY)
    qs.a0, qs.b0 = nil, nil
    qs.ctr, qs.still = qs.snap, 0
    qs.prompt_seen, qs.save_x, qs.t, qs.rf, qs.xf, qs.wait = false, false, 0, 0, 0, 0
    qs.late, qs.bxy, qs.moved = false, nil, 0
    if not qs.sped then
        qs.prev = cs_read_speed()          -- the player's own speed, to put back
        for _, v in ipairs(QS_SPEED_TRIES) do if qs.prev == v then qs.prev = 100 end end
        qs.got = qs_speed_up()
        qs.sped = true
        qs_mute()
    end
    ts2_debug("quick load: "..phase.." (counter "..qs.snap..", speed "..tostring(qs.got)..")")
end
-- The pad's own name for X. Cores differ: Nymashock calls it "P1 X", others
-- "P1 Cross" -- dj_is_cross_name accepts both. Every X press goes through here.
function qs_cross()
    if not qs.cross then
        local ok, pad = pcall(joypad.get)
        if ok and type(pad) == "table" then
            for name, v in pairs(pad) do
                if type(name) == "string" and type(v) == "boolean" and dj_is_cross_name(name) then
                    qs.cross = name; break
                end
            end
        end
    end
    return qs.cross
end
function qs_press()
    -- 3 frames down, 3 up: a press the game sees as a press, repeated
    if not qs_cross() then return end
    if qs.pulse == 0 then qs.pulses = qs.pulses + 1 end
    if qs.pulse < 3 then pcall(joypad.set, {[qs.cross] = true}) end
    qs.pulse = (qs.pulse + 1) % 6
end

-- Every digital button on the pad, learned once from joypad.get().
function qs_buttons()
    if qs.btns then return qs.btns end
    local ok, pad = pcall(joypad.get)
    local list = {}
    if ok and type(pad) == "table" then
        for name, v in pairs(pad) do
            if type(name) == "string" and type(v) == "boolean" then list[#list+1] = name end
        end
    end
    if #list > 0 then qs.btns = list end
    return list
end
function qs_right()          -- the pad's own name for D-Pad Right, or nil
    if qs.right then return qs.right end
    for _, n in ipairs(qs_buttons()) do
        if n:find("Right", 1, true) and (n:find("D-Pad", 1, true) or n:find("Dpad", 1, true)
                                         or n == "P1 Right" or n == "Right") then
            qs.right = n; return n
        end
    end
    return nil
end
-- Hold every button released except `name` (pressed) this frame: on the save
-- screen nothing the player does can land on "Yes".
function qs_lock(name)
    local t = {}
    for _, n in ipairs(qs_buttons()) do t[n] = false end
    if name then t[name] = true end
    pcall(joypad.set, t)
end

function qs_update(level)
    local prev = qs.last
    qs.last = level
    if qs.phase then
        qs.frames = qs.frames + 1
        if qs_cutscene_busy() then qs_restore("cutscene"); return end
        if not qs_enabled() then qs_restore("turned off"); return end
        local cap = (qs.phase == "enter") and QS_ENTER_MAX_FRAMES or QS_MAX_FRAMES
        if qs.frames > cap then qs_restore("timed out"); return end
    end
    if level ~= prev then
        if qs.phase == "leave" and level == MAP_LEVEL_ID then
            qs.phase, qs.snap = "map", mainmemory.read_u8(A.LEVEL_READY)
        elseif (qs.phase == "victory" or qs.phase == "victory_out") and level == MAP_LEVEL_ID then
            qs.phase, qs.snap, qs.pulse, qs.pulses = "save", mainmemory.read_u8(A.LEVEL_READY), 0, 0
            qs.t, qs.rf, qs.xf, qs.wait, qs.save_x = 0, 0, 0, 0, false
        elseif qs.phase then
            qs_restore("unexpected level "..level)
        end
        if level == MAP_LEVEL_ID then qs.after_cs = nil end
        if not qs.phase and qs_enabled() and not qs_cutscene_busy() then
            if qs.after_cs and (QS_COIN[level] or QS_BOSS[level]) then
                -- the load that follows a Cutscene Trap's cutscene (see cs_complete)
                qs.after_cs = nil
                qs_start("enter"); qs.late = true
                ts2_debug("quick load: started after a cutscene")
            elseif prev == MAP_LEVEL_ID and (QS_COIN[level] or QS_BOSS[level]) then qs_start("enter")
            elseif QS_COIN[prev] and level == 0 then qs_start("leave")
            -- 4.0.0: with the recap skipped (TS2Q) a coin level goes straight to
            -- the map; its load is the same +4 the 0 -> map leg always was.
            elseif QS_COIN[prev] and level == MAP_LEVEL_ID then qs_start("map")
            elseif QS_WIN_BOSS[prev] and QS_VICTORY[level] then qs_start("victory")
            elseif QS_WIN_BOSS[prev] and level == MAP_LEVEL_ID then qs_start("boss_menu") end
        end
    end
    if not qs.phase then return end
    local ctr = mainmemory.read_u8(A.LEVEL_READY)
    local climbed = (ctr - qs.snap) % 256
    if ctr ~= qs.ctr then qs.ctr, qs.still = ctr, 0 else qs.still = qs.still + 1 end
    if qs.phase == "enter" then
        local a, b = mainmemory.read_u8(QS_TOOK_A), mainmemory.read_u8(QS_TOOK_B)
        -- (and if the counter never moves at all, give up waiting for it after
        -- 10 s of game time -- every load measured so far is under that). A
        -- quick load started after a cutscene (qs.late) can find the counter
        -- already climbed, so there the prompt being up is enough.
        local done = climbed >= 6 or (qs.still >= QS_STILL and (climbed >= 1 or qs.frames >= 600))
            or (qs.late and a == 128 and qs.frames >= 30)
        if not done then return end
        -- Buzz moving for half a second means the load is over, whatever took
        -- the X (the player may have pressed it first): never leave a level
        -- running at quick-load speed. Counted only once the load is done:
        -- Buzz's position is junk before that.
        local bxy = mainmemory.read_u8(A.BUZZ_X) * 256 + mainmemory.read_u8(A.BUZZ_Y)
        if qs.bxy ~= nil and bxy ~= qs.bxy then qs.moved = (qs.moved or 0) + 1 end
        qs.bxy = bxy
        if (qs.moved or 0) >= 30 then qs_restore("Buzz is moving"); return end
        if qs.a0 == nil then qs.a0, qs.b0 = a, b end
        if (qs.a0 ~= 0 and a == 0) or (qs.b0 ~= 0 and b == 0) then qs_restore("X taken"); return end
        -- 3.3.0: press only while the game is actually waiting on its prompt
        -- (QS_TOOK_A reads 128 then), and keep at it -- no more giving up after
        -- 10 presses. A press made while the load is still going is ignored by
        -- the game, which is how the old 10 were spent on a slow load and the
        -- player was left on it at normal speed. If the prompt never shows,
        -- fall back to a press every second, until QS_ENTER_MAX_FRAMES.
        if a == 128 then
            if qs.a0 ~= 128 then qs.a0 = 128 end   -- now "taken" is 128 -> 0
            qs_press()
        elseif qs.pulse ~= 0 then
            qs_press()                             -- finish a press already started
        else
            qs.wait = (qs.wait or 0) + 1
            if qs.wait >= 600 and qs.wait % 60 == 0 then qs_press() end
        end
    elseif qs.phase == "leave" then
        -- the level change to the map is the proof this press was taken
        if climbed >= 4 and qs.pulses < 40 then qs_press() end
    elseif qs.phase == "map" then
        if climbed >= 4 or (climbed >= 1 and qs.still >= QS_STILL) then qs_restore("level select ready") end
    elseif qs.phase == "boss_menu" then
        -- straight to the level select: no button, just its +6
        if climbed >= 6 or (climbed >= 1 and qs.still >= QS_STILL) then qs_restore("level select ready") end
    elseif qs.phase == "victory" then
        -- +1, then X once the prompt is up; stop the moment it is taken, so no
        -- X can carry over towards the save screen
        if climbed < 1 then return end
        local pr = mainmemory.read_u8(QS_PROMPT)
        if pr == 128 then qs.prompt_seen = true end
        if qs.prompt_seen and pr == 0 then qs.phase = "victory_out"; return end
        if qs.prompt_seen or qs.still >= QS_STILL then
            if qs.pulses < 10 or qs.pulse ~= 0 then qs_press() end
        end
    elseif qs.phase == "victory_out" then
        -- taken; nothing pressed while it changes over to the save screen
    elseif qs.phase == "save" then
        -- Every button held released for the whole save screen, except ours.
        if climbed < 6 then qs_lock(nil); return end
        qs.t = qs.t + 1
        local pr = mainmemory.read_u8(QS_PROMPT)
        if qs.t <= QS_SAVE_SETTLE then qs_lock(nil); return end
        -- Both buttons must be real names on THIS pad, or nothing is pressed
        -- here at all: a guessed name is silently ignored by BizHawk, which is
        -- how a Right could land and its X not.
        if not (qs_right() and qs_cross()) then qs_restore("save screen: pad button names not found"); return end
        if not qs.save_x then
            -- Right x3, counted ONLY on frames the prompt is up, so X can never
            -- go out unless three Rights really reached a waiting menu first.
            if pr ~= 128 then
                qs_lock(nil)
                qs.wait = qs.wait + 1
                -- never recognised: give the screen back to the player at normal speed
                if qs.wait > 300 then qs_restore("save screen not recognised") end
                return
            end
            qs.rf = qs.rf + 1
            if qs.rf <= 18 then qs_lock(((qs.rf - 1) % 6) < 3 and qs_right() or nil); return end
            if qs.rf <= 24 then qs_lock(nil); return end      -- a beat between Right and X
            qs.save_x, qs.xf = true, 0
        end
        if pr == 0 then                                       -- taken
            qs.phase, qs.snap = "save_out", ctr
            qs_lock(nil)
            return
        end
        qs.xf = qs.xf + 1
        if qs.xf > 60 then qs_restore("save screen did not take X"); return end
        qs_lock(((qs.xf - 1) % 6) < 3 and qs_cross() or nil)
    elseif qs.phase == "save_out" then
        if climbed >= 4 then qs_restore("level select ready") end
    end
end

if event and event.onexit then
    event.onexit(function()
        if qs.sped then pcall(client.speedmode, qs.prev or 100) end
        if qs.muted and qs.sound_prev and client.SetSoundOn then pcall(client.SetSoundOn, true) end
    end, "ts2_quickload")
end

-- ── LOGIC LAB SUPPORT (2.3.2) ───────────────────────────────────────────────
-- ts2_logic_lab.lua sets TS2_LOGIC_LAB and TS2_LAB_HOOK, then runs this file.
-- Nothing here does anything in a normal session: TS2_LAB_HOOK is nil, so the
-- one call in ts2_main is skipped, and ts2_lab_forget is only ever called by the
-- Lab. Globals, not locals: the main chunk is at the 200-local ceiling.
--
-- ts2_lab_forget: in a seed, a collected check stays collected -- the masks
-- below remember it for the session so it is never sent twice. The Lab wants
-- the opposite: every visit is a fresh attempt with a possibly different set of
-- moves, so on entering a level it wipes what this script remembers for THAT
-- level and lets detection run from zero again.
function ts2_lab_forget(level)
    battery_masks[level] = 0; life_masks[level] = 0; laser_masks[level] = 0
    if toy_collected_masks[level] then toy_collected_masks[level] = 0 end
    if SHARED_TOY_COLLECTED[level] then mainmemory.write_u8(SHARED_TOY_COLLECTED[level], 0) end
    token_checks_sent[level] = nil
    local hover = LEVEL_TO_HOVER[level]
    if hover and SHARED_TOKENS_COLLECTED[hover] then
        mainmemory.write_u8(SHARED_TOKENS_COLLECTED[hover], 0)
    end
    hint_lua_mask[level] = 0
    rex_lua_mask.lo = 0; rex_lua_mask.hi = 0
    for k, _ in pairs(rex_state) do rex_state[k] = 0 end
    mainmemory.write_u8(SHARED_REX_LOW, 0); mainmemory.write_u8(SHARED_REX_HIGH, 0)
    potato_collected_latch[level] = nil; potato_exchanged_latch[level] = nil
    local part = ({[1] = {SHARED_EAR_COLLECTED, SHARED_EAR_EXCHANGED},
                   [4] = {SHARED_EYE_COLLECTED, SHARED_EYE_EXCHANGED},
                   [7] = {SHARED_ARM_COLLECTED, SHARED_ARM_EXCHANGED},
                   [10] = {SHARED_FOOT_COLLECTED, SHARED_FOOT_EXCHANGED},
                   [13] = {SHARED_MOUTH_COLLECTED, SHARED_MOUTH_EXCHANGED}})[level]
    if part then mainmemory.write_u8(part[1], 0); mainmemory.write_u8(part[2], 0) end
    mainmemory.write_u8(SHARED_BOSS_DEFEATS, 0)
    boss_lua_mask = 0          -- or the defeat latch would put it straight back
    reset_boss_detection()
    -- The "seen it present first" guards. A savestate taken after a pickup puts
    -- the level back with that pickup already gone; without these cleared, the
    -- first frame after the load would read "gone" and call it a fresh find.
    part_seen_present = {}; life_seen_present = {}
    battery_seen_present = {}; laser_seen_present = {}
    potato_collect_streak = {}
    LAB_TOY_SEEN = {}
end
-- 4.0.2: the Lab's Rex hiding spot picker (numpad 1 / 3) moves Rex mid-visit;
-- this forgets only that Rex was talked to, so he can be recorded again at the
-- new spot without wiping anything else found this visit.
function ts2_lab_forget_rex()
    rex_lua_mask.lo = 0; rex_lua_mask.hi = 0
    for k, _ in pairs(rex_state) do rex_state[k] = 0 end
    mainmemory.write_u8(SHARED_REX_LOW, 0); mainmemory.write_u8(SHARED_REX_HIGH, 0)
end

-- Rex Hide 'n Seek data (3.2.0), generated by tools/gen_rex_spots.py from the
-- master sheet and the mapping probes' rex_spots.txt / rex_originals.txt.
-- Per level: Rex's actor slot and talk list, his own spot (actor x y z, y at
-- +0x8C), idle facing, the clean talk list (list units), and the five hiding
-- spots: dx dy dz (list units from his own spot), turn, Buzz's talk spot
-- (relative to Rex, or nil for the default), and for a spot on a moving floor
-- the floor mesh, Rex's position on it, and the floor yaw the turn belongs to.
-- (Built inside a function: a table this size needs more registers than the
-- main chunk has left next to its 200 locals.)
REX_HIDE_DATA = (function() return {
  [1] = { slot = 35, list = 39, count = 18, actor = { 561856, 60032, -354176, 60032 }, rot = { 2848, 2848 },
    pts = { 16574, 1842, -11380, 17539, 1851, -11058, 16816, 1603, -10399, 16660, 1575, -10367, 16257, 1447, -10440, 15983, 1342, -10763, 16041, 1451, -11325, 16472, 1587, -11647, 16878, 1603, -11715, 17102, 1603, -11694, 17035, 1705, -11160, 17104, 1705, -11147, 17269, 1667, -11112, 17402, 1559, -11077, 17461, 1467, -11065, 17492, 1389, -11057, 17514, 1334, -11053, 17531, 1308, -11049 },
    spots = {
      { -7120, -712, 7024, turn = 3253, buzz = nil, ride = nil, zone = false },
      { -580, -7531, -1550, turn = 1277, buzz = nil, ride = nil, zone = false },
      { -44, 3500, 12005, turn = 2391, buzz = { 996, 0, -206 }, ride = nil, zone = false },
      { 3058, 3587, 571, turn = 2945, buzz = { 411, -5, -724 }, ride = nil, zone = false },
      { 4674, 12704, 7180, turn = 4006, buzz = nil, ride = nil, zone = false },
    } },
  [2] = { slot = 27, list = 11, count = 38, actor = { 270432, 4768, 446368, 4768 }, rot = { 2416, 2416 },
    pts = { 7875, 148, 12621, 8311, 148, 13291, 8413, -74, 12146, 8567, -109, 11945, 8768, -169, 11754, 9018, -228, 11597, 9304, -287, 11504, 9639, -372, 11466, 9922, -429, 11514, 10135, -455, 11627, 10279, -466, 11776, 10333, -474, 11974, 10285, -470, 12192, 10199, -462, 12427, 10103, -445, 12651, 10012, -423, 12873, 9948, -382, 13111, 9874, -322, 13345, 9794, -264, 13548, 9719, -228, 13698, 7931, -84, 12690, 7957, -84, 12692, 8000, -84, 12702, 8045, -84, 12721, 8085, -84, 12753, 8116, -84, 12788, 8137, -84, 12824, 8146, -84, 12858, 8139, -84, 12887, 8130, -84, 12909, 8123, -84, 12927, 8122, -84, 12948, 8124, -84, 12960, 8127, -84, 12967, 8130, -84, 12973, 8133, -84, 12977, 8136, -84, 12982, 8140, -84, 12985 },
    spots = {
      { 5281, -148, -14451, turn = 2616, buzz = { 793, 0, 98 }, ride = nil, zone = false },
      { 4823, -1421, -14396, turn = 3779, buzz = { -72, 0, -796 }, ride = nil, zone = false },
      { -5790, -16760, -3936, turn = 3092, buzz = { 559, -5, -388 }, ride = nil, zone = false },
      { -15682, 1500, -6420, turn = 584, buzz = { -796, 0, -78 }, ride = nil, zone = false },
      { -12771, -1574, 757, turn = 3058, buzz = { 578, -5, -358 }, ride = nil, zone = false },
    } },
  [4] = { slot = 17, list = 35, count = 16, actor = { -281312, 32, 623904, 32 }, rot = { 1632, 1632 },
    pts = { -8129, -11, 18997, -8901, -11, 18849, -8522, -634, 18124, -8867, -609, 18130, -9261, -591, 18261, -9561, -572, 18647, -9657, -584, 19105, -9462, -636, 19601, -9123, -703, 19929, -8680, -148, 19271, -8212, -138, 19442, -7680, -99, 19419, -7369, -68, 19151, -7266, -42, 18762, -7561, -62, 18372, -7980, -66, 18172 },
    spots = {
      { 21695, -7499, 415, turn = 1675, buzz = nil, ride = nil, zone = true },
      { 3958, -2885, -19026, turn = 109, buzz = nil, ride = nil, zone = false },
      { 4344, -19999, -38214, turn = 3196, buzz = { 1, 0, 786 }, ride = nil, zone = false },
      { 11480, -15626, -33956, turn = 2142, buzz = nil, ride = nil, zone = false },
      { -3757, 2, 1302, turn = 3175, buzz = { -24, 0, 786 }, ride = nil, zone = false },
    } },
  [5] = { slot = 34, list = 20, count = 30, actor = { 245312, 0, 438304, 0 }, rot = { 2528, 2528 },
    pts = { 7306, -1, 13313, 7659, -1, 13693, 6644, -208, 12696, 6591, -225, 12560, 6579, -254, 12419, 6635, -289, 12289, 6741, -330, 12161, 6881, -376, 12039, 7053, -434, 11930, 7250, -475, 11843, 7456, -503, 11806, 7667, -521, 11841, 7835, -521, 11940, 7998, -503, 12090, 8145, -468, 12241, 8260, -434, 12378, 7163, -208, 13343, 7184, -208, 13311, 7212, -208, 13283, 7240, -208, 13262, 7269, -208, 13246, 7305, -208, 13235, 7355, -208, 13235, 7414, -208, 13244, 7499, -208, 13269, 7597, -208, 13310, 7692, -208, 13350, 7761, -208, 13386, 7819, -208, 13417, 7864, -208, 13444 },
    spots = {
      { -3731, -20074, -26981, turn = 1983, buzz = nil, ride = nil, zone = false },
      { -997, -7495, -15633, turn = 1572, buzz = { 17, -34, 945 }, ride = nil, zone = false },
      { -3130, 2173, 16867, turn = 3607, buzz = nil, ride = nil, zone = false },
      { -26201, -2514, -10151, turn = 3007, buzz = nil, ride = nil, zone = false },
      { -48465, 3000, -29844, turn = 4047, buzz = { -323, 0, -405 }, ride = nil, zone = false },
    } },
  [7] = { slot = 31, list = 11, count = 30, actor = { -431840, -95968, 547744, -95968 }, rot = { 1664, 1664 },
    pts = { -13119, -3020, 16350, -13350, -3018, 16950, -12263, -3225, 16285, -12117, -3243, 16280, -11980, -3272, 16316, -11876, -3307, 16411, -11791, -3347, 16554, -11722, -3393, 16726, -11675, -3451, 16924, -11659, -3492, 17139, -11692, -3521, 17346, -11795, -3538, 17533, -11944, -3538, 17659, -12139, -3521, 17764, -12330, -3486, 17852, -12498, -3451, 17915, -13046, -3225, 16561, -13022, -3225, 16592, -13005, -3225, 16627, -12995, -3225, 16660, -12989, -3225, 16693, -12991, -3225, 16730, -13002, -3225, 16766, -13026, -3225, 16804, -13059, -3225, 16844, -13101, -3225, 16888, -13151, -3225, 16935, -13198, -3225, 16978, -13249, -3225, 17021, -13288, -3225, 17051 },
    spots = {
      { -3176, 3000, -10340, turn = 2201, buzz = { -131, -79, 972 }, ride = nil, zone = false },
      { 23434, 2950, -29134, turn = 2708, buzz = { 386, 0, 514 }, ride = nil, zone = false },
      { 6819, -1499, -5543, turn = 2655, buzz = { 343, 0, 544 }, ride = nil, zone = false },
      { -1904, 1325, -16702, turn = 256, buzz = nil, ride = nil, zone = false },
      { -3547, 3000, 1345, turn = 806, buzz = { -491, 0, -415 }, ride = nil, zone = false },
    } },
  [8] = { slot = 41, list = 5, count = 30, actor = { 398400, 0, 212960, 0 }, rot = { 928, 928 },
    pts = { 13107, -1, 6749, 12440, -1, 6654, 13501, -208, 7478, 13554, -225, 7614, 13567, -254, 7755, 13512, -289, 7885, 13406, -330, 8013, 13266, -376, 8136, 13095, -434, 8246, 12898, -475, 8334, 12692, -503, 8371, 12482, -521, 8337, 12312, -521, 8238, 12149, -503, 8089, 12002, -468, 7939, 11886, -434, 7802, 12979, -208, 6833, 12959, -208, 6866, 12931, -208, 6894, 12903, -208, 6914, 12874, -208, 6931, 12839, -208, 6941, 12788, -208, 6942, 12729, -208, 6933, 12644, -208, 6908, 12546, -208, 6868, 12451, -208, 6828, 12381, -208, 6792, 12324, -208, 6762, 12278, -208, 6735 },
    spots = {
      { -19441, 1, -1241, turn = 2510, buzz = { -568, 0, 362 }, ride = nil, zone = false },
      { 1824, -2001, 6419, turn = 1124, buzz = { -8, 4, -623 }, ride = nil, zone = false },
      { -24902, 1, -4279, turn = 1692, buzz = { -521, 0, -427 }, ride = nil, zone = false },
      { -7181, -3148, -9803, turn = 1107, buzz = nil, ride = nil, zone = false },
      { -2139, -3148, -12826, turn = 1064, buzz = nil, ride = nil, zone = false },
    } },
  [10] = { slot = 23, list = 38, count = 18, actor = { -183840, -320032, -3680, -320032 }, rot = { 2944, 2944 },
    pts = { -6609, -10002, -283, -5746, -10002, -113, -5863, -10528, 397, -6137, -10441, 385, -6498, -10352, 319, -6872, -10298, 14, -6923, -10311, -336, -6731, -10367, -677, -6389, -10417, -785, -6118, -10453, -805, -6077, -10302, 81, -6276, -10277, 67, -6450, -10264, -21, -6577, -10264, -140, -6614, -10264, -298, -6497, -10270, -436, -6365, -10277, -452, -6171, -10295, -421 },
    spots = {
      { -9728, 9952, -2854, turn = 1598, buzz = { 557, 0, 681 }, ride = nil, zone = false },
      { -7208, 7899, -2877, turn = 1140, buzz = { -15, 0, 879 }, ride = nil, zone = false },
      { -2340, -15237, 5811, turn = 2156, buzz = { 1882, 240, 54 }, ride = nil, zone = false },
      { 11562, -326, 10776, turn = 3490, buzz = { -526, 5327, -1098 }, ride = nil, zone = true },
      { 8820, -1423, -1789, turn = 142, buzz = nil, ride = { mesh = 20, rel = { 825, 1999, -1904 }, yaw = 0.0 }, zone = true },
    } },
  [11] = { slot = 12, list = 20, count = 18, actor = { 66592, 192032, 46112, 192032 }, rot = { 2848, 2848 },
    pts = { 1110, 5974, 1127, 2074, 5983, 1449, 1351, 5735, 2108, 1195, 5707, 2140, 792, 5579, 2067, 518, 5474, 1744, 576, 5583, 1182, 1007, 5719, 860, 1413, 5735, 792, 1637, 5735, 813, 1570, 5837, 1347, 1639, 5837, 1360, 1804, 5799, 1395, 1937, 5691, 1430, 1996, 5599, 1442, 2027, 5521, 1450, 2049, 5466, 1454, 2066, 5440, 1458 },
    spots = {
      { 476, -446, -3922, turn = 218, buzz = { -1159, 447, 14 }, ride = nil, zone = false },
      { 4863, -3499, -2688, turn = 497, buzz = { -919, 0, 433 }, ride = nil, zone = false },
      { -22077, -3902, 13721, turn = 3283, buzz = { -1, 1219, -1224 }, ride = nil, zone = false },
      { -24680, 0, -3116, turn = 2284, buzz = { 1016, 0, -41 }, ride = nil, zone = false },
      { -24131, -3999, -2416, turn = 3297, buzz = nil, ride = nil, zone = false },
    } },
  [13] = { slot = 33, list = 34, count = 18, actor = { 346048, 0, 728448, 0 }, rot = { 2752, 2752 },
    pts = { 10064, -1, 22373, 10798, 0, 22747, 10494, -565, 23272, 10209, -589, 23295, 9775, -613, 23301, 9271, -661, 23246, 8770, -738, 23061, 8404, -789, 22685, 8174, -866, 22217, 8093, -916, 21782, 10513, -220, 22792, 10413, -220, 22766, 10313, -220, 22732, 10221, -220, 22686, 10121, -220, 22628, 10022, -220, 22544, 9957, -220, 22447, 9931, -220, 22333 },
    spots = {
      { -15545, 1, -12721, turn = 2339, buzz = { 824, 0, 20 }, ride = nil, zone = false },
      { -4001, -4180, -25042, turn = 3859, buzz = { -370, -70, -408 }, ride = nil, zone = false },
      { -5657, -15898, -12922, turn = 2845, buzz = { 429, 0, -401 }, ride = nil, zone = false },
      { -4220, -2033, -41718, turn = 2398, buzz = { 822, 0, -54 }, ride = nil, zone = false },
      { 980, -9248, -35399, turn = 3360, buzz = nil, ride = nil, zone = false },
    } },
  [14] = { slot = 47, list = 10, count = 30, actor = { -1026464, -28768, -200416, -28768 }, rot = { 2064, 2064 },
    pts = { -32102, -916, -7077, -32081, -916, -6260, -31569, -1123, -7653, -31451, -1140, -7739, -31318, -1169, -7786, -31178, -1204, -7765, -31027, -1245, -7695, -30874, -1291, -7590, -30724, -1349, -7452, -30591, -1390, -7283, -30503, -1418, -7093, -30483, -1436, -6880, -30536, -1436, -6692, -30640, -1418, -6497, -30748, -1383, -6317, -30853, -1349, -6170, -32064, -1123, -6987, -32027, -1123, -6975, -31993, -1123, -6955, -31966, -1123, -6934, -31943, -1123, -6909, -31924, -1123, -6878, -31911, -1123, -6829, -31904, -1123, -6769, -31908, -1123, -6681, -31921, -1123, -6576, -31937, -1123, -6474, -31954, -1123, -6397, -31969, -1123, -6334, -31984, -1123, -6284 },
    spots = {
      { 32240, 751, 942, turn = 3472, buzz = nil, ride = nil, zone = false },
      { 10088, 900, -27762, turn = 3672, buzz = { 478, 0, -663 }, ride = nil, zone = false },
      { -678, -2173, 3618, turn = 3451, buzz = nil, ride = nil, zone = false },
      { 34890, -2265, -16288, turn = 2135, buzz = nil, ride = { mesh = 8, rel = { -4306, 431, -7483 }, yaw = -4866.5 }, zone = true },
      { 59056, -1601, -16611, turn = 4093, buzz = { -18, 0, -817 }, ride = nil, zone = false },
    } },
} end)()

-- ============================================================================
-- 3.2.0 ADDITIONS (TS2X): Rex Hide 'n Seek, Remembered Shortcuts, sound
-- filler/traps, Eject Buzz, and the music randomizer on the new method.
-- Built inside one function so its locals don't count against the main chunk
-- (which is at the 200-local ceiling); everything outside reaches it through
-- the global table TS2X. Every patch below is checked and rewritten each frame
-- where it matters: a savestate can take any of them back out.
-- All of it was worked out and tested in game with the 2026-11-14/15 probes:
-- npc_probe12 (Rex), shortcut_test, sfx_trap_test, exit_trap_test,
-- music_system_test and map_music_test2.
-- ============================================================================
TS2X = (function()
    local mm = mainmemory
    local M = {}
    local LEVEL_ADDR = 0x0A16A8
    local BUZZ_POS   = 0x0B2188
    local BUZZ_ROT   = 0x0B2196
    local BOSS_FLAG  = 0x0A1664          -- s32, 1 in a boss level (and while an exit is forced)
    local EXIT_STATE = 0x0A1544          -- s32, the pickup / exit state machine
    local RESULT     = 0x0A136E          -- s16, death / exit word
    local LEVEL_IDX  = { [1] = 0, [2] = 1, [4] = 2, [5] = 3, [7] = 4, [8] = 5, [10] = 6, [11] = 7, [13] = 8, [14] = 9 }
    local BOSS_LEVEL = { [3] = true, [6] = true, [9] = true, [12] = true, [15] = true }
    local function in_level(l) return l >= 1 and l <= 15 end
    local function dbg(s) if ts2_debug then pcall(ts2_debug, s) end end

    -- ── shared bytes (client <-> lua) ─────────────────────────────────────
    local REX_SPOT_BASE = 0x1FE954       -- 10 bytes, 0xE0 | spot (1-5) per level index
    local FEATURE2      = 0x1FE95E       -- 0x50 | bit0 Remembered Shortcuts, bit1 Jump Scare quiet, bit2 Jump Scare off
    local SHORTCUTS     = 0x1FEC2C       -- remembered shortcut bits, both ways
    local Q_EJECT, Q_NTTL, Q_WHOA, Q_VOICES, Q_QUIP = 0x1FEC2D, 0x1FEC2E, 0x1FEC2F, 0x1FEC30, 0x1FEC31
    local Q_JUMP        = 0x1FEC32       -- 3.3.0 Jump Scare queue
    local CONN_GEN      = 0x1FE96A

    local function feature2(bit)
        local v = mm.read_u8(FEATURE2)
        return (v & 0xF0) == 0x50 and (v & bit) ~= 0
    end

    -- ======================================================================
    -- SOUND: play any sound id through the game's delayed-sound queue
    -- ======================================================================
    local SFX_TABLE, LEVEL_LIST, PITCH_TABLE = 0x09C70C, 0x09C6A4, 0x0C5DA0
    local QUEUE, QUEUE_SLOTS, QUEUE_NEXT = 0x0B2278, 7, 0x0A164C
    -- Four 16-byte scratch scripts at 0x1FED40-0x1FED7F (NOT 0x1FEC40, where the
    -- probes had them: that is the Potato Head reward buffer).
    local SCRIPTS, BANK = 0x1FED40, 0x0BB8D8
    local REX_YELL, YELL_VOL = 170, 128
    local yell_muted = false                         -- Rex Hide 'n Seek has 170 silenced
    -- 3.3.0: the 50-coins jingle, held silent with Coinsanity (see
    -- coin_fifty_jingle). Its normal volume, for when we play it ourselves.
    local COIN50, COIN50_VOL = 79, 96
    local coin50_muted = false
    local function sample_size(tone)
        if mm.read_u32_le(BANK) ~= 0x56414270 then return 0 end
        local programs = mm.read_u16_le(BANK + 0x12)
        if tone < 1 or tone > programs * 16 then return 0 end
        local tones = BANK + 32 + 128 * 16
        local vag = mm.read_u16_le(tones + (tone - 1) * 32 + 22)
        if vag < 1 or vag > 255 then return 0 end
        return mm.read_u16_le(tones + programs * 16 * 32 + vag * 2) * 8
    end
    local function resolve(i)
        local e = SFX_TABLE + i * 16
        local tone, pitch, vol = mm.read_u16_le(e), mm.read_s16_le(e + 2), mm.read_s16_le(e + 4)
        if i == REX_YELL and yell_muted and vol == 0 then vol = YELL_VOL end   -- the trap still plays it
        if i == COIN50 and coin50_muted and vol == 0 then vol = COIN50_VOL end
        if tone & 0x4000 ~= 0 then
            local level = mm.read_u8(LEVEL_ADDR)
            local p = LEVEL_LIST + (tone & 0x3FFF) * 2
            tone = 0
            for _ = 1, 32 do
                if mm.read_s16_le(p) == level then tone = mm.read_u16_le(p + 2); break end
                p = p + 4
            end
        end
        tone = tone & 0x7FFF
        if pitch <= 0 then pitch = mm.read_s16_le(PITCH_TABLE + (-pitch) * 2) end
        local ok = tone >= 1 and tone <= 0x7F
        return { tone = tone, pitch = pitch, vol = vol, size = ok and sample_size(tone) or 0 }
    end
    local script_i = 0
    function M.play(i, vol_override)
        local ok, r = pcall(function()
            local s = resolve(i)
            if s.size < 48 then return false end
            local nxt = mm.read_u32_le(QUEUE_NEXT)
            local slot = nil
            for n = QUEUE_SLOTS - 1, 0, -1 do
                if n ~= nxt and mm.read_u32_le(QUEUE + n * 20 + 0x0C) == 0 then slot = n; break end
            end
            if not slot then return false end
            local sc = SCRIPTS + script_i * 16
            script_i = (script_i + 1) % 4
            mm.write_s16_le(sc, s.tone); mm.write_s16_le(sc + 2, s.pitch); mm.write_s16_le(sc + 4, vol_override or s.vol)
            mm.write_u16_le(sc + 6, 0); mm.write_s16_le(sc + 8, -1)
            local base = QUEUE + slot * 20
            for k = 0, 8, 4 do mm.write_s32_le(base + k, mm.read_s32_le(BUZZ_POS + k)) end
            mm.write_u16_le(base + 0x10, 0)
            mm.write_u32_le(base + 0x0C, 0x80000000 + sc)
            return true
        end)
        return ok and r
    end
    local function present(ids)
        local out = {}
        for _, i in ipairs(ids) do if resolve(i).size >= 3000 then out[#out + 1] = i end end
        return out
    end

    -- ── the sound traps and the Buzz Quip filler (none of them are kept for later) ──
    local strap = nil                     -- { name, ids, gap, left, next }
    local function start_strap(name, ids, gap)
        if #ids == 0 then dbg(name .. ": nothing to play in this level"); return end
        strap = { name = name, ids = ids, gap = gap, left = 600, next = 0 }
        dbg(name .. " trap started")
    end
    local function take(addr)
        local q = mm.read_u8(addr)
        if q > 0 then mm.write_u8(addr, q - 1); return true end
        return false
    end
    local function sound_tick(level, live)
        if not (in_level(level) and live) then
            -- not in a level: these are dropped, not saved up
            for _, a in ipairs({ Q_NTTL, Q_WHOA, Q_VOICES, Q_QUIP }) do
                if mm.read_u8(a) ~= 0 then mm.write_u8(a, 0) end
            end
            strap = nil
            return
        end
        if take(Q_QUIP) then
            local ids = present({ 169, 206, 207 })
            if #ids > 0 then M.play(ids[math.random(#ids)]) end
        end
        if take(Q_NTTL) then
            local i = nil
            for _, c in ipairs({ 206, 207 }) do if resolve(c).size == 7856 then i = c; break end end
            start_strap("No Time to Lose", i and { i } or {}, 36)
        end
        if take(Q_WHOA) then start_strap("WHOA!", { 22 }, 60) end
        if take(Q_VOICES) then
            local ids = {}
            for v = 170, 183 do ids[#ids + 1] = v end
            start_strap("Buzz Is Hearing Voices", present(ids), 48)
        end
        if strap then
            if strap.next <= 0 then
                if M.play(strap.ids[math.random(#strap.ids)]) then strap.next = strap.gap end
            end
            strap.next = strap.next - 1
            strap.left = strap.left - 1
            if strap.left <= 0 then strap = nil end
        end
    end

    -- ======================================================================
    -- JUMP SCARE (3.3.0, ts2_jumpscare_test): Buzz's visor face over the whole
    -- screen for 45 frames, shaking, while "No Time to Lose" plays three times
    -- at once at volume 200 (Quieter Jump Scare or /jumpscare quiet: once, at
    -- 160; /jumpscare off: dropped).
    -- ======================================================================
    -- The face is the 64x64 picture model 45 (the visor) uses, in the level's
    -- Buzz texture page. A small stub at 0x8000F200 adds one full-screen textured
    -- quad (copied from the template at 0x8000F300) to the HUD's ordering-table
    -- entry, then carries on into the HUD routine (0x80074F80), so the face is
    -- drawn after the level and on top of the HUD. The game's two calls of the
    -- HUD routine are pointed at the stub only while a scare is on screen, and
    -- put back right after. The picture is looked up in video memory (row 31 is
    -- unique there; a hash checks all 64 rows) once per level load.
    -- 3.4.0: moved from 0x1FE000 / 0x1FE7BC / 0x1FE7C0. The Final Showdown (and
    -- its Level Select preview) keeps graphics in 0x1FE000-0x1FE70F, so a scare
    -- there could have drawn garbage or crashed. 0x8000F200+ is unused kernel
    -- memory (zero in every dump), next to the Souls stub.
    local JS_STUB, JS_SHOW, JS_TEMPLATE = 0x00F200, 0x00F2FC, 0x00F300
    local JS_CODE = {
        0x3C088001, 0x8D09F2FC, 0x3C0A800A, 0x1120001D, 0x8D4B1608, 0x8D4C1438, 0x256D0028,
        0x01AC702B, 0x11C00018, 0x250EF300, 0x256F0004, 0x25D80024, 0x8DD90000, 0x25CE0004,
        0xADF90000, 0x15D8FFFC, 0x25EF0004, 0x8D4E1468, 0x00000000, 0x25CE02BC, 0x8DCF0000,
        0x3C1800FF, 0x3718FFFF, 0x01F8C824, 0x3C090900, 0x0329C825, 0xAD790000, 0x0178C824,
        0x3C09FF00, 0x01E97824, 0x01F97825, 0xADCF0000, 0xAD4D1608, 0x0801D3E0, 0x00000000,
    }
    local JS_CALLS, JS_JAL_HUD, JS_JAL_STUB = { 0x07B820, 0x07BC3C }, 0x0C01D3E0, 0x0C003C80
    local JS_JAL_OLD = 0x0C07F800                -- 3.3.x's stub at 0x1FE000 (a savestate may hold it)
    local JS_FRAMES, JS_W, JS_H = 45, 512, 240
    local function js_hexs(h) return (h:gsub("..", function(c) return string.char(tonumber(c, 16)) end)) end
    local JS_ROW31 = js_hexs("88c8abcbccddddddddcd2c00c2ccbcbb7a5544444475a9bacbccccccbb9ab988")
    local JS_HASH = 422007304
    local JS_CLUT = js_hexs("fffb29e1d6da7fc33fbfdeb6bdb29bb2caac59aa15a6d3a16f992c9586880180")
    local js = { face = nil, key = nil, left = 0, frame = 0, hooked = false }
    local function js_locate()
        local ok, v = pcall(memory.read_bytes_as_binary_string, 0, 0x100000, "GPURAM")
        if not ok or type(v) ~= "string" or #v ~= 0x100000 then dbg("jump scare: can't read video memory"); return nil end
        local p = 1
        while true do
            local st = v:find(JS_ROW31, p, true)
            if not st then break end
            p = st + 1
            local off = st - 1
            if off % 2 == 0 then
                local hx, y = (off // 2) % 1024, (off // 2) // 1024 - 31
                if y >= 0 and y + 63 < 512 then
                    local h = 0
                    for r = 0, 63 do
                        local o = ((y + r) * 1024 + hx) * 2
                        for k = o + 1, o + 32 do h = (h * 31 + v:byte(k)) % 1000000007 end
                    end
                    local tpx, tpy = (hx // 64) * 64, (y // 256) * 256
                    local u, vv = (hx - tpx) * 4, y - tpy
                    if h == JS_HASH and u + 63 <= 255 and vv + 63 <= 255 then
                        local c = v:find(JS_CLUT, 1, true)
                        while c and (c - 1) % 32 ~= 0 do c = v:find(JS_CLUT, c + 1, true) end
                        if not c then dbg("jump scare: face found but not its colours"); return nil end
                        local cx, cy = ((c - 1) // 2) % 1024, ((c - 1) // 2) // 1024
                        return { tpage = (tpx // 64) | ((tpy // 256) << 4), clut = (cy << 6) | (cx // 16), u = u, v = vv }
                    end
                end
            end
        end
        dbg("jump scare: the face isn't in video memory in this level")
        return nil
    end
    local function js_hook(on)
        if on then
            for i, w in ipairs(JS_CODE) do
                local a = JS_STUB + (i - 1) * 4
                if mm.read_u32_le(a) ~= w then mm.write_u32_le(a, w) end
            end
            for _, a in ipairs(JS_CALLS) do
                local w = mm.read_u32_le(a)
                if w == JS_JAL_HUD or w == JS_JAL_OLD then mm.write_u32_le(a, JS_JAL_STUB) end
            end
        else
            mm.write_u32_le(JS_SHOW, 0)
            for _, a in ipairs(JS_CALLS) do
                local w = mm.read_u32_le(a)
                if w == JS_JAL_STUB or w == JS_JAL_OLD then mm.write_u32_le(a, JS_JAL_HUD) end
            end
        end
        js.hooked = on
    end
    local function js_picture(f, frame)
        local function xy(x, y) return ((y & 0xFFFF) << 16) | (x & 0xFFFF) end
        -- the 4:3 crop of the picture (rows 8-55), a bit oversized and shaking
        local u0, u1, v0, v1 = f.u, f.u + 63, f.v + 8, f.v + 55
        local jx, jy = math.random(-10, 10), math.random(-6, 6)
        local x0, y0, x1, y1 = -16 + jx, -8 + jy, JS_W + 16 + jx, JS_H + 8 + jy
        local b = frame < 3 and 0xC0 or 0x80              -- a flash on the first frames
        local words = {
            0x2C000000 | (b << 16) | (b << 8) | b,
            xy(x0, y0), u0 | (v0 << 8) | (f.clut << 16),
            xy(x1, y0), u1 | (v0 << 8) | (f.tpage << 16),
            xy(x0, y1), u0 | (v1 << 8),
            xy(x1, y1), u1 | (v1 << 8),
        }
        for i, w in ipairs(words) do mm.write_u32_le(JS_TEMPLATE + (i - 1) * 4, w) end
    end
    local function jumpscare_tick(level, live)
        if js.left > 0 then
            if not (in_level(level) and live) or CS_PLAYING then js.left = 0
            else
                js_picture(js.face, js.frame)
                mm.write_u32_le(JS_SHOW, 1)
                js.frame = js.frame + 1
                js.left = js.left - 1
                return
            end
        end
        if js.hooked then js_hook(false) end
        -- 3.4.0: a savestate from 3.3.x can hold the old stub's call: put the
        -- HUD routine back (the old stub's memory is the Final Showdown's).
        for _, a in ipairs(JS_CALLS) do
            if mm.read_u32_le(a) == JS_JAL_OLD then mm.write_u32_le(a, JS_JAL_HUD) end
        end
        if mm.read_u8(Q_JUMP) == 0 then return end
        if not in_level(level) then mm.write_u8(Q_JUMP, 0); return end      -- dropped, like the other traps
        if feature2(4) then                                                  -- /jumpscare off
            mm.write_u8(Q_JUMP, 0); dbg("jump scare: off (/jumpscare), dropped"); return
        end
        if not live or CS_PLAYING then return end                           -- waits for the level
        mm.write_u8(Q_JUMP, mm.read_u8(Q_JUMP) - 1)
        local key = level * 65536 + mm.read_u16_le(0x0A1044)
        if js.key ~= key then js.face = js_locate(); js.key = key end
        if not js.face then return end
        local id = nil
        for _, c in ipairs({ 206, 207 }) do if resolve(c).size == 7856 then id = c; break end end
        local quiet = feature2(2)
        local layers, vol = quiet and 1 or 3, quiet and 160 or 200
        if id then for _ = 1, layers do M.play(id, vol) end end
        js_hook(true)
        js.left, js.frame = JS_FRAMES - 1, 1             -- this frame is the first of the 45
        js_picture(js.face, 0)
        mm.write_u32_le(JS_SHOW, 1)
        dbg(string.format("jump scare in level %d%s", level, quiet and " (quieter)" or ""))
    end

    -- ======================================================================
    -- EJECT BUZZ: the zoom-out exit a token uses, forced (exit_trap_test)
    -- ======================================================================
    -- Starts the game's own exit sequence: it waits until Buzz is standing still,
    -- zooms in, plays "To infinity and beyond" and flies him out. Never in a boss
    -- level, where the game would count it as winning the fight. Returns whether
    -- it started.
    function M.zoom_exit(level)
        if not in_level(level) or BOSS_LEVEL[level] then return false end
        if mm.read_s32_le(BOSS_FLAG) ~= 0 then return false end
        if mm.read_s32_le(EXIT_STATE) ~= 0 or mm.read_s16_le(RESULT) ~= 0 then return false end
        mm.write_s32_le(BOSS_FLAG, 1)
        mm.write_s32_le(EXIT_STATE, 1)
        dbg("zoom exit started in level " .. level)
        return true
    end
    local function coin50_tick()
        local a = SFX_TABLE + COIN50 * 16 + 4
        local want = is_coinsanity and is_coinsanity()
        if want then
            if mm.read_s16_le(a) ~= 0 then mm.write_s16_le(a, 0) end
            coin50_muted = true
        elseif coin50_muted then
            if mm.read_s16_le(a) == 0 then mm.write_s16_le(a, COIN50_VOL) end
            coin50_muted = false
        end
    end
    M.coin50_tick = coin50_tick

    -- 3.3.0: checked planes and Zurg Boats, kept despawned on EVERY frame. The
    -- client's own write lands twice a second, and in between a boat could
    -- surface and hurt Buzz and a plane sat in its spawn animation (a plane
    -- box keeps relaunching its planes). The client lists them at 0x1FE840:
    -- tag 0xA5, level id, count, then 3-byte health addresses. Only for the
    -- level the list is for, only while the level is live, and only addresses
    -- inside the actor records.
    local KEEP_GONE, KEEP_GONE_TAG = 0x1FE840, 0xA5
    local ACT_LO, ACT_HI = 0x0C2EA0, 0x0C56A0
    local keep_gone_seen = nil
    local function keep_gone_tick(level, live)
        if not live or mm.read_u8(KEEP_GONE) ~= KEEP_GONE_TAG or mm.read_u8(KEEP_GONE + 1) ~= level then return end
        local n = mm.read_u8(KEEP_GONE + 2)
        if n > 30 then return end
        -- one debug line each time the client's list changes size, to see
        -- that it arrives
        local seen = level * 256 + n
        if seen ~= keep_gone_seen then
            keep_gone_seen = seen
            dbg(string.format("keep gone: client lists %d plane/boat%s for level %d", n, n == 1 and "" or "s", level))
        end
        for i = 0, n - 1 do
            local p = KEEP_GONE + 3 + i * 3
            local a = mm.read_u8(p) | (mm.read_u8(p + 1) << 8) | (mm.read_u8(p + 2) << 16)
            if a >= ACT_LO and a < ACT_HI and mm.read_u8(a) ~= 0 then mm.write_u8(a, 0) end
        end
    end
    local function eject_tick(level, live)
        if mm.read_u8(Q_EJECT) == 0 then return end
        if not in_level(level) or BOSS_LEVEL[level] then mm.write_u8(Q_EJECT, 0); return end
        if not live or (CS_PLAYING) then return end
        -- Not while Buzz is on a pole, and not until he has landed (3.2.0
        -- fix): the exit locks his movement until he's done, and on a pole
        -- only the player can finish, so he was stuck there for good. Firing
        -- the moment he jumped off was too soon -- he grabbed the pole again
        -- on the way down. So wait for 6 frames in a row on the ground (the
        -- jump state 0x0B2214 reads 0; it can flick to 0 for a frame on a
        -- slope, hence the run) and off any pole. 0x0A1244 is the game's own
        -- "attached to a pole" state (0xFFFFFFFF is a stale value very old
        -- versions left behind). A rope slide ends by itself, so that's fine.
        local pole = mm.read_u32_le(0x0A1244)
        local on_pole = pole ~= 0 and pole ~= 0xFFFFFFFF
        if on_pole or mm.read_u16_le(0x0B2214) ~= 0 then M.ej_ground = 0; return end   -- stays queued
        M.ej_ground = (M.ej_ground or 0) + 1
        if M.ej_ground < 6 then return end
        if M.zoom_exit(level) then mm.write_u8(Q_EJECT, 0); M.ej_ground = 0 end   -- several at once still eject once
    end

    -- ======================================================================
    -- REMEMBERED SHORTCUTS (shortcut_test)
    -- ======================================================================
    local MOVER_ID, MOVER_ROT, MOVER_FLAG = 0x0C56D0, 0x0C56AC, 0x0C56D2
    local INST_TYPE, MODEL_TBL = 0x0C953C, 0x0A1274
    local MARKER_LIST, MARKER_BASE, EFFECTS, HIDDEN = 0x0BB3B8, 0x0A144C, 0x0CE1B8, 0x80000000
    -- shift: where the level's bits sit in the shared byte
    local SC = {
        [4] = { shift = 1, mask = 0x0D53D4,
            sig = { { 0x0D479C, 0x8C4253D4 }, { 0x0D47A4, 0x34420001 } },
            parts = {
                { bit = 1, mover = 0x16, rot = { -0x600, 0, 0 }, model = 0x41, angle = { { 0, -0x180 } },
                  matrix = { { 0x08, 0x0D4D }, { 0x0A, 0x08E4 }, { 0x0E, 0xF71C }, { 0x10, 0x0D4D } }, markers = { 4 } },
                { bit = 2, mover = 0x17, rot = { -0x600, 0, 0 }, model = 0x42, angle = { { 0, -0x180 } },
                  matrix = { { 0x08, 0x0D4D }, { 0x0A, 0x08E4 }, { 0x0E, 0xF71C }, { 0x10, 0x0D4D } }, markers = { 5 } },
                { bit = 4, mover = 0x18, rot = { -0x600, 0, 0 }, model = 0x43, angle = { { 0, -0x180 } },
                  matrix = { { 0x08, 0x0D4D }, { 0x0A, 0x08E4 }, { 0x0E, 0xF71C }, { 0x10, 0x0D4D } }, markers = { 6 } },
            } },
        [10] = { shift = 4, mask = 0x0D5A78,
            sig = { { 0x0D44D0, 0x8C425A78 }, { 0x0D44D8, 0x34420001 } },
            parts = {
                { bit = 1, mover = 4, rot = { 0x600, 0, 0 }, model = 0x11, angle = { { 0, 0x180 } },
                  matrix = { { 0x06, 0x08E3 }, { 0x08, 0x0D4D }, { 0x0C, 0xF2B3 }, { 0x0E, 0x08E3 } }, markers = { 0 } },
                { bit = 2, mover = 5, rot = { 0, 0, 0x600 }, model = 0x10, angle = { { 4, 0x180 } },
                  matrix = { { 0x00, 0x0D4D }, { 0x02, 0xF71D }, { 0x06, 0x08E3 }, { 0x08, 0x0D4D } }, markers = { 4 } },
                { bit = 4, markers = { 1, 2, 3 },
                  words = { { 0x0D5A40, 1 }, { 0x0D5A80, 1 }, { 0x0D5A64, 1 } }, no_collision = 0x13 },
            } },
        [2] = { shift = 0, rope = 0x0D5C38, rope_obj = 0x0BB3C4,
            sig = { { 0x0D5518, 0xAC305C38 }, { 0x0D552C, 0x8CA55C38 } },
            parts = { { bit = 1 } } },
        -- 4.0.0, the PC version's two (same bits, same server key):
        -- Al's Space Land's arcade cup. Buzz in the cabinet's box makes the
        -- level write the cup's push state -1 (0x0A871E) and its "fallen" flag
        -- 1 (0x0D43F4); the cup then slides off. Restored by those two writes.
        [8] = { shift = 7, width = 1, kind = "cup", push = 0x0A871E, fallen = 0x0D43F4,
            sig = { { 0x0D3778, 0x8C4243F4 }, { 0x0D382C, 0xA422871E } } },
        -- Al's Penthouse's six cannons. Fuses s32[6] at 0x0D5B40: 0 intact, 60
        -- down to 1 after the button's stomped, -1 blown (and bit i set in
        -- 0x0D5B1C). Restored with fuse 1 (it blows on the level's next tick)
        -- and its arrow hidden, as the stomp does.
        [11] = { shift = 8, width = 6, kind = "cannons", fuse = 0x0D5B40, blown = 0x0D5B1C,
            markers = { 9, 7, 8, 4, 6, 5 },
            sig = { { 0x0D3118, 0x26105B40 }, { 0x0D3154, 0x8C425B1C } } },
    }
    local SHORTCUTS_HI = 0x1FEC33          -- bits 8-13 (4.0.0); SHORTCUTS holds 0-7
    local sc_bits, sc_gen, sc_frame = 0, nil, 0
    local function ram_ptr(v)
        if v >= 0x80010000 and v < 0x80200000 then return v - 0x80000000 end
        return nil
    end
    local function sc_loaded(L)
        for _, s in ipairs(L.sig) do if mm.read_u32_le(s[1]) ~= s[2] then return false end end
        return true
    end
    -- 3.2.0 fix: the game sets the list up while the level loads -- it finds
    -- the offset (MARKER_BASE) and scales every coordinate up (<< 5). Hiding a
    -- marker before that wrote 0x80000000 into the raw list, which the scaling
    -- then turned into 0: the marker came back at ground level (the green
    -- arrows under Construction Yard's bulldozer). So shortcuts_tick only runs
    -- once the level is live, and a record past the list's end is never touched.
    local function hide_marker(n)
        local list = ram_ptr(mm.read_u32_le(MARKER_LIST))
        if not list then return end
        local idx = n + mm.read_s32_le(MARKER_BASE)
        if idx < 0 or idx >= mm.read_u16_le(list) then return end
        local rec = list + idx * 12
        local x, y, z = mm.read_s32_le(rec + 4), mm.read_u32_le(rec + 8), mm.read_s32_le(rec + 12)
        if y == HIDDEN then return end
        for i = 0, 63 do
            local e = EFFECTS + i * 0x3C
            if mm.read_s16_le(e + 0x24) > 0 and mm.read_u8(e + 0x2D) == 0x73 and mm.read_s32_le(e) == x
               and mm.read_u32_le(e + 4) == y and mm.read_s32_le(e + 8) == z then
                mm.write_s16_le(e + 0x24, 1)
            end
        end
        mm.write_u32_le(rec + 8, HIDDEN)
    end
    local function dress(p)
        if p.mover then
            for k = 1, 3 do if p.rot[k] ~= 0 then mm.write_s16_le(MOVER_ROT + p.mover * 0x34 + (k - 1) * 2, p.rot[k]) end end
            local fa = MOVER_FLAG + p.mover * 0x34
            mm.write_u16_le(fa, mm.read_u16_le(fa) | 0x08)
        end
        if p.model then
            local tbl = ram_ptr(mm.read_u32_le(MODEL_TBL))
            local inst = tbl and ram_ptr(mm.read_u32_le(tbl + 4 + 4 * p.model))
            local mat = inst and ram_ptr(mm.read_u32_le(inst + 0x10))
            local ang = mat and ram_ptr(mm.read_u32_le(mat + 0x14))
            if ang then
                for _, a in ipairs(p.angle) do mm.write_s16_le(ang + 0x0C + a[1], a[2]) end
                for _, m in ipairs(p.matrix) do mm.write_u16_le(mat + m[1], m[2]) end
            end
        end
        for _, n in ipairs(p.markers or {}) do hide_marker(n) end
        for _, w in ipairs(p.words or {}) do mm.write_u32_le(w[1], w[2]) end
        if p.no_collision then
            local inst = mm.read_s16_le(MOVER_ID + p.no_collision * 0x34)
            if inst > 0 then mm.write_s16_le(INST_TYPE + inst * 0x34, 0) end
        end
    end
    local function sc_game_bits(L)
        if L.rope then return mm.read_s32_le(L.rope) ~= 0 and 1 or 0 end
        if L.kind == "cup" then return mm.read_u32_le(L.fallen) ~= 0 and 1 or 0 end
        if L.kind == "cannons" then return mm.read_u32_le(L.blown) & 0x3F end
        return mm.read_u32_le(L.mask) & 7
    end
    local function sc_restore_kind(L, missing)
        if L.kind == "cup" then
            mm.write_s16_le(L.push, -1)
            mm.write_u32_le(L.fallen, 1)
            dbg("shortcut restored: Al's Space Land cup")
        else
            for i = 0, 5 do
                local a = L.fuse + i * 4
                if missing & (1 << i) ~= 0 and mm.read_s32_le(a) == 0 then
                    mm.write_s32_le(a, 1)
                    hide_marker(L.markers[i + 1])
                end
            end
            dbg(string.format("shortcut restored: Al's Penthouse cannons 0x%02X", missing))
        end
    end
    local function shortcuts_tick(level, live)
        if not feature2(1) then return end
        local gen = mm.read_u8(CONN_GEN)
        if sc_gen == nil then sc_gen = gen
        elseif gen ~= sc_gen then                     -- a (new) connection: the client restores the seed's set
            sc_gen = gen; sc_bits = 0; mm.write_u8(SHORTCUTS, 0); mm.write_u8(SHORTCUTS_HI, 0)
        end
        sc_bits = sc_bits | mm.read_u8(SHORTCUTS) | ((mm.read_u8(SHORTCUTS_HI) & 0x3F) << 8)
        local L = SC[level]
        if L and live and mm.read_u8(LEVEL_ADDR) == level and sc_loaded(L) then
            local have = sc_game_bits(L)
            local want = (sc_bits >> L.shift) & ((1 << (L.width or 3)) - 1)
            if L.rope then want = want & 1 end
            if have & ~want ~= 0 then                 -- opened one in the game: remember it
                sc_bits = sc_bits | ((have & ~want) << L.shift)
                dbg(string.format("shortcut opened in level %d (bits 0x%X)", level, have))
                want = want | have
            end
            local missing = want & ~have
            if missing ~= 0 then
                if L.rope then
                    local obj = ram_ptr(mm.read_u32_le(L.rope_obj))
                    if obj then mm.write_s32_le(obj + 0x10, 2); mm.write_s32_le(L.rope, 2); dbg("shortcut restored: rope") end
                elseif L.kind then
                    sc_restore_kind(L, missing)
                else
                    mm.write_u32_le(L.mask, mm.read_u32_le(L.mask) | missing)
                    for _, p in ipairs(L.parts) do if missing & p.bit ~= 0 then dress(p) end end
                    dbg(string.format("shortcut restored in level %d (bits 0x%X)", level, missing))
                end
            end
            sc_frame = sc_frame + 1
            if not L.rope and not L.kind and sc_frame % 30 == 0 then   -- keep the look in place
                local h = sc_game_bits(L)
                for _, p in ipairs(L.parts) do if want & h & p.bit ~= 0 then dress(p) end end
            end
        end
        if mm.read_u8(SHORTCUTS) ~= sc_bits & 0xFF then mm.write_u8(SHORTCUTS, sc_bits & 0xFF) end
        if mm.read_u8(SHORTCUTS_HI) ~= (sc_bits >> 8) & 0x3F then mm.write_u8(SHORTCUTS_HI, (sc_bits >> 8) & 0x3F) end
    end

    -- ======================================================================
    -- REX HIDE 'N SEEK (npc_probe4-12, ENGINE_NOTES 2b-2n)
    -- ======================================================================
    local ACTORS, STRIDE, LIST_TABLE = 0x0C2EA0, 0x98, 0x0BB2D0
    local HOOK_ADDR, HOOK_ORIG, HOOK_NEW, STUB_ADDR = 0x06516C, 0x0C015AD9, 0x0C07FB34, 0x1FECD0
    local KEEP_PTR = 0x1FECF8
    local STUB = { 0x3C018020, 0x8C21ECF8, 0x00000000, 0x10810003, 0x00000000,
                   0x08015AD9, 0x00000000, 0x03E00008, 0x8C820004 }
    -- 3.4.0: the zone hook (0x80044230) is shared with Souls now, so its stub
    -- is TS2S's at 0x8000F000; Rex's part of it is the "zone keep" word that
    -- stub reads (TS2S.zone_keep). The 3.2.0 stub at 0x1FED00 is no longer used.
    local PATCHES = {
        { name = "Rex height hook", addr = HOOK_ADDR, orig = HOOK_ORIG, new = HOOK_NEW, stub_addr = STUB_ADDR, stub = STUB },
    }
    local MESH_TABLE, MESH_STRIDE = 0x0C9510, 0x34
    local OBJ_TABLE, OBJ_STRIDE, OBJ_MAX = 0x0C56A0, 0x34, 57
    local TALK_FLAG, CAM_A, CAM_B = 0x0A111C, 0x0B2234, 0x0B2240
    local YELL_ADDR = SFX_TABLE + REX_YELL * 16 + 4

    local function stub_state(p)
        local ours, empty = true, true
        for i, word in ipairs(p.stub) do
            local w = mm.read_u32_le(p.stub_addr + (i - 1) * 4)
            if w ~= word then ours = false end
            if w ~= 0 then empty = false end
        end
        return ours and "ours" or (empty and "empty" or "other")
    end
    local function ensure_patch(p)
        local w = mm.read_u32_le(p.addr)
        if w == p.new and stub_state(p) == "ours" then return true end
        if w ~= p.orig and w ~= p.new then return false end
        if p.next and mm.read_u32_le(p.addr + 4) ~= p.next then return false end
        if w == p.orig and stub_state(p) == "other" then return false end
        for i, word in ipairs(p.stub) do mm.write_u32_le(p.stub_addr + (i - 1) * 4, word) end
        mm.write_u32_le(p.addr, p.new)
        return true
    end
    local function remove_patches()
        for _, p in ipairs(PATCHES) do
            if mm.read_u32_le(p.addr) == p.new then mm.write_u32_le(p.addr, p.orig) end
            if stub_state(p) == "ours" then
                for i = 1, #p.stub do mm.write_u32_le(p.stub_addr + (i - 1) * 4, 0) end
            end
        end
        mm.write_u32_le(KEEP_PTR, 0)
    end
    local function mute_yell(on)
        local v = mm.read_s16_le(YELL_ADDR)
        if on then
            if v ~= 0 then mm.write_s16_le(YELL_ADDR, 0) end
            yell_muted = true
        elseif yell_muted then
            if v == 0 then mm.write_s16_le(YELL_ADDR, YELL_VOL) end
            yell_muted = false
        end
    end

    local function round(v) return math.floor(v + 0.5) end
    local function spin(x, z, t)
        local a = t * 2 * math.pi / 4096
        local c, sn = math.cos(a), math.sin(a)
        return round(x * c + z * sn), round(-x * sn + z * c)
    end
    local function xyz(a) return mm.read_s32_le(a), mm.read_s32_le(a + 4), mm.read_s32_le(a + 8) end
    local function mesh_ok(n)
        local p = mm.read_u32_le(MESH_TABLE + n * MESH_STRIDE + 0x10)
        return p >= 0x80010000 and p < 0x80200000
    end
    local function mesh_ang(n)
        local o = mm.read_u32_le(MESH_TABLE + n * MESH_STRIDE + 0x0C)
        if o >= OBJ_MAX then return 0, 0, 0 end
        local b = OBJ_TABLE + o * OBJ_STRIDE
        if (mm.read_u16_le(b + 0x32) & 8) == 0 then return 0, 0, 0 end
        return mm.read_s16_le(b + 0x0C) / 4, mm.read_s16_le(b + 0x0E) / 4, mm.read_s16_le(b + 0x10) / 4
    end
    local function rot(ax, ay, az)
        local k = 2 * math.pi / 4096
        local sx, cx, sy, cy, sz, cz = math.sin(ax * k), math.cos(ax * k), math.sin(ay * k), math.cos(ay * k), math.sin(az * k), math.cos(az * k)
        return { cz * cy, -sz * cy, sy,
                 cz * sx * sy + cx * sz, cx * cz - sz * sx * sy, -sx * cy,
                 sx * sz - cz * cx * sy, sx * cz + sz * cx * sy, cx * cy }
    end
    local function to_local(m, d)
        return { d[1] * m[1] + d[2] * m[4] + d[3] * m[7], d[1] * m[2] + d[2] * m[5] + d[3] * m[8], d[1] * m[3] + d[2] * m[6] + d[3] * m[9] }
    end
    local function to_world(m, l)
        return { m[1] * l[1] + m[2] * l[2] + m[3] * l[3], m[4] * l[1] + m[5] * l[2] + m[6] * l[3], m[7] * l[1] + m[8] * l[2] + m[9] * l[3] }
    end
    local function wrap(a) return (a + 2048) % 4096 - 2048 end

    local rex = nil           -- per level visit: { level, d (data), sp (spot), base, laddr, last (written key), ride }
    local function rex_spot(level)
        local i = LEVEL_IDX[level]
        if not i then return 0 end
        local v = mm.read_u8(REX_SPOT_BASE + i)
        if (v & 0xF0) ~= 0xE0 then return 0 end
        local n = v & 0x0F
        return (n >= 1 and n <= 5) and n or 0
    end
    -- Write Rex and his talk list for placement (off = list units from his own
    -- spot, turn, buzz = chosen Buzz spot or nil). 'facing' false: leave his
    -- facing alone (riding, floor did not turn).
    local function rex_apply(off, turn, buzz, facing)
        local d, base, laddr = rex.d, rex.base, rex.laddr
        local ox, oy, oz = d.actor[1] // 32, d.actor[2] // 32, d.actor[3] // 32
        local rx, ry, rz = ox + off[1], oy + off[2], oz + off[3]
        for _, o in ipairs({ 0x00, 0x50, 0x5C }) do
            mm.write_s32_le(base + o, rx * 32); mm.write_s32_le(base + o + 4, ry * 32); mm.write_s32_le(base + o + 8, rz * 32)
        end
        mm.write_s32_le(base + 0x8C, d.actor[4] + off[2] * 32)
        local P = d.pts
        local p1x, p1z = P[4], P[6]
        local b0x, b0z
        for i = 0, d.count - 1 do
            local px, py, pz = P[i * 3 + 1], P[i * 3 + 2], P[i * 3 + 3]
            local x, z = spin(px - p1x, pz - p1z, turn)
            local y = py + off[2]
            if i == 1 then x, y, z = 0, ry, 0 end
            if i == 0 then
                if buzz then x, z = buzz[1], buzz[3]; y = ry + buzz[2] end
                b0x, b0z = x, z
            end
            local a = laddr + 4 + i * 12
            mm.write_s32_le(a, rx + x); mm.write_s32_le(a + 4, y); mm.write_s32_le(a + 8, rz + z)
        end
        if facing ~= false then
            local face = round(math.atan(b0x, b0z) * 4096 / (2 * math.pi)) % 4096
            mm.write_s16_le(base + 0x0E, face); mm.write_s16_le(base + 0x68, face)
        end
    end
    -- riding a moving floor: where the spot is this frame (ENGINE_NOTES 2m / 2n)
    local function ride_place(r)
        local x, y, z = xyz(MESH_TABLE + r.mesh * MESH_STRIDE)
        local ax, ay, az = mesh_ang(r.mesh)
        -- the game moves the floor again before it draws: lead by the last step
        -- until the floor has been still for 4 frames
        if r.last then
            local d = { x - r.last[1], y - r.last[2], z - r.last[3] }
            local da = { wrap(ax - r.lang[1]), wrap(ay - r.lang[2]), wrap(az - r.lang[3]) }
            r.prev = { r.last[1], r.last[2], r.last[3], r.lang[1], r.lang[2], r.lang[3] }
            local big = math.max(math.abs(d[1]), math.abs(d[2]), math.abs(d[3]))
            local any = big > 0 or da[1] ~= 0 or da[2] ~= 0 or da[3] ~= 0
            r.moving = any and big <= 4096
            if big > 4096 then r.still = 99
            elseif any then r.vel, r.avel, r.still = d, da, 0
            else r.still = r.still + 1 end
        end
        r.last, r.lang = { x, y, z }, { ax, ay, az }
        local lp, la = { 0, 0, 0 }, { 0, 0, 0 }
        if r.still < 4 then lp, la = r.vel, r.avel end
        local w = to_world(rot(ax + la[1], ay + la[2], az + la[3]), r.rel)
        local d = rex.d
        local off = { round((x + lp[1]) / 32 + w[1]) - d.actor[1] // 32,
                      round((y + lp[2]) / 32 + w[2]) - d.actor[2] // 32,
                      round((z + lp[3]) / 32 + w[3]) - d.actor[3] // 32 }
        local dyaw = (ay + la[2]) - r.yaw
        local turn = (r.turn + round(dyaw)) % 4096
        local buzz = nil
        if r.buzz then
            local a = dyaw * 2 * math.pi / 4096
            local c, sn = math.cos(a), math.sin(a)
            buzz = { round(r.buzz[1] * c + r.buzz[3] * sn), r.buzz[2], round(-r.buzz[1] * sn + r.buzz[3] * c) }
        end
        local yawed = round(ay) ~= round(r.yaw_used or ay)
        r.yaw_used = ay
        return off, turn, buzz, yawed
    end
    -- In Rex's own talk on a moving floor: carry the talk camera with the floor
    -- on the frames the game left it where it was. Buzz is never touched: the
    -- game keeps him on the floor itself (npc_probe11/12 logs). 3.2.0 fix: this
    -- used to run during ANY talk -- another NPC's, or the camera of a level
    -- exit -- and carried Buzz along with the Tarmac Trouble plane, off the edge.
    -- Rex's talk is recognised by Buzz standing on point 0 of Rex's talk list,
    -- where the talk puts him, a few frames in.
    local function read3(a) return { mm.read_s32_le(a), mm.read_s32_le(a + 4), mm.read_s32_le(a + 8) } end
    local function eq3(a, b) return a and b and a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
    local function carry3(r, a, v)
        local p, q, g = r.prev, r.last, r.lang
        local l = to_local(rot(p[4], p[5], p[6]), { v[1] - p[1], v[2] - p[2], v[3] - p[3] })
        local w = to_world(rot(g[1], g[2], g[3]), l)
        mm.write_s32_le(a, round(q[1] + w[1])); mm.write_s32_le(a + 4, round(q[2] + w[2])); mm.write_s32_le(a + 8, round(q[3] + w[3]))
    end
    local function talk_carry(r)
        if mm.read_s32_le(TALK_FLAG) == 0 then r.tf, r.rex_talk, r.pc = 0, false, nil; return end
        r.tf = (r.tf or 0) + 1
        if not r.rex_talk and r.tf >= 3 and r.tf <= 30 then
            local p0 = rex.laddr + 4
            if math.abs(mm.read_s32_le(BUZZ_POS) - mm.read_s32_le(p0) * 32) <= 4096
               and math.abs(mm.read_s32_le(BUZZ_POS + 8) - mm.read_s32_le(p0 + 8) * 32) <= 4096 then
                r.rex_talk = true
            end
        end
        if not r.rex_talk then r.pc = nil; return end
        local ca, cb = read3(CAM_A), read3(CAM_B)
        if r.moving and r.prev and r.pc then
            if eq3(ca, r.pc[1]) then carry3(r, CAM_A, ca) end
            if eq3(cb, r.pc[2]) then carry3(r, CAM_B, cb) end
            ca, cb = read3(CAM_A), read3(CAM_B)
        end
        r.pc = { ca, cb }
    end

    -- The zone hook (3.2.0 hitch fix). It makes the game count Rex as in an
    -- always-on room, which shows him in a spot the game files under a room it
    -- has switched off (the Construction Yard office roof, and a few others).
    -- Left on everywhere, it also had the game keep drawing and updating Rex
    -- from every other room, and that is what made the levels hitch. So it is
    -- only in for the spots that need it (zone = true in REX_HIDE_DATA), and
    -- only while Buzz is near enough to see him; otherwise the game's own code
    -- is back exactly as it was.
    -- Horizontal reach widened after testing: on the Construction Yard roof you
    -- arrive from well off to the side and above, and saw him only on landing.
    local ZONE_NEAR, ZONE_FAR, ZONE_HIGH = 160000, 176000, 260000
    local zone_in = false
    local function zone_hook(on, full)
        if TS2S then TS2S.zone_keep(on and mm.read_u32_le(KEEP_PTR) or 0) end
        zone_in = on
    end
    local function zone_tick(s, base, full)
        if not s.zone or (TS2_OFF and TS2_OFF.zone) then zone_hook(false); return end
        local bx, by, bz = xyz(BUZZ_POS)
        local r = zone_in and ZONE_FAR or ZONE_NEAR
        local near = math.abs(bx - mm.read_s32_le(base)) <= r and math.abs(bz - mm.read_s32_le(base + 8)) <= r
                     and math.abs(by - mm.read_s32_le(base + 4)) <= ZONE_HIGH
        zone_hook(near, full)
    end

    local function rex_release()
        if rex then mm.write_u32_le(KEEP_PTR, 0) end
        rex = nil
        mute_yell(false)
        zone_hook(false)
    end
    local function rex_tick(level)
        local d = REX_HIDE_DATA[level]
        local n = d and rex_spot(level) or 0
        if n == 0 or not in_level(level) then
            if rex or yell_muted then rex_release() end
            zone_hook(false)
            if mm.read_u32_le(KEEP_PTR) ~= 0 and mm.read_u32_le(HOOK_ADDR) == HOOK_NEW then mm.write_u32_le(KEEP_PTR, 0) end
            return
        end
        -- the two hooks, every frame (a savestate can take them out)
        -- Every frame: the hook word itself (one read each). Every 30 frames, or
        -- whenever a word is not ours: the full check of the stub too.
        M.fr = (M.fr or 0) + 1
        local full = (M.fr % 30 == 0)
        local ok1 = (not full and mm.read_u32_le(HOOK_ADDR) == HOOK_NEW) or ensure_patch(PATCHES[1])
        if not ok1 and not M.patch_warned then
            M.patch_warned = true
            dbg("Rex height hook NOT installed")
        end
        mute_yell(true)
        -- Rex must be the actor and the talk list the clean copy says
        local base = ACTORS + d.slot * STRIDE
        local lp = mm.read_u32_le(LIST_TABLE + d.list * 4)
        local laddr = (lp >= 0x80100000 and lp < 0x801FFF00) and (lp - 0x80000000) or nil
        if mm.read_u16_le(base + 0x14) ~= 0x3E or mm.read_u16_le(base + 0x40) == 0
           or not laddr or mm.read_u16_le(laddr) ~= d.count then
            if rex then mm.write_u32_le(KEEP_PTR, 0) end
            zone_hook(false)
            rex = nil
            return
        end
        if not (rex and rex.level == level and rex.sp == n and rex.base == base and rex.laddr == laddr) then
            local s = d.spots[n]
            rex = { level = level, d = d, sp = n, base = base, laddr = laddr }
            if s.ride then
                rex.ride = { mesh = s.ride.mesh, rel = s.ride.rel, yaw = s.ride.yaw, turn = s.turn,
                             buzz = s.buzz, still = 99, vel = { 0, 0, 0 }, avel = { 0, 0, 0 } }
            end
            dbg(string.format("Rex hidden: level %d spot %d%s", level, n, s.ride and " (riding)" or ""))
        end
        mm.write_u32_le(KEEP_PTR, 0x80000000 + base)
        local s = d.spots[n]
        zone_tick(s, base, full)
        if rex.ride then
            local r = rex.ride
            if not mesh_ok(r.mesh) then return end
            local off, turn, buzz, yawed = ride_place(r)
            local key = off[1] .. "," .. off[2] .. "," .. off[3] .. "," .. turn
            if key ~= r.key or yawed or not rex.faced or mm.read_s32_le(laddr + 16) ~= (d.actor[1] // 32 + off[1]) then
                rex_apply(off, turn, buzz, yawed or not rex.faced)
                rex.faced = true
                r.key = key
            end
            talk_carry(r)
            return
        end
        -- standing spot: rewrite only when something put him back
        local tx = (d.actor[1] // 32 + s[1]) * 32
        local p1 = laddr + 4 + 12
        if mm.read_s32_le(base) ~= tx or mm.read_s32_le(p1) ~= (d.actor[1] // 32 + s[1])
           or mm.read_s32_le(base + 0x5C) ~= tx then
            rex_apply({ s[1], s[2], s[3] }, s.turn, s.buzz, true)
        end
    end

    -- ======================================================================
    -- MUSIC on the new method (music_system_test, map_music_test2)
    -- ======================================================================
    -- The stage number (0x0A1530) is only ever READ now. The level track comes
    -- from rewriting the one instruction that loads it; miniboss (15) and
    -- minigame (16) from four immediate bytes; the level select / menu song (19)
    -- from a redirect in the play routine that only touches requests made by the
    -- front end's own code.
    local LEVEL_SITE, LEVEL_ORIG, LEVEL_SET = 0x0733D8, 0x84841530, 0x24040000
    local SITES = {
        boss = { { 0x073378, 0x24020000 }, { 0x073380, 0x24040000 } },
        mini = { { 0x0733B4, 0x24020000 }, { 0x0733C8, 0x24040000 } },
    }
    local MHOOK, MHOOK_ORIG, MHOOK_NEW = 0x082D34, 0x0C020AF7, 0x0C07FB28
    local MTABLE, MSTUB = 0x1FEC80, 0x1FECA0
    local MCODE = { 0x8FA10010, 0x3C02800D, 0x0022082B, 0x14200005, 0x2C820016, 0x10400003,
                    0x3C018020, 0x00240821, 0x9024EC80, 0x08020AF7, 0x00000000 }
    local want = { level = nil, boss = 15, mini = 16, menu = 19 }
    local function write_level_site(track)
        local w = mm.read_u32_le(LEVEL_SITE)
        if w ~= LEVEL_ORIG and (w & 0xFFFFFF00) ~= LEVEL_SET then return false end
        local new = track and (LEVEL_SET | track) or LEVEL_ORIG
        if w ~= new then mm.write_u32_le(LEVEL_SITE, new) end
        return true
    end
    local function write_site(kind, track)
        for _, p in ipairs(SITES[kind]) do
            if mm.read_u32_le(p[1]) & 0xFFFFFF00 ~= p[2] then return false end
        end
        for _, p in ipairs(SITES[kind]) do if mm.read_u8(p[1]) ~= track then mm.write_u8(p[1], track) end end
        return true
    end
    local function mstub_ok()
        for i, w in ipairs(MCODE) do if mm.read_u32_le(MSTUB + (i - 1) * 4) ~= w then return false end end
        return true
    end
    local function mscratch_free()
        for a = MTABLE, MSTUB + #MCODE * 4 - 1, 4 do if mm.read_u32_le(a) ~= 0 then return false end end
        return true
    end
    local function menu_install(track)
        local w = mm.read_u32_le(MHOOK)
        if w == MHOOK_NEW and mstub_ok() then
            if mm.read_u8(MTABLE + 19) ~= track then mm.write_u8(MTABLE + 19, track) end
            return
        end
        if w ~= MHOOK_ORIG and w ~= MHOOK_NEW then return end
        if mm.read_u32_le(MHOOK + 4) ~= 0 then return end
        if w == MHOOK_ORIG and not mscratch_free() and not mstub_ok() then return end
        for t = 0, 21 do mm.write_u8(MTABLE + t, t) end
        mm.write_u8(MTABLE + 19, track)
        for i, c in ipairs(MCODE) do mm.write_u32_le(MSTUB + (i - 1) * 4, c) end
        if not mstub_ok() then return end
        mm.write_u32_le(MHOOK, MHOOK_NEW)            -- last: only once the code is in place
    end
    local function menu_remove()
        if mm.read_u32_le(MHOOK) == MHOOK_NEW then mm.write_u32_le(MHOOK, MHOOK_ORIG) end   -- first
        if mstub_ok() then for a = MTABLE, MSTUB + #MCODE * 4 - 1, 4 do mm.write_u32_le(a, 0) end end
    end
    -- 3.4.1: the boss levels start their fight music with their OWN load of the
    -- stage number, then a direct play. Slime Time, Toy Barn Encounter and Zurg
    -- also run the per-frame music routine (which the level site above
    -- rewrites), so they only played the original song for a moment; Bombs Away
    -- doesn't run it at all, so it always played its own song and Skip Song did
    -- nothing there. Each fight's load gets the same rewrite as the level site.
    -- { load of the stage number, its play call } per level, checked in place.
    local BOSS_PLAY = { [3] = { 0x0D15E0, 0x0D15E8 }, [6] = { 0x0D16E0, 0x0D16E4 },
                        [9] = { 0x0D1D6C, 0x0D1D70 }, [12] = { 0x0D1AD4, 0x0D1AD8 } }
    local PLAY_JAL = 0x0C020B48                      -- jal 0x80082D20, the song player
    local function boss_play_ok(level)
        local p = BOSS_PLAY[level]
        if not p or mm.read_u32_le(p[1] - 4) ~= 0x3C04800A or mm.read_u32_le(p[2]) ~= PLAY_JAL then return nil end
        local w = mm.read_u32_le(p[1])
        if w ~= LEVEL_ORIG and (w & 0xFFFFFF00) ~= LEVEL_SET then return nil end
        return p[1], w
    end
    local function write_boss_play(level, track)
        local a, w = boss_play_ok(level)
        if not a then return end
        local new = track and (LEVEL_SET | track) or LEVEL_ORIG
        if w ~= new then mm.write_u32_le(a, new) end
    end
    -- Skip Song in Bombs Away: nothing there asks for the song again once the
    -- fight's has started, so the new one is played once from a small stub that
    -- the HUD's two calls are pointed at for a frame (like the jump scare's), then
    -- put back. The stub plays the song (once, flag at 0x8000F4FC) and carries on
    -- into the HUD routine with its arguments intact.
    local MP_STUB, MP_DONE, MP_JAL = 0x00F400, 0x00F4FC, 0x0C003D00
    local function mp_code(track)
        return { 0x27BDFFD8, 0xAFBF0010, 0xAFA40014, 0xAFA50018, 0xAFA6001C, 0xAFA70020,
                 0x3C088001, 0x8D09F4FC, 0x00000000, 0x15200007, 0x00000000,
                 0x24040000 | track, PLAY_JAL, 0x00000000,
                 0x24090001, 0x3C088001, 0xAD09F4FC,
                 0x8FBF0010, 0x8FA40014, 0x8FA50018, 0x8FA6001C, 0x8FA70020,
                 0x0801D3E0, 0x27BD0028 }
    end
    local mp = { track = nil, armed = false, frames = 0 }
    local function mp_unhook()
        for _, a in ipairs(JS_CALLS) do
            if mm.read_u32_le(a) == MP_JAL then mm.write_u32_le(a, JS_JAL_HUD) end
        end
        mp.armed = false
    end
    local function mp_tick(level)
        if not mp.track then if mp.armed then mp_unhook() end; return end
        if not in_level(level) then mp_unhook(); mp.track = nil; return end
        if not mp.armed then
            if js.hooked then return end                 -- a jump scare has the HUD calls
            for i, w in ipairs(mp_code(mp.track)) do mm.write_u32_le(MP_STUB + (i - 1) * 4, w) end
            mm.write_u32_le(MP_DONE, 0)
            for _, a in ipairs(JS_CALLS) do
                if mm.read_u32_le(a) == JS_JAL_HUD then mm.write_u32_le(a, MP_JAL) end
            end
            mp.armed, mp.frames = true, 0
        else
            mp.frames = mp.frames + 1
            if mm.read_u32_le(MP_DONE) ~= 0 or mp.frames > 30 then mp_unhook(); mp.track = nil end
        end
    end
    -- true where Skip Song has to play the song itself (Bombs Away, fight on)
    function M.music_direct_level()
        local level = mm.read_u8(LEVEL_ADDR)
        return level == 6 and boss_play_ok(6) ~= nil
    end
    -- what the mode makes of a track. pick(nat) is supplied by ts2.lua's music code.
    function M.music_enter_level(level_track, boss, mini)
        want.level, want.boss, want.mini = level_track, boss or 15, mini or 16
        M.music_assert()
    end
    function M.music_set_level(track)
        want.level = track; M.music_assert()
        -- Bombs Away: once its fight song is on (0x800D20C8 set), play the new one
        if M.music_direct_level() and mm.read_u32_le(0x0D20C8) ~= 0 then mp.track = track end
    end
    -- 3.3.0: Skip Song during a miniboss fight or a minigame
    function M.music_set_special(kind, track)
        if kind == "boss" or kind == "mini" then want[kind] = track; M.music_assert() end
    end
    function M.music_leave_level(menu)
        want.level, want.boss, want.mini = nil, 15, 16
        want.menu = menu
        M.music_assert()
    end
    function M.music_assert()
        if TS2_OFF and TS2_OFF.music then
            if not M.music_off_done then M.music_off_done = true; M.music_restore() end
            return
        end
        local level = mm.read_u8(LEVEL_ADDR)
        if in_level(level) then
            write_level_site(want.level); write_site("boss", want.boss); write_site("mini", want.mini)
            write_boss_play(level, want.level)
        else
            write_level_site(nil); write_site("boss", 15); write_site("mini", 16)
        end
        mp_tick(level)
        -- The level select redirect: one read a frame, the full check every 30.
        M.mfr = (M.mfr or 0) + 1
        if want.menu and want.menu ~= 19 then
            if mm.read_u32_le(MHOOK) ~= MHOOK_NEW or mm.read_u8(MTABLE + 19) ~= want.menu or M.mfr % 30 == 0 then
                menu_install(want.menu)
            end
        elseif mm.read_u32_le(MHOOK) == MHOOK_NEW or M.mfr % 30 == 0 then
            menu_remove()
        end
    end
    function M.music_restore()
        want = { level = nil, boss = 15, mini = 16, menu = 19 }
        write_level_site(nil); write_site("boss", 15); write_site("mini", 16); menu_remove()
        write_boss_play(mm.read_u8(LEVEL_ADDR), nil); mp.track = nil; mp_unhook()
    end

    -- ======================================================================
    function M.tick(level, live)
        if not M.off_logged then
            M.off_logged = true
            local l = ts2_off_line and ts2_off_line()
            if l then dbg(l); print("[TS2] " .. l) end
        end
        local OFF = TS2_OFF or {}
        if not OFF.sounds then sound_tick(level, live); eject_tick(level, live); coin50_tick(); jumpscare_tick(level, live) end
        if not OFF.shortcuts then shortcuts_tick(level, live) end
        keep_gone_tick(level, live)
        if OFF.rex then
            if not M.rex_off_done then M.rex_off_done = true; pcall(remove_patches); rex_release() end
        else
            rex_tick(level)
        end
    end
    function M.on_exit()
        pcall(remove_patches); pcall(mute_yell, false); pcall(M.music_restore); pcall(js_hook, false)
        if coin50_muted then pcall(mm.write_s16_le, SFX_TABLE + COIN50 * 16 + 4, COIN50_VOL) end
    end
    if event and event.onexit then
        event.onexit(function() M.on_exit() end, "ts2_320")
    end
    return M
end)()

-- ============================================================================
-- 3.4.0 SOULS (TS2S): ts2_souls_test v2. Every character, missing toy, enemy,
-- lock, miniboss and boss has a soul; the client writes which are missing and
-- this hides them and keeps their fights from starting.
-- ============================================================================
-- HIDING. Each frame the game hides any actor whose room is switched off: it
-- isn't updated, drawn or talked to. 0x80044230 (a nop before "lb a1, 0x6A(v0)",
-- the actor's room) becomes "jal 0x8000F000"; the stub there makes a1 -1 (room
-- off) for an actor in the list at 0x8000F100 or whose type's bit is set at
-- 0x8000F080. It also does Rex Hide 'n Seek's zone keep (3.2.0): the actor in
-- the word at 0x8000F0F8 gets a1 = 0, an always-on room. Nothing is moved, so a
-- soul arriving mid-visit shows its kind straight away.
-- The stub and its lists live in 0x8000F000-0x8000F3FF: unused kernel memory,
-- zero in every dump we have (Final Showdown included). NOT 0x1FE000-0x1FE7FF,
-- which the Final Showdown and its Level Select preview use for graphics.
--
-- FIGHTS. A miniboss's or boss's level script starts its fight when Buzz walks
-- into a spot (state 0 -> 1). With its soul missing, the branch that does that
-- is made to always skip; putting it back starts the fight the next time the
-- test passes. Each site is checked against the two words before it, and only
-- the current level's is touched (overlays leave other levels' code in RAM).
-- Tin Robot (Andy's House) needs nothing: hiding him stops his fight.
--
-- EXTRAS. Slime Time's trash can lid is model record 0, hidden by clearing its
-- bit in the camera area's visibility row (0x800B14A8 + area * 256). The Zurg
-- Kite's tail is a rope the Andy's Neighborhood script draws itself: the call
-- that shows it (0x800D5394) is pointed at the one that hides it.
--
-- FINAL SHOWDOWN. Its fight waits for the souls the client says it needs
-- (0x1FEC6F bit0); Stinky Pete / Gunslinger / Blacksmith are hidden THERE by
-- that byte, not by their miniboss souls (with Require Final Showdown Soul(s)
-- off they're always there).
TS2S = (function()
    local mm = mainmemory
    local M = {}
    local function dbg(s) if ts2_debug then pcall(ts2_debug, s) end end
    local TAG_ADDR, MASK_ADDR, TFS_ADDR, TAG = 0x1FEC66, 0x1FEC67, 0x1FEC6F, 0x5A
    local ACTORS, STRIDE, SLOTS = 0x0C2EA0, 0x98, 48

    -- the hook and the stub (souls/stub5.py)
    local HOOK, HOOK_NOP, HOOK_NEXT = 0x044230, 0x00000000, 0x8045006A
    local STUB, TYPES, ZKEEP, LIST, LIST_MAX = 0x00F000, 0x00F080, 0x00F0F8, 0x00F100, 32
    local JAL_STUB = 0x0C003C00
    -- 3.2.0-3.3.2 Rex zone stub (0x1FED00) and the souls test scripts' old stub
    local OLD_JALS = { [0x0C07FB40] = true, [0x0C07F840] = true }
    local STUB_CODE = {
        0x3C088001, 0x2508F100, 0x8D090000, 0x00000000, 0x11200005, 0x25080004, 0x1530FFFB, 0x00000000,
        0x10000013, 0x00000000, 0x96090014, 0x3C088001, 0x312900FF, 0x000950C2, 0x010A4021, 0x9108F080,
        0x31290007, 0x01284006, 0x31080001, 0x15000008, 0x00000000, 0x3C088001, 0x8D08F0F8, 0x00000000,
        0x15100005, 0x00000000, 0x03E00008, 0x24050000, 0x03E00008, 0x2405FFFF, 0x03E00008, 0x00000000,
    }

    -- Same order as souls.py SOULS (bit i of the mask). t = types hidden
    -- everywhere; lv/ty + slots / others = only those slots (or every other
    -- slot) of a type several kinds share, in that one level.
    -- fight = { level, address, word -8, word -4, original, blocked }
    local SOULS = {
        { t = { 0x01 } },                                   -- Woody
        { t = { 0x07 } },                                   -- Bo Peep
        { t = { 0x08 } },                                   -- RC Car
        { t = { 0x09 } },                                   -- Mr. Potato Head
        { t = { 0x0A } },                                   -- Hamm
        { lv = 2, ty = 0x0D, slots = { 6 } },               -- Sarge
        { t = { 0x12 } },                                   -- Foreman Tike
        { t = { 0x2C } },                                   -- Slinky
        { lv = 5, ty = 0x2B, slots = { 19 } },              -- Mother Duck
        { t = { 0x22 } },                                   -- Mama Chicken
        { t = { 0x23 } },                                   -- Papa Chicken
        { t = { 0x24 } },                                   -- Mothership
        { t = { 0x25 } },                                   -- Flying Saucer
        { lv = 10, ty = 0x17, slots = { 0 } },              -- Mama Mouse
        { lv = 10, ty = 0x17, slots = { 22 } },             -- Papa Mouse
        { t = { 0x27 } },                                   -- Jessie
        { t = { 0x2A } },                                   -- Bullseye
        { t = { 0x31 } },                                   -- Rocky Gibraltar
        { t = { 0x35 } },                                   -- Pilot Tike
        { t = { 0x3C } },                                   -- Luggage Handler Tike
        { t = { 0x3E } },                                   -- Rex
        { t = { 0x06 } },                                   -- Sheep
        { lv = 2, ty = 0x0D, others = { 6 } },              -- Soldier
        { t = { 0x13 } },                                   -- Worker Tike
        { lv = 5, ty = 0x2B, others = { 19 } },             -- Duck
        { t = { 0x1C } },                                   -- Chick
        { t = { 0x26 } },                                   -- Alien
        { lv = 10, ty = 0x17, others = { 0, 22 } },         -- Mouse
        { t = { 0x28 } },                                   -- Critter
        { t = { 0x32, 0x33, 0x34 } },                       -- Passenger Tike
        { t = { 0x3B } },                                   -- Luggage
        { t = { 0x03 } },                                   -- Bouncer Zurg Robot
        { t = { 0x04 } },                                   -- Propeller Zurg Robot
        { t = { 0x0C } },                                   -- Lawnmower
        { t = { 0x0E } },                                   -- Zurg Car
        { t = { 0x14 } },                                   -- Floating Zurg Robot
        { t = { 0x15 } },                                   -- Zurg Soldier
        { t = { 0x18, 0x19 } },                             -- Plane (+ Plane Box)
        { t = { 0x1B } },                                   -- Zurg Boat
        { t = { 0x21 } },                                   -- Snake
        { t = { 0x29 } },                                   -- Vulture
        { t = { 0x2E } },                                   -- Gunman
        { t = { 0x1D } },                                   -- Hula Hoop
        { t = { 0x1E } },                                   -- Lock
        { t = { 0x05 } },                                   -- Tin Robot
        { t = { 0x0F },                                     -- Zurg Kite (+ its tail)
          fight = { 2, 0x0D504C, 0x00441021, 0x0062182B, 0x1460000C, 0x1000000C },
          patch = { 2, 0x0D5394, 0x0C03471A, 0x00002821, 0x0C034907, 0x0C034911 } },
        { t = { 0x16 }, fight = { 4, 0x0D42EC, 0x0C01D07A, 0x2406012C, 0x1040000D, 0x1000000D } },  -- Jackhammer
        { t = { 0x20 }, fight = { 5, 0x0D36C8, 0x8C631270, 0x00000000, 0x1462000C, 0x1000000C } },  -- Clown Top
        { t = { 0x1A }, fight = { 7, 0x0D3A28, 0x8C631270, 0x00000000, 0x1462000C, 0x1000000C } },  -- Dinosaur
        { t = { 0x2F }, fight = { 8, 0x0D3DA4, 0x34428580, 0x0043102A, 0x1040000C, 0x1000000C } },  -- Buzz Lightyear Buggy
        { t = { 0x1F }, fight = { 10, 0x0D4910, 0x00441021, 0x0062182B, 0x1460000C, 0x1000000C } }, -- Spider Gunro
        { t = { 0x2D }, tfs = 2, fight = { 11, 0x0D4C64, 0x3442F447, 0x0043102A, 0x1440000C, 0x1000000C } }, -- Gunslinger
        { t = { 0x3D }, tfs = 1, fight = { 13, 0x0D30A0, 0x84422216, 0x00000000, 0x1040000C, 0x1000000C } }, -- Stinky Pete
        { t = { 0x3A }, tfs = 3, fight = { 14, 0x0D33DC, 0x0C01D07A, 0x2406012C, 0x1040000C, 0x1000000C } }, -- Blacksmith
        { t = { 0x10 }, extra = { 3, { 0 } },               -- Slime Time (+ its trash can lid)
          fight = { 3, 0x0D15AC, 0x0C01D066, 0x2406017C, 0x10400010, 0x10000010 } },
        { t = { 0x30 }, fight = { 6, 0x0D16C0, 0x34421F9D, 0x0043102A, 0x1440001F, 0x1000001F } },  -- Bombs Away
        { t = { 0x36, 0x37 }, fight = { 9, 0x0D1D4C, 0x344244A8, 0x0043102A, 0x10400027, 0x10000027 } }, -- Toy Barn Encounter
        { t = { 0x39 }, fight = { 12, 0x0D1AC8, 0x344274D5, 0x0043102A, 0x1040001E, 0x1000001E } }, -- Zurg
    }
    M.COUNT = #SOULS
    local TFS_FIGHT = { 15, 0x0D26BC, 0x34639427, 0x0043102A, 0x1040001A, 0x1000001A }

    local function in_level(l) return l >= 1 and l <= 15 end

    -- ── hook ──────────────────────────────────────────────────────────────
    local hook_ok, hook_warned, frame = false, false, 0
    local function install(full)
        if full or not hook_ok then
            for i, w in ipairs(STUB_CODE) do
                local a = STUB + (i - 1) * 4
                if mm.read_u32_le(a) ~= w then mm.write_u32_le(a, w) end
            end
        end
        local w = mm.read_u32_le(HOOK)
        if w == JAL_STUB then hook_ok = true; return true end
        if mm.read_u32_le(HOOK + 4) ~= HOOK_NEXT or not (w == HOOK_NOP or OLD_JALS[w]) then
            hook_ok = false
            if not hook_warned then
                hook_warned = true
                dbg(string.format("souls: hook NOT installed (word %08X)", w))
            end
            return false
        end
        mm.write_u32_le(HOOK, JAL_STUB)
        hook_ok = true
        return true
    end
    function M.uninstall()
        mm.write_u32_le(LIST, 0)
        for k = 0, 31 do mm.write_u8(TYPES + k, 0) end
        mm.write_u32_le(ZKEEP, 0)
        if mm.read_u32_le(HOOK) == JAL_STUB then mm.write_u32_le(HOOK, HOOK_NOP) end
    end
    -- Rex Hide 'n Seek's zone keep (TS2X): the actor shown from every room, or 0.
    function M.zone_keep(ptr) if mm.read_u32_le(ZKEEP) ~= ptr then mm.write_u32_le(ZKEEP, ptr) end end

    -- ── the client's bytes ────────────────────────────────────────────────
    local function state()
        if mm.read_u8(TAG_ADDR) ~= TAG then return nil, 0 end
        local lo, hi = mm.read_u32_le(MASK_ADDR), mm.read_u32_le(MASK_ADDR + 4)
        return { lo = lo, hi = hi }, mm.read_u8(TFS_ADDR)
    end
    local function missing(mask, i)          -- i is 0-based
        if not mask then return false end
        if i < 32 then return (mask.lo >> i) & 1 == 1 end
        return (mask.hi >> (i - 32)) & 1 == 1
    end
    -- Is soul i (0-based, souls.py order) still missing? (TS2Q's card status)
    function M.soul_missing(i)
        local mask = state()
        return missing(mask, i)
    end
    -- How many Final Showdown souls are still missing (Level Select label).
    function M.tfs_missing()
        local mask, tfs = state()
        if not mask then return 0 end
        return (tfs >> 4) & 0x0F
    end

    -- ── code patches (fights, the Kite's tail) ────────────────────────────
    local function patch(level, f, on)
        if not f or f[1] ~= level then return nil end
        if mm.read_u32_le(f[2] - 8) ~= f[3] or mm.read_u32_le(f[2] - 4) ~= f[4] then return nil end
        local w = mm.read_u32_le(f[2])
        if w ~= f[5] and w ~= f[6] then return nil end
        local want = on and f[6] or f[5]
        if w ~= want then mm.write_u32_le(f[2], want) end
        return on
    end
    local function restore_patches(level)
        for _, s in ipairs(SOULS) do patch(level, s.fight, false); patch(level, s.patch, false) end
        patch(level, TFS_FIGHT, false)
    end

    -- ── extra models (visibility bit per camera area) ─────────────────────
    local VIS, AREA_ADDR = 0x0B14A8, 0x0A11E0
    local cleared = {}                       -- address -> bits we cleared
    local function vis_restore()
        for ba, bb in pairs(cleared) do mm.write_u8(ba, mm.read_u8(ba) | bb) end
        cleared = {}
    end
    local function vis_clear(r)
        local area = mm.read_s8(AREA_ADDR)
        if area < 0 then return end
        local ba, bb = VIS + area * 256 + (r >> 3), 0x80 >> (r & 7)
        local v = mm.read_u8(ba)
        if v & bb ~= 0 then
            mm.write_u8(ba, v & (~bb & 0xFF))
            cleared[ba] = (cleared[ba] or 0) | bb
        end
    end

    -- ── per frame ─────────────────────────────────────────────────────────
    local last_level, last_key, last_log = -1, nil, nil
    function M.tick(level)
        frame = frame + 1
        if TS2_OFF and TS2_OFF.souls then
            if not M.off_done then M.off_done = true; pcall(M.uninstall); pcall(restore_patches, level); vis_restore() end
            return
        end
        install(frame % 30 == 0)
        if level ~= last_level then
            last_level, last_key = level, nil
            cleared = {}                     -- a new level rebuilds its visibility table
        end
        local mask, tfs = state()
        local bits = {}
        for k = 0, 31 do bits[k] = 0 end
        local n, hidden_extra = 0, {}
        local live = in_level(level)
        for i, s in ipairs(SOULS) do
            local gone
            if level == 15 and s.tfs then
                gone = mask ~= nil and (tfs >> s.tfs) & 1 == 1      -- the Final Showdown decides
            else
                gone = missing(mask, i - 1)
            end
            if gone and live then
                if s.t then
                    for _, t in ipairs(s.t) do bits[t >> 3] = bits[t >> 3] | (1 << (t & 7)) end
                elseif s.lv == level then
                    if s.slots then
                        for _, sl in ipairs(s.slots) do
                            local b = ACTORS + sl * STRIDE
                            if n < LIST_MAX and mm.read_u16_le(b + 0x14) == s.ty then
                                mm.write_u32_le(LIST + n * 4, 0x80000000 + b); n = n + 1
                            end
                        end
                    else
                        local skip = {}
                        for _, sl in ipairs(s.others) do skip[sl] = true end
                        for sl = 0, SLOTS - 1 do
                            local b = ACTORS + sl * STRIDE
                            if not skip[sl] and n < LIST_MAX and mm.read_u16_le(b + 0x14) == s.ty then
                                mm.write_u32_le(LIST + n * 4, 0x80000000 + b); n = n + 1
                            end
                        end
                    end
                end
                if s.extra and s.extra[1] == level then
                    for _, r in ipairs(s.extra[2]) do hidden_extra[#hidden_extra + 1] = r end
                end
            end
            if s.fight then patch(level, s.fight, gone) end
            if s.patch then patch(level, s.patch, gone) end
        end
        mm.write_u32_le(LIST + n * 4, 0)
        if level == 15 then patch(level, TFS_FIGHT, mask ~= nil and tfs & 1 == 1) end
        -- type bits: written when they change, and checked in full every 30
        -- frames (a savestate can put old ones back)
        local key = table.concat(bits, ",")
        if key ~= last_key or frame % 30 == 0 then
            for k = 0, 31 do if mm.read_u8(TYPES + k) ~= bits[k] then mm.write_u8(TYPES + k, bits[k]) end end
            if key ~= last_key and live then
                local ts = {}
                for t = 0, 255 do
                    if (bits[t >> 3] >> (t & 7)) & 1 == 1 then ts[#ts + 1] = string.format("%02X", t) end
                end
                local l = string.format("souls: level %d, %d actor(s) listed, types hidden: %s", level, n,
                    #ts > 0 and table.concat(ts, " ") or "none")
                if l ~= last_log then last_log = l; dbg(l) end
            end
            last_key = key
        end
        if #hidden_extra > 0 then
            for _, r in ipairs(hidden_extra) do vis_clear(r) end
        elseif next(cleared) then
            vis_restore()
        end
    end
    function M.on_exit()
        pcall(M.uninstall); pcall(restore_patches, mm.read_u8(0x0A16A8)); pcall(vis_restore)
    end
    if event and event.onexit then
        event.onexit(function() M.on_exit() end, "ts2_souls")
    end
    return M
end)()

-- ============================================================
-- 4.0.0 (TS2Q): the PC version's QOL, ported (QOL_FROM_PC_PLAN.md)
-- ============================================================
--   * Level Select: every card can be browsed (the PPT counter shows your AP
--     tokens; the map no longer jumps ahead by itself), and the card you're on
--     says whether it's open and, if not, why.
--   * RANDOMIZER under the pause menu: Rex's hiding spot (Hide 'n Seek), the
--     Star Command Missions table (both from the client) and, 4.0.1, the item
--     feed's mode (was the Select button).
--   * Quick Loads skip the recap after a coin level and a boss's results.
--   * No laser: the gun's own code refuses to start a shot (update_moves says
--     when), instead of holding Square down.
-- Every patch is re-asserted every frame and only ever written over the exact
-- vanilla word or our own, like the rest of the script. Globals only (the main
-- chunk is at its 200-local ceiling).
TS2Q = (function()
    local mm = mainmemory
    local M = {}
    local function u32(a) return mm.read_u32_le(a) end
    local function dbg(s) if ts2_debug then pcall(ts2_debug, s) end end
    local function in_level(l) return l >= 1 and l <= 15 end

    -- A code patch: words at addr, vanilla words, ours. Only touched when the
    -- site holds one of the two (another game version is left alone, once
    -- logged). loose[i]: that word's low half is a live number (the map's token
    -- count), so only its top half is matched.
    local function patch_set(p, on)
        for i = 1, #p.vanilla do
            local a = p.addr + (i - 1) * 4
            local cur, want = u32(a), on and p.ours[i] or p.vanilla[i]
            if cur ~= want then
                local ok = cur == p.vanilla[i] or cur == p.ours[i]
                    or (p.loose and p.loose[i] and (cur & 0xFFFF0000) == (p.ours[i] & 0xFFFF0000))
                if not ok then
                    if not p.warned then p.warned = true; dbg(string.format("%s: unexpected word %08X at %06X, left alone", p.name, cur, a)) end
                    return false
                end
                mm.write_u32_le(a, want)
            end
        end
        return true
    end

    -- ── LEVEL SELECT: the token count ──────────────────────────────────────
    -- ComputeTokenProgress (0x80073458) returns (tokens << 16) | (need for the
    -- next card << 8) | the last card you may scroll to, the last card being
    -- the first map-order level with no token -- which is why the token bytes
    -- are forced to 1 on the map. While not in a level its first words become
    --     0x0A1540 |= 0x20         (the level's tokens "at entry" nonzero, so
    --                               the map doesn't jump ahead after a level's
    --                               first token; bits 0-4 are the token icons)
    --     return (AP tokens << 16) | 14
    -- so every card can be browsed and the counter is right from the first
    -- frame. Not in a level: there it checks for 50 tokens, left to the game.
    local MAP = { name = "map", addr = 0x073458,
        vanilla = { 0x00003021, 0x00002821, 0x3C08800C, 0x25081617, 0x3C07800A, 0x24E7DEF8, 0x8CE20000, 0x00000000 },
        ours    = { 0x3C01800A, 0x8C231540, 0x00000000, 0x34630020, 0xAC231540, 0x3C020000, 0x03E00008, 0x3442000E },
        loose   = { [6] = true } }

    -- ── QUICK LOADS: the exits ─────────────────────────────────────────────
    -- Toy2 Run, after a level ends with result 1 (0x0A136E):
    --   0x07B0EC  jal 0x8007BC74 (screen 4, the recap)         -- coin levels
    --   0x07B17C  jal 0x800412F0 (the boss's results: level + 32, and it asks
    --                             for the save prompt, gp+0x744)
    -- Run then marks and plays the boss's movie, offers the save only if
    -- asked, and goes to the map. The PC plugin skips the same two. A nop only
    -- while you're IN a level of that kind, with Quick Loads on and no Cutscene
    -- Trap waiting (then the screens show, as on PC). Never Prospector.
    local RECAP = { name = "recap skip", addr = 0x07B0EC, vanilla = { 0x0C01EF1D }, ours = { 0x00000000 } }
    local BOSSRES = { name = "results skip", addr = 0x07B17C, vanilla = { 0x0C0104BC }, ours = { 0x00000000 } }
    local COIN = { [1]=true, [2]=true, [4]=true, [5]=true, [7]=true, [8]=true, [10]=true, [11]=true, [13]=true, [14]=true }
    local WIN_BOSS = { [3]=true, [6]=true, [9]=true, [12]=true }

    -- ── NO LASER ───────────────────────────────────────────────────────────
    -- The gun routine (0x8004A4C8) starts a shot when the fire action is
    -- pressed; 0x04A528 "beqz v0, +0x11" skips the start otherwise. "b +0x11"
    -- means a shot never starts: no wind-up, no laser, no charge. update_moves
    -- asks for it (no laser, and no discs or hook out); outside a level it's off.
    local LASER = { name = "laser gate", addr = 0x04A528, vanilla = { 0x10400011 }, ours = { 0x10000011 } }
    local laser_want = false
    function M.laser_shut(on) laser_want = on and true or false end

    -- ── LETTERING ──────────────────────────────────────────────────────────
    -- The game's menu lettering, measured off its pause menu (560x240
    -- picture): capitals 6 rows tall, a dark outline, yellow (248,200,0) and
    -- orange (248,112,0) for the selected row. A 5x6 font, the outer columns
    -- doubled.
    local FONT = {
        [32]="..............................", [33]="..#....#....#....#.........#..",
        [34]=".#.#..#.#.....................", [35]=".#.#.#####.#.#.#####.#.#..#.#.",
        [36]="..#...#####.#...###...#.#..#..", [37]="##...##..#...#...#...#......##",
        [38]=".##..#..#.#.#...#...#.#.#.##.#", [39]="..#....#...#..................",
        [40]="...#...#...#....#.....#.....#.", [41]=".#.....#.....#....#...#...#...",
        [42]=".....#.#.#.###.#####.###......", [43]=".......#..#####..#....#.......",
        [44]="................##....#...#...", [45]="...........###................",
        [46]=".....................##...##..", [47]="....#...#...#...#...#....#....",
        [48]=".###.#...##..###.#.###..#.###.", [49]="..#...##....#....#....#...###.",
        [50]=".###.#...#....#...#...#..#####", [51]="####.....#.###.....#....#####.",
        [52]="...#...##..#.#.#..#.#####...#.", [53]="######....####.....##...#.###.",
        [54]=".###.#....####.#...##...#.###.", [55]="#####....#...#...#...#....#...",
        [56]=".###.#...#.###.#...##...#.###.", [57]=".###.#...#.####....#....#.###.",
        [58]="......##........##...##.......", [59]="......##........##....#...#...",
        [60]="...#...#...#...#.....#......#.", [61]=".....#####.....#####..........",
        [62]=".#.....#.....#.....#...#..#...", [63]=".###.#...#....#...#...#....#..",
        [64]=".###.#...##.####.#.##.###.###.", [65]=".###.#...#######...##...##...#",
        [66]="####.#...#####.#...##...#####.", [67]=".###.#...##....#....#...#.###.",
        [68]="####.#...##...##...##...#####.", [69]="######....####.#....#....#####",
        [70]="######....####.#....#....#....", [71]=".###.#...##....#.####...#.####",
        [72]="#...##...#######...##...##...#", [73]="#####..#....#....#....#..#####",
        [74]="..###...#....#....#.#..#..##..", [75]="#...##..#.#.#..##...#.#..#...#",
        [76]="#....#....#....#....#....#####", [77]="#...###.###.#.##...##...##...#",
        [78]="#...###..##.#.##..###...##...#", [79]=".###.#...##...##...##...#.###.",
        [80]="####.#...#####.#....#....#....", [81]=".###.#...##...##.#.##..#..##.#",
        [82]="####.#...#####.#.#..#..#.#...#", [83]=".#####.....###.....#....#####.",
        [84]="#####..#....#....#....#....#..", [85]="#...##...##...##...##...#.###.",
        [86]="#...##...##...##...#.#.#...#..", [87]="#...##...##...##.#.###.###...#",
        [88]="#...#.#.#...#...#.#.#...##...#", [89]="#...##...#.#.#...#....#....#..",
        [90]="#####....#...#...#...#...#####", [91]=".###..#....#....#....#....###.",
        [92]="#.....#.....#.....#.....#....#", [93]=".###....#....#....#....#..###.",
        [94]="..#...#.#.#...#...............", [95]=".........................#####",
        [96]=".#.....#......................", [123]="...#...#...#.....#....#.....#.",
        [124]="..#....#....#....#....#....#..", [125]=".#.....#.....#...#....#...#...",
        [126]="......#...#.#.#...#...........",
    }
    local CELL_W, CELL_H, GLYPH_W, ADV = 10, 8, 8, 11
    local COLS = { {0,1,2}, {2,3}, {3,4}, {4,5}, {5,6,7} }   -- font column -> picture columns
    local COLOURS = {   -- top rows, lower rows (the game shades the lower part)
        { "\248\200\0\255",  "\240\192\0\255" },    -- 1 yellow
        { "\248\112\0\255",  "\240\104\0\255" },    -- 2 orange
        { "\72\224\72\255",  "\56\200\56\255" },    -- 3 green
        { "\248\72\56\255",  "\232\56\40\255" },    -- 4 red
        { "\144\144\144\255", "\120\120\120\255" }, -- 5 grey
    }
    local YELLOW, ORANGE, GREEN, RED, GREY = 1, 2, 3, 4, 5
    local OUTLINE, CLEAR = "\0\8\0\255", "\0\0\0\0"
    local function png_bytes(w, h, rows)
        local crc_t = {}
        for i = 0, 255 do
            local c = i
            for _ = 1, 8 do c = (c & 1) ~= 0 and (0xEDB88320 ~ (c >> 1)) or (c >> 1) end
            crc_t[i] = c
        end
        local function crc(s)
            local c = 0xFFFFFFFF
            for i = 1, #s do c = crc_t[(c ~ s:byte(i)) & 0xFF] ~ (c >> 8) end
            return c ~ 0xFFFFFFFF
        end
        local function be32(n) return string.char((n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255) end
        local function chunk(t, d) return be32(#d) .. t .. d .. be32(crc(t .. d)) end
        local raw = table.concat(rows)
        local a, b = 1, 0
        for i = 1, #raw do a = (a + raw:byte(i)) % 65521; b = (b + a) % 65521 end
        local z, pos = { "\120\1" }, 1
        while pos <= #raw do            -- stored (uncompressed) deflate blocks
            local n = math.min(65535, #raw - pos + 1)
            local last = (pos + n > #raw) and 1 or 0
            z[#z + 1] = string.char(last, n & 255, n >> 8, (~n) & 255, ((~n) >> 8) & 255) .. raw:sub(pos, pos + n - 1)
            pos = pos + n
        end
        z[#z + 1] = be32((b << 16) | a)
        return "\137PNG\r\n\26\n" .. chunk("IHDR", be32(w) .. be32(h) .. "\8\6\0\0\0")
            .. chunk("IDAT", table.concat(z)) .. chunk("IEND", "")
    end
    -- One letter, one colour: CELL_H rows of CELL_W pixels (RGBA strings),
    -- built on first use.
    local glyphs = {}
    local function glyph(code, colour)
        local key = code * 8 + colour
        local g = glyphs[key]
        if g then return g end
        local bits = FONT[code] or FONT[63]
        local on = {}
        for y = 0, 5 do
            for x = 0, 4 do
                if bits:sub(y * 5 + x + 1, y * 5 + x + 1) == "#" then
                    for _, c in ipairs(COLS[x + 1]) do on[(y + 1) * 100 + (c + 1)] = true end
                end
            end
        end
        local col = COLOURS[colour] or COLOURS[1]
        g = {}
        for y = 0, CELL_H - 1 do
            local r = {}
            for x = 0, CELL_W - 1 do
                local px = CLEAR
                if on[y * 100 + x] then
                    px = (y >= 4) and col[2] or col[1]
                else
                    for dy = -1, 1 do
                        for dx = -1, 1 do if on[(y + dy) * 100 + (x + dx)] then px = OUTLINE end end
                    end
                end
                r[#r + 1] = px
            end
            g[y] = table.concat(r)
        end
        glyphs[key] = g
        return g
    end
    -- A line of text as ONE picture: letters adv columns apart, each word in
    -- the colour paint(word) gives (or the line's colour). BizHawk draws a
    -- picture per call and a call per letter made the Final Showdown card and
    -- the missions table chug; a call per line doesn't. Each different line
    -- gets its own file in the temp folder (ts2_qol_<n>.png), written once and
    -- never rewritten while it may be on screen: BizHawk keeps a picture open
    -- once drawn, and letting go of them (gui.clearImageCache) in the middle of
    -- a frame dropped the lines already drawn that frame -- the Final Showdown
    -- card blinked whenever one of its lines changed. The numbering starts over
    -- (with one clear) only past FILES_MAX different lines, and at load.
    local DIR = (os.getenv("TEMP") or os.getenv("TMP") or "."):gsub("\\", "/")
    local FILES_MAX = 400
    local files, file_n, write_failed = {}, 0, false
    pcall(gui.clearImageCache)
    local function line_png(s, colour, adv, paint)
        s = s:upper()
        local n = #s
        local colours = {}
        for i = 1, n do colours[i] = colour end
        if paint then
            for pos, word in s:gmatch("()(%S+)") do
                local c = paint(word:lower())
                if c then for i = pos, pos + #word - 1 do colours[i] = c end end
            end
        end
        local w = (n - 1) * adv + CELL_W
        local gap = string.rep(CLEAR, adv - CELL_W)
        local blank = string.rep(CLEAR, CELL_W)
        local rows = {}
        for y = 0, CELL_H - 1 do
            local r = { "\0" }
            for i = 1, n do
                local c = s:byte(i)
                r[#r + 1] = (c > 32 and c < 127) and glyph(c, colours[i])[y] or blank
                if i < n then r[#r + 1] = gap end
            end
            rows[#rows + 1] = table.concat(r)
        end
        return png_bytes(w, CELL_H, rows)
    end
    local function font_ready() return not write_failed end
    local function text_w(s, adv) return (#s - 1) * (adv or ADV) + GLYPH_W end
    local drawn = false
    -- Draw s at x, y. (slot: which line on screen it is; only names it.)
    local function draw(slot, x, y, s, colour, adv, paint)
        adv = math.max(adv or ADV, CELL_W)
        if s == "" then return end
        local key = s .. "|" .. tostring(colour) .. "|" .. adv .. "|" .. (paint and "p" or "")
        local path = files[key]
        if not path then
            if file_n >= FILES_MAX then          -- rare: start the numbering over
                pcall(gui.clearImageCache)
                files, file_n = {}, 0
            end
            local data = line_png(s, colour or YELLOW, adv, paint)
            local ok, err
            for _ = 1, 5 do                       -- a number still held open elsewhere: the next one
                file_n = file_n + 1
                path = DIR .. "/ts2_qol_" .. file_n .. ".png"
                ok, err = pcall(function()
                    local f = assert(io.open(path, "wb"))
                    f:write(data); f:close()
                end)
                if ok then break end
            end
            if not ok then
                if not write_failed then dbg("qol text: could not write " .. path .. ": " .. tostring(err)) end
                write_failed = true
                return
            end
            files[key] = path
        end
        drawn = true
        gui.drawImage(path, x - 1, y - 1)
    end
    local function draw_centred(slot, y, s, colour)
        draw(slot, (client.bufferwidth() - text_w(s)) // 2, y, s, colour)
    end
    local function clear() if drawn then pcall(gui.clearGraphics); drawn = false end end

    -- ── LEVEL SELECT: the card you're on ───────────────────────────────────
    -- Under the token icons: OPEN (green) or LOCKED (red), and why. The same
    -- answers the name labels and the X popup give, all at once.
    local CARD_Y = 58
    local BOSS_SOUL = { [3] = 54, [6] = 55, [9] = 56, [12] = 57 }   -- TS2S's soul number (0-based)
    local function plural(n, one, many) return n .. " " .. (n == 1 and one or many) end
    local function area_of(h)          -- the first Linear area (tickets) that holds a card
        for a = 0, 4 do
            for _, x in ipairs(AREA_UNLOCKED[a] or {}) do if x == h then return a end end
            local d = AREA_LEVELS[a]
            if d then for _, x in ipairs(d.boss or {}) do if x == h then return a end end end
        end
        return 4
    end
    local function card_lines(h)
        local open = is_level_unlocked(h)
        local linear = get_game_mode() == 1
        local why = {}
        if open then
            local lv = HOVER_TO_LEVEL[h]
            if h == 21 and TS2S and TS2S.tfs_missing() > 0 then
                why[1] = "fight needs " .. plural(TS2S.tfs_missing(), "soul", "souls")
            elseif lv and BOSS_SOUL[lv] and TS2S and TS2S.soul_missing and TS2S.soul_missing(BOSS_SOUL[lv]) then
                why[1] = "fight needs its soul"
            else
                why[1] = "ready to enter"
            end
            return true, why
        end
        if not linear then
            if h == 21 then
                why = build_lock_msgs(21, "goal")
            else
                why[1] = "level unlock needed"
            end
            return false, why
        end
        -- LINEAR: tickets open the areas, tokens the boss gates and the end.
        local tickets, tokens = get_tickets(), get_ap_tokens()
        if h == 21 then
            local miss = get_gate(5) - tokens
            if miss > 0 then why[#why + 1] = plural(miss, "token", "tokens") .. " needed" end
            if tickets < 4 then why[#why + 1] = tickets .. "/4 tickets" end
            if missions_blocked() then why[#why + 1] = missions_msg() end
            if TS2S and TS2S.tfs_missing() > 0 then why[#why + 1] = "missing " .. plural(TS2S.tfs_missing(), "soul", "souls") end
        else
            local need = area_of(h)
            if tickets < need then
                why[#why + 1] = tickets .. "/" .. need .. " tickets"
            elseif BOSS_GATE[h] then
                local miss = get_gate(BOSS_GATE[h]) - tokens
                if miss > 0 then why[#why + 1] = plural(miss, "token", "tokens") .. " needed" end
            end
        end
        if #why == 0 then why[1] = "locked" end
        return false, why
    end
    -- Each regular card's token byte = the token checks you have in that level
    -- (the client's 0x00F670, hover 7-21), so the map shows them as icons like
    -- the vanilla game. Bosses keep what the map code gives them. Every map
    -- frame: a pickup elsewhere (co-op, !collect) shows up too.
    local TOKEN_ICONS = 0x00F670
    function M.token_icons()
        if mm.read_u8(0x00F600) ~= 0xC7 then return end   -- the hints block's tag (below)
        for h, addr in pairs(TOKEN_ADDR) do
            if not BOSS_HOVER_IDS[h] then
                local want = mm.read_u8(TOKEN_ICONS + h - 7) & 0x1F
                if mm.read_u8(addr) ~= want then mm.write_u8(addr, want) end
            end
        end
    end
    local map_frames = 0
    -- Called from the END of update_map, not from M.tick: the client rewrites
    -- the unlock bits twice a second and update_map's reconcile puts the
    -- game's own answer back. Read before that (as M.tick ran), the Final
    -- Showdown said OPEN for one frame each time -- the card blinked.
    function M.card_tick(level)
        if level ~= MAP_LEVEL_ID or not SETTINGS_SEEN or qs.phase then map_frames = 0; return end
        map_frames = map_frames + 1
        if map_frames < 30 then return end
        local h = mm.read_u8(A.HOVER)
        if h < 7 or h > 21 or not font_ready() then return end
        local open, why = card_lines(h)
        draw_centred("card0", CARD_Y, open and "open" or "locked", open and GREEN or RED)
        for i, s in ipairs(why) do draw_centred("card" .. i, CARD_Y + i * 10, s, YELLOW) end
    end

    -- ── RANDOMIZER (pause menu; "randomizer hints" before 4.0.1) ───────────
    -- The pause menu (handler 0x800742C4): page 0x0A1624 (0 = main), cursor
    -- 0x0A1564 (3 = EXIT LEVEL), buttons now 0x0A1480 / last frame 0x0A11E4,
    -- up 0x10, down 0x40, cancel 0x1000, jump 0x4000. Down on EXIT LEVEL does
    -- nothing in the game, so our row sits under the box and Down selects it.
    -- While ours is selected the handler's four reads of the buttons become
    -- "no buttons" (the game's menu neither moves nor acts) and the two stores
    -- that light the game's selected row are skipped (no game row lit; the
    -- cursor stays on EXIT LEVEL). Leaving ours, the game's menu stays deaf 8
    -- frames more: it runs on its own beat, and the Up that brought us back
    -- would reach it too and move it on to VOLUME CONTROL.
    local PAUSE, PAGE, CURSOR, BTN = 0x0A10F4, 0x0A1624, 0x0A1564, 0x0A1480
    local MUTE = { name = "pause input", sites = { 0x0742C8, 0x074328, 0x0743A8, 0x074414 },
        vanilla = { 0x94421480, 0x94421480, 0x94421480, 0x94631480 },
        ours    = { 0x00001021, 0x00001021, 0x00001021, 0x00001821 } }
    local LIGHT = { name = "row light", sites = { 0x07545C, 0x075460 },
        vanilla = { 0xAC510000, 0xAC510010 }, ours = { 0x00000000, 0x00000000 } }
    local function sites_set(p, on)
        for i, a in ipairs(p.sites) do
            local cur, want = u32(a), on and p.ours[i] or p.vanilla[i]
            if cur ~= want then
                if cur ~= p.vanilla[i] and cur ~= p.ours[i] then
                    if not p.warned then p.warned = true; dbg(string.format("%s: unexpected word %08X at %06X, left alone", p.name, cur, a)) end
                    return
                end
                mm.write_u32_le(a, want)
            end
        end
    end
    -- The client's side (unused kernel memory, zero in every dump; next to the
    -- Souls and jump scare stubs at 0x8000F000-0x8000F4FF; 4.0.2's Airport rooms
    -- fix uses 0x8000F7F0-0x8000F82F, see TS2R):
    --   0x00F600  tag 0xC7 (anything else: no client, no hints row)
    --   0x00F601  bit0 Rex page (Hide 'n Seek), bit1 missions page
    --   0x00F602  Mission Stars you have (missions done + any sent)
    --   0x00F603  Mission Stars the goal needs
    --   0x00F604  15 bytes: 10 levels x 6 missions, 2 bits each
    --             (0 not in the pool, 1 open, 2 out of logic, 3 done)
    --   0x00F613  Mission Stars received outside a mission (sent)
    --   0x00F614  4.0.1: the item feed's mode, 0x80 | 0-3 (off / sent /
    --             received / both); no 0x80: an older client, no item feed page
    --   0x00F615  4.0.1 lua -> client: item feed mode wanted, 1-4 = mode + 1
    --             (client clears)
    --   0x00F620  lua -> client: Rex hint wanted for level 1-10 (client clears)
    --   0x00F621  client -> lua: the level the reply is for
    --   0x00F622  64 bytes: the reply, NUL padded
    local HB, HB_TAG = 0x00F600, 0xC7
    local REX_REQ, REX_LVL, REX_TEXT, REX_TEXT_LEN = 0x00F620, 0x00F621, 0x00F622, 64
    local FEED_MODE, FEED_REQ = 0x00F614, 0x00F615
    local FEED_ROWS = { "off", "sent", "received", "both" }
    local function feed_mode()
        local v = mm.read_u8(FEED_MODE)
        if v & 0x80 == 0 then return nil end
        return v & 3
    end
    local LEVELS = { "andy's house", "andy's neighborhood", "construction yard", "alleys and gullies",
        "al's toy barn", "al's space land", "elevator hop", "al's penthouse",
        "airport infiltration", "tarmac trouble" }
    local SHORT = { "andy's house", "andy's nbhd", "constr yard", "alleys", "toy barn",
        "space land", "elevator hop", "penthouse", "airport", "tarmac" }
    local LEVEL_INDEX = { [1]=1, [2]=2, [4]=3, [5]=4, [7]=5, [8]=6, [10]=7, [11]=8, [13]=9, [14]=10 }
    local CELL = { [0] = " -   ", "open ", "ool  ", "done " }
    local MISSION_PAINT = { open = GREEN, ool = RED, done = GREY, ["-"] = GREY }
    local function bytes(addr, n)                -- 0-based, whatever BizHawk's own range call returns
        local t = {}
        for i = 0, n - 1 do t[i] = mm.read_u8(addr + i) end
        return t
    end
    local function missions_page()
        local grid = bytes(HB + 4, 15)
        local rows = { "level        race hamm boss hide toys part" }
        for li = 0, 9 do
            local s = SHORT[li + 1] .. string.rep(" ", 13 - #SHORT[li + 1])
            for ci = 0, 5 do
                local k = li * 6 + ci
                s = s .. CELL[((grid[k // 4] or 0) >> ((k % 4) * 2)) & 3]
            end
            rows[#rows + 1] = s
        end
        local have, need, sent = mm.read_u8(HB + 2), mm.read_u8(HB + 3), mm.read_u8(HB + 0x13)
        rows[#rows + 1] = ""
        rows[#rows + 1] = "stars " .. have .. (need > 0 and ("/" .. need) or "") .. (sent > 0 and (" (" .. sent .. " sent)") or "")
        return rows
    end
    local REX_ROWS = { "current level" }
    for _, n in ipairs(LEVELS) do REX_ROWS[#REX_ROWS + 1] = n end
    local hm = { sel = false, depth = 0, page = 1, row = 1, reply = nil, waiting = nil, wait_t = 0,
        prev = 0, hold = 0, last_level = 0, last_cur = -1 }
    local ROW_Y, LINE = 150, 10
    local function pages()
        if mm.read_u8(HB) ~= HB_TAG then return {} end
        local f, p = mm.read_u8(HB + 1), {}
        if f & 1 ~= 0 then p[#p + 1] = "rex hint" end
        if f & 2 ~= 0 then p[#p + 1] = "missions" end
        if feed_mode() then p[#p + 1] = "item feed" end
        return p
    end
    local function wrap(s, width)
        local out, line = {}, ""
        for word in s:gmatch("%S+") do
            if #line + #word + 1 > width and #line > 0 then out[#out + 1] = line; line = word
            else line = (#line > 0) and (line .. " " .. word) or word end
        end
        if #line > 0 then out[#out + 1] = line end
        return out
    end
    -- A block of lines centred on a black screen; the spacing fits the widest.
    local function draw_page(title, rows, sel, adv, paint)
        local bw, bh = client.bufferwidth(), client.bufferheight()
        gui.drawRectangle(0, 0, bw, bh, 0xFF000000, 0xFF000000)
        local widest = #title
        for _, r in ipairs(rows) do widest = math.max(widest, #r) end
        adv = math.max(CELL_W, math.min(adv, (bw - 16 - GLYPH_W) // math.max(1, widest - 1)))
        local y = (bh - (#rows + 2) * LINE) // 2
        draw("title", (bw - text_w(title, adv)) // 2, y, title, YELLOW, adv)
        local left = (bw - text_w(string.rep("x", widest), adv)) // 2
        for i, r in ipairs(rows) do
            draw("line" .. i, left, y + (i + 1) * LINE, r, (i == sel) and ORANGE or YELLOW, adv,
                 (i ~= sel) and paint or nil)
        end
    end
    local function ask_rex(level, row)
        local idx = (row == 1) and LEVEL_INDEX[level] or (row - 1)
        if not idx then hm.reply, hm.waiting = "rex doesn't hide in this level", nil; return end
        mm.write_u8(REX_LVL, 0)
        mm.write_u8(REX_REQ, idx)
        hm.waiting, hm.wait_t, hm.reply = idx, 0, "asking..."
    end
    local function hints_off()
        sites_set(MUTE, false); sites_set(LIGHT, false)
        hm.sel, hm.depth, hm.reply, hm.waiting, hm.hold, hm.last_cur = false, 0, nil, nil, 0, -1
    end
    local function hints_tick(level)
        local paused = in_level(level) and mm.read_u8(PAUSE) ~= 0 and mm.read_s16_le(PAGE) == 0
        local b = mm.read_u16_le(BTN)
        local edge = b & ~hm.prev
        hm.prev = b
        local P = paused and pages() or {}
        if #P == 0 then hints_off(); return end
        if hm.waiting then                                        -- the client's answer
            if mm.read_u8(REX_LVL) == hm.waiting then
                local t = bytes(REX_TEXT, REX_TEXT_LEN)
                local s = {}
                for i = 0, REX_TEXT_LEN - 1 do
                    local c = t[i] or 0
                    if c == 0 then break end
                    s[#s + 1] = string.char(c)
                end
                hm.reply, hm.waiting = table.concat(s), nil
            else
                hm.wait_t = hm.wait_t + 1
                if hm.wait_t > 600 then hm.reply, hm.waiting = "no answer from the client", nil end
            end
        end
        local cur = mm.read_s16_le(CURSOR)
        -- Ours is only reached from EXIT LEVEL with a NEW Down: the cursor must
        -- already have been on it last frame. The Down that moves the game's
        -- cursor onto EXIT LEVEL shows up the same frame the cursor gets there,
        -- and three quick Downs used to skip straight past it into ours.
        local was_on_exit = hm.last_cur == 3
        hm.last_cur = cur
        if not hm.sel then
            sites_set(LIGHT, false)
            if hm.hold > 0 then
                hm.hold = hm.hold - 1
                sites_set(MUTE, true)
                if cur ~= 3 then mm.write_s16_le(CURSOR, 3) end
            else
                sites_set(MUTE, false)
                if cur == 3 and was_on_exit and (edge & 0x40) ~= 0 then hm.sel, hm.depth = true, 0 end
            end
        else
            sites_set(MUTE, true)
            sites_set(LIGHT, true)
            if hm.depth == 0 then
                if (edge & 0x10) ~= 0 or (edge & 0x1000) ~= 0 then        -- back to EXIT LEVEL
                    hm.sel, hm.hold = false, 8
                    mm.write_s16_le(CURSOR, 3); sites_set(LIGHT, false)
                elseif (edge & 0x4000) ~= 0 then hm.depth, hm.page = 1, 1 end
            elseif hm.depth == 1 then                                     -- the list of pages
                if (edge & 0x10) ~= 0 then hm.page = math.max(1, hm.page - 1) end
                if (edge & 0x40) ~= 0 then hm.page = math.min(#P, hm.page + 1) end
                if (edge & 0x1000) ~= 0 then hm.depth = 0 end
                if (edge & 0x4000) ~= 0 then
                    hm.depth, hm.row, hm.reply, hm.waiting = 2, 1, nil, nil
                    if P[hm.page] == "item feed" then hm.row = (feed_mode() or 3) + 1 end
                end
            else                                                          -- a page
                if P[hm.page] == "rex hint" then
                    if (edge & 0x10) ~= 0 then hm.row = math.max(1, hm.row - 1); hm.reply, hm.waiting = nil, nil end
                    if (edge & 0x40) ~= 0 then hm.row = math.min(#REX_ROWS, hm.row + 1); hm.reply, hm.waiting = nil, nil end
                    if (edge & 0x4000) ~= 0 then ask_rex(level, hm.row) end
                elseif P[hm.page] == "item feed" then
                    if (edge & 0x10) ~= 0 then hm.row = math.max(1, hm.row - 1) end
                    if (edge & 0x40) ~= 0 then hm.row = math.min(#FEED_ROWS, hm.row + 1) end
                    if (edge & 0x4000) ~= 0 then mm.write_u8(FEED_REQ, hm.row) end
                end
                if (edge & 0x1000) ~= 0 then hm.depth, hm.reply, hm.waiting = 1, nil, nil end
            end
        end
        hm.page = math.min(hm.page, #P)
        if not font_ready() then return end
        if hm.sel and hm.depth == 1 then
            draw_page("randomizer", P, hm.page, ADV)
        elseif hm.sel and hm.depth == 2 then
            if P[hm.page] == "missions" then
                draw_page("missions", missions_page(), 0, GLYPH_W + 2,
                          function(w) return MISSION_PAINT[w] end)
            elseif P[hm.page] == "item feed" then
                -- the mode in use is green; picking one waits for the client
                local cur, rows = feed_mode(), {}
                for i, r in ipairs(FEED_ROWS) do rows[i] = (cur == i - 1) and (r .. " - on") or r end
                draw_page("item feed", rows, hm.row, ADV,
                          function(w) return (w == "on" or w == "-") and GREEN or nil end)
            else
                local rows = {}
                for i, r in ipairs(REX_ROWS) do rows[i] = r end
                if hm.reply then
                    rows[#rows + 1] = ""
                    for _, l in ipairs(wrap(hm.reply, 30)) do rows[#rows + 1] = l end
                end
                draw_page("rex hint", rows, hm.row, ADV)
            end
        else
            draw_centred("row", ROW_Y, "randomizer", hm.sel and ORANGE or YELLOW)
        end
    end

    -- ── every frame ────────────────────────────────────────────────────────
    function M.tick(level)
        clear()
        -- Level Select token count / browsing. Always (before the client is in
        -- too): the token bytes no longer open the map on their own.
        MAP.ours[6] = 0x3C020000 | math.max(0, math.min(99, get_ap_tokens()))
        patch_set(MAP, not in_level(level))
        -- Quick Loads' exits.
        local quick = qs_enabled() and not qs_cutscene_busy()
        patch_set(RECAP, quick and COIN[level] == true)
        patch_set(BOSSRES, quick and WIN_BOSS[level] == true)
        -- No laser.
        if not in_level(level) then laser_want = false end
        patch_set(LASER, laser_want)
        if level ~= MAP_LEVEL_ID then map_frames = 0 end   -- the card: M.card_tick
        hints_tick(level)
    end
    function M.cards_on() return font_ready() end
    function M.on_exit()
        pcall(patch_set, MAP, false); pcall(patch_set, RECAP, false)
        pcall(patch_set, BOSSRES, false); pcall(patch_set, LASER, false)
        pcall(hints_off); drawn = true; clear()
    end
    return M
end)()
if event and event.onexit then
    event.onexit(function() if TS2Q then pcall(TS2Q.on_exit) end end, "ts2_qol")
end

-- ── 4.0.2 (TS2R): Airport Infiltration's rooms ──────────────────────────────
-- (ts2_airport_rooms_test2) Every PS1 level is split into rooms, and each frame
-- the game draws the room Buzz is in and what its doorways lead to. Buzz's room
-- is tracked by those doorways (0x80028EB8), so a glitch that gets him past one
-- without walking through it leaves the game thinking he's still in the old
-- room, and the room he's really in never loads (the PC version loads it).
-- In Airport Infiltration the doorway tracking stays exactly as it is, and a
-- small hook (0x80029698 -> 0x8000F800) also asks the game's floor lookup
-- (0x8005A4DC, what Andy's Neighborhood uses) which room is under Buzz, only to
-- watch it. When the game says room 1 and the floor says room 2 or 4 for
-- DELAY frames in a row (the glitch; walking through those doorways switches
-- the room within a frame or two), Buzz's room is set to the floor's once, and
-- the doorways carry on from there. Using the floor lookup all the time fixed
-- the glitch too, but made rooms jump at doorways.
-- Nowhere else is touched; outside Airport the call is put back. Every frame,
-- since a savestate can take the hook out. ts2_disable.txt word: rooms.
TS2R = (function()
    local mm = mainmemory
    local M = {}
    local function dbg(s) if ts2_debug then pcall(ts2_debug, s) end end
    local AIRPORT, BUZZ_ZONE = 13, 0x0A11B0          -- gp+0x4D8: Buzz's room
    local HOOK, HOOK_ORIG, HOOK_NEW = 0x029698, 0x0C00A3AE, 0x0C003E00
    local HOOK_TEST = 0x0C003D00                     -- the first test script's (it froze); a savestate may hold it
    -- 0x8000F000-0x8000F6FF is the Souls / jump scare / Skip Song stubs and the
    -- client's bytes; 0x8000F700+ is unused kernel memory (zero in every dump).
    local STUB, SEEN, NONE = 0x00F800, 0x00F7F0, 0x7FFF
    local CODE = {
        0x27BDFFE8,  -- addiu sp, sp, -0x18
        0xAFBF0010,  -- sw    ra, 0x10(sp)
        0x0C00A3AE,  -- jal   0x80028EB8          the doorway tracking, as normal
        0x00000000,  -- nop
        0x3C04800B,  -- lui   a0, 0x800B
        0x0C016937,  -- jal   0x8005A4DC          floor lookup ...
        0x24842188,  -- addiu a0, a0, 0x2188       ... at Buzz (0x800B2188, as the game calls it)
        0x8FBF0010,  -- lw    ra, 0x10(sp)        two instructions before jr (load delay)
        0x3C018001,  -- lui   at, 0x8001
        0xAC22F7F0,  -- sw    v0, 0xF7F0(at)      what the floor said -> 0x8000F7F0
        0x03E00008,  -- jr    ra
        0x27BD0018,  -- addiu sp, sp, 0x18
    }
    local DELAY = 10
    local st = { streak = 0, to = nil }
    local function stub_ok()
        for i, w in ipairs(CODE) do
            local a = STUB + (i - 1) * 4
            local cur = mm.read_u32_le(a)
            if cur ~= w then
                if cur ~= 0 then
                    if not st.stub_warned then
                        st.stub_warned = true
                        dbg(string.format("Airport rooms: 0x%06X isn't free (%08X), fix not installed", a, cur))
                    end
                    return false
                end
                mm.write_u32_le(a, w)
            end
        end
        return true
    end
    local function set_hook(on)
        local cur = mm.read_u32_le(HOOK)
        if cur == HOOK_TEST then mm.write_u32_le(HOOK, HOOK_ORIG); cur = HOOK_ORIG end
        local want = on and HOOK_NEW or HOOK_ORIG
        if cur == want then return end
        if cur ~= HOOK_ORIG and cur ~= HOOK_NEW then
            if not st.hook_warned then
                st.hook_warned = true
                dbg(string.format("Airport rooms: unexpected word %08X at 0x%06X, left alone", cur, HOOK))
            end
            return
        end
        mm.write_u32_le(HOOK, want)
    end
    function M.tick(level)
        local on = level == AIRPORT and not (TS2_OFF and TS2_OFF.rooms)
        if on and not stub_ok() then on = false end
        set_hook(on)
        if not on then st.streak, st.to = 0, nil; return end
        local s = mm.read_s32_le(SEEN)
        if s == NONE then return end                 -- the game didn't look this frame (paused, loading)
        mm.write_s32_le(SEEN, NONE)
        local b = mm.read_s32_le(BUZZ_ZONE)
        if b == 1 and (s == 2 or s == 4) then
            if st.to ~= s then st.streak, st.to = 0, s end
            st.streak = st.streak + 1
            if st.streak >= DELAY then
                mm.write_s32_le(BUZZ_ZONE, s)
                st.streak = 0
                dbg(string.format("Airport rooms: Buzz is in room %d (the game had room 1)", s))
            end
        elseif s ~= -1 then                          -- -1: no floor under him (mid-jump), keep counting
            st.streak = 0
        end
    end
    return M
end)()

function ts2_main()
    -- No ROM loaded yet (script started before a game booted): do nothing. The
    -- bundled connector below waits for a ROM; touching mainmemory here would error.
    if emu.getsystemid() == "NULL" then return end
    if not script_initialized then
        on_init()
        script_initialized = true
    end
    -- Keep the shared-memory validation sentinel alive EVERY frame. The client's
    -- validate_rom() refuses to write settings until it reads 0x1FFFD0 == 0xAB.
    -- on_init wrote it once, but this byte is in the top-of-RAM region the game can
    -- corrupt; if it got clobbered before the client validated, the handshake stuck
    -- forever on "Waiting for Python client to write settings". Re-asserting it here
    -- makes validation reliable regardless of when the player connects.
    mainmemory.write_u8(0x1FFFD0, 0xAB)
    -- Re-assert boss defeats this session detected (see BOSS DEFEAT LATCH).
    boss_latch_tick(); ts2_ps("boss latch")
    -- Progressive Battery Capacity found mid-level fills health (3.1.0). Every
    -- frame, map included, so the count is always current.
    battery_cap_pickup(mainmemory.read_u8(A.LEVEL)); ts2_ps("battery cap")
    -- Spin meter mirror (3.1.2), every frame so it is never stale anywhere.
    spin_meter_tick(); ts2_ps("spin meter")
    -- Logic Lab only (nil in a normal session): stands in for the client.
    if TS2_LAB_HOOK then TS2_LAB_HOOK() end
    -- One-time positive confirmation that the client wrote settings (game-mode
    -- mirror is magic-tagged 0xA0/0xA1). Lets a player tell "settings never arrived"
    -- (client/slot_data problem) apart from "settings arrived fine".
    if not SETTINGS_SEEN then
        local _gm = mainmemory.read_u8(0x1FE97D)
        if _gm == 0xA0 or _gm == 0xA1 then
            SETTINGS_SEEN = true
            print("[TS2] Settings received from client — tracking active.  (connector v"..TS2_VERSION..")")
            ts2_debug(string.format("client handshake OK: settings received (game-mode tag 0x%02X)", _gm))
        end
    end
    local level   = mainmemory.read_u8(A.LEVEL)
    local input   = mainmemory.read_u8(A.INPUT)
    local buzz_x  = mainmemory.read_u8(A.BUZZ_X)
    local buzz_y  = mainmemory.read_u8(A.BUZZ_Y)
    local hovered = mainmemory.read_u8(A.HOVER)

    -- Debug log (3.1.2): settle on/off with the client, then the watchers.
    -- The watchers run under pcall: a bug in the LOG must never stop the
    -- randomizer, and an error anywhere in ts2_main skips the rest of the frame.
    pcall(ts2_debug_decide)
    local t_dbg = os.clock()
    if TS2_DEBUG and ts2_dbg_state ~= "off" then
        if not ts2_dbg_watch_broken then
            local okw, errw = pcall(ts2_debug_watch, level)
            if okw then
                okw, errw = pcall(ts2_debug_freeze, level, mainmemory.read_u8(LEVEL_LIVE_ADDR) ~= 0)
            end
            if not okw then
                ts2_dbg_watch_broken = true
                ts2_debug("debug watchers stopped after an error: " .. tostring(errw))
            end
        end
        -- Heartbeat: periodically snapshot the game state. If the emulator or
        -- script dies, the LAST heartbeat in the log shows where the player
        -- was, which is the single most useful clue for a hard-to-reproduce crash.
        ts2_dbg_hb_frame = ts2_dbg_hb_frame + 1
        if ts2_dbg_hb_frame >= TS2_DEBUG_HEARTBEAT then
            ts2_dbg_hb_frame = 0
            ts2_debug(string.format(
                "heartbeat: level=%d hover=%d buzz=(%d,%d) buzz_moved=%s hp=%d lives=%d coins=%d",
                level, hovered, buzz_x, buzz_y, tostring(buzz_moved),
                hp_read(), mainmemory.read_u8(A.BUZZ_LIVES),
                mainmemory.read_u8(A.COIN)))
        end
    end

    TS2_PROF.dbg = os.clock() - t_dbg; ts2_ps("debug log")

    -- ── LEVEL CHANGE ─────────────────────────────────────
    if level~=last_level then
        local t_lc = os.clock()
        on_level_change(level, last_level)
        last_level=level
        TS2_PROF.lc = os.clock() - t_lc; ts2_ps("level change")
    end

    -- Quick loads: before the cutscene machine, so a cutscene that starts on this
    -- frame finds the player's own speed back in place, not 6400%.
    qs_update(level); ts2_ps("quick loads")

    -- Cutscene trap state machine: run EVERY frame regardless of level. It must
    -- keep ticking on the map (16) and boss-defeat screens (35/38/41/44) to track
    -- the 64->0 cutscene-state cycles, the post-cutscene timer, and Zurg's
    -- two-phase sequence. (Only fires when a cutscene trap is queued/active.)
    update_cutscene(level); ts2_ps("cutscene")

    -- Hamm's Shop code patches: EVERY frame, everywhere, never one-shot. A
    -- savestate reverts game RAM but not Lua state, so a restore that only ever
    -- fires once leaves a hole in the game's code and freezes it later with no
    -- error printed. Cheap and idempotent, so it runs outside the level branch.
    shop_assert_patches(); ts2_ps("shop patches")

    -- 3.2.0 (TS2X): Rex Hide 'n Seek, Remembered Shortcuts, the sound traps,
    -- Buzz Quip, Eject Buzz and the music patches. Every frame, everywhere: a
    -- savestate can undo any of it. Under pcall so a fault here never stops
    -- the rest of the randomizer; the first error is logged.
    if TS2X then
        local t_x = os.clock()
        local ok_x, err_x = pcall(TS2X.tick, level, buzz_moved and level>=1 and level<=15 and not CS_PLAYING)
        if ok_x then ok_x, err_x = pcall(TS2X.music_assert) end
        TS2_PROF.x = os.clock() - t_x; ts2_ps("3.2.0 features")
        if not ok_x and not TS2X_ERR then
            TS2X_ERR = true
            print("[TS2] 3.2.0 feature error: " .. tostring(err_x))
            ts2_debug("3.2.0 feature error: " .. tostring(err_x))
        end
    end

    -- 3.4.0 Souls: hide what's missing, keep its fights from starting. Every
    -- frame, everywhere (a savestate can undo it), under pcall like TS2X.
    if TS2S then
        local ok_s, err_s = pcall(TS2S.tick, level)
        ts2_ps("souls")
        if not ok_s and not TS2S_ERR then
            TS2S_ERR = true
            print("[TS2] souls error: " .. tostring(err_s))
            ts2_debug("souls error: " .. tostring(err_s))
        end
    end

    -- 4.0.0 (TS2Q): the PC version's QOL -- Level Select cards, the pause
    -- menu's RANDOMIZER HINTS, Quick Loads' exits, the laser gate. Every frame,
    -- everywhere (paused too), under pcall like TS2X.
    if TS2Q then
        local ok_q, err_q = pcall(TS2Q.tick, level)
        ts2_ps("qol")
        if not ok_q and not TS2Q_ERR then
            TS2Q_ERR = true
            print("[TS2] qol error: " .. tostring(err_q))
            ts2_debug("qol error: " .. tostring(err_q))
        end
    end

    -- 4.0.2 (TS2R): Airport Infiltration's rooms. Every frame, everywhere (it
    -- puts the game's code back outside Airport), under pcall like TS2X.
    if TS2R then
        local ok_r, err_r = pcall(TS2R.tick, level)
        ts2_ps("airport rooms")
        if not ok_r and not TS2R_ERR then
            TS2R_ERR = true
            print("[TS2] airport rooms error: " .. tostring(err_r))
            ts2_debug("airport rooms error: " .. tostring(err_r))
        end
    end

    -- Re-arm the map autosave whenever we are NOT on the map. This guarantees
    -- the save fires on every map entry, not just the first: relying on
    -- on_level_change to reset the flag missed cases where the transition into
    -- the map didn't cleanly register new_level==16 (the path is level -> 0 ->
    -- 16, and intermediate bounces could leave map_saved stuck true).
    if level~=MAP_LEVEL_ID then map_saved=false; map_was_on=false end

    update_item_feed(); ts2_ps("item feed")

    -- Menu branding. Self-gating: only writes when the vanilla string is
    -- actually present, so it costs one block read per frame and nothing else.
    update_title_text(); ts2_ps("title text")

    -- Rex: write the rex bytes authoritatively EVERY frame, regardless of which
    -- level value we are in. The game corrupts 0x1FE9C4/C5 during the load hitch
    -- on the way back to the map (level bounces through transition values), and
    -- the client reads those bytes every frame — so the rewrite must NOT be gated
    -- to the in-level branch or phantom rex checks fire during the transition.
    if is_rexsanity() then
        -- If the client reconnected (possibly to a different seed), wipe rex state
        -- so old-seed talks aren't re-asserted. The new seed's confirmed bits come
        -- back in via the seed addresses below; genuine new talks re-arm normally.
        local gen = mainmemory.read_u8(SHARED_CONN_GEN)
        local just_reconnected = false
        if conn_gen_seen == nil then
            conn_gen_seen = gen
        elseif gen ~= conn_gen_seen then
            conn_gen_seen = gen
            rex_lua_mask.lo = 0; rex_lua_mask.hi = 0
            for k,_ in pairs(rex_state) do rex_state[k]=0 end
            mainmemory.write_u8(SHARED_REX_LOW, 0)
            mainmemory.write_u8(SHARED_REX_HIGH, 0)
            just_reconnected = true
        end
        -- Skip the seed-OR on the reconnect frame: the seed bytes may still hold the
        -- old seed's value until the client's per-tick restore overwrites them next
        -- frame. Re-ORing them now would immediately re-poison the cleared mask.
        if not just_reconnected then
            rex_lua_mask.lo = rex_lua_mask.lo | mainmemory.read_u8(0x1FE97B)
            rex_lua_mask.hi = rex_lua_mask.hi | mainmemory.read_u8(0x1FE97C)
            mainmemory.write_u8(SHARED_REX_LOW, rex_lua_mask.lo)
            mainmemory.write_u8(SHARED_REX_HIGH, rex_lua_mask.hi)
        end
    end

    -- ── LEVEL READY GATE ─────────────────────────────────
    -- A.LEVEL_READY (0x0A1044) is a LOAD-PROGRESS counter (0..255, wraps). On a
    -- map->level entry it climbs exactly +6 from its value at the transition, then
    -- FREEZES at that value while the game waits for the player to press X; it does
    -- not move again until the next load. It is NOT a ready-state, so the old
    -- ">= 21" comparison was meaningless and broke whenever the counter happened to
    -- sit low after a wrap (the "checks won't send until reload" bug).
    --
    -- Arm collectible detection when the player is genuinely in control (so memory
    -- is real and we don't fire phantom checks):
    --   PRIMARY  : on a map->level entry, once the counter has reached snap+6 (load
    --              finished) AND Buzz has actually moved (player pressed X to start).
    --   FALLBACK : Buzz moves for a sustained window — covers entries that did NOT
    --              come from the map (death respawns, level->level), where there is
    --              no snapshot. NOT gated on the counter.
    --   TIMEOUT  : a wall-clock safety — if we have been in a valid level long
    --              enough, arm regardless, so detection can never get permanently
    --              stuck again.
    if not buzz_moved then
        local lr = mainmemory.read_u8(A.LEVEL_READY)
        local snap = buzz_spawn.lr_snapshot
        local load_done = true
        if snap ~= nil then
            -- Wrap-aware: loading finished once the counter climbed >= 6 from snap.
            load_done = ((lr - snap) % 256) >= 6
        end

        -- Track Buzz movement (used by both PRIMARY and FALLBACK).
        local bx = mainmemory.read_u8(A.BUZZ_X)
        local by = mainmemory.read_u8(A.BUZZ_Y)
        local moved_this_frame = false
        if buzz_spawn.move_x == nil then
            buzz_spawn.move_x, buzz_spawn.move_y = bx, by
        elseif bx ~= buzz_spawn.move_x or by ~= buzz_spawn.move_y then
            moved_this_frame = true
            buzz_spawn.move_frames = buzz_spawn.move_frames + 1
            buzz_spawn.move_x, buzz_spawn.move_y = bx, by
        end

        -- PRIMARY: map->level load finished and the player has started moving.
        if load_done and moved_this_frame then
            buzz_moved = true
        end

        -- FALLBACK (non-map entries): sustained movement, independent of the counter.
        if buzz_spawn.move_frames >= 30 then  -- ~0.5s of real movement
            buzz_moved = true
        end

        -- TIMEOUT safety: count frames since entry (wall clock, not the counter).
        -- 3.2.0: and only once Buzz has moved at least once and the game isn't
        -- in its load/exit state (0x0A136E, 1 while a level loads). A Tarmac
        -- Trouble load that took 25 s (quick load gave up) armed it mid-load,
        -- the luggage read as 0 = "picked up", and all of it was sent.
        buzz_spawn.lr_frames = buzz_spawn.lr_frames + 1
        if buzz_spawn.lr_frames >= 600 and buzz_spawn.move_frames >= 1
           and mainmemory.read_u8(0x0A136E) == 0 then  -- ~10s
            buzz_moved = true
        end
    end

    -- Tell the client the level is live (3.0.0): the level id once the load is
    -- over and Buzz is in play, 0 otherwise. The client's own settle guard is
    -- ~7.5 s of wall time from the level change; this lets it start watching
    -- enemies the moment play starts, so one killed in the first seconds (the
    -- two robots in Andy's Room) is seen alive first and its check can send.
    mainmemory.write_u8(LEVEL_LIVE_ADDR, (buzz_moved and level>=1 and level<=15) and level or 0)

    -- ══════════════════════════════════════════════════════
    -- MAP SCREEN
    -- ══════════════════════════════════════════════════════
    ts2_ps("level gate / rex bytes")
    if level==MAP_LEVEL_ID then
        update_map(input, hovered); ts2_ps("map")
        return

    -- ══════════════════════════════════════════════════════
    -- IN A LEVEL (1-15)
    -- ══════════════════════════════════════════════════════
    elseif level>=1 and level<=15 then

        -- ── LEVEL LOCK FAILSAFE ──────────────────────────
        -- The map is supposed to refuse a locked level, and it does -- but the
        -- refusal can be raced by hammering the cursor, and a player who gets
        -- through is somewhere the seed's logic never accounted for. So the
        -- level itself checks, and ends if the answer is no.
        --
        -- 0x0A136E is the level RESULT byte, and 5 is the game's OWN value for
        -- "the player wants to leave" -- the same one the Never Game Over rescue
        -- borrows. Using the game's own exit means every level behaves the way
        -- quitting normally does, including the Final Showdown.
        --
        -- 1 was tried first and is wrong: it ends the level, but in the Final
        -- Showdown it rolls the CREDITS, which looks for all the world like the
        -- seed just ended. 4 avoided that by booting to the title screen, at the
        -- cost of one level exiting somewhere different from every other. 5 needs
        -- no special case at all.
        --
        -- Three guards, and every one of them matters:
        --   SETTINGS_SEEN  -- before the client has written anything the unlock
        --                     bitmask is all zeroes, which reads as "you own
        --                     nothing" and would eject the player from every
        --                     level in the game.
        --   buzz_moved     -- the same gate collectible detection arms on. Firing
        --                     during the load, the intro pan, or while the player
        --                     is still holding X to start looks like a crash.
        --   eject_done     -- once per visit. The result byte is not instant, so
        --                     rewriting it every frame while the level winds down
        --                     would fight the game's own exit.
        if SETTINGS_SEEN and buzz_moved then
            if eject_level ~= level then
                eject_level, eject_done = level, false
            end
            local hover = LEVEL_TO_HOVER[level]
            if hover and not eject_done and not is_level_unlocked(hover) then
                eject_done = true
                mainmemory.write_u8(0x0A136E, 5)
                -- Tell the client, so it can say so where the player is actually
                -- looking. Same shape as the shop's deny channel.
                eject_seq = (eject_seq + 1) & 0xFF
                if eject_seq == 0 then eject_seq = 1 end
                mainmemory.write_u8(EJECT_LVL, level)
                mainmemory.write_u8(EJECT_SEQ, eject_seq)
                ts2_debug(string.format("level lock: ejected from level %d (hover %d)", level, hover))
            end
        end

        -- Authoritatively re-assert the sanity shared masks EVERY frame from our
        -- own (clean) masks. The game corrupts these shared addresses during the
        -- load window, and the client reads them every frame — so without a
        -- constant rewrite a phantom life/battery/laser check fires on load,
        -- before the detection gate (buzz_moved) has even armed.
        if SHARED_BATTERY[level] and is_batterysanity() then
            mainmemory.write_u8(SHARED_BATTERY[level], battery_masks[level] or 0)
        end
        if SHARED_LIFE[level] and is_lifesanity() then
            mainmemory.write_u8(SHARED_LIFE[level], life_masks[level] or 0)
        end
        if SHARED_LASER_SANITY[level] and is_lasersanity() then
            mainmemory.write_u8(SHARED_LASER_SANITY[level], laser_masks[level] or 0)
        end
        if SHARED_TOY_COLLECTED[level] and TOYS[level] then
            mainmemory.write_u8(SHARED_TOY_COLLECTED[level], toy_collected_masks[level] or 0)
        end

        -- Handle map entry init
        if not on_map then
            map_entry_timer=MAP_ENTRY_FRAMES
            msg_playing=false; we_triggered_msg=false
            last_unlocks_low=-1; last_unlocks_high=-1
        end

        -- QOL: Disable fall animation
        if is_no_fall_anim() then mainmemory.write_u8(A.FALL_ANIM,0) end

        -- QOL: Disc Launcher pickups fill pockets. Only on the gadget/disc levels
        -- (Construction Yard=4, Alleys=5, Al's Toy Barn=7). When the disc count
        -- goes UP (a pickup), write it to 30 once and let the game cap it to the
        -- player's real maximum; we only act on an increase so we don't refill
        -- after the player spends discs.
        if is_disc_fill() and (level==4 or level==5 or level==7) then
            local disc=mainmemory.read_u8(A.DISC)
            if buzz_spawn.disc and disc>buzz_spawn.disc then
                mainmemory.write_u8(A.DISC,30)
            end
            buzz_spawn.disc=disc
        end

        -- Token collection detection. During the load-settle window keep the
        -- token byte forced to 0 (the game may write its own value as the level
        -- loads), then only start detecting genuine collections once settled.
        local hover_id=LEVEL_TO_HOVER[level]
        if hover_id and not BOSS_HOVER_IDS[hover_id] then
            if sanity_load_timer < SANITY_LOAD_WAIT then
                local ta=TOKEN_ADDR[hover_id]
                if ta then mainmemory.write_u8(ta,0) end
            elseif not CS_PLAYING then
                check_token_collection(level,hover_id)
            end
        end

        ts2_ps("level checks")
        -- ── SUBSYSTEMS ────────────────────────────────────
        update_moves(); ts2_ps("moves")
        update_traps(level); ts2_ps("traps")
        hp_repair(level)
        update_boss(level); ts2_ps("boss")
        -- Collectible DETECTION subsystems are skipped while a cutscene is actively
        -- playing: the forced cutscene corrupts collectible/token RAM, which would
        -- otherwise fire phantom checks. (Moves/traps/boss still run so the cutscene
        -- and traps behave correctly.)
        if not CS_PLAYING then
            update_potato(level); ts2_ps("potato")
            update_sanity(level); ts2_ps("sanity")
            update_auto_coins(level); ts2_ps("auto coins")
            update_coins(level); ts2_ps("coins")
            update_rex(level); ts2_ps("rex")
            update_hints(level); ts2_ps("hints")
            update_coin_wallet(level); ts2_ps("coin wallet")
            update_hamm_shop(level); ts2_ps("hamm shop")
        end
        update_music(); ts2_ps("music")

    end -- end level 1-15
end

-- ============================================================
-- START
-- ============================================================
print("[TS2] Archipelago combined script loaded!  (connector v"..TS2_VERSION..
      (TS2_BUILD and (", " .. TS2_BUILD) or "") .. ")")
if not TS2_LOGIC_LAB then print("[TS2] Waiting for Python client to write settings...") end
-- ── HEALTH BEACON ───────────────────────────────────────────────────────────
-- Correcting an assumption the old comment here made: BizHawk does NOT stop the
-- script when a callback throws. NamedLuaFunction.Call wraps every event handler
-- in LuaSandbox.Sandbox, which catches the exception, prints it to the LUA
-- CONSOLE, and returns -- the handler simply runs again next frame. So a bug in
-- Part 1 does not look like a crash at all: the game plays on, the AP client
-- stays connected and happy, and the randomizer just quietly stops sending
-- checks, with the only record in a window players never open. Worse, an error
-- inside on_level_change means `last_level=level` never runs, so the same call
-- re-throws every frame forever and Part 1 stays dead until ts2.lua is reloaded.
--
-- So stop relying on the Lua Console. Beat a counter every frame and let the
-- CLIENT report a stall, in the AP client log -- the one artefact players
-- reliably send us.
--   TS2_HEALTH_ADDR  rolling counter; frozen => this handler is not running
--   TS2_ERR_ADDR     0 = fine, 1 = Part 1 has thrown at least once
-- Both are read by ts2_client.py. A savestate reverts them, so the client tests
-- for CHANGE, not increase.
--
-- 2.2.0 MOVED THIS BLOCK. It used to live at 0x1FFC00-0x1FFC04, described as
-- "verified clear of every other shared use". It is not clear -- it is live game
-- memory, and writing it is what caused the random Level Select hang.
-- Evidence, from the 14 RAM dumps in the Toy Story 2 folder:
--   * 0x1FFC00-0x1FFC0F is NON-ZERO in 14/14 dumps.
--   * 0x1FFC00 holds a POINTER. 0x1FFC01 is the only byte of it the beacon did
--     not overwrite, and in all five Level Select dumps it equals byte 1 of the
--     live pointer at 0x1FFC0C (0x800FF3E0 / 0x800FF440 / 0x800FF480 /
--     0x800FEF0C / 0x800FF52C -> 0x1FFC01 = F3 / F4 / F4 / EF / F5). 5 of 5.
--   * The two dumps taken with an older ts2.lua (no version publish) show that
--     range holding completely different game data again, so it is general
--     purpose memory the game hands out, not spare RAM.
-- The 2.1.3 beat alone only corrupted byte 0, so the pointer still landed inside
-- the same buffer and usually survived. 2.2.0 added the 3-byte version publish at
-- 0x1FFC02, which overwrites bytes 2-3 -- the whole top half of the pointer.
-- 0x800FF3E0 becomes 0x0202F3D7, which is not a mapped address; the moment the
-- game follows it the emulated CPU wanders off and loops forever while EmuHawk
-- itself stays responsive and no Lua error is ever printed. That is the reported
-- "random freeze on the Level Select", and it is why an older ts2.lua does not
-- have it: 2.1.2 never writes there at all.
--
-- Confirmed fixed in play: with the beacon moved, the Level Select stops hanging.
-- The beacon is at 0x1FE8A0-0x1FE8A9, inside the connector's shared block at
-- 0x1FE8A0-0x1FEB16. The block was at 0x1FF8A0-0x1FFB16 until 2.2.0 and moved
-- DOWN BY 0x1000 -- one hex digit, so every relative offset and table stride
-- still holds exactly.
--
-- It moved because the old block was not ours: shared_probe.lua, run with this
-- script UNLOADED, caught the game writing bytes the connector claimed in every
-- level -- including SHARED_LIFE[14] at 0x1FF9E0, byte 0 of a pointer
-- (0x800BB800) the game keeps in Tarmac Trouble, which this script re-asserted
-- every frame with lifesanity on. That was the in-level freeze.
--
-- The first attempt at this move went to 0x1FF0A0 and broke the game: nothing
-- ever writes that range, so the probe called it free -- but it holds the
-- PlayStation disc header the BIOS loads at boot, 0x20 padding. Reading 0x20
-- instead of 0 fired the cutscene trap and sent phantom checks. A home must be
-- never-written AND zero in every dump. Static is not free.
--
-- 0x1FE8A0-0x1FEB16 passes both tests for all 324 bytes, over 12 levels and 16
-- dumps, inside a 3,456-byte free run: 2,208 bytes of margin below, 617 above.
--
-- 3.0.0 extends it again, to 0x1FEC7F, for the Potato Head reward buffer
-- (0x1FEC40-0x1FEC65) -- 64 more bytes, still inside that same free run.
--
-- 2.3.0 EXTENDED the block to 0x1FE8A0-0x1FEC3F (+297 bytes) to hold Hamm's
-- Shop item-name buffer: six names at 36 characters each, 216 contiguous bytes,
-- which could not fit in the gaps left inside the old range. The extension lies
-- wholly inside the 617 bytes of margin the probe found above the old top
-- (0x1FEB17-0x1FED7F), so it is covered by the same free run -- but it has NOT
-- been through a probe run of its own, and the rule above is explicit that a
-- region is only safe once it has been. Re-run shared_probe.lua (v3) over
-- 0x1FEB17-0x1FEC3F before release. The symptom if this is wrong is silent and
-- awful: traps firing on their own, settings reading as nonsense, phantom
-- checks sending.
--
-- (Capping the shop at six rather than ten shrank this from 425 bytes to 297.
-- If the ceiling ever goes back up, the buffer grows by 36 bytes per slot and
-- the probe range has to grow with it.)
--
-- The block now opens with a 4-byte MAGIC. Without it the client cannot tell
-- "this ts2.lua published version 0.0.0" from "this ts2.lua published nothing and
-- I am reading the game's memory" -- which is exactly why an old ts2.lua produced
-- no version-mismatch warning: the bytes it read were live game data, not zeros.
TS2_BEACON_ADDR  = 0x1FE8A0      -- 'T','S','2',0xA5
TS2_BEACON_MAGIC = 0xA5325354    -- little-endian: 54 53 32 A5
TS2_HEALTH_ADDR  = 0x1FE8A4
TS2_ERR_ADDR     = 0x1FE8A5
-- Connector version, published as three bytes so ts2_client.py can prove the
-- .apworld and ts2.lua are actually the same release. Players mixing an old
-- ts2.lua with a new apworld (or the reverse) is a recurring support problem
-- and produces symptoms that look like anything except a version mismatch.
TS2_VER_ADDR     = 0x1FE8A6      -- major, minor, patch
-- Tripwire for the mistake that produced this comment. If the shared block ever
-- gets sited on somebody else's data again, the symptom is silent and awful:
-- traps fire on their own, settings read as nonsense, phantom checks send. The
-- disc-header padding that caused it is long runs of 0x20 (space) or 0x30 ('0'),
-- so look for exactly that, once, at load. Read-only, and it cannot false-fire
-- on real connector data -- the client never writes long runs of 0x20/0x30.
function ts2_check_shared_block()
    local lo, hi = 0x1FE8A0, 0x1FEC7F
    local ok, buf = pcall(function()
        return (mainmemory.read_bytes_as_array or mainmemory.readbyterange)(lo, hi - lo + 1)
    end)
    if not ok or type(buf) ~= "table" then return end
    local pad, run, worst = 0, 0, 0
    for _, v in pairs(buf) do
        if v == 0x20 or v == 0x30 then
            run = run + 1; if run > worst then worst = run end
            pad = pad + 1
        else run = 0 end
    end
    if worst >= 16 then
        print("\n[TS2] *** WARNING: the connector's shared block at " ..
              string.format("0x%06X-0x%06X", lo, hi) ..
              " holds " .. pad .. " bytes of 0x20/0x30 padding (longest run " ..
              worst .. ").")
        print("[TS2] That is somebody else's data -- almost certainly the disc header.")
        print("[TS2] Do NOT play on this build; report it. Traps and checks will misfire.\n")
    end
end
-- 4.0.0: TS2_HOLD. The client's ts2_autostart.lua loads this script on the
-- first frame of the boot with TS2_HOLD = true, so the connector below is
-- listening (and the client connected) long before the main menu. While it's
-- set, nothing of the game side runs, nothing is written to the game's RAM, and
-- the connector shows the client only zeros and ignores its writes, so the
-- client can't start before the game is ready. The autostart clears it on the
-- main menu, and everything starts from there exactly as if the script had
-- been loaded then.
if not TS2_HOLD then ts2_check_shared_block(); ts2_shared_checked = true end

ts2_health_beat = 0
ts2_err_seen    = false
ts2_err_count   = 0

event.onframestart(function()
    if TS2_HOLD then return end
    if not ts2_shared_checked then ts2_shared_checked = true; ts2_check_shared_block() end
    pcall(ts2_watch_frame)
    local prof = not TS2_OFF.profiler
    local tw = os.clock()
    local t0 = prof and tw or 0
    if prof then
        TS2_PROF.x, TS2_PROF.dbg, TS2_PROF.lc = 0, 0, 0
        for k in pairs(TS2_PROF.s) do TS2_PROF.s[k] = nil end
        TS2_PROF.mark, TS2_PROF.mem0 = t0, collectgarbage("count")
    end
    local ok, err = pcall(ts2_main)
    TS2_WATCH.script = os.clock() - tw
    if prof then
        ts2_ps("end of frame")
        if TS2_DEBUG and ts2_dbg_state == "on" then pcall(ts2_prof_frame, "script", os.clock() - t0) end
    end
    if not ok then
        ts2_err_count = ts2_err_count + 1
        if not ts2_err_seen then          -- report once, not 60x/second
            ts2_err_seen = true
            pcall(mainmemory.write_u8, TS2_ERR_ADDR, 1)
            print("\n[TS2] *** SCRIPT ERROR -- tracking has STOPPED. ***")
            print("[TS2] " .. tostring(err))
            print("[TS2] Send that line to imklubb, then reload ts2.lua.\n")
            if TS2_DEBUG and ts2_dbg_state ~= "off" then
                ts2_debug("FATAL Lua error in main loop: " .. tostring(err))
            else
                -- Recorded even with debug OFF: this runs at most once per
                -- session and it is the single most useful line in a bug report.
                local h = io.open(ts2_dbg_path(TS2_DEBUG_FILE), "a")
                if h then
                    h:write(string.format(
                        "\n==== ts2 SCRIPT ERROR (connector %s) ====\n%s\n",
                        tostring(TS2_VERSION), tostring(err)))
                    h:close()
                end
            end
        end
    end
    -- Beat last, and beat even after a failure: a FROZEN counter then means "this
    -- handler is not running at all", which TS2_ERR_ADDR tells apart from
    -- "running but erroring".
    if emu.getsystemid() ~= "NULL" then
        ts2_health_beat = (ts2_health_beat + 1) % 256
        pcall(mainmemory.write_u8, TS2_HEALTH_ADDR, ts2_health_beat)
        -- Re-assert the error byte: it lives in emulated RAM, so a savestate load
        -- reverts it to 0, and the console banner above only ever prints once --
        -- without this the client would lose the signal and go quiet again.
        if ts2_err_seen then pcall(mainmemory.write_u8, TS2_ERR_ADDR, 1) end
        -- Re-asserted every frame: a savestate reverts emulated RAM.
        local _vmaj, _vmin, _vpat = tostring(TS2_VERSION):match("(%d+)%.(%d+)%.(%d+)")
        if _vmaj then
            pcall(mainmemory.write_u8, TS2_VER_ADDR,     tonumber(_vmaj) % 256)
            pcall(mainmemory.write_u8, TS2_VER_ADDR + 1, tonumber(_vmin) % 256)
            pcall(mainmemory.write_u8, TS2_VER_ADDR + 2, tonumber(_vpat) % 256)
        end
        -- Magic LAST, so a block the client catches mid-write can never carry a
        -- valid magic in front of a stale version.
        pcall(mainmemory.write_u32_le, TS2_BEACON_ADDR, TS2_BEACON_MAGIC)
    end
end, "ts2")

-- Savestate loads revert game RAM but NOT this script's own variables, so the
-- volatile detection flags can end up describing a fight that the reverted RAM no
-- longer reflects. The most visible symptom was the Toy Barn Encounter re-sending
-- its defeat after loading a savestate back to the level select: toybarn_real_hit
-- (and the other boss flags) survived the load, so a transient hp==0 re-set the
-- bit. Re-sync everything the moment a state is loaded, so detection re-derives
-- from the restored RAM exactly as if the script had just attached.
if event and event.onloadstate then
    event.onloadstate(function()
        ts2_level_visit = (ts2_level_visit or 0) + 1   -- toys must be seen again (3.2.0)
        -- A savestate can land mid-load or mid-level: never leave it fast.
        qs_restore("savestate"); qs.last = mainmemory.read_u8(A.LEVEL)
        -- Fix (runs regardless of debug): a savestate is a photograph of RAM and
        -- can carry a stale boss-defeat bit -- set before the current code, or by
        -- an earlier false trigger. Loading re-introduces it and the client would
        -- send the reward off the RAM bit. Clear the shared boss byte on load; the
        -- client re-writes cur|server_boss_mask every frame, so a defeat the SERVER
        -- knows about is restored within a frame, while a bit that only lived in
        -- the savestate stays gone. Also resync the volatile Lua detection flags,
        -- which a savestate does NOT revert (they gate boss/defeat detection and a
        -- stale value would let it run on the freshly-reverted RAM).
        mainmemory.write_u8(SHARED_BOSS_DEFEATS, 0)
        reset_boss_detection()
        -- FREEZE FIX: re-arm the one-shot move restores.
        -- Several sites patch live MIPS instructions (0x04AFF4 pole vault,
        -- 0x049A04 double jump, plus the A.SPIN/PUSH/ROPE writes; visor and pole
        -- are asserted every frame now and no longer rely on these flags).
        -- Their "locked" form is a NOP; the real opcode is written back
        -- ONCE, gated by these flags. A savestate reverts game RAM but NOT Lua
        -- variables -- so loading a state taken while a move was still locked
        -- puts the NOP back while the flag still says "already restored", and the
        -- real opcode is never written again. The game then runs for the rest of
        -- the session with a hole in its code: 0x04AFF4 is `lw $v0, 8($s2)` and
        -- 0x04CD00 is `and $v1, $a0, $v1`, so the register keeps a stale value,
        -- and if the game uses it as a pointer or loop counter the emulated CPU
        -- hangs -- the game freezes solid while EmuHawk itself stays responsive
        -- and no Lua error is ever printed. That is the reported bug.
        -- Clearing the flags re-arms the restore on the very next frame.
        -- (Ledge grab is already immune: it rewrites both branches every frame.)
        spin_restored=false;  pole_restored=false; vault_restored=false
        push_restored=false;  rope_restored=false; visor_restored=false
        dbljump_restored=false
        buzz_moved=false
        if buzz_spawn then
            buzz_spawn.move_x=nil; buzz_spawn.move_y=nil
            buzz_spawn.move_frames=0; buzz_spawn.lr_frames=0
            buzz_spawn.lr_snapshot=nil
        end
        ts2_debug("savestate loaded -> boss byte cleared, detection resynced")
    end, "ts2_loadstate")
end

end
-- === Part 2: Archipelago generic BizHawk connector (bundled, unmodified) ====
-- Source: Archipelago/data/lua/connector_bizhawk_generic.lua  (c) 2023 Zunawe, MIT
do
--[[
Copyright (c) 2023 Zunawe

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

local SCRIPT_VERSION = 1

-- Set to log incoming requests
-- Will cause lag due to large console output
local DEBUG = false

--[[
This script expects to receive JSON and will send JSON back. A message should
be a list of 1 or more requests which will be executed in order. Each request
will have a corresponding response in the same order.

Every individual request and response is a JSON object with at minimum one
field `type`. The value of `type` determines what other fields may exist.

To get the script version, instead of JSON, send "VERSION" to get the script
version directly (e.g. "2").

#### Ex. 1

Request: `[{"type": "PING"}]`

Response: `[{"type": "PONG"}]`

---

#### Ex. 2

Request: `[{"type": "LOCK"}, {"type": "HASH"}]`

Response: `[{"type": "LOCKED"}, {"type": "HASH_RESPONSE", "value": "F7D18982"}]`

---

#### Ex. 3

Request:

```json
[
    {"type": "GUARD", "address": 100, "expected_data": "aGVsbG8=", "domain": "System Bus"},
    {"type": "READ", "address": 500, "size": 4, "domain": "ROM"}
]
```

Response:

```json
[
    {"type": "GUARD_RESPONSE", "address": 100, "value": true},
    {"type": "READ_RESPONSE", "value": "dGVzdA=="}
]
```

---

#### Ex. 4

Request:

```json
[
    {"type": "GUARD", "address": 100, "expected_data": "aGVsbG8=", "domain": "System Bus"},
    {"type": "READ", "address": 500, "size": 4, "domain": "ROM"}
]
```

Response:

```json
[
    {"type": "GUARD_RESPONSE", "address": 100, "value": false},
    {"type": "GUARD_RESPONSE", "address": 100, "value": false}
]
```

---

### Supported Request Types

- `PING`  
    Does nothing; resets timeout.

    Expected Response Type: `PONG`

- `SYSTEM`  
    Returns the system of the currently loaded ROM (N64, GBA, etc...).

    Expected Response Type: `SYSTEM_RESPONSE`

- `PREFERRED_CORES`  
    Returns the user's default cores for systems with multiple cores. If the
    current ROM's system has multiple cores, the one that is currently
    running is very probably the preferred core.

    Expected Response Type: `PREFERRED_CORES_RESPONSE`

- `HASH`  
    Returns the hash of the currently loaded ROM calculated by BizHawk.

    Expected Response Type: `HASH_RESPONSE`

- `MEMORY_SIZE`  
    Returns the size in bytes of the specified memory domain.

    Expected Response Type: `MEMORY_SIZE_RESPONSE`

    Additional Fields:
    - `domain` (`string`): The name of the memory domain to check

- `GUARD`  
    Checks a section of memory against `expected_data`. If the bytes starting
    at `address` do not match `expected_data`, the response will have `value`
    set to `false`, and all subsequent requests will not be executed and
    receive the same `GUARD_RESPONSE`.

    Expected Response Type: `GUARD_RESPONSE`

    Additional Fields:
    - `address` (`int`): The address of the memory to check
    - `expected_data` (string): A base64 string of contiguous data
    - `domain` (`string`): The name of the memory domain the address
    corresponds to

- `LOCK`  
    Halts emulation and blocks on incoming requests until an `UNLOCK` request
    is received or the client times out. All requests processed while locked
    will happen on the same frame.

    Expected Response Type: `LOCKED`

- `UNLOCK`  
    Resumes emulation after the current list of requests is done being
    executed.

    Expected Response Type: `UNLOCKED`

- `READ`  
    Reads an array of bytes at the provided address.

    Expected Response Type: `READ_RESPONSE`

    Additional Fields:
    - `address` (`int`): The address of the memory to read
    - `size` (`int`): The number of bytes to read
    - `domain` (`string`): The name of the memory domain the address
    corresponds to

- `WRITE`  
    Writes an array of bytes to the provided address.

    Expected Response Type: `WRITE_RESPONSE`

    Additional Fields:
    - `address` (`int`): The address of the memory to write to
    - `value` (`string`): A base64 string representing the data to write
    - `domain` (`string`): The name of the memory domain the address
    corresponds to

- `DISPLAY_MESSAGE`  
    Adds a message to the message queue which will be displayed using
    `gui.addmessage` according to the message interval.

    Expected Response Type: `DISPLAY_MESSAGE_RESPONSE`

    Additional Fields:
    - `message` (`string`): The string to display

- `SET_MESSAGE_INTERVAL`  
    Sets the minimum amount of time to wait between displaying messages.
    Potentially useful if you add many messages quickly but want players
    to be able to read each of them.

    Expected Response Type: `SET_MESSAGE_INTERVAL_RESPONSE`

    Additional Fields:
    - `value` (`number`): The number of seconds to set the interval to


### Response Types

- `PONG`  
    Acknowledges `PING`.

- `SYSTEM_RESPONSE`  
    Contains the name of the system for currently running ROM.

    Additional Fields:
    - `value` (`string`): The returned system name

- `PREFERRED_CORES_RESPONSE`  
    Contains the user's preferred cores for systems with multiple supported
    cores. Currently includes NES, SNES, GB, GBC, DGB, SGB, PCE, PCECD, and
    SGX.

    Additional Fields:
    - `value` (`{[string]: [string]}`): A dictionary map from system name to
    core name

- `HASH_RESPONSE`  
    Contains the hash of the currently loaded ROM calculated by BizHawk.

    Additional Fields:
    - `value` (`string`): The returned hash

- `MEMORY_SIZE_RESPONSE`  
    Contains the size in bytes of the specified memory domain.

    Additional Fields:
    - `value` (`number`): The size of the domain in bytes

- `GUARD_RESPONSE`  
    The result of an attempted `GUARD` request.

    Additional Fields:
    - `value` (`boolean`): true if the memory was validated, false if not
    - `address` (`int`): The address of the memory that was invalid (the same
    address provided by the `GUARD`, not the address of the individual invalid
    byte)

- `LOCKED`  
    Acknowledges `LOCK`.

- `UNLOCKED`  
    Acknowledges `UNLOCK`.

- `READ_RESPONSE`  
    Contains the result of a `READ` request.

    Additional Fields:
    - `value` (`string`): A base64 string representing the read data

- `WRITE_RESPONSE`  
    Acknowledges `WRITE`.

- `DISPLAY_MESSAGE_RESPONSE`  
    Acknowledges `DISPLAY_MESSAGE`.

- `SET_MESSAGE_INTERVAL_RESPONSE`  
    Acknowledges `SET_MESSAGE_INTERVAL`.

- `ERROR`  
    Signifies that something has gone wrong while processing a request.

    Additional Fields:
    - `err` (`string`): A description of the problem
]]

local bizhawk_version = client.getversion()
local bizhawk_major, bizhawk_minor, bizhawk_patch = bizhawk_version:match("(%d+)%.(%d+)%.?(%d*)")
bizhawk_major = tonumber(bizhawk_major)
bizhawk_minor = tonumber(bizhawk_minor)
if bizhawk_patch == "" then
    bizhawk_patch = 0
else
    bizhawk_patch = tonumber(bizhawk_patch)
end

local lua_major, lua_minor = _VERSION:match("Lua (%d+)%.(%d+)")
lua_major = tonumber(lua_major)
lua_minor = tonumber(lua_minor)

-- ============================================================
-- INLINED ARCHIPELAGO CONNECTOR HELPER MODULES
-- These normally live in Archipelago/data/lua/. They are inlined here via
-- package.preload so this all-in-one script can be loaded from ANY folder
-- (BizHawk's require() only searches the script's own directory). 'socket' is
-- provided by BizHawk itself and is still required normally below.
-- ============================================================
package.preload["lua_5_3_compat"] = function(...)
function bit.rshift(a, b)
  return a >> b
end
function bit.lshift(a, b)
  return a << b
end
function bit.bor(a, b)
  return a | b
end
function bit.band(a, b)
  return a & b
end
end
package.preload["base64"] = function(...)
-- This file originates from this repository: https://github.com/iskolbin/lbase64
-- It was modified to translate between base64 strings and lists of bytes instead of base64 strings and strings.

local base64 = {}

local extract = _G.bit32 and _G.bit32.extract -- Lua 5.2/Lua 5.3 in compatibility mode
if not extract then
    if _G._VERSION == "Lua 5.4" then
        extract = load[[return function( v, from, width )
            return ( v >> from ) & ((1 << width) - 1)
        end]]()
    elseif _G.bit then -- LuaJIT
        local shl, shr, band = _G.bit.lshift, _G.bit.rshift, _G.bit.band
        extract = function( v, from, width )
            return band( shr( v, from ), shl( 1, width ) - 1 )
        end
    elseif _G._VERSION == "Lua 5.1" then
        extract = function( v, from, width )
            local w = 0
            local flag = 2^from
            for i = 0, width-1 do
                local flag2 = flag + flag
                if v % flag2 >= flag then
                    w = w + 2^i
                end
                flag = flag2
            end
            return w
        end
    end
end


function base64.makeencoder( s62, s63, spad )
    local encoder = {}
    for b64code, char in pairs{[0]='A','B','C','D','E','F','G','H','I','J',
        'K','L','M','N','O','P','Q','R','S','T','U','V','W','X','Y',
        'Z','a','b','c','d','e','f','g','h','i','j','k','l','m','n',
        'o','p','q','r','s','t','u','v','w','x','y','z','0','1','2',
        '3','4','5','6','7','8','9',s62 or '+',s63 or'/',spad or'='} do
        encoder[b64code] = char:byte()
    end
    return encoder
end

function base64.makedecoder( s62, s63, spad )
    local decoder = {}
    for b64code, charcode in pairs( base64.makeencoder( s62, s63, spad )) do
        decoder[charcode] = b64code
    end
    return decoder
end

local DEFAULT_ENCODER = base64.makeencoder()
local DEFAULT_DECODER = base64.makedecoder()

local char, concat = string.char, table.concat

function base64.encode( arr, encoder )
    encoder = encoder or DEFAULT_ENCODER
    local t, k, n = {}, 1, #arr
    local lastn = n % 3
    for i = 1, n-lastn, 3 do
        local a, b, c = arr[i], arr[i + 1], arr[i + 2]
        local v = a*0x10000 + b*0x100 + c
        local s
        s = char(encoder[extract(v,18,6)], encoder[extract(v,12,6)], encoder[extract(v,6,6)], encoder[extract(v,0,6)])
        t[k] = s
        k = k + 1
    end
    if lastn == 2 then
        local a, b = arr[n-1], arr[n]
        local v = a*0x10000 + b*0x100
        t[k] = char(encoder[extract(v,18,6)], encoder[extract(v,12,6)], encoder[extract(v,6,6)], encoder[64])
    elseif lastn == 1 then
        local v = arr[n]*0x10000
        t[k] = char(encoder[extract(v,18,6)], encoder[extract(v,12,6)], encoder[64], encoder[64])
    end
    return concat( t )
end

function base64.decode( b64, decoder )
    decoder = decoder or DEFAULT_DECODER
    local pattern = '[^%w%+%/%=]'
    if decoder then
        local s62, s63
        for charcode, b64code in pairs( decoder ) do
            if b64code == 62 then s62 = charcode
            elseif b64code == 63 then s63 = charcode
            end
        end
        pattern = ('[^%%w%%%s%%%s%%=]'):format( char(s62), char(s63) )
    end
    b64 = b64:gsub( pattern, '' )
    local t, k = {}, 1
    local n = #b64
    local padding = b64:sub(-2) == '==' and 2 or b64:sub(-1) == '=' and 1 or 0
    for i = 1, padding > 0 and n-4 or n, 4 do
        local a, b, c, d = b64:byte( i, i+3 )
        local s
        local v = decoder[a]*0x40000 + decoder[b]*0x1000 + decoder[c]*0x40 + decoder[d]
        table.insert(t,extract(v,16,8))
        table.insert(t,extract(v,8,8))
        table.insert(t,extract(v,0,8))
    end
    if padding == 1 then
        local a, b, c = b64:byte( n-3, n-1 )
        local v = decoder[a]*0x40000 + decoder[b]*0x1000 + decoder[c]*0x40
        table.insert(t,extract(v,16,8))
        table.insert(t,extract(v,8,8))
    elseif padding == 2 then
        local a, b = b64:byte( n-3, n-2 )
        local v = decoder[a]*0x40000 + decoder[b]*0x1000
        table.insert(t,extract(v,16,8))
    end
    return t
end

return base64
end
package.preload["json"] = function(...)
--
-- json.lua
--
-- Copyright (c) 2015 rxi
--
-- This library is free software; you can redistribute it and/or modify it
-- under the terms of the MIT license. See LICENSE for details.
--

local json = { _version = "0.1.0" }

-------------------------------------------------------------------------------
-- Encode
-------------------------------------------------------------------------------

local encode

local escape_char_map = {
  [ "\\" ] = "\\\\",
  [ "\"" ] = "\\\"",
  [ "\b" ] = "\\b",
  [ "\f" ] = "\\f",
  [ "\n" ] = "\\n",
  [ "\r" ] = "\\r",
  [ "\t" ] = "\\t",
}

local escape_char_map_inv = { [ "\\/" ] = "/" }
for k, v in pairs(escape_char_map) do
  escape_char_map_inv[v] = k
end


local function escape_char(c)
  return escape_char_map[c] or string.format("\\u%04x", c:byte())
end


local function encode_nil(val)
  return "null"
end 


local function encode_table(val, stack)
  local res = {}
  stack = stack or {}

  -- Circular reference?
  if stack[val] then error("circular reference") end

  stack[val] = true

  if val[1] ~= nil or next(val) == nil then
    -- Treat as array -- check keys are valid and it is not sparse
    local n = 0
    for k in pairs(val) do
      if type(k) ~= "number" then
        error("invalid table: mixed or invalid key types")
      end
      n = n + 1
    end
    if n ~= #val then
      error("invalid table: sparse array")
    end
    -- Encode
    for i, v in ipairs(val) do
      table.insert(res, encode(v, stack))
    end
    stack[val] = nil
    return "[" .. table.concat(res, ",") .. "]"

  else
    -- Treat as an object
    for k, v in pairs(val) do
      if type(k) ~= "string" then
        error("invalid table: mixed or invalid key types")
      end
      table.insert(res, encode(k, stack) .. ":" .. encode(v, stack))
    end
    stack[val] = nil
    return "{" .. table.concat(res, ",") .. "}"
  end
end


local function encode_string(val)
  return '"' .. val:gsub('[%z\1-\31\\"]', escape_char) .. '"'
end


local function encode_number(val)
  -- Check for NaN, -inf and inf
  if val ~= val or val <= -math.huge or val >= math.huge then
    error("unexpected number value '" .. tostring(val) .. "'")
  end
  return string.format("%.14g", val)
end


local type_func_map = {
  [ "nil"     ] = encode_nil,
  [ "table"   ] = encode_table,
  [ "string"  ] = encode_string,
  [ "number"  ] = encode_number,
  [ "boolean" ] = tostring,
}


encode = function(val, stack)
  local t = type(val)
  local f = type_func_map[t]
  if f then
    return f(val, stack)
  end
  error("unexpected type '" .. t .. "'")
end


function json.encode(val)
  return ( encode(val) )
end


-------------------------------------------------------------------------------
-- Decode
-------------------------------------------------------------------------------

local parse

local function create_set(...) 
  local res = {}
  for i = 1, select("#", ...) do
    res[ select(i, ...) ] = true
  end
  return res
end

local space_chars   = create_set(" ", "\t", "\r", "\n")
local delim_chars   = create_set(" ", "\t", "\r", "\n", "]", "}", ",")
local escape_chars  = create_set("\\", "/", '"', "b", "f", "n", "r", "t", "u")
local literals      = create_set("true", "false", "null")

local literal_map = {
  [ "true"  ] = true,
  [ "false" ] = false,
  [ "null"  ] = nil,
}


local function next_char(str, idx, set, negate)
  for i = idx, #str do
    if set[str:sub(i, i)] ~= negate then
      return i
    end
  end
  return #str + 1
end


local function decode_error(str, idx, msg)
  --local line_count = 1
  --local col_count = 1
  --for i = 1, idx - 1 do
  --  col_count = col_count + 1
  --  if str:sub(i, i) == "\n" then
  --   line_count = line_count + 1
  --    col_count = 1
  --  end
  -- end
  -- emu.message( string.format("%s at line %d col %d", msg, line_count, col_count) )
end


local function codepoint_to_utf8(n)
  -- http://scripts.sil.org/cms/scripts/page.php?site_id=nrsi&id=iws-appendixa
  local f = math.floor
  if n <= 0x7f then
    return string.char(n)
  elseif n <= 0x7ff then
    return string.char(f(n / 64) + 192, n % 64 + 128)
  elseif n <= 0xffff then
    return string.char(f(n / 4096) + 224, f(n % 4096 / 64) + 128, n % 64 + 128)
  elseif n <= 0x10ffff then
    return string.char(f(n / 262144) + 240, f(n % 262144 / 4096) + 128,
                       f(n % 4096 / 64) + 128, n % 64 + 128)
  end
  error( string.format("invalid unicode codepoint '%x'", n) )
end


local function parse_unicode_escape(s)
  local n1 = tonumber( s:sub(3, 6),  16 )
  local n2 = tonumber( s:sub(9, 12), 16 )
  -- Surrogate pair?
  if n2 then
    return codepoint_to_utf8((n1 - 0xd800) * 0x400 + (n2 - 0xdc00) + 0x10000)
  else
    return codepoint_to_utf8(n1)
  end
end


local function parse_string(str, i)
  local has_unicode_escape = false
  local has_surrogate_escape = false
  local has_escape = false
  local last
  for j = i + 1, #str do
    local x = str:byte(j)

    if x < 32 then
      decode_error(str, j, "control character in string")
    end

    if last == 92 then -- "\\" (escape char)
      if x == 117 then -- "u" (unicode escape sequence)
        local hex = str:sub(j + 1, j + 5)
        if not hex:find("%x%x%x%x") then
          decode_error(str, j, "invalid unicode escape in string")
        end
        if hex:find("^[dD][89aAbB]") then
          has_surrogate_escape = true
        else
          has_unicode_escape = true
        end
      else
        local c = string.char(x)
        if not escape_chars[c] then
          decode_error(str, j, "invalid escape char '" .. c .. "' in string")
        end
        has_escape = true
      end
      last = nil

    elseif x == 34 then -- '"' (end of string)
      local s = str:sub(i + 1, j - 1)
      if has_surrogate_escape then 
        s = s:gsub("\\u[dD][89aAbB]..\\u....", parse_unicode_escape)
      end
      if has_unicode_escape then 
        s = s:gsub("\\u....", parse_unicode_escape)
      end
      if has_escape then
        s = s:gsub("\\.", escape_char_map_inv)
      end
      return s, j + 1
    
    else
      last = x
    end
  end
  decode_error(str, i, "expected closing quote for string")
end


local function parse_number(str, i)
  local x = next_char(str, i, delim_chars)
  local s = str:sub(i, x - 1)
  local n = tonumber(s)
  if not n then
    decode_error(str, i, "invalid number '" .. s .. "'")
  end
  return n, x
end


local function parse_literal(str, i)
  local x = next_char(str, i, delim_chars)
  local word = str:sub(i, x - 1)
  if not literals[word] then
    decode_error(str, i, "invalid literal '" .. word .. "'")
  end
  return literal_map[word], x
end


local function parse_array(str, i)
  local res = {}
  local n = 1
  i = i + 1
  while 1 do
    local x
    i = next_char(str, i, space_chars, true)
    -- Empty / end of array?
    if str:sub(i, i) == "]" then 
      i = i + 1
      break
    end
    -- Read token
    x, i = parse(str, i)
    res[n] = x
    n = n + 1
    -- Next token 
    i = next_char(str, i, space_chars, true)
    local chr = str:sub(i, i)
    i = i + 1
    if chr == "]" then break end
    if chr ~= "," then decode_error(str, i, "expected ']' or ','") end
  end
  return res, i
end


local function parse_object(str, i)
  local res = {}
  i = i + 1
  while 1 do
    local key, val
    i = next_char(str, i, space_chars, true)
    -- Empty / end of object?
    if str:sub(i, i) == "}" then 
      i = i + 1
      break
    end
    -- Read key
    if str:sub(i, i) ~= '"' then
      decode_error(str, i, "expected string for key")
    end
    key, i = parse(str, i)
    -- Read ':' delimiter
    i = next_char(str, i, space_chars, true)
    if str:sub(i, i) ~= ":" then
      decode_error(str, i, "expected ':' after key")
    end
    i = next_char(str, i + 1, space_chars, true)
    -- Read value
    val, i = parse(str, i)
    -- Set
    res[key] = val
    -- Next token
    i = next_char(str, i, space_chars, true)
    local chr = str:sub(i, i)
    i = i + 1
    if chr == "}" then break end
    if chr ~= "," then decode_error(str, i, "expected '}' or ','") end
  end
  return res, i
end


local char_func_map = {
  [ '"' ] = parse_string,
  [ "0" ] = parse_number,
  [ "1" ] = parse_number,
  [ "2" ] = parse_number,
  [ "3" ] = parse_number,
  [ "4" ] = parse_number,
  [ "5" ] = parse_number,
  [ "6" ] = parse_number,
  [ "7" ] = parse_number,
  [ "8" ] = parse_number,
  [ "9" ] = parse_number,
  [ "-" ] = parse_number,
  [ "t" ] = parse_literal,
  [ "f" ] = parse_literal,
  [ "n" ] = parse_literal,
  [ "[" ] = parse_array,
  [ "{" ] = parse_object,
}


parse = function(str, idx)
  local chr = str:sub(idx, idx)
  local f = char_func_map[chr]
  if f then
    return f(str, idx)
  end
  decode_error(str, idx, "unexpected character '" .. chr .. "'")
end


function json.decode(str)
  if type(str) ~= "string" then
    error("expected argument of type string, got " .. type(str))
  end
  return ( parse(str, next_char(str, 1, space_chars, true)) )
end


return json
end
-- ============================================================

if lua_major > 5 or (lua_major == 5 and lua_minor >= 3) then
    require("lua_5_3_compat")
end

local base64 = require("base64")
local socket = require("socket")
local json = require("json")

local SOCKET_PORT_FIRST = 43055
local SOCKET_PORT_RANGE_SIZE = 5
local SOCKET_PORT_LAST = SOCKET_PORT_FIRST + SOCKET_PORT_RANGE_SIZE

local STATE_NOT_CONNECTED = 0
local STATE_CONNECTED = 1

local server = nil
local client_socket = nil

local current_state = STATE_NOT_CONNECTED

local timeout_timer = 0
local message_timer = 0
local message_interval = 0
local prev_time = 0
local current_time = 0

local locked = false

local rom_hash = nil

function queue_push (self, value)
    self[self.right] = value
    self.right = self.right + 1
end

function queue_is_empty (self)
    return self.right == self.left
end

function queue_shift (self)
    value = self[self.left]
    self[self.left] = nil
    self.left = self.left + 1
    return value
end

function new_queue ()
    local queue = {left = 1, right = 1}
    return setmetatable(queue, {__index = {is_empty = queue_is_empty, push = queue_push, shift = queue_shift}})
end

local message_queue = new_queue()

function lock ()
    locked = true
    client_socket:settimeout(2)
end

function unlock ()
    locked = false
    client_socket:settimeout(0)
end

request_handlers = {
    ["PING"] = function (req)
        local res = {}

        res["type"] = "PONG"

        return res
    end,

    ["SYSTEM"] = function (req)
        local res = {}

        res["type"] = "SYSTEM_RESPONSE"
        res["value"] = emu.getsystemid()

        return res
    end,

    ["PREFERRED_CORES"] = function (req)
        local res = {}
        local preferred_cores = client.getconfig().PreferredCores
        local systems_enumerator = preferred_cores.Keys:GetEnumerator()

        res["type"] = "PREFERRED_CORES_RESPONSE"
        res["value"] = {}

        while systems_enumerator:MoveNext() do
            res["value"][systems_enumerator.Current] = preferred_cores[systems_enumerator.Current]
        end

        return res
    end,

    ["HASH"] = function (req)
        local res = {}

        res["type"] = "HASH_RESPONSE"
        res["value"] = rom_hash

        return res
    end,

    ["MEMORY_SIZE"] = function (req)
        local res = {}

        res["type"] = "MEMORY_SIZE_RESPONSE"
        res["value"] = memory.getmemorydomainsize(req["domain"])

        return res
    end,

    ["GUARD"] = function (req)
        local res = {}
        local expected_data = base64.decode(req["expected_data"])
        local actual_data = memory.read_bytes_as_array(req["address"], #expected_data, req["domain"])
        if TS2_HOLD then actual_data = {} end    -- held: never matches

        local data_is_validated = not TS2_HOLD
        for i, byte in ipairs(actual_data) do
            if byte ~= expected_data[i] then
                data_is_validated = false
                break
            end
        end

        res["type"] = "GUARD_RESPONSE"
        res["value"] = data_is_validated
        res["address"] = req["address"]

        return res
    end,

    ["LOCK"] = function (req)
        local res = {}

        res["type"] = "LOCKED"
        lock()

        return res
    end,

    ["UNLOCK"] = function (req)
        local res = {}

        res["type"] = "UNLOCKED"
        unlock()

        return res
    end,

    ["READ"] = function (req)
        local res = {}

        res["type"] = "READ_RESPONSE"
        if TS2_HOLD then
            local zeros = {}                     -- held: the client sees nothing yet
            for i = 1, req["size"] do zeros[i] = 0 end
            res["value"] = base64.encode(zeros)
        else
            res["value"] = base64.encode(memory.read_bytes_as_array(req["address"], req["size"], req["domain"]))
        end

        return res
    end,

    ["WRITE"] = function (req)
        local res = {}

        res["type"] = "WRITE_RESPONSE"
        if not TS2_HOLD then                     -- held: the game's RAM is left alone
            memory.write_bytes_as_array(req["address"], base64.decode(req["value"]), req["domain"])
        end

        return res
    end,

    ["DISPLAY_MESSAGE"] = function (req)
        local res = {}

        res["type"] = "DISPLAY_MESSAGE_RESPONSE"
        message_queue:push(req["message"])

        return res
    end,

    ["SET_MESSAGE_INTERVAL"] = function (req)
        local res = {}

        res["type"] = "SET_MESSAGE_INTERVAL_RESPONSE"
        message_interval = req["value"]

        return res
    end,

    ["default"] = function (req)
        local res = {}

        res["type"] = "ERROR"
        res["err"] = "Unknown command: "..req["type"]

        return res
    end,
}

function process_request (req)
    if request_handlers[req["type"]] then
        return request_handlers[req["type"]](req)
    else
        return request_handlers["default"](req)
    end
end

-- Receive data from AP client and send message back
function send_receive ()
    local message, err = client_socket:receive()

    -- Handle errors
    if err == "closed" then
        if current_state == STATE_CONNECTED then
            print("Connection to client closed")
        end
        current_state = STATE_NOT_CONNECTED
        return
    elseif err == "timeout" then
        unlock()
        return
    elseif err ~= nil then
        print(err)
        current_state = STATE_NOT_CONNECTED
        unlock()
        return
    end

    -- Reset timeout timer
    timeout_timer = 5

    -- Process received data
    if DEBUG then
        print("Received Message ["..emu.framecount().."]: "..'"'..message..'"')
    end

    if message == "VERSION" then
        client_socket:send(tostring(SCRIPT_VERSION).."\n")
    else
        local res = {}
        local data = json.decode(message)
        local failed_guard_response = nil
        for i, req in ipairs(data) do
            if failed_guard_response ~= nil then
                res[i] = failed_guard_response
            else
                -- An error is more likely to cause an NLua exception than to return an error here
                local status, response = pcall(process_request, req)
                if status then
                    res[i] = response

                    -- If the GUARD validation failed, skip the remaining commands
                    if response["type"] == "GUARD_RESPONSE" and not response["value"] then
                        failed_guard_response = response
                    end
                else
                    if type(response) ~= "string" then response = "Unknown error" end
                    res[i] = {type = "ERROR", err = response}
                end
            end
        end

        client_socket:send(json.encode(res).."\n")
    end
end

function initialize_server ()
    local err
    local port = SOCKET_PORT_FIRST
    local res = nil

    server, err = socket.socket.tcp4()
    while res == nil and port <= SOCKET_PORT_LAST do
        res, err = server:bind("localhost", port)
        if res == nil and err ~= "address already in use" then
            print(err)
            return
        end

        if res == nil then
            port = port + 1
        end
    end

    if port > SOCKET_PORT_LAST then
        print("Too many instances of connector script already running. Exiting.")
        return
    end

    res, err = server:listen(0)

    if err ~= nil then
        print(err)
        return
    end

    server:settimeout(0)
end

function main ()
    while true do
        if server == nil then
            initialize_server()
        end

        current_time = socket.socket.gettime()
        timeout_timer = timeout_timer - (current_time - prev_time)
        message_timer = message_timer - (current_time - prev_time)
        prev_time = current_time

        if message_timer <= 0 and not message_queue:is_empty() then
            gui.addmessage(message_queue:shift())
            message_timer = message_interval
        end

        if current_state == STATE_NOT_CONNECTED then
            -- 4.0.0: look every 5 frames (a quick non-blocking check), say so
            -- every 5 seconds.
            if emu.framecount() % 5 == 0 then
                if emu.framecount() % 300 == 0 then print("Looking for client...") end
                local client, timeout = server:accept()
                if timeout == nil then
                    print("Client connected")
                    current_state = STATE_CONNECTED
                    -- 4.0.0: a fresh 5 seconds for the client's first message.
                    -- (The timer only restarted when a message came in, so it
                    -- had run down while nobody was connected, and a client
                    -- whose first message came a moment after the accept was
                    -- dropped at once.)
                    timeout_timer = 5
                    client_socket = client
                    server:close()
                    server = nil
                    client_socket:settimeout(0)
                end
            end
        else
            repeat
                send_receive()
            until not locked

            if timeout_timer <= 0 then
                print("Client timed out")
                current_state = STATE_NOT_CONNECTED
                -- 4.0.0: hang up, so the client notices at once and connects
                -- again, instead of waiting on a socket nobody reads.
                pcall(function() client_socket:close() end)
            end
        end

        coroutine.yield()
    end
end

event.onexit(function ()
    print("\n-- Restarting Script --\n")
    if server ~= nil then
        server:close()
    end
end)

if bizhawk_major < 2 or (bizhawk_major == 2 and bizhawk_minor < 7) then
    print("Must use BizHawk 2.7.0 or newer")
else
    if bizhawk_major > 2 or (bizhawk_major == 2 and bizhawk_minor > 10) then
        print("Warning: This version of BizHawk is newer than this script. If it doesn't work, consider downgrading to 2.10.")
    end

    if emu.getsystemid() == "NULL" then
        print("No ROM is loaded. Please load a ROM.")
        while emu.getsystemid() == "NULL" do
            emu.frameadvance()
        end
    end

    rom_hash = gameinfo.getromhash()

    -- The Logic Lab stands in for the client itself, so it never opens the
    -- connector socket: a client that connected would overwrite the Lab's
    -- moves with the seed's every half second.
    if TS2_LOGIC_LAB then
        print("[TS2] Logic Lab mode -- not connecting to a client.")
    else
        print("Waiting for client to connect. This may take longer the more instances of this script you have open at once.\n")

        local co = coroutine.create(main)
        function tick ()
            local t_c = os.clock()
            local status, err = coroutine.resume(co)
            if TS2_WATCH then TS2_WATCH.client = TS2_WATCH.client + (os.clock() - t_c) end
            if TS2_DEBUG and ts2_dbg_state == "on" then pcall(ts2_prof_frame, "client", os.clock() - t_c) end

            if not status and err ~= "cannot resume dead coroutine" then
                print("\nERROR: "..err)
                print("Consider reporting this crash.\n")
    
                if server ~= nil then
                    server:close()
                end

                co = coroutine.create(main)
            end
        end

        -- Gambatte has a setting which can cause script execution to become
        -- misaligned, so for GB and GBC we explicitly set the callback on
        -- vblank instead.
        -- https://github.com/TASEmulators/BizHawk/issues/3711
        if emu.getsystemid() == "GB" or emu.getsystemid() == "GBC" or emu.getsystemid() == "SGB" then
            event.onmemoryexecute(tick, 0x40, "tick", "System Bus")
        else
            event.onframeend(tick)
        end

    end

    -- Loaded by ts2_autostart.lua (TS2_EMBEDDED): it keeps the frames going
    -- itself, so hand back to it.
    if not TS2_EMBEDDED then
        while true do
            emu.frameadvance()
        end
    end
end

end