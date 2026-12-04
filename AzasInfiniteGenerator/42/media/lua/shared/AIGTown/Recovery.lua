local Schema=require 'AIGTown/Settings'
local O=require 'AIGTown/Options'
local G=require 'AIGTown/Planner'
local F={}
local heights={'standard','double height','triple height'}
local labels={FloorsMin='Minimum floors',FloorsMax='Maximum floors',StoreyHeight='Ceiling height',CommercialMin='Minimum commercial floors',CommercialMax='Maximum commercial floors',BlockMin='Minimum block width',BlockMax='Maximum block width'}
local function display(key,value)
 return key=='StoreyHeight' and heights[value] or tostring(value)
end
local function candidate(raw,keepFloors)
 local requested={};for _,s in ipairs(Schema) do requested[s.key]=raw[s.key];if requested[s.key]==nil then requested[s.key]=s.default end end
 local o={};for k,v in pairs(requested) do o[k]=v end
 -- Only known height conflicts have a recovery recipe. All other constraints
 -- still pass the same strict validation as a normal start.
 local heightConflict=o.FloorsMax*o.StoreyHeight>29
 if heightConflict then
  if keepFloors then o.StoreyHeight=math.floor(29/o.FloorsMax)
  else o.FloorsMax=math.floor(29/o.StoreyHeight);o.FloorsMin=math.min(o.FloorsMin,o.FloorsMax) end
 end
 o.CommercialMax=math.min(o.CommercialMax,o.FloorsMin)
 o.CommercialMin=math.min(o.CommercialMin,o.CommercialMax)
 o=O.read(o);G.new(o)
 local changes={}
 for _,s in ipairs(Schema) do
  if o[s.key]~=requested[s.key] and labels[s.key] then
   changes[#changes+1]=labels[s.key]..': '..display(s.key,requested[s.key])..' to '..display(s.key,o[s.key])
  end
 end
 if #changes==0 then return end
 local title,button='Compatible settings','Use compatible settings'
 if heightConflict then
  if keepFloors then title='Keep up to '..o.FloorsMax..' floors';button='Use '..o.FloorsMax..' floors'
  else title='Keep '..heights[o.StoreyHeight]..' ceilings';button='Use '..heights[o.StoreyHeight]..' ceilings' end
 end
 return {options=o,title=title,button=button,changes=changes}
end
function F.choices(raw)
 local out={};local seen={}
 for _,keepFloors in ipairs({true,false}) do
  local ok,choice=pcall(candidate,raw or {},keepFloors)
  if ok and choice then
   local signature=table.concat(choice.changes,'; ')
   if not seen[signature] then out[#out+1]=choice;seen[signature]=true end
  end
 end
 return out
end
return F
