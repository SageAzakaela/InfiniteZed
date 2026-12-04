local U=require 'AIGTown/Util'
local B=require 'AIGTown/Bridge'
local D=require 'AIGTown/Building'
local V=require 'AIGTown/Access'
U.pause=function()end
local base=B.options(combinedDefaults);base.SettlementStyle=1;local count=0
for _,family in ipairs({'porch','corner-shop'})do for _,face in ipairs({'N','E','S','W'})do
 for _,height in ipairs({2,3})do
  local o=U.copy(base);o.family=family;o.FamilyLayouts=2;o.StoreyHeight=height;o.FloorsMin=3;o.FloorsMax=3;o.Balconies=100;o.FireEscapes=100;o.Penthouses=100;o.Additions=0;o.Furniture=200;o.BurnedBuildings=0;o.BrokenFurniture=0
  local b=D.new(o,4127+count,16,24,face,false);assert(b.family==family);assert(not b.accessError,b.accessError);assert(not V.building(b));count=count+1
 end
end end
for _,family in ipairs({'porch','corner-shop'})do
 local o=U.copy(base);o.family=family;o.FamilyLayouts=2;o.StoreyHeight=1;o.FloorsMin=29;o.FloorsMax=29;o.Balconies=100;o.FireEscapes=100;o.Penthouses=100;o.Additions=0;o.Furniture=150;o.BurnedBuildings=0;o.BrokenFurniture=0
 local b=D.new(o,993,12,18,'S',false);assert(not b.accessError,b.accessError);assert(not V.building(b));for _,t in ipairs(b.order)do assert(t.z<=31)end;count=count+1
end
REPORT={additionalBuildings=count,doubleAndTripleHeight=true,maxOccupiedFloors=29,access=true,liveGameplay=false}
