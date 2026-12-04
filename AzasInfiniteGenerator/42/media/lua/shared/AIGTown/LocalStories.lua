local U=require 'AIGTown/Util'
local S=require 'AIGTown/StoryLoot'
local L={}
local names={gallery='the neighborhood gallery',seedlibrary='the seed library',repairhall='the repair hall',rehearsalhall='the rehearsal hall',foodhall='the shared kitchen',library='the lending library'}
function L.connect(p,o)
 if o.LocalStories~=2 or o.Stories==0 then return end
 local sites={}
 for _,v in ipairs(p.parcels) do
  local label=v.destination and names[v.destination] or v.farm and (v.farmKind or 'the communal farm') or v.court and 'the shared courtyard' or v.park and 'the gathering garden' or v.house and 'the neighbors\' common room'
  if label then
   local entry
   for _,e in ipairs(p.entries) do if e.x>=v.x and e.x<v.x+v.w and e.y>=v.y and e.y<v.y+v.h then entry=e;break end end
   if entry then sites[#sites+1]={label=label,x=entry.x,y=entry.y,parcel=v} end
  end
 end
 if #sites<2 then return end
 local project=({'The long-table supper','The courtyard exhibition','The repair weekend','The seed swap','The evening rehearsal'})[U.hash(o.Seed,p.x,p.y,1741)%5+1]
 local count=0
 for _,e in ipairs(p.extras) do if e[1]=='D' and S.profiles[e[5]] then
  local best,dist
  for _,s in ipairs(sites) do local v=s.parcel
   if not (e[2]>=v.x and e[2]<v.x+v.w and e[3]>=v.y and e[3]<v.y+v.h) then
    local d=math.abs(e[2]-s.x)+math.abs(e[3]-s.y);if not dist or d<dist then best=s;dist=d end
   end
  end
  if best then
   local dx,dy=best.x-e[2],best.y-e[3];local direction=math.abs(dx)>math.abs(dy) and (dx>0 and 'east' or 'west') or (dy>0 and 'south' or 'north')
   e[8]=(e[8] or '')..'\n\n'..project..': meet at '..best.label..', '..direction..' of here. Street entrance: '..(p.x+best.x)..', '..(p.y+best.y)..'. Everyone is welcome; bring yourself, borrow what you need.'
   count=count+1
  end
 end end
 p.features.linkedNotes=count
end
return L
