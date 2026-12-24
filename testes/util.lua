-- testes/util.lua
local Utils = require "utils"
local M = {}

local selected_index = 1
local scroll_offset = 0
local VISIBLE = 9
local NAV_DELAY, NAV_RATE = 20, 4
local nav_dir, nav_timer = 0, 0
local results = {}

-- calc = conta curta exibida na linha; expr/expect = detalhe + log.
local test_cases = {
  { label="MAT clamp", calc="clamp(5,10,0)=5", expr="util.clamp(5, 10, 0)", expect="5",
    run=function() assert(util.clamp(5,10,0)==5,"clamp nao normalizou limites") end },
  { label="MAT round", calc="round(2.5)=3 round(-2.5)=-2", expr="util.round(2.5) / util.round(-2.5)", expect="3 / -2",
    run=function() assert(util.round(2.5)==3 and util.round(-2.5)==-2,"round incorreto") end },
  { label="MAT wrap", calc="wrap(7,0,5)=2", expr="util.wrap(7, 0, 5)", expect="2",
    run=function() assert(util.wrap(7,0,5)==2,"wrap deveria dar 2") end },
  { label="MAT approach", calc="approach(0,10,3)=3", expr="util.approach(0, 10, 3)", expect="3",
    run=function() assert(util.approach(0,10,3)==3,"approach deveria dar 3") end },
  { label="MAT flash", calc="flash(0,2)=true", expr="util.flash(0, 2)", expect="true",
    run=function() assert(util.flash(0,2)==true,"flash(0,2) deveria ser true") end },
  { label="VET vec_from_angle", calc="vec_from_angle(pi/2,2)=(0,2)", expr="util.vec_from_angle(math.pi/2, 2)", expect="(0, 2)",
    run=function() local v=util.vec_from_angle(math.pi/2,2)
      assert(type(v)=="table" and math.abs(v.x)<1e-4 and math.abs(v.y-2)<1e-4,"vetor ~(0,2)") end },
  { label="VET vec_dist_sq", calc="vec_dist_sq((0,0),(3,4))=25", expr="util.vec_dist_sq({0,0},{3,4})", expect="25",
    run=function() assert(util.vec_dist_sq({x=0,y=0},{x=3,y=4})==25,"dist_sq=25") end },
  { label="COL rect_overlap", calc="rect_overlap(...)=true", expr="rect_overlap({0,0,4,4},{2,2,4,4})", expect="true",
    run=function() assert(util.rect_overlap({x=0,y=0,w=4,h=4},{x=2,y=2,w=4,h=4}),"sobrepor") end },
  { label="COL circ_rect_overlap", calc="circ_rect_overlap(...)=false", expr="circ_rect_overlap({7,7,2},{0,0,4,4})", expect="false",
    run=function() assert(util.circ_rect_overlap({x=7,y=7,r=2},{x=0,y=0,w=4,h=4})==false,"nao sobrepor") end },
  { label="COL point_in_rect erro", calc="point_in_rect({x=1})=erro y", expr="point_in_rect({x=1}, {0,0,2,2})", expect="erro campo y",
    run=function() local ok,err=pcall(util.point_in_rect,{x=1},{x=0,y=0,w=2,h=2})
      assert(not ok and tostring(err):find("y",1,true),"erro deve nomear y") end },
  { label="MAT sign", calc="sign(-3/0/4)=-1/0/1", expr="util.sign(-3)/sign(0)/sign(4)", expect="-1 / 0 / 1",
    run=function() assert(util.sign(-3)==-1 and util.sign(0)==0 and util.sign(4)==1,"sign") end },
  { label="MAT lerp", calc="lerp(0,10,0.5)=5", expr="util.lerp(0, 10, 0.5)", expect="5",
    run=function() assert(util.lerp(0,10,0.5)==5,"lerp=5") end },
  { label="MAT remap", calc="remap(5,0,10,0,100)=50", expr="util.remap(5, 0, 10, 0, 100)", expect="50",
    run=function() assert(util.remap(5,0,10,0,100)==50,"remap=50") end },
  { label="MAT wrap nunca=max", calc="wrap(5,0,5)=0", expr="util.wrap(5, 0, 5)", expect="0",
    run=function() assert(util.wrap(5,0,5)==0,"wrap(5,0,5)=0") end },
  { label="MAT flash toggle", calc="flash(0,2)=T flash(15,2)=F", expr="util.flash(0,2) / util.flash(15,2)", expect="true / false",
    run=function() assert(util.flash(0,2)==true and util.flash(15,2)==false,"flash inverte 15f@2hz") end },
  { label="VET vec_normalize", calc="vec_normalize((3,4))=(.6,.8)", expr="util.vec_normalize({3,4})", expect="(0.6, 0.8)",
    run=function() local v=util.vec_normalize({x=3,y=4})
      assert(math.abs(v.x-0.6)<1e-6 and math.abs(v.y-0.8)<1e-6,"normalize")
      local z=util.vec_normalize({x=0,y=0}); assert(z.x==0 and z.y==0,"zero")
      local o={}; util.vec_normalize({x=0,y=5},o); assert(o.y==1,"saida") end },
  { label="VET vec_dist", calc="vec_dist((0,0),(3,4))=5", expr="util.vec_dist({0,0},{3,4})", expect="5",
    run=function() assert(util.vec_dist({x=0,y=0},{x=3,y=4})==5,"dist=5") end },
  { label="COL point_in_circ", calc="point_in_circ((1,1),c)=true", expr="point_in_circ({1,1},{0,0,r2})", expect="true",
    run=function() assert(util.point_in_circ({x=1,y=1},{x=0,y=0,r=2}),"dentro")
      assert(not util.point_in_circ({x=9,y=9},{x=0,y=0,r=2}),"fora") end },
  { label="COL circ_overlap", calc="circ_overlap(c,c)=true", expr="circ_overlap({0,0,2},{3,0,2})", expect="true",
    run=function() assert(util.circ_overlap({x=0,y=0,r=2},{x=3,y=0,r=2}),"sobrepor")
      assert(not util.circ_overlap({x=0,y=0,r=1},{x=9,y=0,r=1}),"separados") end },
}

local function clamp_scroll()
  local max_offset = math.max(0, #test_cases - VISIBLE)
  if selected_index < scroll_offset + 1 then scroll_offset = selected_index - 1 end
  if selected_index > scroll_offset + VISIBLE then scroll_offset = selected_index - VISIBLE end
  if scroll_offset < 0 then scroll_offset = 0 end
  if scroll_offset > max_offset then scroll_offset = max_offset end
end

local function nav_step(dir)
  selected_index = ((selected_index - 1 + dir) % #test_cases) + 1
  clamp_scroll()
end

local function log_case(i, ok, err)
  local t = test_cases[i]
  ui.log(string.format("[util] %02d %-20s %s => %s [%s]",
    i, t.label, t.expr, t.expect, ok and "OK" or ("FALHOU: " .. tostring(err))))
end

local function run_one(index)
  local ok, err = pcall(test_cases[index].run)
  results[index] = { ok = ok, message = ok and "OK" or tostring(err) }
  log_case(index, ok, err)
end

local function run_all()
  results = {}
  ui.log(string.format("[util] === %d contas util (firmware 0.6.8) ===", #test_cases))
  for i = 1, #test_cases do run_one(i) end
  local passed = 0
  for i = 1, #test_cases do if results[i].ok then passed = passed + 1 end end
  ui.log(string.format("[util] RESULTADO: %d/%d passaram", passed, #test_cases))
end

function M.reset()
  selected_index = 1
  scroll_offset = 0
  nav_dir, nav_timer = 0, 0
  run_all()
end

function M.update(input, frame)
  if #results == 0 then run_all() end

  ui.cls(0)
  ui.print("TESTE DA API UTIL", 176, 10, 6)
  ui.print("Cada linha = uma conta real da API util", 176, 24, 1)
  Utils.panel(174, 38, 292, 190, 8, 6)

  local first = scroll_offset + 1
  local last = math.min(scroll_offset + VISIBLE, #test_cases)
  local passed = 0
  for i = 1, #test_cases do if results[i] and results[i].ok then passed = passed + 1 end end

  for i = first, last do
    local row = i - first
    local y = 47 + row * 17
    local r = results[i]
    if i == selected_index then ui.rectfill(179, y - 2, 461, y + 13, 3) end
    local status = (r and r.ok) and "OK" or "FALHOU"
    local color = (r and r.ok) and 2 or 3
    local line = string.format("%02d %-6s %s", i, status, test_cases[i].calc)
    if #line > 47 then line = line:sub(1, 44) .. "..." end
    ui.print(line, 184, y, color)
  end

  -- Detalhe da conta selecionada (expressao completa => resultado).
  local sel = test_cases[selected_index]
  local detail = sel.label .. ": " .. sel.expr .. " => " .. sel.expect
  if #detail > 47 then detail = detail:sub(1, 44) .. "..." end
  ui.print(detail, 184, 205, 1)

  ui.print(string.format("RESULTADO: %d/%d  visiveis %d-%d", passed, #test_cases, first, last), 184, 221, 6)
  ui.print("CIMA/BAIXO: SELECIONAR | A: REPETIR", 176, 242, 1)
  ui.print("B OU CLIQUE DIREITO: VOLTAR", 176, 255, 6)

  local mx, my = input.mx, input.my
  for i = first, last do
    local row = i - first
    local y = 47 + row * 17
    if mx >= 180 and mx <= 462 and my >= y - 2 and my <= y + 13 then
      if input.mouse_moved then selected_index = i; clamp_scroll() end
      if input.left_now and not input.previous_mouse_left then
        selected_index = i; clamp_scroll(); run_one(i)
      end
    end
  end

  local dir = (Utils.held(DOWN) and 1 or 0) - (Utils.held(UP) and 1 or 0)
  if dir ~= 0 then
    if dir ~= nav_dir then nav_dir = dir; nav_timer = 0; nav_step(dir)
    else
      nav_timer = nav_timer + 1
      if nav_timer > NAV_DELAY and (nav_timer - NAV_DELAY) % NAV_RATE == 0 then nav_step(dir) end
    end
  else nav_dir = 0; nav_timer = 0 end

  local wheel = input.wheel_y or 0
  if wheel ~= 0 then nav_step(wheel > 0 and -1 or 1) end

  if Utils.pressed(BTN_Z) then run_one(selected_index) end
  if Utils.pressed(BTN_X) then
    LupiDebug.state = LupiDebug.test_return_state
    LupiDebug.active_test = nil
  end
end

return M
