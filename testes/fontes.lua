-- testes/fontes.lua
local Utils = require "utils"
local M = {}
local custom_slot = nil
local sample_text = "Lupi 0.7.5 - Fontes"
local measured = 0
local view = "main"          -- "main" | "accents"
local acc_cursor = 0         -- 0..223 (cp 32..255)
local ACC_COLS, ACC_ROWS = 16, 14

-- base 5x6 (row-major, bit4 = coluna da esquerda)
local BASE = {
  [" "] = {0,0,0,0,0,0},           ["-"] = {0,0,0x1F,0,0,0},
  ["."] = {0,0,0,0,0x06,0x06},     ["0"] = {0x0E,0x11,0x13,0x15,0x19,0x0E},
  ["5"] = {0x1F,0x10,0x1E,0x01,0x01,0x1E}, ["7"] = {0x1F,0x01,0x02,0x04,0x08,0x08},
  L = {0x10,0x10,0x10,0x10,0x10,0x1F}, U = {0x11,0x11,0x11,0x11,0x11,0x0E},
  P = {0x1E,0x11,0x11,0x1E,0x10,0x10}, I = {0x0E,0x04,0x04,0x04,0x04,0x0E},
  F = {0x1F,0x10,0x10,0x1E,0x10,0x10}, O = {0x0E,0x11,0x11,0x11,0x11,0x0E},
  N = {0x11,0x19,0x15,0x13,0x11,0x11}, T = {0x1F,0x04,0x04,0x04,0x04,0x04},
  E = {0x1F,0x10,0x10,0x1E,0x10,0x1F}, C = {0x0E,0x11,0x10,0x10,0x11,0x0E},
  R = {0x1E,0x11,0x11,0x1E,0x15,0x11}, V = {0x11,0x11,0x11,0x11,0x0A,0x04},
  A = {0x0E,0x11,0x11,0x1F,0x11,0x11}, S = {0x0E,0x10,0x0E,0x01,0x11,0x0E},
}
local function to_bits(v, w) local t={} for c=1,w do t[c]=(v>>(w-c))&1 end return t end
local function from_bits(t, w) local v=0 for c=1,w do v=(v<<1)|t[c] end return v end
local function upscale(rows, w, h)
  local out={} for _,r in ipairs(rows) do
    local t=to_bits(r,w); local e={}
    for c=1,w do e[2*c-1]=t[c]; e[2*c]=t[c] end
    local v=from_bits(e,2*w); out[#out+1]=v; out[#out+1]=v
  end
  return out, 2*w, 2*h
end
local function smooth(rows, w, h)
  local g={} for r=1,h do g[r]=to_bits(rows[r],w) end
  local out={}
  for r=1,h do local t={}
    for c=1,w do
      local n = g[r][c]
        + (r>1   and g[r-1][c] or 0) + (r<h and g[r+1][c] or 0)
        + (c>1   and g[r][c-1] or 0) + (c<w and g[r][c+1] or 0)
      t[c] = (n>=3) and 1 or 0
    end
    out[r]=from_bits(t,w)
  end
  return out
end
local glyphs, widths = {}, {}
for cp=32,255 do widths[cp-32+1]=0 end
local function cp_of(ch) return ch:byte() - 32 end
for ch, rows in pairs(BASE) do
  local u, uw, uh = upscale(rows, 5, 6)
  u = smooth(u, uw, uh)
  glyphs[cp_of(ch)] = u
  widths[cp_of(ch)+1] = uw
end
local curved_font = { height = 12, spacing = 1, widths = widths, glyphs = glyphs }

-- Monta a sequência UTF-8 de um codepoint 32..255 (Latin-9).
local function utf8_cp(cp)
  if cp < 0x80 then return string.char(cp) end
  return string.char(0xC0 | (cp >> 6), 0x80 | (cp & 0x3F))
end

function M.reset()
    custom_slot = nil
    view = "main"
    acc_cursor = 0
    if type(ui.register_font) == "function" then
        local ok, slot_or_err = pcall(ui.register_font, curved_font)
        if ok then custom_slot = slot_or_err
        else ui.log("register_font falhou: "..tostring(slot_or_err)) end
    end
    measured = (type(ui.text_width) == "function")
        and ui.text_width(sample_text, 0) or 0
end

local function draw_accents(input, frame)
    ui.cls(0)
    ui.print("ACENTOS LATIN-9 (fonte embutida)", 176, 8, 6)
    ui.print("L: VOLTAR  |  SETAS: CURSOR", 372, 8, 1)

    local ox, oy, cw, chh = 178, 22, 18, 14
    for i = 0, 223 do
        local cp = 32 + i
        local col = i % ACC_COLS
        local row = math.floor(i / ACC_COLS)
        local x = ox + col * cw
        local y = oy + row * chh
        if i == acc_cursor then
            ui.rectfill(x - 1, y - 1, x + cw - 1, y + chh - 2, 3)
        end
        ui.print(utf8_cp(cp), x + 6, y + 3, i == acc_cursor and 7 or 1, 0)
    end

    -- rodapé: glifo grande + codepoint
    local cp = 32 + acc_cursor
    local s = utf8_cp(cp)
    ui.rectfill(176, 222, 464, 262, 8)
    ui.rect(176, 222, 464, 262, 6)
    ui.print(s, 188, 228, 7, 0)              -- 1x
    ui.print(s, 188 + 12, 228, 7, 0)         -- lado a lado p/ leitura
    ui.print(string.format("U+%04X   decimal %d   hex %02X", cp, cp, cp), 230, 232, 2)
    ui.print(string.format("text_width('%s') = %d px", s,
        (type(ui.text_width)=="function") and ui.text_width(s,0) or 0), 230, 246, 1)

    -- navegação
    if Utils.pressed(LEFT)  then acc_cursor = (acc_cursor - 1) % 224 end
    if Utils.pressed(RIGHT) then acc_cursor = (acc_cursor + 1) % 224 end
    if Utils.pressed(UP)    then acc_cursor = (acc_cursor - ACC_COLS) % 224 end
    if Utils.pressed(DOWN)  then acc_cursor = (acc_cursor + ACC_COLS) % 224 end
    -- mouse move o cursor
    local mx, my = input.mx, input.my
    if mx >= ox and my >= oy and mx < ox + ACC_COLS*cw and my < oy + ACC_ROWS*chh then
        local col = math.floor((mx - ox) / cw)
        local row = math.floor((my - oy) / chh)
        local idx = row * ACC_COLS + col
        if idx >= 0 and idx < 224 then acc_cursor = idx end
    end
    if Utils.pressed(BTN_F) then view = "main" end
    if Utils.pressed(BTN_X) and Utils.held(DOWN) then
        LupiDebug.state = LupiDebug.test_return_state or "room"
        LupiDebug.active_test = nil
    end
end

function M.update(input, frame)
    if view == "accents" then draw_accents(input, frame); return end

    ui.cls(0)
    ui.print("FONTES (0.7.5)", 176, 10, 6)
    ui.print("L: ACENTOS  |  X: VOLTAR", 320, 10, 1)
    Utils.panel(174, 34, 292, 200, 8, 6)

    ui.print("FONTE EMBUTIDA (slot 0)", 180, 42, 6)
    ui.print(sample_text, 180, 56, 1, 0)
    if type(ui.text_width) == "function" then
        local w0 = ui.text_width(sample_text, 0)
        ui.print("text_width(slot 0) = "..w0.."px", 180, 72, 2)
        ui.rectfill(180, 86, 180 + w0, 88, 2)
    else
        ui.print("text_width: FALTA", 180, 72, 3)
    end

    ui.print("FONTE CUSTOM (10x12)", 180, 100, 6)
    if custom_slot then
        ui.print(sample_text:upper(), 180, 114, 1, custom_slot)
        if type(ui.text_width) == "function" then
            local wc = ui.text_width(sample_text:upper(), custom_slot)
            ui.print("text_width(slot "..custom_slot..") = "..wc.."px", 180, 130, 2)
            ui.rectfill(180, 144, 180 + wc, 146, 2)
        end
    else
        if type(ui.register_font) == "function" then
            ui.print("register_font: ERRO AO REGISTRAR", 180, 114, 3)
        else
            ui.print("register_font: FALTA (modo legado)", 180, 114, 3)
        end
    end

    ui.print("register_font: "..(type(ui.register_font)=="function" and "OK" or "FALTA"),
        180, 170, type(ui.register_font)=="function" and 2 or 3)
    ui.print("text_width:    "..(type(ui.text_width)=="function" and "OK" or "FALTA"),
        180, 184, type(ui.text_width)=="function" and 2 or 3)
    ui.print("print 5 args:  OK", 180, 198, 2)

    if Utils.pressed(BTN_F) then view = "accents" end
    if Utils.pressed(BTN_X) then
        LupiDebug.state = LupiDebug.test_return_state or "room"
        LupiDebug.active_test = nil
    end
end
return M
