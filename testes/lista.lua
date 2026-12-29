-- testes/lista.lua
local Utils = require "utils"
local M = {}
local summary_index = 1
local scroll_offset = 0
local VISIBLE = 9
local NAV_DELAY, NAV_RATE = 20, 4
local nav_dir, nav_timer = 0, 0

local summary_tests = {
  { id="watchdog", label="WATCHDOG - instrucoes Lua" },
  { id="drawlist", label="DRAWLIST - bytes graficos" },
  { id="sdbytes",  label="SD BYTES - bytes lidos/frame" },
  { id="sdtx",     label="SD TX - transacoes SD" },
  { id="sprites",  label="SPRITES - carregamentos/frame" },
  { id="control",  label="CONTROLE - botoes do gamepad" },
  { id="colors",   label="CORES - paleta e indices" },
  { id="readtext", label="READTEXT - entrada de texto" },
  { id="audio", label="ÁUDIO - música e efeitos sonoros (.lfx)" },
  { id="sfx",  label="SFX - efeitos sonoros .lfx" },
  { id="mouse",    label="MOUSE - arrastar Sonic CPU" },
  { id="system",   label="SISTEMA - memoria, CPU, FPS" },
  { id="util",     label="UTIL - matematica, vetores e colisao" },
  { id="api",      label="API - relatorio novo/legado (Y alterna)" },
  { id="fontes",   label="FONTES - texto e fontes custom" },
  { id="storage", label="STORAGE - save/load, limites e status" },
  { id="imagens",  label="IMAGENS - ui.img, ui.grid, ui.lgf" },
  { id="layout",  label="LAYOUT - ui.layout, Box/Text/Image/Custom (14 exemplos)" },
}

local function clamp_scroll()
  local max_offset = math.max(0, #summary_tests - VISIBLE)
  if summary_index < scroll_offset + 1 then scroll_offset = summary_index - 1 end
  if summary_index > scroll_offset + VISIBLE then scroll_offset = summary_index - VISIBLE end
  if scroll_offset < 0 then scroll_offset = 0 end
  if scroll_offset > max_offset then scroll_offset = max_offset end
end

local function nav_step(dir)
  summary_index = ((summary_index - 1 + dir) % #summary_tests) + 1
  clamp_scroll()
end

function M.reset()
  summary_index = 1
  scroll_offset = 0
  nav_dir, nav_timer = 0, 0
end

function M.update(input, frame)
  ui.cls(0)
  ui.print("SELECAO DE TESTES", 176, 10, 6)
  Utils.panel(174, 34, 292, 194, 8, 6)

  local mx, my, bits = input.mx, input.my, input.bits
  local first = scroll_offset + 1
  local last = math.min(scroll_offset + VISIBLE, #summary_tests)
  local hovered = nil

  for i = first, last do
    local row = i - first
    local y = 42 + row * 16
    if mx >= 180 and mx <= 460 and my >= y - 2 and my <= y + 13 then hovered = i end
    if i == summary_index or i == hovered then
      ui.rectfill(180, y - 2, 460, y + 13, i == hovered and 6 or 3)
    end
    ui.print(string.format("%02d  %s", i, summary_tests[i].label), 184, y, 1)
  end

  ui.print(string.format("ITENS %d-%d/%d", first, last, #summary_tests), 184, 196, 6)
  ui.print("SETA CIMA/BAIXO + A PARA ABRIR", 176, 237, 6)
  ui.print("B OU CLIQUE DIREITO: SALA", 184, 251, 1)

  -- Navegação cíclica + auto-repetição ao segurar.
  local dir = (Utils.held(DOWN) and 1 or 0) - (Utils.held(UP) and 1 or 0)
  if dir ~= 0 then
    if dir ~= nav_dir then nav_dir = dir; nav_timer = 0; nav_step(dir)
    else
      nav_timer = nav_timer + 1
      if nav_timer > NAV_DELAY and (nav_timer - NAV_DELAY) % NAV_RATE == 0 then nav_step(dir) end
    end
  else nav_dir = 0; nav_timer = 0 end

  -- Scroll do mouse move a seleção (janela acompanha).
  local wheel = input.wheel_y or 0
  if wheel ~= 0 then nav_step(wheel > 0 and -1 or 1) end
  if hovered and input.mouse_moved then summary_index = hovered; clamp_scroll() end

  if Utils.pressed(BTN_Z) then
    LupiDebug.begin_test(summary_tests[summary_index].id, "summary")
    return
  end
  if hovered and Utils.mouse_left(bits) and not input.previous_mouse_left then
    LupiDebug.begin_test(summary_tests[hovered].id, "summary")
    return
  end
  if Utils.pressed(BTN_X) then
    LupiDebug.state = "room"
    LupiDebug.active_test = nil
  end
end
return M
