local Schema=require 'AIGTown/Settings'
local O={}
function O.read(raw)
 raw=raw or {};local out={}
 for _,s in ipairs(Schema) do
  local v=raw[s.key];if v==nil then v=s.default end
  if s.kind=='string' then v=string.sub(tostring(v),1,60)
  else
   assert(type(v)=='number' and v==math.floor(v) and v>=s.min and v<=s.max,'Invalid town setting: '..s.key)
  end
  out[s.key]=v
 end
 for _,prefix in ipairs({'Block','Lots','Width','Depth','Floors','Rooms','Room','Commercial','Nature'}) do
  assert(out[prefix..'Min']<=out[prefix..'Max'],prefix..' minimum must not exceed its maximum')
 end
 local heightNames={'standard','double-height','triple-height'}
 assert(out.FloorsMax*out.StoreyHeight<=29,'With '..heightNames[out.StoreyHeight]..' ceilings, choose at most '..math.floor(29/out.StoreyHeight)..' occupied floors (requested '..out.FloorsMax..').')
 if out.SettlementStyle==1 then
  assert(out.WidthMin>=12 and out.DepthMin>=16,'Communal buildings need at least 12 tiles width and 16 depth')
  assert(out.CommercialMax<=out.FloorsMin,'Commercial floors exceed the shortest building')
 else assert(out.BusinessLots+out.MixedLots<=100,'Business and shop-flat shares must not exceed 100 percent') end
 assert(out.Bedrooms+out.Bathrooms<=100,'Bedroom and bathroom percentages exceed 100')
 out.BlockMin=math.ceil(out.BlockMin/8)*8;out.BlockMax=math.floor(out.BlockMax/8)*8
 out.ConnectionSpacing=raw.ConnectionSpacing or 1536
 out.TownExtent=raw.TownExtent or 768
 assert(out.BlockMin<=out.BlockMax,'Block sizes must include a multiple of eight')
 return out
end
return O
