-- testes/storage.lua
local Utils = require "utils"
local M = {}

local slot = 1
local last_saved = nil
local last_loaded = nil
local message = ""
local message_time = 0
local persist_phase = 0   -- 0=idle, 1=gravado aguardando reload, 2=lido após reload

local function S() return type(storage) == "table" end

local function set_msg(msg)
  message = msg
  message_time = 240  -- 4 segundos a 60 FPS
end

local function data_for_slot(s)
  return {
    slot = s,
    score = 1000 * s + 42,
    level = s * 2 + 1,
    name = "Player " .. s,
    items = { s, s*2, s*3, s*4 },
    flag = (s % 2 == 0),
    ts = math.floor(frame_counter or 0)
  }
end

local function data_summary(d)
  if type(d) ~= "table" then return tostring(d) end
  return string.format("slot=%d score=%s level=%s name=%s flag=%s ts=%s",
    tostring(d.slot), tostring(d.score), tostring(d.level),
    tostring(d.name), tostring(d.flag), tostring(d.ts))
end

local function data_matches(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  return a.slot == b.slot and a.score == b.score and a.level == b.level
    and a.name == b.name and a.flag == b.flag and a.ts == b.ts
    and type(a.items) == "table" and type(b.items) == "table"
    and #a.items == #b.items
end

local function do_save()
  if not S() then set_msg("storage ausente"); return end
  local data = data_for_slot(slot)
  local ok, why = storage.save(data, slot)
  if ok then
    last_saved = data
    set_msg(string.format("Slot %d: salvo (score=%d)", slot, data.score))
  else
    set_msg("Erro save: " .. tostring(why))
  end
end

local function do_load()
  if not S() then set_msg("storage ausente"); return end
  local data, why = storage.load(slot)
  if data then
    last_loaded = data
    set_msg(string.format("Slot %d: lido (score=%s)", slot, tostring(data.score)))
  else
    last_loaded = nil
    set_msg("Load: " .. tostring(why))
  end
end

local function do_delete()
  if not S() then set_msg("storage ausente"); return end
  local ok, why = storage.delete(slot)
  if ok then
    last_loaded = nil
    set_msg("Slot " .. slot .. ": deletado")
  else
    set_msg("Delete: " .. tostring(why))
  end
end

local function do_save_all()
  if not S() then set_msg("storage ausente"); return end
  local fails = {}
  for s = 1, 8 do
    local ok, why = storage.save(data_for_slot(s), s)
    if not ok then table.insert(fails, s .. ":" .. tostring(why)) end
  end
  if #fails == 0 then
    persist_phase = 1
    set_msg("8 slots gravados! Agora: 1) SAVE verde no site  2) F5  3) LOAD azul  4) Y")
  else
    set_msg("Falhas: " .. table.concat(fails, " "))
  end
end

local function do_verify_all()
  if not S() then set_msg("storage ausente"); return end
  local fails = {}
  for s = 1, 8 do
    local data, why = storage.load(s)
    local expected = data_for_slot(s)
    if not data then
      table.insert(fails, s .. ":" .. tostring(why))
    elseif not data_matches(data, expected) then
      table.insert(fails, s .. ":dados divergem")
    end
  end
  if #fails == 0 then
    persist_phase = 2
    set_msg("TODOS OS 8 SLOTS OK - persistencia validada!")
  else
    set_msg("Falhas: " .. table.concat(fails, " "))
  end
end

local function do_limits()
  if not S() then set_msg("storage ausente"); return end
  local errors = {}
  -- too_large
  local big = {}; for i = 1, 10000 do big[i] = 0x7FFFFFFF end
  local ok, why = storage.save(big, 1)
  if ok or why ~= "too_large" then table.insert(errors, "too_large") end
  -- profundidade 16 ok
  local deep, cur = {}, nil; deep = cur or {}; cur = deep
  for i = 1, 15 do cur.child = {}; cur = cur.child end
  ok, why = storage.save(deep, 1); if not ok then table.insert(errors, "prof16") end
  -- profundidade 17 erro
  deep = {}; cur = deep
  for i = 1, 16 do cur.child = {}; cur = cur.child end
  ok = pcall(storage.save, deep, 1); if ok then table.insert(errors, "prof17") end
  -- metatable
  ok = pcall(storage.save, setmetatable({}, {__index={}}), 1)
  if ok then table.insert(errors, "meta") end
  -- ciclo
  local cy = {}; cy.self = cy
  ok = pcall(storage.save, cy, 1); if ok then table.insert(errors, "ciclo") end
  -- funcao
  ok = pcall(storage.save, {f=function() end}, 1); if ok then table.insert(errors, "func") end
  -- slot invalido
  ok = pcall(storage.save, {}, 0); if ok then table.insert(errors, "slot0") end
  ok = pcall(storage.save, {}, 9); if ok then table.insert(errors, "slot9") end

  if #errors == 0 then set_msg("Todos os limites: OK")
  else set_msg("Falhas: " .. table.concat(errors, ", ")) end
end

function M.reset()
  slot = 1; last_saved = nil; last_loaded = nil
  message = ""; message_time = 0; persist_phase = 0
end

function M.update(input, frame)
  frame_counter = frame

  ui.cls(0)
  ui.print("STORAGE (0.7.5)", 176, 8, 6)
  ui.print(S() and "storage OK" or "storage AUSENTE", 372, 8, S() and 2 or 3)
  Utils.panel(174, 26, 292, 190, 0, 6)

  -- Seletor de slots
  ui.print("Slot:", 180, 32, 6)
  for s = 1, 8 do
    local x = 222 + (s - 1) * 28
    local y = 32
    local bg = (s == slot) and 2 or 8
    ui.rectfill(x - 10, y - 2, x + 10, y + 10, bg)
    ui.rect(x - 10, y - 2, x + 10, y + 10, 1)
    ui.print(tostring(s), x - 3, y, 1)
  end

  -- Último save
  ui.print("Salvo:", 180, 50, 6)
  if last_saved then ui.print(data_summary(last_saved), 180, 62, 2)
  else ui.print("(nada)", 180, 62, 8) end

  -- Último load
  ui.print("Lido:", 180, 78, 6)
  if last_loaded then ui.print(data_summary(last_loaded), 180, 90, 1)
  else ui.print("(nada)", 180, 90, 8) end

  -- Fase do teste de persistência
  ui.print("Persistencia:", 180, 108, 6)
  local ptxt, pcol = "idle (pressione X para gravar 8 slots)", 8
  if persist_phase == 1 then
    ptxt = "AGUARDA: SAVE no site -> F5 -> LOAD -> Y"; pcol = 6
  elseif persist_phase == 2 then
    ptxt = "VALIDADO: 8 slots persistiram!"; pcol = 2
  end
  ui.print(ptxt, 180, 120, pcol)

  -- Mensagem
  if message_time > 0 then
    message_time = message_time - 1
    ui.rectfill(178, 138, 458, 150, 8)
    ui.print(message, 182, 141, 6)
  end

  -- Controles
  Utils.panel(174, 220, 292, 44, 0, 6)
  ui.print("A:SAVE  B:LOAD  Y:DEL  X:GRAVAR 8  Q:LER 8  L+R:LIM", 180, 226, 1)
  ui.print("BAIXO+B: VOLTAR", 180, 240, 1)

  -- Input
  if Utils.pressed(LEFT)  then slot = slot - 1; if slot < 1 then slot = 8 end end
  if Utils.pressed(RIGHT) then slot = slot + 1; if slot > 8 then slot = 1 end end

  if Utils.pressed(BTN_Z) then do_save() end           -- A
  if Utils.pressed(BTN_X) and not Utils.held(DOWN) then do_load() end  -- B
  if Utils.pressed(BTN_Q) then do_delete() end          -- Y
  if Utils.pressed(BTN_E) then do_save_all() end        -- X = gravar 8
  if Utils.held(BTN_F) and Utils.pressed(BTN_G) then    -- L+R = testar limites
    do_limits()
  end

  -- Clique nos slots
  local mx, my = input.mx, input.my
  if input.left_now and not input.previous_mouse_left then
    for s = 1, 8 do
      local x = 222 + (s - 1) * 28
      local y = 32
      if mx >= x - 10 and mx <= x + 10 and my >= y - 2 and my <= y + 10 then
        slot = s
      end
    end
  end

  -- Voltar
  if Utils.pressed(BTN_X) and Utils.held(DOWN) then
    LupiDebug.state = LupiDebug.test_return_state or "room"
    LupiDebug.active_test = nil
  end
end

return M
