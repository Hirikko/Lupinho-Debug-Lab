-- testes/api.lua
local Utils = require "utils"
local M = {}

local VISIBLE, ROW_H, TOP, DX = 8, 20, 40, 310
local rows, scroll = {}, 0
local nav_dir, nav_timer = 0, 0
local mode = "novo"
local cls_ok = false
local spr16, tile16, map_layer = nil, nil, nil
local sprites_ok = false

local function has(f) return type(f) == "function" end
local function novo() return mode == "novo" end

local function load_assets()
  spr16, tile16, map_layer = nil, nil, nil
  pcall(require, "sprites")
  sprites_ok = (type(Sprites) == "table")
  if not sprites_ok then return end
  if type(Sprites.img)=="table" and type(Sprites.img.items)=="table"
     and type(Sprites.img.items.star)=="table" then
    spr16 = Sprites.img.items.star.strsml1
  end
  if not spr16 and type(Sprites.find)=="function" then
    local ok,s = pcall(Sprites.find,"strsml1"); if ok then spr16=s end
  end
  if type(Sprites.tilemap)=="table" then tile16 = Sprites.tilemap["tilemap.sunny.1"] end
  if not tile16 and type(Sprites.find)=="function" then
    local ok,t = pcall(Sprites.find,"tilemap.sunny.1"); if ok then tile16=t end
  end
  if tile16 then
    map_layer = {
      metadata = { width=8, height=1, tile_size=16 },
      tilesets = { FG = "tilemap.sunny.1" },
      FG = { [1]=0,[2]=1,[3]=2,[4]=3,[5]=4,[6]=5,[7]=6,[8]=7 },
    }
  end
end

local function build()
  local r = {}
  local function sec(t) r[#r+1]={sec=t} end
  local function shape(name, fn, draw, h)
    r[#r+1]={ name=name, status=has(fn) and "OK" or "FALTA", draw=has(fn) and draw or nil, h=h }
  end
  local function info(name, ok, note) r[#r+1]={ name=name, status=ok and "OK" or "FALTA", note=note } end
  local function noop(name, fn, call)
    r[#r+1] = { name=name, status = has(fn) and "NO-OP" or "FALTA",
                note = "ausente no modo novo",
                draw = has(fn) and function(x,y)
                  if call then pcall(call) end
                  ui.print("chamado: nao desenha", x, y+3, 6)
                end or nil }
  end

  sec("FORMAS")
  r[#r+1]={ name="ui.cls()", status=cls_ok and "OK" or "FALTA", note="sem arg = cor 1" }
  shape("ui.line", ui.line, function(x,y) for i=0,2 do ui.line(x+i*45,y+12,x+i*45+32,y,6) end end)
  shape("ui.rect", ui.rect, function(x,y) for i=0,2 do ui.rect(x+i*45,y,x+i*45+30,y+12,2) end end)
  shape("ui.rectfill", ui.rectfill, function(x,y) for i=0,2 do ui.rectfill(x+i*45,y,x+i*45+30,y+12,4) end end)
  shape("ui.circ", ui.circ, function(x,y) for i=0,2 do ui.circ(x+12+i*45,y+6,6,3) end end)
  shape("ui.circfill", ui.circfill, function(x,y) for i=0,2 do ui.circfill(x+12+i*45,y+6,6,5) end end)
  shape("ui.trisfill", ui.trisfill, function(x,y) for i=0,2 do local b=x+i*45; ui.trisfill(b,y+12,b+15,y,b+30,y+12,6) end end)
  shape("ui.fillp", ui.fillp, function(x,y)
    ui.fillp(0xAA,0x55,0xAA,0x55,0xAA,0x55,0xAA,0x55); ui.rectfill(x,y,x+130,y+12,2); ui.fillp()
  end)
  shape("ui.clip", ui.clip, function(x,y)
    ui.clip(x,y,60,13); ui.rectfill(x,y,x+130,y+12,4); ui.clip(); ui.rect(x,y,x+130,y+12,8)
  end)
  shape("ui.camera", ui.camera, function(x,y) ui.camera(20,0); ui.line(x,y+12,x+110,y,6); ui.camera() end)

  sec("IMAGENS")
  shape("ui.spr", ui.spr, function(x,y)
    if not spr16 then return end
    ui.print("NORMAL", x-10, y, 1); ui.print("FLIP X", x+35, y, 1)
    ui.spr(spr16, x,    y+10, false, false)
    ui.spr(spr16, x+45, y+10, true,  false)
    if novo() then
      ui.print("FLIP Y", x+80, y, 1)
      ui.spr(spr16, x+90, y+10, false, true)
    end
  end, 38)
  -- Flip com a estrela (1 tile, garantidamente nao-vazia): prova args 5/6 e bits.
  shape("ui.tile", ui.tile, function(x,y)
    if not spr16 then return end
    ui.print("NORMAL", x-10, y, 1)
    ui.print("FLIP X", x+35, y, 1)
    ui.print("FLIP Y", x+80, y, 1)
    ui.tile(spr16, 0,    x,    y+10, false, false)  -- forma da doc (args)
    ui.tile(spr16, 1024, x+45, y+10)                -- compat bit X
    ui.tile(spr16, 2048, x+90, y+10)                -- compat bit Y
  end, 38)
  -- ui.map com flip: mesma estrela via tilesets (chave "strsml1").
  shape("ui.map", ui.map, function(x,y)
    if not map_layer then return end
    ui.print("N   FX  FY  FXY", x, y, 1)
    map_layer.metadata.width = 4
    map_layer.tilesets = { FG = "strsml1" }
    map_layer.FG = { [1]=0, [2]=1024, [3]=2048, [4]=3072 }
    ui.map(map_layer, x, y+10)
  end, 38)
  -- Tira de contato do tilemap real (tiles 1-8); buracos = tiles vazios, ok.
  shape("tilemap 1-8", ui.tile, function(x,y)
    if not tile16 then return end
    for i=1,8 do ui.tile(tile16, i, x+(i-1)*16, y+4) end
  end, 26)
  info("ui.grid", has(ui.grid))
  info("ui.img", has(ui.img))
  info("ui.lgf", has(ui.lgf) and has(ui.load_lgf), "gif->lgf via codec")

  sec("TEXTO")
  info("text_width", has(ui.text_width))
  info("reg_font", has(ui.register_font))

  sec("ENTRADA")
  shape("ui.btn", ui.btn, function(x,y)
    ui.rectfill(x,y,x+20,y+12, ui.btn(BTN_Z) and 2 or 8); ui.print("segure A", x+30, y+3, 1)
  end)
  shape("ui.btnp", ui.btnp, function(x,y)
    ui.rectfill(x,y,x+20,y+12, ui.btnp(BTN_Z) and 6 or 8); ui.print("toque A", x+30, y+3, 1)
  end)
  shape("ui.mouse", ui.mouse, function(x,y,input)
    ui.print(string.format("%d,%d w%d", input.mx, input.my, input.wheel_y or 0), x, y+3, 6)
  end)
  shape("ui.peektext", ui.peektext, function(x,y) ui.print("peek="..tostring(ui.peektext() or "-"), x, y+3, 6) end)
  info("ui.readtext", has(ui.readtext), "consome char")
  shape("ui.stat", ui.stat, function(x,y) ui.print(string.format("fps %.0f", ui.stat(7)), x, y+3, 6) end)

  sec("GRUPOS")
  info("util", type(util)=="table", "17 funcoes")
  info("music", type(music)=="table")
  info("ui.layout", has(ui.layout))

  sec("CONSTANTES")
  info("ZOOM_*", ZOOM_1X~=nil, "1X="..tostring(ZOOM_1X))
  info("ALIGN_*", ALIGN_CENTER~=nil, "C="..tostring(ALIGN_CENTER))
  info("LEFT_TO_RIGHT", LEFT_TO_RIGHT~=nil, "direcao layout")
  info("CH_1/CH_ALL", CH_1~=nil and CH_ALL~=nil)

  sec("NOMES ANTIGOS")
  shape("draw_line", ui.draw_line, function(x,y) for i=0,2 do ui.draw_line(x+i*45,y+12,x+i*45+32,y,6) end end)
  shape("draw_rect", ui.draw_rect, function(x,y) for i=0,2 do ui.draw_rect(x+i*45,y,30,12,false,2) end end)
  shape("draw_rect f", ui.draw_rect, function(x,y) for i=0,2 do ui.draw_rect(x+i*45,y,30,12,true,4) end end)
  shape("draw_circle", ui.draw_circle, function(x,y) for i=0,2 do ui.draw_circle(x+12+i*45,y+6,6,false,3,true,3) end end)
  shape("draw_circle f", ui.draw_circle, function(x,y) for i=0,2 do ui.draw_circle(x+12+i*45,y+6,6,true,5,false,5) end end)
  info("draw_text", has(ui.draw_text), "virou ui.print")
  local pal_stub = { 0x0000, 0x7FFF }
  noop("draw_sprite", ui.draw_sprite, function() ui.draw_sprite(0, 0, 0, 8) end)
  noop("set_pallet", ui.set_pallet, function() ui.set_pallet(0, 2, pal_stub) end)
  noop("preload_sheet", ui.preload_spritesheet, function() ui.preload_spritesheet(0) end)
  info("sys.*", type(sys)=="table", "input antigo")
  info("SpriteSheets", type(SpriteSheets)=="table", "virou Sprites")

  sec("DIAGNOSTICO")
  info("Sprites", sprites_ok, sprites_ok and "carregado" or "NAO carregado")
  info("spr16", spr16~=nil, spr16 and "ok" or "nil")
  info("tile16", tile16~=nil, tile16 and "ok" or "nil")
  return r
end

function M.restore()
  if mode ~= "novo" and type(ui.__dev_set_firmware) == "function" then
    ui.__dev_set_firmware("0.7.5")
  end
  mode = "novo"
end

function M.reset()
  M.restore()
  cls_ok = pcall(ui.cls)
  load_assets()
  rows = build()
  scroll = 0
  nav_dir, nav_timer = 0, 0
end

function M.update(input, frame)
  if #rows == 0 then rows = build() end
  local max_scroll = math.max(0, #rows - 1)
  scroll = Utils.clamp(scroll, 0, max_scroll)

  ui.cls(0)
  ui.print("API ["..mode:upper().."]", 176, 8, 6)
  ui.print("Y:ALTERNA  WHEEL/SETAS:ROLAR  B:SAIR", 176, 20, 1)
  Utils.panel(174, 32, 292, 176, 0, 6)

  local y, i, last = TOP, scroll + 1, scroll
  while i <= #rows do
    local r = rows[i]
    local h = r.h or ROW_H
    if y + h > 206 then break end
    if r.sec then
      ui.print("-- "..r.sec.." --", 180, y+3, 6)
    else
      local c = 3
      if r.status=="OK" then c=2 elseif r.status=="NO-OP" then c=6 end
      ui.print(string.format("%-13s %s", r.name, r.status), 180, y+3, c)
      if r.draw then r.draw(DX, y, input, frame)
      elseif r.note then ui.print(r.note, DX, y+3, 1) end
    end
    y = y + h; last = i; i = i + 1
  end

  Utils.panel(174, 212, 292, 34, 0, 6)
  ui.print(string.format("ITENS %d-%d/%d", scroll+1, last, #rows), 180, 218, 2)
  ui.print("VERDE=OK AMARELO=NO-OP VERMELHO=FALTA", 180, 232, 1)

  local wheel = input.wheel_y or 0
  if wheel > 0 then scroll = Utils.clamp(scroll-1, 0, max_scroll) end
  if wheel < 0 then scroll = Utils.clamp(scroll+1, 0, max_scroll) end
  local dir = (Utils.held(DOWN) and 1 or 0) - (Utils.held(UP) and 1 or 0)
  if dir ~= 0 then
    if dir ~= nav_dir then nav_dir, nav_timer = dir, 0; scroll = Utils.clamp(scroll+dir,0,max_scroll)
    else nav_timer = nav_timer + 1
      if nav_timer > 18 and (nav_timer-18)%4 == 0 then scroll = Utils.clamp(scroll+dir,0,max_scroll) end
    end
  else nav_dir, nav_timer = 0, 0 end

  if Utils.pressed(BTN_Q) and type(ui.__dev_set_firmware)=="function" then
    mode = novo() and "legado" or "novo"
    ui.__dev_set_firmware(novo() and "0.7.5" or "legacy")
    cls_ok = pcall(ui.cls)
    rows = build()
    scroll = Utils.clamp(scroll, 0, math.max(0,#rows-1))
  end

  if Utils.pressed(BTN_X) then
    M.restore()
    LupiDebug.state = LupiDebug.test_return_state or "room"
    LupiDebug.active_test = nil
  end
end

return M
