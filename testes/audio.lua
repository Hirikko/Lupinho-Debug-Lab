-- testes/audio.lua
-- Browser de música + 3 subtestes: CANAIS, VOLUME e SFX.
-- As faixas vêm do lupi_manifest.txt do release (sem fallback hardcoded).
local Utils = require "utils"
local M = {}

-- ============================================================
-- LEITURA DO MANIFEST
-- O release gera lupi_manifest.txt: "cursor size path meta_json".
-- Debug Lab roda com LUPI_DEV_LIBS = true, então io está disponível.
-- ============================================================
local function ler_manifest_texto()
  if type(io) ~= "table" or not io.open then return nil end
  local f = io.open("lupi_manifest.txt", "r")
  if not f then return nil end
  local entries = {}
  for line in f:lines() do
    local path = line:match("^%d+%s+%d+%s+(%S+)")
    if path then table.insert(entries, { path = path }) end
  end
  f:close()
  if #entries == 0 then return nil end
  return entries
end

local function carregar_entries()
  local txt = ler_manifest_texto()
  if txt then return txt end
  -- segunda opção: engine expondo como módulo Lua
  local ok, m = pcall(require, "lupi_manifest")
  if ok and type(m) == "table" then return m end
  return {}
end

-- .las (e .fur de releases legados) em music/ -> música
-- .lfx em music/sfx/<colecao>/               -> efeitos
local function get_all_tracks()
  local music_tracks, sfx_tracks = {}, {}
  for _, e in ipairs(carregar_entries()) do
    local p = (type(e) == "table") and e.path or e
    if type(p) == "string" then
      local low = p:lower()
      if low:match("^music/") then
        if low:match("%.las$") or low:match("%.fur$") then
          table.insert(music_tracks, p)
        elseif low:match("%.lfx$") and low:match("^music/sfx/") then
          table.insert(sfx_tracks, p)
        end
      end
    end
  end
  table.sort(music_tracks)
  table.sort(sfx_tracks)
  return music_tracks, sfx_tracks
end

local all_music_tracks, all_sfx_tracks = get_all_tracks()

local function sem_extensao(p)
  return (p:gsub("%.[%a][%w]*$", ""))
end

-- rótulo curto: "bfxr/jump" em vez de "music/sfx/bfxr/jump.lfx"
local function rotulo_sfx(p)
  local rel = p:sub(#"music/sfx/" + 1)
  return sem_extensao(rel)
end

-- ============================================================
-- BROWSER DE MÚSICA
-- ============================================================
local browser = {
  current_dir = "music/",
  items = {},
  index = 1,
  scroll = 0,
}

local music_playing = false
local play_once = false
local global_volume = 1.0
local saved_volume  = 1.0
local audio_channels_index = 1
local audio_controls_index = 1

local key_repeat = { timer = 0, delay = 0.3, rate = 0.05, last_key = nil }
local ch_repeat  = { timer = 0, delay = 0.3, rate = 0.05, last = nil, step = 1 }
local sfx_repeat = { timer = 0, delay = 0.3, rate = 0.05, last = nil }
local last_time = 0

-- ============================================================
-- TESTE DE SFX
-- ============================================================
local sfx_index  = 1
local sfx_scroll = 0
local sfx_volume = 1.0
local sfx_status = ""
local SFX_VISIBLE = 14

local channel_defs = {}
local function add_ch(name, mask_obj)
  if mask_obj then table.insert(channel_defs, { name=name, bit=mask_obj, muted=false }) end
end
add_ch("CH_1", CH_1); add_ch("CH_2", CH_2); add_ch("CH_3", CH_3); add_ch("CH_4", CH_4)
add_ch("CH_5", CH_5); add_ch("CH_6", CH_6); add_ch("CH_7", CH_7); add_ch("CH_8", CH_8)
add_ch("CH_9", CH_9); add_ch("CH_10", CH_10); add_ch("CH_11", CH_11); add_ch("CH_12", CH_12)
add_ch("CH_13", CH_13); add_ch("CH_14", CH_14); add_ch("CH_15", CH_15); add_ch("CH_16", CH_16)

local audio_controls_items = {
  { id="channels", label="CANAIS  - mute/desmute canais" },
  { id="volume",   label="VOLUME  - volume geral" },
  { id="sfx",      label="SFX     - teste de efeitos .lfx" },
}

local function apply_channel_state()
  if type(music) ~= "table" or not music.volume then return end
  for _, ch in ipairs(channel_defs) do
    music.volume(ch.muted and 0 or 1.0, ch.bit, 0.1)
  end
end

local function set_all_channels(muted)
  if type(music) ~= "table" or not music.volume then return end
  music.volume(muted and 0 or 1.0, CH_ALL, 0.1)
  for _, ch in ipairs(channel_defs) do ch.muted = muted end
end

local function apply_global_volume(fade)
  if type(music) ~= "table" or not music.volume then return end
  music.volume(global_volume, fade or 0.1)
end

local function toggle_mute()
  if global_volume > 0 then saved_volume = global_volume; global_volume = 0
  else global_volume = (saved_volume > 0) and saved_volume or 1.0 end
  apply_global_volume()
end

local function refresh_browser()
  browser.items = {}
  local dir_prefix = browser.current_dir
  for _, path in ipairs(all_music_tracks) do
    if path:sub(1, #dir_prefix) == dir_prefix then
      local rest = path:sub(#dir_prefix + 1)
      local slash = rest:find("/")
      if slash then
        local folder_name = rest:sub(1, slash - 1)
        local exists = false
        for _, item in ipairs(browser.items) do
          if item.type == "dir" and item.name == folder_name then exists = true break end
        end
        if not exists then
          table.insert(browser.items, { type = "dir", name = folder_name, path = dir_prefix .. folder_name .. "/" })
        end
      else
        table.insert(browser.items, { type = "file", name = rest, path = path })
      end
    end
  end
  table.sort(browser.items, function(a, b)
    if a.type ~= b.type then return a.type == "dir" end
    return a.name < b.name
  end)
  browser.index = 1
  browser.scroll = 0
end
refresh_browser()

function M.reset()
  browser.current_dir = "music/"
  refresh_browser()
  audio_controls_index = 1
  audio_channels_index = 1
  sfx_index, sfx_scroll, sfx_status = 1, 0, ""
  key_repeat.last_key = nil; key_repeat.timer = 0
  ch_repeat.last = nil; ch_repeat.timer = 0
  sfx_repeat.last = nil; sfx_repeat.timer = 0
end

local function audio_exit()
  return (Utils.pressed(BTN_X) and Utils.held(DOWN)) or (Utils.pressed(DOWN) and Utils.held(BTN_X))
end

local function activate_item()
  local item = browser.items[browser.index]
  if not item then return end
  if item.type == "dir" then
    browser.current_dir = item.path
    refresh_browser()
  else
    if type(music) == "table" and music.loop then
      if play_once and music.play then
        music.play(item.path, 0.5)
      else
        music.loop(item.path, 0.5)
      end
      music_playing = true
      apply_global_volume()
    end
  end
end

local function stop_music()
  if type(music) == "table" and music.stop then
    music.stop(0.5)
    music_playing = false
  end
end

local function go_back()
  if browser.current_dir ~= "music/" then
    local path = browser.current_dir:sub(1, -2)
    local last_slash = path:match(".*()/")
    if last_slash then browser.current_dir = path:sub(1, last_slash) else browser.current_dir = "music/" end
    refresh_browser()
  else
    LupiDebug.state = LupiDebug.test_return_state or "room"
    LupiDebug.active_test = nil
    stop_music()
  end
end

-- ============================================================
-- AÇÕES DO TESTE DE SFX
-- ============================================================
local function sfx_tocar()
  local p = all_sfx_tracks[sfx_index]
  if not p then sfx_status = "lista vazia" return end
  if type(sfx) ~= "table" or not sfx.play then
    sfx_status = "sfx.play indisponivel"
    return
  end
  local alvo = sem_extensao(p)
  local ok = sfx.play(alvo)
  sfx_status = (ok == false) and ("ERRO: " .. rotulo_sfx(p)) or ("OK: " .. rotulo_sfx(p))
  ui.log("[SFX] " .. alvo)
end

local function sfx_parar_todos()
  if type(sfx) == "table" and sfx.stop_all then
    sfx.stop_all()
    sfx_status = "todos parados"
  else
    sfx_status = "sfx.stop_all indisponivel"
  end
end

local function sfx_aplicar_volume()
  if type(sfx) == "table" and sfx.volume then
    sfx.volume(sfx_volume)
    sfx_status = string.format("volume: %d%%", math.floor(sfx_volume * 100))
  else
    sfx_status = "sfx.volume indisponivel"
  end
end

local function sfx_mover(delta)
  local n = #all_sfx_tracks
  if n == 0 then return end
  sfx_index = ((sfx_index - 1 + delta) % n) + 1
  if sfx_index > sfx_scroll + SFX_VISIBLE then sfx_scroll = sfx_index - SFX_VISIBLE end
  if sfx_index <= sfx_scroll then sfx_scroll = sfx_index - 1 end
end

local function draw_controller_model(labels, cy)
  labels = labels or {}
  local cx = 320
  cy = cy or 145
  ui.rectfill(cx-130, cy-60, cx+130, cy+60, Utils.CColors.SNES_GRAY)
  ui.rect(cx-130, cy-60, cx+130, cy+60, 4)
  local dx, dy = cx-70, cy
  local up_h, down_h, left_h, right_h = Utils.held(UP), Utils.held(DOWN), Utils.held(LEFT), Utils.held(RIGHT)
  local db, df = Utils.CColors.DPAD, Utils.CColors.DPAD_flash
  ui.rectfill(dx-10, dy-22, dx+10, dy-5, up_h and df or db)
  ui.trisfill(dx-10, dy-22, dx+10, dy-22, dx, dy-32, up_h and df or db)
  ui.rectfill(dx-10, dy+5, dx+10, dy+22, down_h and df or db)
  ui.trisfill(dx-10, dy+22, dx+10, dy+22, dx, dy+32, down_h and df or db)
  ui.rectfill(dx-22, dy-10, dx-5, dy+10, left_h and df or db)
  ui.trisfill(dx-22, dy-10, dx-22, dy+10, dx-32, dy, left_h and df or db)
  ui.rectfill(dx+5, dy-10, dx+22, dy+10, right_h and df or db)
  ui.trisfill(dx+22, dy-10, dx+22, dy+10, dx+32, dy, right_h and df or db)
  ui.rect(dx-22, dy-22, dx+22, dy+22, 1)
  if labels.up then ui.print(labels.up, dx-#labels.up*3, dy-42, 1) end
  if labels.down then ui.print(labels.down, dx-#labels.down*3, dy+38, 1) end
  if labels.left then ui.print(labels.left, dx-52, dy-3, 1) end
  if labels.right then ui.print(labels.right, dx+38, dy-3, 1) end
  local bx, by = cx+65, cy
  local R = 26
  local function btn(x, y, letter, label)
    local b_map = { Y = BTN_Q, X = BTN_E, A = BTN_Z, B = BTN_X }
    local is_h = Utils.held(b_map[letter])
    local bc, fc = Utils.CColors[letter], Utils.CColors[letter .. "_flash"]
    ui.circfill(x, y, 10, 8)
    ui.circfill(x, y, 7, is_h and fc or bc)
    ui.print(letter, x-3, y-3, 1)
    if label then
      local lx, ly = x - math.floor(#label*6/2), y + 14
      if letter == "Y" then ly = y - 20 end
      ui.print(label, lx, ly, 1)
    end
  end
  btn(bx, by - R, "Y", labels.Y)
  btn(bx - R, by, "X", labels.X)
  btn(bx, by + R, "A", labels.A)
  btn(bx + R, by, "B", labels.B)
  local function shoulder(x, y, letter, label)
    local b_map = { L = BTN_F, R = BTN_G }
    local is_h = Utils.held(b_map[letter])
    local fill = is_h and Utils.CColors.SHOULDER_flash or Utils.CColors.SHOULDER
    ui.rectfill(x-24, y-8, x+24, y+8, 8)
    ui.rect(x-24, y-8, x+24, y+8, 1)
    ui.rectfill(x-21, y-6, x+21, y+6, fill)
    ui.print(letter, x-3, y-3, 1)
    if label then ui.print(label, x-#label*3, y-18, 1) end
  end
  shoulder(cx-70, cy-75, "L", labels.L)
  shoulder(cx+70, cy-75, "R", labels.R)
end

function M.update(input, frame)
  -- Relógio derivado do frame (60 FPS): sem os.clock no sandbox.
  local current_time = (frame or 0) / 60
  local dt = current_time - last_time
  last_time = current_time
  if dt < 0 then dt = 0 end
  if dt > 0.1 then dt = 0.1 end

  if LupiDebug.state == "audio_menu" then
    ui.cls(0)
    ui.print("SOM - MUSICAS", 176, 10, 6)
    local display_path = "/" .. browser.current_dir
    if #display_path > 45 then display_path = "..." .. display_path:sub(-42) end
    ui.print("DIR: " .. display_path, 176, 24, 2)
    Utils.panel(174, 38, 292, 180, 8, 6)

    if #browser.items == 0 then
      ui.print("Nenhuma musica .las encontrada em music/", 180, 60, 4)
      ui.print("Confira o lupi_manifest.txt do release.", 180, 76, 1)
    end

    local visible_items = 14
    if browser.index > browser.scroll + visible_items then
      browser.scroll = browser.index - visible_items
    elseif browser.index <= browser.scroll then
      browser.scroll = browser.index - 1
    end
    local hovered_idx = nil
    for i = 1, visible_items do
      local item_idx = i + browser.scroll
      local item = browser.items[item_idx]
      if item then
        local y = 42 + (i-1)*12
        local bx1, by1, bx2, by2 = 176, y-1, 464, y+10
        local is_hover = (input.mx >= bx1 and input.mx <= bx2 and input.my >= by1 and input.my <= by2)
        if is_hover then hovered_idx = item_idx end
        if item_idx == browser.index or is_hover then
          ui.rectfill(bx1, by1, bx2, by2, 3)
        end
        local prefix = item.type == "dir" and "[DIR] " or "      "
        local color = item.type == "dir" and 6 or 1
        ui.print(prefix .. item.name, 180, y, color)
      end
    end
    ui.print("SETAS: NAVEGAR | A: TOCAR (" .. (play_once and "1X" or "LOOP") .. ") | R: ALTERNA", 176, 232, 6)
    ui.print("X/DIR: VOLTAR | B: STOP | Y: CONTROLES", 176, 246, 1)
    local max_idx = #browser.items
    if max_idx > 0 then
      if hovered_idx then browser.index = hovered_idx end
      local dir = nil
      local step = 1
      if Utils.held(UP) then dir = "up"
      elseif Utils.held(DOWN) then dir = "down"
      elseif Utils.held(RIGHT) then dir = "right"; step = 5
      elseif Utils.held(LEFT) then dir = "left"; step = 5
      end
      if dir then
        local just_pressed = Utils.pressed(UP) or Utils.pressed(DOWN) or Utils.pressed(LEFT) or Utils.pressed(RIGHT)
        if just_pressed or dir ~= key_repeat.last_key then
          key_repeat.last_key = dir
          key_repeat.timer = key_repeat.delay
          if dir == "up" then browser.index = math.max(1, browser.index - step) end
          if dir == "down" then browser.index = math.min(max_idx, browser.index + step) end
          if dir == "left" then browser.index = math.max(1, browser.index - step) end
          if dir == "right" then browser.index = math.min(max_idx, browser.index + step) end
        else
          key_repeat.timer = key_repeat.timer - dt
          if key_repeat.timer <= 0 then
            key_repeat.timer = key_repeat.rate
            if dir == "up" then browser.index = math.max(1, browser.index - step) end
            if dir == "down" then browser.index = math.min(max_idx, browser.index + step) end
            if dir == "left" then browser.index = math.max(1, browser.index - step) end
            if dir == "right" then browser.index = math.min(max_idx, browser.index + step) end
          end
        end
      else
        key_repeat.last_key = nil
        key_repeat.timer = 0
      end
      if input.wheel_y > 0 then browser.index = math.max(1, browser.index - 1) end
      if input.wheel_y < 0 then browser.index = math.min(max_idx, browser.index + 1) end

      if Utils.pressed(BTN_Z) or (input.left_now and not input.previous_mouse_left) then
        activate_item()
      end
      if Utils.pressed(BTN_E) or (input.right_now and not input.previous_mouse_right) then
        go_back()
      end
      if Utils.pressed(BTN_X) and not Utils.held(DOWN) then
        stop_music()
      end
    end
    if Utils.pressed(BTN_G) then play_once = not play_once end
    if Utils.pressed(BTN_Q) then LupiDebug.state = "audio_controls" return end
    if audio_exit() then go_back() end

  elseif LupiDebug.state == "audio_controls" then
    ui.cls(0)
    ui.print("CONTROLES DE SOM", 176, 10, 6)
    ui.print("Escolha um submenu para testar", 176, 24, 1)
    Utils.panel(174, 38, 292, 116, 8, 6)
    local hovered = nil
    for i, item in ipairs(audio_controls_items) do
      local y = 48 + (i-1)*26
      if input.mx >= 180 and input.mx <= 460 and input.my >= y-2 and input.my <= y+16 then hovered = i end
      if i == audio_controls_index or i == hovered then ui.rectfill(180, y-2, 460, y+16, i==hovered and 6 or 3) end
      ui.print(string.format("%02d  %s", i, item.label), 184, y+2, 1)
    end
    ui.print("SETAS+A: ABRIR  |  BAIXO+B: VOLTAR", 176, 246, 6)
    if Utils.pressed(UP) then audio_controls_index = math.max(1, audio_controls_index - 1) end
    if Utils.pressed(DOWN) and not Utils.held(BTN_X) then audio_controls_index = math.min(#audio_controls_items, audio_controls_index + 1) end
    if hovered and input.mouse_moved then audio_controls_index = hovered end

    local function abrir(id)
      if id == "channels" then LupiDebug.state = "audio_channels"
      elseif id == "volume" then LupiDebug.state = "audio_volume"
      elseif id == "sfx" then LupiDebug.state = "audio_sfx" end
    end
    if Utils.pressed(BTN_Z) then abrir(audio_controls_items[audio_controls_index].id) return end
    if hovered and Utils.mouse_left(input.bits) and not input.previous_mouse_left then
      abrir(audio_controls_items[hovered].id) return
    end
    if audio_exit() then LupiDebug.state = "audio_menu" end

  elseif LupiDebug.state == "audio_channels" then
    ui.cls(0)
    ui.print("SOM - CANAIS INDIVIDUAIS", 176, 10, 6)
    for i, ch in ipairs(channel_defs) do
      local col, row = math.floor((i-1) / 8), (i-1) % 8
      local x, y = 184 + col * 140, 36 + row * 16
      local color, status = ch.muted and 4 or 2, ch.muted and "MUDO" or "ON"
      if i == audio_channels_index then ui.rectfill(x-4, y-2, x+120, y+13, 8) end
      ui.print(string.format("%02d  %-6s %s", i, ch.name, status), x, y, color)
    end
    Utils.panel(174, 170, 292, 55, 8, 6)
    ui.print("BOTOES L e R (Triggers)", 184, 178, 6)
    ui.print("L: Desliga todos os canais", 184, 192, 1)
    ui.print("R: Liga todos os canais", 184, 206, 1)
    ui.print("CIMA/BAIXO: SELECIONAR | A: LIGAR/DESLIGAR", 176, 235, 6)
    ui.print("BAIXO+B: VOLTAR", 176, 248, 1)
    local n = #channel_defs
    local dir, step = nil, 1
    if Utils.held(UP) then dir = "up"
    elseif Utils.held(DOWN) and not Utils.held(BTN_X) then dir = "down"
    elseif Utils.held(LEFT) then dir = "up"; step = 8
    elseif Utils.held(RIGHT) then dir = "down"; step = 8 end
    local function move(d, s)
      if d == "up" then audio_channels_index = ((audio_channels_index - 1 - s) % n) + 1
      else audio_channels_index = ((audio_channels_index - 1 + s) % n) + 1 end
    end
    if dir then
      local just = Utils.pressed(UP) or Utils.pressed(DOWN) or Utils.pressed(LEFT) or Utils.pressed(RIGHT)
      if just or dir ~= ch_repeat.last or step ~= ch_repeat.step then
        ch_repeat.last = dir; ch_repeat.step = step; ch_repeat.timer = ch_repeat.delay
        move(dir, step)
      else
        ch_repeat.timer = ch_repeat.timer - dt
        if ch_repeat.timer <= 0 then ch_repeat.timer = ch_repeat.rate; move(dir, step) end
      end
    else
      ch_repeat.last = nil; ch_repeat.timer = 0
    end
    if Utils.pressed(BTN_Z) then local ch = channel_defs[audio_channels_index] ch.muted = not ch.muted apply_channel_state() end
    if Utils.pressed(BTN_F) then set_all_channels(true) end
    if Utils.pressed(BTN_G) then set_all_channels(false) end
    for i, ch in ipairs(channel_defs) do
      local col, row = math.floor((i-1) / 8), (i-1) % 8
      local x, y = 184 + col * 140, 36 + row * 16
      if input.mx >= x and input.mx <= x+120 and input.my >= y-2 and input.my <= y+13 then
          if Utils.mouse_left(input.bits) and not input.previous_mouse_left then ch.muted = not ch.muted apply_channel_state() end
      end
    end
    if audio_exit() then LupiDebug.state = "audio_controls" end

  elseif LupiDebug.state == "audio_volume" then
    ui.cls(0)
    ui.print("SOM - VOLUME GERAL (MASTER)", 176, 10, 6)
    local bar_x, bar_y, bar_w = 184, 26, 260
    ui.rectfill(bar_x, bar_y, bar_x+bar_w, bar_y+8, 7)
    local filled = math.floor(bar_w * global_volume)
    if filled > 0 then ui.rectfill(bar_x, bar_y, bar_x+filled, bar_y+8, 2) end
    ui.rect(bar_x, bar_y, bar_x+bar_w, bar_y+8, 1)
    ui.print("Volume: "..math.floor(global_volume*100).."%", 184, 42, 6)
    ui.print("(0% = mudo)  Salvo: "..math.floor(saved_volume*100).."%", 184, 56, 1)
    draw_controller_model({
      up = "+10%", down = "-10%", left = "-1%", right = "+1%",
      Y = "100%", X = "FADE IN", A = "FADE OUT", B = "MUTE",
      L = "-10%", R = "+10%",
    }, 165)
    ui.print("L+A: FADE 20S (CLAMP 10S) | BAIXO+B: VOLTAR", 176, 246, 6)
    if Utils.pressed(UP) then global_volume = math.min(1, global_volume + 0.10); apply_global_volume() end
    if Utils.pressed(DOWN) and not Utils.held(BTN_X) then global_volume = math.max(0, global_volume - 0.10); apply_global_volume() end
    if Utils.pressed(LEFT) then global_volume = math.max(0, global_volume - 0.01); apply_global_volume() end
    if Utils.pressed(RIGHT) then global_volume = math.min(1, global_volume + 0.01); apply_global_volume() end
    if Utils.pressed(BTN_F) then global_volume = math.max(0, global_volume - 0.10); apply_global_volume() end
    if Utils.pressed(BTN_G) then global_volume = math.min(1, global_volume + 0.10); apply_global_volume() end
    if Utils.pressed(BTN_Q) then global_volume = 1.0 if type(music)=="table" and music.volume then music.volume(1.0) end end
    if Utils.pressed(BTN_Z) then
      if type(music) == "table" and music.volume then
        local fade = Utils.held(BTN_F) and 20.0 or 4.0
        music.volume(0.0, fade)
        global_volume = 0
      end
    end
    if Utils.pressed(BTN_E) then if type(music) == "table" and music.volume then music.volume(1.0, 4.0) global_volume = 1.0 end end
    if Utils.pressed(BTN_X) and not Utils.held(BTN_X) then end
    if Utils.pressed(BTN_X) and not Utils.held(DOWN) then toggle_mute() end
    if audio_exit() then LupiDebug.state = "audio_controls" end

  elseif LupiDebug.state == "audio_sfx" then
    ui.cls(0)
    ui.print("SOM - TESTE DE SFX", 176, 10, 6)
    ui.print(string.format("music/sfx/  |  %d efeito(s)  |  volume %d%%",
      #all_sfx_tracks, math.floor(sfx_volume * 100)), 176, 24, 2)
    Utils.panel(174, 38, 292, 180, 8, 6)

    local n = #all_sfx_tracks
    if n == 0 then
      ui.print("Nenhum .lfx encontrado em music/sfx/", 180, 60, 4)
      ui.print("Rode o codec com um .bcol no projeto.", 180, 76, 1)
    end

    local hovered = nil
    for i = 1, SFX_VISIBLE do
      local idx = i + sfx_scroll
      local p = all_sfx_tracks[idx]
      if p then
        local y = 42 + (i-1)*12
        local bx1, by1, bx2, by2 = 176, y-1, 464, y+10
        local is_hover = (input.mx >= bx1 and input.mx <= bx2 and input.my >= by1 and input.my <= by2)
        if is_hover then hovered = idx end
        if idx == sfx_index or is_hover then ui.rectfill(bx1, by1, bx2, by2, 3) end
        ui.print(string.format("%02d  %s", idx, rotulo_sfx(p)), 180, y, 1)
      end
    end

    ui.print("Status: " .. sfx_status, 176, 222, 6)
    ui.print("CIMA/BAIXO: NAVEGAR | A: TOCAR | B: PARAR TODOS", 176, 234, 6)
    ui.print("Y: VOL -10% | X: VOL +10% | BAIXO+B: VOLTAR", 176, 248, 1)

    if n > 0 then
      if hovered then sfx_index = hovered end
      local dir = nil
      if Utils.held(UP) then dir = "up"
      elseif Utils.held(DOWN) and not Utils.held(BTN_X) then dir = "down" end
      if dir then
        local just = Utils.pressed(UP) or Utils.pressed(DOWN)
        if just or dir ~= sfx_repeat.last then
          sfx_repeat.last = dir; sfx_repeat.timer = sfx_repeat.delay
          sfx_mover(dir == "up" and -1 or 1)
        else
          sfx_repeat.timer = sfx_repeat.timer - dt
          if sfx_repeat.timer <= 0 then
            sfx_repeat.timer = sfx_repeat.rate
            sfx_mover(dir == "up" and -1 or 1)
          end
        end
      else
        sfx_repeat.last = nil; sfx_repeat.timer = 0
      end
      if input.wheel_y > 0 then sfx_mover(-1) end
      if input.wheel_y < 0 then sfx_mover(1) end

      if Utils.pressed(BTN_Z) or (input.left_now and not input.previous_mouse_left) then
        sfx_tocar()
      end
    end

    if Utils.pressed(BTN_X) and not Utils.held(DOWN) then sfx_parar_todos() end
    if Utils.pressed(BTN_Q) then
      sfx_volume = math.max(0, sfx_volume - 0.1); sfx_aplicar_volume()
    end
    if Utils.pressed(BTN_E) then
      sfx_volume = math.min(1, sfx_volume + 0.1); sfx_aplicar_volume()
    end
    if audio_exit() then LupiDebug.state = "audio_controls" end
  end
end

return M
