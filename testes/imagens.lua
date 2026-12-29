-- testes/imagens.lua
local Utils = require "utils"
local M = {}

local page = "img"            -- "img" = ui.img/ui.grid | "lgf" = animacao
local anim, anim_err = nil, nil
local cur, acc = 0, 0
local scroll = 0
local nav_dir, nav_timer = 0, 0

local TOP, CARD_H, LIMIT = 36, 72, 208
local BOX_X, BOX_W, BOX_H = 180, 68, 68
local TXT_X = 256

-- ui.img: matriz 8x8 de indices de cor (0..15)
local img_data = {
  { 0, 1, 2, 3, 4, 5, 6, 7 },
  { 1, 0, 1, 2, 3, 4, 5, 6 },
  { 2, 1, 0, 1, 2, 3, 4, 5 },
  { 3, 2, 1, 0, 1, 2, 3, 4 },
  { 4, 3, 2, 1, 0, 1, 2, 3 },
  { 5, 4, 3, 2, 1, 0, 1, 2 },
  { 6, 5, 4, 3, 2, 1, 0, 1 },
  { 7, 6, 5, 4, 3, 2, 1, 0 },
}

-- ui.grid: 4 colunas x 3 linhas, cada numero e um indice de cor
local grid_data = {
  { 1, 2, 3, 4 },
  { 5, 6, 7, 8 },
  { 9, 10, 11, 12 },
}

-- Casos do ui.lgf: nome, parametros e o que DEVE acontecer.
local casos = {
  { nome="1. NORMAL",            z=1, col=0,  w=0,
    params="zoom=1 coluna=0 largura=toda", espera="imagem inteira 64x64" },
  { nome="2. ZOOM 2x",           z=2, col=0,  w=0,
    params="zoom=2 coluna=0 largura=toda", espera="128x128, corta na janela" },
  { nome="3. ZOOM 3x vira 2",    z=3, col=0,  w=0,
    params="zoom=3 coluna=0 largura=toda", espera="clamp 2.0: 128x128, corta na janela" },
  { nome="4. ZOOM 4x vira 2",    z=4, col=0,  w=0,
    params="zoom=4 coluna=0 largura=toda", espera="clamp 2.0: 128x128, corta na janela" },
  { nome="5. ZOOM 0 vira 0.5",   z=0, col=0,  w=0,
    params="zoom=0 (invalido)",            espera="clamp 0.5: metade do tamanho" },
  { nome="6. ZOOM 9 vira 2",     z=9, col=0,  w=0,
    params="zoom=9 (invalido)",            espera="clamp 2.0: maximo da doc" },
  { nome="7. METADE ESQ (2x)",   z=2, col=0,  w=32,
    params="zoom=2 coluna=0 largura=32",   espera="recorte IGNORADO (so 1x): inteiro 2x" },
  { nome="8. METADE DIREITA",    z=1, col=32, w=32,
    params="zoom=1 coluna=32 largura=32",  espera="so a metade direita, 1x" },
  { nome="9. FAIXA CENTRAL(2x)", z=3, col=16, w=16,
    params="zoom=3 coluna=16 largura=16",  espera="clamp 2.0 + recorte IGNORADO: inteiro 2x" },
  { nome="10. LARGURA 0 = TODA", z=1, col=8,  w=0,
    params="zoom=1 coluna=8 largura=0",    espera="da coluna 8 ate o fim" },
  { nome="11. COLUNA NEGATIVA",  z=1, col=-5, w=0,
    params="zoom=1 coluna=-5 (invalida)",  espera="clamp: coluna vira 0" },
  { nome="12. COLUNA FORA (99)", z=1, col=99, w=0, nada=true,
    params="zoom=1 coluna=99 (>= 64)",     espera="NADA desenhado: CORRETO" },
  { nome="13. ZOOM_P5",   z=ZOOM_P5,   col=0, w=0,
    params="zoom=0.5 (ZOOM_P5)",   espera="metade: 32x32" },
  { nome="14. ZOOM_P75",  z=ZOOM_P75,  col=0, w=0,
    params="zoom=0.75 (ZOOM_P75)", espera="48x48" },
  { nome="15. ZOOM_1P25", z=ZOOM_1P25, col=0, w=0,
    params="zoom=1.25 (ZOOM_1P25)", espera="80x80, corta na janela" },
  { nome="16. ZOOM_1P5",  z=ZOOM_1P5,  col=0, w=0,
    params="zoom=1.5 (ZOOM_1P5)",  espera="96x96, corta na janela" },
  { nome="17. ZOOM_1P75", z=ZOOM_1P75, col=0, w=0,
    params="zoom=1.75 (ZOOM_1P75)", espera="112x112, corta na janela" },
}

local function delay_ms(f)
  if type(anim) == "table" and type(anim.delay) == "function" then
    local ok, v = pcall(anim.delay, anim, f)
    if ok and type(v) == "number" and v > 0 then return v end
  end
  return 40
end

function M.reset()
  page = "img"
  cur, acc, scroll = 0, 0, 0
  nav_dir, nav_timer = 0, 0
  anim, anim_err = nil, nil
  if type(ui.load_lgf) ~= "function" then return end
  for _, nome in ipairs({ "sprites/zer0", "sprites/zero copy", "sprites/zero_copy" }) do
    local ok, a = pcall(ui.load_lgf, nome)
    if ok then anim = a; anim_err = nil; break end
    anim_err = tostring(a)
  end
end

local function page_img()
  ui.print("ui.img  -  matriz 8x8, zoom 1", 180, 40, 6)
  if type(ui.img) == "function" then
    ui.img(img_data, 180, 54, 1)
    ui.print("OK", 250, 54, 2)
  else
    ui.print("FALTA", 250, 54, 3)
  end

  ui.print("ui.img  -  mesma matriz, zoom 2", 180, 104, 6)
  if type(ui.img) == "function" then
    ui.img(img_data, 180, 118, 2)
    ui.print("OK", 250, 118, 2)
  else
    ui.print("FALTA", 250, 118, 3)
  end

  ui.print("ui.grid -  4x3 celulas de 16x16", 180, 168, 6)
  if type(ui.grid) == "function" then
    ui.grid(180, 182, 16, 16, grid_data)
    ui.print("OK", 260, 182, 2)
  else
    ui.print("FALTA", 260, 182, 3)
  end

  ui.print("img:  " .. (type(ui.img)  == "function" and "OK" or "FALTA"), 340, 54,  type(ui.img)  == "function" and 2 or 3)
  ui.print("grid: " .. (type(ui.grid) == "function" and "OK" or "FALTA"), 340, 68,  type(ui.grid) == "function" and 2 or 3)
  ui.print("lgf:  " .. (type(ui.lgf)  == "function" and "OK" or "FALTA"), 340, 82,  type(ui.lgf)  == "function" and 2 or 3)
  ui.print("Y: IR PARA ANIMACAO", 340, 95, 6)
end

local function draw_card(c, y)
  ui.rect(BOX_X, y + 2, BOX_X + BOX_W, y + 2 + BOX_H, 8)
  ui.clip(BOX_X + 1, y + 3, BOX_W - 1, BOX_H - 1)
  ui.lgf(anim, BOX_X + 2, y + 4, cur, c.z, c.col, c.w)
  ui.clip()

  ui.print(c.nome,   TXT_X, y + 6,  6)
  ui.print(c.params, TXT_X, y + 22, 1)
  ui.print("esperado:", TXT_X, y + 38, 1)
  ui.print(c.espera, TXT_X, y + 50, c.nada and 6 or 2)
end

local function page_lgf(input)
  if not anim then
    ui.print("load_lgf indisponivel ou falhou", 180, 60, 3)
    if anim_err then ui.print("ver console", 180, 76, 1) end
    ui.print("Y: VOLTAR PARA IMG/GRID", 180, 100, 6)
    return 0
  end

  acc = acc + 1000 / 60
  if acc >= delay_ms(cur) then acc = 0; cur = cur + 1 end

  local visible = math.floor((LIMIT - TOP) / CARD_H)
  local max_scroll = math.max(0, #casos - visible)
  scroll = Utils.clamp(scroll, 0, max_scroll)

  local y, i, last = TOP, scroll + 1, scroll
  while i <= #casos and y + CARD_H <= LIMIT do
    draw_card(casos[i], y)
    y = y + CARD_H; last = i; i = i + 1
  end

  local n = anim.frames or 20
  ui.print(string.format("%dx%d  quadro %02d/%d  delay %dms  loop %s",
    anim.width or 64, anim.height or 64, (cur % n) + 1, n, delay_ms(cur),
    tostring(anim.loop)), 180, 214, 1)
  ui.print(string.format("CASOS %d-%d/%d   WHEEL/SETAS: ROLAR", scroll + 1, last, #casos), 180, 228, 6)
  ui.print("Y: IMG/GRID   B: SAIR", 180, 242, 1)

  local wheel = input.wheel_y or 0
  if wheel > 0 then scroll = Utils.clamp(scroll - 1, 0, max_scroll) end
  if wheel < 0 then scroll = Utils.clamp(scroll + 1, 0, max_scroll) end

  local dir = (Utils.held(DOWN) and 1 or 0) - (Utils.held(UP) and 1 or 0)
  if dir ~= 0 then
    if dir ~= nav_dir then
      nav_dir, nav_timer = dir, 0
      scroll = Utils.clamp(scroll + dir, 0, max_scroll)
    else
      nav_timer = nav_timer + 1
      if nav_timer > 18 and (nav_timer - 18) % 4 == 0 then
        scroll = Utils.clamp(scroll + dir, 0, max_scroll)
      end
    end
  else
    nav_dir, nav_timer = 0, 0
  end
end

function M.update(input, frame)
  ui.cls(0)
  ui.print("IMAGENS / GRID / ANIMACAO", 176, 10, 6)
  ui.print("B: VOLTAR", 404, 10, 1)
  Utils.panel(174, 32, 292, 222, 0, 6)

  if page == "img" then page_img() else page_lgf(input) end

  if Utils.pressed(BTN_Q) then
    page = (page == "img") and "lgf" or "img"
    scroll = 0
    nav_dir, nav_timer = 0, 0
  end
  if Utils.pressed(BTN_X) then
    LupiDebug.state = LupiDebug.test_return_state or "room"
    LupiDebug.active_test = nil
  end
end

return M
