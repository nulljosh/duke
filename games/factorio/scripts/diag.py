#!/usr/bin/env python3
"""diag.py: one-screen bottleneck view. Per recipe: machines working / total and why the rest aren't; then per-game-minute rates."""
import factorio_rcon as f
c = f.RCONClient("127.0.0.1", 27000, "factorio", timeout=60)
LUA = """/silent-command local s=game.surfaces[1] local F=game.forces.player local m={} for k,v in pairs(defines.entity_status) do m[v]=k end
local want={} for _,n in pairs{'processing-unit','low-density-structure','rocket-fuel','advanced-circuit','electronic-circuit','copper-cable','plastic-bar','solid-fuel-from-petroleum-gas','solid-fuel-from-light-oil','basic-oil-processing','advanced-oil-processing','sulfuric-acid','sulfur','rocket-part','empty-crude-oil-barrel','crude-oil-barrel'} do want[n]=true end
local g={} for _,e in pairs(s.find_entities_filtered{type={'assembling-machine','rocket-silo'},force=F}) do local q=e.get_recipe() if q and want[q.name] then
local r=g[q.name] or {n=0,w=0,miss={}} g[q.name]=r r.n=r.n+1
if not e.active then r.miss.off=(r.miss.off or 0)+1 elseif e.status==defines.entity_status.working then r.w=r.w+1 else local why=m[e.status] or '?'
for _,i in pairs(q.ingredients) do local h if i.type=='fluid' then h=e.get_fluid_count(i.name) else h=e.get_item_count(i.name) end if h<i.amount then why=i.name break end end r.miss[why]=(r.miss[why] or 0)+1 end end end
local o={} for k,r in pairs(g) do local t={} for w,n in pairs(r.miss) do t[#t+1]=w..' x'..n end o[#o+1]=k..' '..r.w..'/'..r.n..' '..table.concat(t,', ') end table.sort(o)
local function flow(st,n,cat) return math.floor(st.get_flow_count{name=n,category=cat,precision_index=defines.flow_precision_index.one_minute}) end
local fs=F.get_fluid_production_statistics(s) local is=F.get_item_production_statistics(s) local t={}
for _,n in pairs{'crude-oil','petroleum-gas','light-oil'} do t[#t+1]=n..' made '..flow(fs,n,'input')..' used '..flow(fs,n,'output') end
for _,n in pairs{'plastic-bar','solid-fuel','advanced-circuit','electronic-circuit','processing-unit','low-density-structure','rocket-fuel'} do t[#t+1]=n..' '..flow(is,n,'input') end
rcon.print(table.concat(o,'\\n')..'\\nper min: '..table.concat(t,' | ')..'\\nparts '..s.find_entities_filtered{name='rocket-silo'}[1].rocket_parts)"""
print(c.send_command(LUA.replace("\n", " ")))
