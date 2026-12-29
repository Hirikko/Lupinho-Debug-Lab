-- npcs.lua
local Utils = require "utils"
local M = {}

-- Grade 5 colunas x 4 linhas, spacing 110x95 (folga para caixa + título).
-- TODOS fica no centro da linha 2, logo acima do spawn do jogador.
M.list = {
  {id="watchdog",x=240,y=110,color=4, title="WATCHDOG", desc="Estoura instrucoes Lua"},
  {id="drawlist",x=350,y=110,color=3, title="DRAWLIST", desc="Excede bytes graficos"},
  {id="sdbytes", x=460,y=110,color=5, title="SD BYTES", desc="Testa bytes por frame"},
  {id="sdtx",    x=570,y=110,color=6, title="SD TX",    desc="Testa transacoes SD"},
  {id="sprites", x=680,y=110,color=2, title="SPRITES",  desc="Carrega sprites unicos"},

  {id="control", x=240,y=205,color=11,title="CONTROLE", desc="Mapeamento do gamepad"},
  {id="colors",  x=350,y=205,color=10,title="CORES",    desc="Paleta e cores"},
  {id="summary", x=460,y=205,color=6, title="TODOS",    desc="Resumo e selecao de testes"},
  {id="readtext",x=570,y=205,color=13,title="READTEXT", desc="Teste de digitacao"},
  {id="mouse",   x=680,y=205,color=9, title="MOUSE",    desc="Arrastar sprite e colisao"},

  {id="audio",   x=240,y=300,color=4, title="ÁUDIO", desc="Música e efeitos sonoros"},
  {id="util",    x=350,y=300,color=11,title="UTIL",     desc="Matematica, vetores e colisao"},
  {id="system",  x=460,y=300,color=7, title="SISTEMA",  desc="Memoria, CPU, FPS"},
  {id="api",     x=570,y=300,color=12,title="API",      desc="Relatorio novo/legado (Y alterna)"},
  {id="imagens", x=680,y=300,color=14,title="IMAGENS",  desc="ui.img, ui.grid, ui.lgf"},
  {id="fontes",  x=405,y=395,color=15,title="FONTES",   desc="Texto, fontes e medidas"},
  {id="sfx",     x=1185, y=175, color=9, title="SFX", desc="Efeitos sonoros .lfx" },
  {id="layout",  x=1230, y=175, color=9, title="layout", desc="layout" },
  {id="storage", x=640,y=300,color=3, title="STORAGE",  desc="Save/load: 8 slots, 64 KB, sync/async"},
}

function M.find_near(player_x, player_y)
  for _,n in ipairs(M.list) do
    local dx,dy = player_x-n.x, player_y-n.y
    if dx*dx+dy*dy < 42*42 then return n end
  end
  return nil
end

function M.find_mouse(mx, my, camera_x, camera_y)
  for _,n in ipairs(M.list) do
    local x = n.x - camera_x + LupiDebug.VIEW_X
    local y = n.y - camera_y
    if mx>=x-20 and mx<=x+20 and my>=y-18 and my<=y+18 then return n end
  end
  return nil
end

function M.draw(n, hovered, camera_x, camera_y)
  local x = n.x - camera_x + LupiDebug.VIEW_X
  local y = n.y - camera_y
  Utils.panel(x-18, y-17, 36, 34, 8, hovered and 6 or n.color)
  ui.rectfill(x-10, y-10, x+10, y+10, n.color)
  ui.circfill(x-4,y-3,2,1)
  ui.circfill(x+4,y-3,2,1)
  ui.line(x-4,y+4,x+4,y+4,1)
  Utils.text_center_at(n.title, x, y+21, hovered and 6 or 1)
end

function M.draw_all(camera_x, camera_y, mx, my)
  for _,n in ipairs(M.list) do
    local sx = n.x - camera_x + LupiDebug.VIEW_X
    local sy = n.y - camera_y
    if sx>=LupiDebug.VIEW_X-40 and sx<=520 and sy>=-40 and sy<=310 then
      M.draw(n, M.find_mouse(mx, my, camera_x, camera_y)==n, camera_x, camera_y)
    end
  end
end

return M
