-- game.lua
SCREEN_W, SCREEN_H = 480, 270
VIEW_X, WORLD_MIN, WORLD_W, WORLD_H = 160, 165, 800, 520
LUPI_HARDWARE_CONSTRAINTS = true
LUPI_LUA_WATCHDOG = true
LUPI_HARDWARE_DEBUG_OVERLAY = true
LUPI_HARDWARE_DEBUG_OVERLAY_RECT = { x0 = 0, y0 = 0, x1 = 164, y1 = 270, col = 6 }
LUPI_HARDWARE_DEBUG_OVERLAY_ALPHA = 0.5
LUPI_DEV_LIBS = true   -- Debug Lab é dev: mantém io/os e wheel real
require "palette"

local debug_ui_palette = {
  0x0000,0x7FFF,0x03E0,0x001F,
  0x7C00,0x03FF,0x7FE0,0x4210,
  0x2010,0x7C1F,0x02E0,0x401F,
  0x021F,0x5294,0x2D6B,0x5C2C
}

local raw_ui = {
  cls=ui.cls, print=ui.print, rect=ui.rect, rectfill=ui.rectfill,
  line=ui.line, trisfill=ui.trisfill, circ=ui.circ, circfill=ui.circfill
}

local reverse_palette = {}
for i, rgb in ipairs(Palette) do
  if not reverse_palette[rgb] then reverse_palette[rgb] = i - 1 end
end

-- BGR555 -> RGB888 (mesma expansao do palset) p/ comparar distancia.
local function expand555(v)
  local r5 = v & 31
  local g5 = (v >> 5) & 31
  local b5 = (v >> 10) & 31
  return (r5 << 3) | (r5 >> 2), (g5 << 3) | (g5 >> 2), (b5 << 3) | (b5 >> 2)
end

-- Se a cor canonica nao existe no palette do codec, usa a MAIS PROXIMA
-- (nunca o indice cru, que vira cor aleatoria/azul).
local function nearest_index(rgb555)
  local tr, tg, tb = expand555(rgb555)
  local best, bestd = 0, math.huge
  for i, v in ipairs(Palette) do
    local r, g, b = expand555(v)
    local d = (r - tr)^2 + (g - tg)^2 + (b - tb)^2
    if d < bestd then bestd = d; best = i - 1 end
  end
  return best
end

local ui_color_map = {}
for color_index, rgb in ipairs(debug_ui_palette) do
  ui_color_map[color_index] = reverse_palette[rgb] or nearest_index(rgb)
end

local function remap_color(c)
  if type(c) == "number" and c >= 0 and c < #debug_ui_palette then
    return ui_color_map[c+1] or c
  end
  return c
end

local function wrap_color_function(name, color_arg)
  local original = ui[name]
  if type(original) ~= "function" then return end
  ui[name] = function(...)
    local args = {...}
    if args[color_arg] ~= nil then
      args[color_arg] = remap_color(args[color_arg])
    end
    return original(table.unpack(args))
  end
end

wrap_color_function("cls", 1)
wrap_color_function("print", 4)
wrap_color_function("rect", 5)
wrap_color_function("rectfill", 5)
wrap_color_function("line", 5)
wrap_color_function("trisfill", 7)
wrap_color_function("circ", 4)
wrap_color_function("circfill", 4)
wrap_color_function("draw_line", 5)
wrap_color_function("draw_rect", 6)
wrap_color_function("draw_circle", 5)
wrap_color_function("draw_circle", 7)

-- Firmware 0.7.5: a paleta zera a cada quadro; registrar SEMPRE no update.
local function set_palette()
  if type(Palette) ~= "table" then return end
  for i=1,#Palette do
    ui.palset(i-1, Palette[i])
  end
end

local Utils = require "utils"
local Jogador = require "jogador"
local NPCs = require "npcs"


local testes = {
  controles = require "testes.controles",
  cores     = require "testes.cores",
  readtext  = require "testes.readtext",
  sistema   = require "testes.sistema",
  mouse     = require "testes.mouse",
  estresse  = require "testes.estresse",
  audio     = require "testes.audio",
  lista     = require "testes.lista",
  util      = require "testes.util",
  api       = require "testes.api",
  storage   = require "testes.storage",
  fontes    = require "testes.fontes",
  imagens   = require "testes.imagens",
  layout    = require "testes.layout"
}

LupiDebug = {
  state = "room",
  test_return_state = "room",
  active_test = nil,
  raw_ui = raw_ui,
  VIEW_X = VIEW_X,
  WORLD_MIN = WORLD_MIN,
  WORLD_W = WORLD_W,
  WORLD_H = WORLD_H,
  SCREEN_W = SCREEN_W,
  SCREEN_H = SCREEN_H
}

local camera_x = WORLD_MIN
local camera_y = 0
local previous_mouse_left = false
local previous_mouse_right = false
local previous_mouse_x, previous_mouse_y = nil, nil
local mouse_world_x, mouse_world_y = 0,0

local telemetry = {
  enabled = false,
  last_time = 0,
  interval = 2.0,
  combo_held = false
}

local function draw_room(mx,my)
  ui.cls(0)
  ui.rectfill(VIEW_X,0,479,269,0)
  for wx=WORLD_MIN, WORLD_W,32 do
    local x = wx-camera_x+VIEW_X
    if x>=VIEW_X and x<=479 then ui.line(x,28,x,260,8) end
  end
  for wy=0, WORLD_H,32 do
    local y = wy-camera_y
    if y>=28 and y<=260 then ui.line(VIEW_X,y,479,y,8) end
  end
  Utils.panel(VIEW_X+5,5,310,19,0,4)          -- fundo preto, borda vermelha
  ui.print("LUPINHO DEBUG LAB", VIEW_X+12, 11, 4)  -- titulo vermelho sobre preto
  ui.print("SETAS: MOVER", VIEW_X+150, 11, 1)      -- branco sobre preto
  NPCs.draw_all(camera_x, camera_y, mx, my)
  Jogador.draw(camera_x, camera_y)
  local n = NPCs.find_mouse(mx, my, camera_x, camera_y) or NPCs.find_near(Jogador.x, Jogador.y)
  if n then
    Utils.panel(VIEW_X+8,220,304,39,8,n.color)
    ui.print(n.title..": "..n.desc, VIEW_X+15, 226, 1)
    ui.print("A / BTN_Z ou clique esquerdo: conversar", VIEW_X+15, 240, 6)
  else
    ui.print("Aproxime-se de um NPC ou clique nele", VIEW_X+15, 242, 1)
  end
  ui.print("X="..math.floor(Jogador.x).." Y="..math.floor(Jogador.y), VIEW_X+190, 14, 1)
end

local function draw_dialogue(mx,my)
  draw_room(mx,my)
  local dialogue_npc = LupiDebug.dialogue_npc
  Utils.panel(VIEW_X+22, 68, 276, 128, 8, dialogue_npc.color)
  ui.print("NPC: "..dialogue_npc.title, VIEW_X+35, 80, 6)
  ui.print(dialogue_npc.desc, VIEW_X+35, 101, 1)
  ui.print("Quer iniciar este teste?", VIEW_X+35, 124, 1)
  ui.print("A / BTN_Z OU CLIQUE ESQUERDO = SIM", VIEW_X+35, 147, 2)
  ui.print("B / BTN_X OU CLIQUE DIREITO = NAO", VIEW_X+35, 163, 3)
end

function LupiDebug.begin_test(id, return_to)
  LupiDebug.active_test = id
  LupiDebug.test_return_state = return_to or "room"

  if id == "control" then LupiDebug.state = "control"
  elseif id == "colors" then testes.cores.reset(); LupiDebug.state = "colors"
  elseif id == "readtext" then testes.readtext.reset(); LupiDebug.state = "readtext"
  elseif id == "mouse" then LupiDebug.state = "mouse"
  elseif id == "system" then LupiDebug.state = "system"
  elseif id == "audio" then testes.audio.reset(); LupiDebug.state = "audio_menu"
  elseif id == "util" then testes.util.reset(); LupiDebug.state = "util"
  elseif id == "api" then testes.api.reset(); LupiDebug.state = "api"
  elseif id == "storage" then testes.storage.reset(); LupiDebug.state = "storage"
  elseif id == "imagens" then testes.imagens.reset(); LupiDebug.state = "imagens"
  elseif id == "fontes" then testes.fontes.reset(); LupiDebug.state = "fontes"
  -- SFX agora é o 3º subteste dentro de ÁUDIO
  elseif id == "sfx" then testes.audio.reset(); LupiDebug.state = "audio_sfx"
  elseif id == "layout" then testes.layout.reset(); LupiDebug.state = "layout"
  elseif id == "summary" then testes.lista.reset(); LupiDebug.state = "summary"
  else testes.estresse.reset(); LupiDebug.state = "stress" end
end

local function start_dialogue(n)
  LupiDebug.dialogue_npc = n
  LupiDebug.state = "dialogue"
end

function update(frame)
  set_palette()

  -- O toggle de firmware só vale DENTRO da cena API.
  -- Qualquer saída (B, clique direito, abrir outro teste) restaura 0.7.5.
  if LupiDebug.state ~= "api" and testes.api.restore then testes.api.restore() end

  local l1_r1_pressed = Utils.held(BTN_F) and Utils.held(BTN_G)

  if l1_r1_pressed then
    if not telemetry.combo_held then
      telemetry.combo_held = true
      telemetry.enabled = not telemetry.enabled
      ui.log(string.format("\27[32m[INFO]\27[0m [Debug Lab] Telemetria %s (Intervalo: %ds)",
        telemetry.enabled and "ATIVADA" or "DESATIVADA", telemetry.interval))

      if telemetry.enabled then
        telemetry.last_time = frame / 60
        local fps = string.format("%.1f", ui.stat(7))
        local uptime = string.format("%.1f", ui.stat(2))
        local ftime = string.format("%.2f", ui.stat(3))
        local frames = string.format("%.0f", ui.stat(4))
        local mlua = string.format("%.0f", ui.stat(5))

        ui.log(string.format("\27[32m[info]\27[0m [Telemetry] FPS: %s | Uptime: %ss | FrameTime: %sms | Frames: %s | LuaMem: %sKB",
          fps, uptime, ftime, frames, mlua))
      end
    end
  else
    telemetry.combo_held = false
  end

  if telemetry.enabled and type(ui.stat) == "function" then
    local current_time = frame / 60
    if current_time - telemetry.last_time >= telemetry.interval then
      telemetry.last_time = current_time

      local fps = string.format("%.1f", ui.stat(7))
      local uptime = string.format("%.1f", ui.stat(2))
      local ftime = string.format("%.2f", ui.stat(3))
      local frames = string.format("%.0f", ui.stat(4))
      local mlua = string.format("%.0f", ui.stat(5))

      ui.log(string.format("\27[32m[info]\27[0m [Telemetry] FPS: %s | Uptime: %ss | FrameTime: %sms | Frames: %s | LuaMem: %sKB",
        fps, uptime, ftime, frames, mlua))
    end
  end

  local mx,my,bits,wheel_x,wheel_y = Utils.mouse_state()
  mouse_world_x = mx+camera_x-VIEW_X
  mouse_world_y = my + camera_y

  local left_now=Utils.mouse_left(bits)
  local right_now=Utils.mouse_right(bits)
  local mouse_moved = previous_mouse_x == nil or mx ~= previous_mouse_x or my ~= previous_mouse_y

  local input = {
    mx = mx, my = my, bits = bits,
    wheel_x = wheel_x, wheel_y = wheel_y,
    left_now = left_now, right_now = right_now,
    mouse_moved = mouse_moved,
    previous_mouse_left = previous_mouse_left,
    previous_mouse_right = previous_mouse_right
  }

  if right_now and not previous_mouse_right and LupiDebug.state~="room" and LupiDebug.state~="audio_menu" then
    if LupiDebug.state=="colors_fill" then
      LupiDebug.state="colors"
    elseif LupiDebug.state=="audio_channels" or LupiDebug.state=="audio_volume" or LupiDebug.state=="audio_sfx" then
      LupiDebug.state="audio_controls"
    elseif LupiDebug.state=="audio_controls" then
      LupiDebug.state="audio_menu"
    elseif LupiDebug.state=="summary" or LupiDebug.state=="dialogue" then
      -- Removemos o 'audio_menu' daqui para ele não fechar direto
      LupiDebug.state="room"
      LupiDebug.dialogue_npc=nil
      LupiDebug.active_test=nil
    else
      LupiDebug.state=LupiDebug.test_return_state or "room"
      LupiDebug.active_test=nil
    end
    -- ...
    LupiDebug.dialogue_npc=nil
  end

  local state = LupiDebug.state
  if state=="room" then
    Jogador.update(NPCs.list)
    camera_x=math.max(WORLD_MIN, math.min(WORLD_W-320, Jogador.x-160))
    camera_y=Utils.clamp(Jogador.y-135, 0, WORLD_H-270)

    if Utils.pressed(BTN_Z) then
      local n=NPCs.find_near(Jogador.x, Jogador.y)
      if n then start_dialogue(n) end
    end

    local hovered=NPCs.find_mouse(mx, my, camera_x, camera_y)
    if left_now and not previous_mouse_left and hovered then
      start_dialogue(hovered)
    end

    draw_room(mx,my)

  elseif state=="dialogue" then
    draw_dialogue(mx,my)
    if Utils.pressed(BTN_Z) or (left_now and not previous_mouse_left) then
      LupiDebug.begin_test(LupiDebug.dialogue_npc.id, "room")
    end
    if Utils.pressed(BTN_X) or (right_now and not previous_mouse_right) then
      LupiDebug.state="room"
      LupiDebug.dialogue_npc=nil
    end

  elseif state=="control" then testes.controles.update(input, frame)
  elseif state=="colors" or state=="colors_fill" then testes.cores.update(input, frame)
  elseif state=="readtext" then testes.readtext.update(input, frame)
  elseif state=="audio_menu" or state=="audio_controls" or state=="audio_channels" or state=="audio_volume" or state=="audio_sfx" then testes.audio.update(input, frame)
  elseif state=="mouse" then testes.mouse.update(input, frame)
  elseif state=="system" then testes.sistema.update(input, frame)
  elseif state=="util" then testes.util.update(input, frame)
  elseif state=="api" then testes.api.update(input, frame)
  elseif state=="storage" then testes.storage.update(input, frame)
  elseif state=="imagens" then testes.imagens.update(input, frame)
  elseif state=="fontes" then testes.fontes.update(input, frame)
  elseif state=="audio_menu" or state=="audio_controls" or state=="audio_channels" or state=="audio_volume" or state=="audio_sfx" then testes.audio.update(input, frame)
  elseif state =="layout" then testes.layout.update(input, frame)
  elseif state=="stress" then testes.estresse.update(input, frame)
  elseif state=="summary" then testes.lista.update(input, frame)
  end

  previous_mouse_left=left_now
  previous_mouse_right=right_now
  previous_mouse_x=mx
  previous_mouse_y=my
end
