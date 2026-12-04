local O=require 'AIGTown/Options'
local G=require 'AIGTown/Planner'
local schema=require 'AIGTown/Settings'
local B={}
function B.options(values)
 values=values or {};local town={Name="Aza's Infinite Generator"}
 -- A shared text seed is folded deterministically to the town's integer domain.
 local seed=1;local text=tostring(values.Seed or '12345')
 for i=1,#text do seed=(seed*31+string.byte(text,i))%2147483646 end
 town.Seed=math.max(1,seed)
 for _,s in ipairs(schema) do
  if s.key~='Name' and s.key~='Seed' then town[s.key]=values['Town_'..s.key] end
 end
 town.ConnectionSpacing=(values.TownSpacing or 6)*256
 town.TownExtent=(values.TownSizeMax or 2)*256
 return O.read(town)
end
local previous
function B.validate(values)
 local town=B.options(values);local parts={}
 for _,s in ipairs(schema) do parts[#parts+1]=tostring(town[s.key]) end
 local signature=table.concat(parts,'|')
 if signature~=previous then G.new(town);previous=signature end
 return town
end
function B.owns(q)
 return q and AzasInfiniteGenerator and AzasInfiniteGenerator.townAt(q.x,q.y)
end
return B
