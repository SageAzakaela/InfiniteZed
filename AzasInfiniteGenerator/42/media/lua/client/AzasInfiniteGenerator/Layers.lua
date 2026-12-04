require "ISUI/ISPanelJoypad"
require "ISUI/ISButton"
require "ISUI/ISComboBox"
require "ISUI/ISTextEntryBox"
require "AzasInfiniteGenerator/Defaults"
require "AzasInfiniteGenerator/Windows"

local Editor=ISPanelJoypad:derive("AIGLayerEditor")
local groundNames={"Water","Dark grass","Medium grass","Light grass","Dirt","Sand","Dirt grass"}
local vegetationNames={"Bare","Scattered trees","Long grass","Woodland","Dense woodland","Forest","Bushes"}
local filters={{"Any ground",0},{"Dark grass",1},{"Medium grass",2},{"Light grass",4},{"Dark / medium",3},{"Medium / light",6},{"All grass",7},{"Dirt",8},{"Sand",16},{"Dirt grass",32}}
local limits={{0,6},{0,1},{16,2048},{1,8},{.1,.9},{1.1,3},{0,128},{-1000000,1000000},{0,63}}
local keys={"Type","Threshold","Size","Octaves","Detail","Frequency","Warp","Seed offset","Ground filter"}
local widths={155,77,65,60,65,75,60,93,160}
local function split(s,pattern)
    local out={};for item in string.gmatch(s,pattern) do out[#out+1]=item end;return out
end
function Editor:new(preview,vegetation)
    local w=math.min(1040,getCore():getScreenWidth()-20);local h=510
    local o=ISPanelJoypad.new(self,(getCore():getScreenWidth()-w)/2,(getCore():getScreenHeight()-h)/2,w,h)
    o.preview=preview;o.vegetation=vegetation;o.key=vegetation and "VegetationLayers" or "TerrainLayers";o.rows={};o.widgets={}
    local text=(SandboxVars.AzasInfiniteGenerator or {})[o.key]
    if text==nil then text=AIG.defaults[o.key] end
    for _,row in ipairs(split(text,"[^;]+")) do
        local values={};for _,n in ipairs(split(row,"[^|]+")) do values[#values+1]=tonumber(n) end
        if #values==9 then o.rows[#o.rows+1]=values end
    end
    o.backgroundColor={r=.06,g=.085,b=.075,a=1};return o
end
function Editor:readRows()
    self.error=nil;local rows={}
    for _,row in ipairs(self.widgets) do
        local values={row[1].selected-1}
        for i=2,8 do values[i]=tonumber(row[i]:getText()) end
        values[9]=filters[row[9].selected][2]
        for i=1,9 do local v=values[i];if not v or v~=v or v<limits[i][1] or v>limits[i][2] then self.error=keys[i].." must be between "..limits[i][1].." and "..limits[i][2];return false end end
        if values[4]~=math.floor(values[4]) or values[8]~=math.floor(values[8]) then self.error="Octaves and seed offsets must be whole numbers.";return false end
        rows[#rows+1]=values
    end
    self.rows=rows;return true
end
function Editor:redrawRows()
    for _,row in ipairs(self.widgets) do for _,w in ipairs(row) do self:removeChild(w) end end
    self.widgets={}
    for index,values in ipairs(self.rows) do
        local widgets={};local x=20;local y=110+(index-1)*30
        for col=1,9 do
            local w
            if col==1 or col==9 then
                w=ISComboBox:new(x,y,widths[col]-4,24,self,nil);w:initialise()
                if col==1 then for _,name in ipairs(self.vegetation and vegetationNames or groundNames) do w:addOption(name) end;w.selected=values[1]+1
                else
                    local selected=1
                    for i,entry in ipairs(filters) do w:addOption(entry[1]);if entry[2]==values[9] then selected=i end end
                    if filters[selected][2]~=values[9] then filters[#filters+1]={"Custom mask "..values[9],values[9]};w:addOption(filters[#filters][1]);selected=#filters end
                    w.selected=selected
                end
            else w=ISTextEntryBox:new(tostring(values[col]),x,y,widths[col]-4,24);w:initialise();w:instantiate() end
            widgets[#widgets+1]=w;self:addChild(w);x=x+widths[col]
        end
        local up=ISButton:new(x,y,40,24,"Up",self,function(p)
            if index>1 and p:readRows() then p.rows[index],p.rows[index-1]=p.rows[index-1],p.rows[index];p:redrawRows() end
        end);up:initialise();self:addChild(up);widgets[#widgets+1]=up
        local remove=ISButton:new(x+44,y,54,24,"Remove",self,function(p) if p:readRows() then table.remove(p.rows,index);p:redrawRows() end end)
        remove:initialise();self:addChild(remove);widgets[#widgets+1]=remove;self.widgets[#self.widgets+1]=widgets
    end
end
function Editor:createChildren()
    local function button(x,w,label,fn)
        local b=ISButton:new(x,462,w,30,label,self,fn);b:initialise();self:addChild(b)
    end
    button(20,125,"Add layer",function(p)
        if #p.rows<10 and p:readRows() then p.rows[#p.rows+1]={p.vegetation and 3 or 2,.6,60,4,.5,2,0,1013*(#p.rows+1),0};p:redrawRows() end
    end)
    button(160,125,"Clear layers",function(p) p.rows={};p:redrawRows() end)
    button(self.width-315,125,"Cancel",function(p) p:close(false) end)
    button(self.width-170,145,"Use layers",function(p) if p:readRows() then p:close(true) end end)
    self:redrawRows()
end
function Editor:render()
    ISPanelJoypad.render(self)
    self:drawText(self.vegetation and "Vegetation layers" or "Terrain layers",20,15,.9,.95,.8,1,UIFont.Large)
    self:drawText("Later rows paint over earlier rows. A higher threshold makes a layer rarer. Up to ten layers.",20,48,.8,.85,.8,1,UIFont.Small)
    self:drawText("Size and warp are in tiles. Seed offset changes just that layer. Ground filters refer to the ground beneath it.",20,68,.7,.8,.75,1,UIFont.Small)
    local x=20;for i,name in ipairs(keys) do self:drawText(name,x,91,.9,.9,.8,1,UIFont.Small);x=x+widths[i] end
    if self.error then self:drawText(self.error,20,432,1,.55,.4,1,UIFont.Small) end
end
function Editor:close(apply)
    if apply then
        local rows={};for _,row in ipairs(self.rows) do local parts={};for _,n in ipairs(row) do parts[#parts+1]=tostring(n) end;rows[#rows+1]=table.concat(parts,"|") end
        self.preview:setOption(self.key,table.concat(rows,";"))
        self.preview:refreshEditors();self.preview:queueRefresh()
    end
    AIG.closeDialog(self)
end
function AIG.editLayers(preview,vegetation)
    AIG.openDialog(preview,Editor:new(preview,vegetation))
end
