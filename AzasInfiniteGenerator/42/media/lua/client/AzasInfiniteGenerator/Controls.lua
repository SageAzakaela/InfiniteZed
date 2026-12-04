require "ISUI/ISPanelJoypad"
require "ISUI/ISPanel"
require "ISUI/ISComboBox"
require "ISUI/ISButton"
require "ISUI/ISTickBox"
require "ISUI/ISTextEntryBox"
require "RadioCom/ISUIRadio/ISSliderPanel"
require "AzasInfiniteGenerator/Defaults"
require "AzasInfiniteGenerator/Palette"
require "AzasInfiniteGenerator/Profiles"

AIG.controlGroups={"Terrain","Vegetation","Roads","Lots","Details","Palette","Hills","Survival","Towns","Town lots","Town buildings","Town materials","Town life","Town wear"}
AIG.schemaByKey={}
for _,row in ipairs(AIG.optionSchema) do AIG.schemaByKey[row.key]=row end
local basic={Towns=true,TownFrequency=true,TownSpacing=true,TownSizeMin=true,TownSizeMax=true,TownConnections=true,TerrainScale=true,Water=true,LevelWater=true,BeachWidth=true,Warp=true,SandThreshold=true,
    ForestAge=true,ForestAgeMix=true,TreeMinSize=true,TreeMaxSize=true,SaplingShare=true,
    Vegetation=true,VegetationMode=true,Trees=true,TreeLayout=true,TreeNeighbors=true,ForestPatchiness=true,Plants=true,Bushes=true,VegetationScale=true,
    RoadFollowHills=true,RoadMaxSlope=true,RoadSlopePenalty=true,RoadPlanner=true,RoadAngles=true,
    Roads=true,RoadStyle=true,RoadSpacing=true,RoadWidth=true,SideBranches=true,RoadBend=true,
    Details=true,DetailDensity=true,DetailFlowers=true,DetailTrash=true,DetailLeaves=true,
    LocalTerrain=true,Hills=true,HillScale=true,HillContrast=true,HillRoughness=true,HillStatus=true,HillModel=true,HillRidges=true,HillValleys=true,HillMeander=true,
    WildZombies=true,StarterKit=true,RoadSurface=true,LotEarthworks=true,LotApron=true}
local modes={Terrain=0,Vegetation=7,Roads=4,Lots=5,Details=6,Palette=2,Hills=1,Survival=0}
local hints={Terrain="Terrain size controls the size of land patches. Local terrain adds shallow ponds where the ground is gentle.",
    Vegetation="Tree colours: pale saplings to dark giants. Adjacent trunks can form groves; neighbor limits leave open sides. Native rolls may remove candidates.",
    Roads="Tan roads cross a shaded hill map. Construction prepares roadbeds and shoulders; with construction off, water and steep ground can leave gaps.",
    Lots="Orange footprints show drawn buildings. These controls prepare their foundations and margins. Automatic ruin lots have been removed.",
    Details="Gold marks extra decorative objects. Zoom in to see individual placements.",
    Palette="Choose a ground band, then a vanilla tile. This map uses planning colours, not textured tiles.",
    Hills="Height view: brighter areas are higher. Enable the Viewpoint Hills companion for visible relief; movement still uses the flat grid.",
    Survival="These affect play after the world starts. Zombies and starter items are not drawn on this map."}
local endpoints={ForestAge={"Young","Ancient"},ForestAgeMix={"Same age","Mixed ages"},SaplingShare={"No saplings","All saplings"},Water={"Less water","More water"},Trees={"Sparse","Dense"},TreeSpacing={"Packed","Spread out"},TreeNeighbors={"Isolated","Three neighbors"},ForestPatchiness={"Even woodland","Clearings and groves"},
    TerrainScale={"Small patches","Broad regions"},VegetationScale={"Small patches","Broad regions"},
    RoadMaxSlope={"Gentle only","Steep allowed"},RoadSlopePenalty={"Direct","Prefer contours"},
    Hills={"Flat","Tall hills"},HillScale={"Small hills","Broad hills"},DetailDensity={"Sparse","Cluttered"}}
function AIG.wrapControlText(text,width)
    local lines={};local line=""
    for word in string.gmatch(text or "","%S+") do
        local nextLine=line=="" and word or line.." "..word
        if line~="" and getTextManager():MeasureStringX(UIFont.Small,nextLine)>width then lines[#lines+1]=line;line=word else line=nextLine end
    end
    if line~="" then lines[#lines+1]=line end
    return lines
end
function AIG.controlStep(schema)
    if schema.kind=="integer" then return 1 end
    if schema.max<=.01 then return .0001 elseif schema.max<=.3 then return .001 else return .01 end
end
function AIG.controlLog(schema) return schema.min>0 and schema.max/schema.min>=16 end
function AIG.sliderValue(schema,value)
    if AIG.controlLog(schema) then return math.log(math.max(schema.min,value)/schema.min)/math.log(schema.max/schema.min)*1000 end
    return value
end
function AIG.ruleValue(schema,value)
    if AIG.controlLog(schema) then value=schema.min*(schema.max/schema.min)^(value/1000) end
    local step=AIG.controlStep(schema);value=math.floor(value/step+.5)*step
    return math.max(schema.min,math.min(schema.max,value))
end
function AIG.controlFormat(value)
    if type(value)~="number" then return tostring(value) end
    return string.format("%.4f",value):gsub("0+$",""):gsub("%.$","")
end

local Row=ISPanel:derive("AIGSettingRow")
function Row:new(owner,schema,y,width)
    local labelLines=AIG.wrapControlText(schema.label,width-20)
    local fh=owner.fontHeight;local ch=math.max(28,fh+10)
    local e=endpoints[schema.key];local rangeLines=AIG.wrapControlText(e and (e[1].."  -  "..e[2]) or "",width-16)
    local cy=#labelLines*fh+6;local ry=cy+ch+6
    local o=ISPanel.new(self,8,y,width,ry+#rangeLines*fh+8)
    o.controlY=cy;o.controlHeight=ch;o.rangeY=ry;o.rangeLines=rangeLines
    o.owner=owner;o.schema=schema;o.labelLines=labelLines;o.background=false;return o
end
function Row:makeChildren()
    local s=self.schema;local y=self.controlY;local ch=self.controlHeight;local w=self.width
    local function change(value) self.editing=false;self.owner.errors[s.key]=nil;self.owner.preview:changeOption(s.key,value) end
    if s.kind=="boolean" then
        self.control=ISTickBox:new(4,y,w-12,ch,"",self,function(_,index,selected) change(selected) end)
        self.control:initialise();self.control:addOption("Enabled");self:addChild(self.control)
    elseif s.kind=="enum" then
        self.control=ISComboBox:new(4,y,w-12,ch,self,function(_,combo) change(combo.selected) end)
        self.control:initialise();for _,choice in ipairs(s.choices) do self.control:addOption(choice) end;self:addChild(self.control)
    elseif s.kind=="string" then
        self.control=ISButton:new(4,y,w-12,ch,"Edit ordered layers...",self,function() AIG.editLayers(self.owner.preview,s.key=="VegetationLayers") end)
        self.control:initialise();self:addChild(self.control)
    else
        local ew=math.max(80,getTextManager():MeasureStringX(UIFont.Small,AIG.controlFormat(s.min))+20,getTextManager():MeasureStringX(UIFont.Small,AIG.controlFormat(s.max))+20)
        ew=math.min(ew,math.floor(w*.42))
        self.control=ISSliderPanel:new(4,y,w-ew-28,ch,self,function(_,value)
            if not self.syncing then change(AIG.ruleValue(s,value)) end
        end)
        self.control:initialise();self:addChild(self.control)
        local log=AIG.controlLog(s);local step=AIG.controlStep(s)
        self.control:setValues(log and 0 or s.min,log and 1000 or s.max,log and 1 or step,log and 10 or step*10,true)
        self.entry=ISTextEntryBox:new("",w-ew-8,y,ew,ch);self.entry:initialise();self.entry:instantiate();self.entry:setMaxTextLength(20);self:addChild(self.entry)
        self.entry.target=self
        self.entry.onTextChangeFunction=function(row,entry)
            if row.syncing then return end
            row.editing=true;local value=tonumber(entry:getText())
            if not value or value~=value or value<s.min or value>s.max or s.kind=="integer" and value~=math.floor(value) then
                row.owner.errors[s.key]=s.label..": use "..s.min.." to "..s.max..(s.kind=="integer" and " (whole numbers)." or ".")
                return
            end
            row.owner.errors[s.key]=nil;row.owner.preview:changeOption(s.key,value)
        end
        self.entry.onLostFocus=function(entry) self.editing=false;if not self.owner.errors[s.key] then self:sync() end end
    end
    self.control.tooltip=s.tip;self.control.toolTipText=s.tip;self:sync()
end
function Row:sync()
    local s=self.schema;local value=self.owner.preview:getOption(s.key);self.syncing=true
    if s.kind=="boolean" then self.control.selected[1]=value
    elseif s.kind=="enum" then self.control.selected=value
    elseif s.kind~="string" then
        self.control:setCurrentValue(AIG.sliderValue(s,value),true)
        if not self.editing then self.entry:setText(AIG.controlFormat(value)) end
    end
    self.syncing=false
end
function Row:render()
    for i,line in ipairs(self.labelLines) do self:drawText(line,4,(i-1)*self.owner.fontHeight,.87,.91,.82,1,UIFont.Small) end
    self:drawRect(0,self.height-1,self.width,1,.6,.16,.21,.18)
    for i,line in ipairs(self.rangeLines) do self:drawText(line,4,self.rangeY+(i-1)*self.owner.fontHeight,.52,.65,.57,1,UIFont.Small) end
    if self:isMouseOver() then self.owner.preview.controlHint=self.schema.tip end
end

local Grid=ISPanel:derive("AIGGroundGrid")
function Grid:new(owner,y,width)
    local cols=math.max(2,math.floor(width/76));local o=ISPanel.new(self,8,y,width,math.ceil(#AIG.groundTiles/cols)*math.max(64,46+owner.fontHeight))
    o.cellHeight=math.max(64,46+owner.fontHeight);o.owner=owner;o.cols=cols;o.textures={};o.background=false;return o
end
function Grid:render()
    local selected=self.owner.preview:getOption("Floor"..self.owner.role.selected)
    for i,name in ipairs(AIG.groundTiles) do
        local x=(i-1)%self.cols*76;local y=math.floor((i-1)/self.cols)*self.cellHeight
        self:drawRect(x,y,72,self.cellHeight-4,1,name==selected and .30 or .11,.20,.14)
        if self.textures[name]==nil then self.textures[name]=getTexture(name) or false end
        if self.textures[name] then self:drawTextureScaled(self.textures[name],x+3,y+3,66,33,1,1,1,1) end
        self:drawText(string.match(name,"_(%d+)$"),x+5,y+40,.8,.9,.75,1,UIFont.Small)
    end
end
function Grid:onMouseDown(x,y)
    if x<0 or y<0 or x>=self.cols*76 then return false end
    local name=AIG.groundTiles[math.floor(y/self.cellHeight)*self.cols+math.floor(x/76)+1]
    if name then self.owner.preview:changeOption("Floor"..self.owner.role.selected,name);self.owner.preview.controlHint="Selected "..name..". The map uses planning colours; the tile appears in game." end
    return true
end

local Controls=ISPanelJoypad:derive("AIGWorldControls")
function Controls:new(preview,x,y,w,h)
    local o=ISPanelJoypad.new(self,x,y,w,h);o.preview=preview;o.group="Terrain";o.more=false;o.errors={};o.rows={};o.items={}
    o.fontHeight=getTextManager():getFontHeight(UIFont.Small);o.backgroundColor={r=.055,g=.08,b=.065,a=1};return o
end
function Controls:prerender() ISPanelJoypad.prerender(self);self:setStencilRect(0,0,self.width,self.height) end
function Controls:render() ISPanelJoypad.render(self);self:clearStencilRect() end
function Controls:onMouseWheel(delta) self:setYScroll(math.max(math.min(0,self.height-self:getScrollHeight()),math.min(0,self:getYScroll()-delta*48)));return true end
function Controls:addWidget(widget) widget:initialise();self:addChild(widget);self.items[#self.items+1]=widget;return widget end
function Controls:rebuild(group,more)
    self.group=group or self.group;if more~=nil then self.more=more end
    self.errors={};for _,item in ipairs(self.items) do if item.control and item.control.deactivateToolTip then item.control:deactivateToolTip() end;self:removeChild(item) end
    self.items={};self.rows={};self:setYScroll(0)
    local y=8;local w=self.width-30;local ch=math.max(28,self.fontHeight+10)
    local profiles=AIG.sectionPresets[self.group] or {{"Defaults",{}}}
    local combo=ISComboBox:new(12,y,w-4,ch,self,function(_,c) if c.selected>1 then self.preview:applyProfile(self.group,profiles[c.selected-1]) end end)
    self:addWidget(combo);combo:addOption("Choose a "..string.lower(self.group).." preset...")
    for _,profile in ipairs(profiles) do combo:addOption(profile[1]) end;y=y+ch+8
    local random=self:addWidget(ISButton:new(12,y,w-4,ch,"Randomize this section",self,function()
        self.preview:applyProfile(self.group,AIG.randomSection(self.group))
    end));random.tooltip="Reroll this section, including its advanced controls. Your world seed and other sections stay as they are.";y=y+ch+14
    if self.group=="Palette" then
        self.role=self:addWidget(ISComboBox:new(12,y,w-4,ch,self,nil))
        for _,name in ipairs({"Dark grass","Medium grass","Light grass","Dirt","Sand","Dirt grass"}) do self.role:addOption(name) end
        y=y+ch+8
        self:addWidget(ISButton:new(12,y,w-4,ch,"Restore native tile variations",self,function() self.preview:changeOption("Floor"..self.role.selected,"") end));y=y+ch+8
        local grid=Grid:new(self,y,w);self:addWidget(grid);y=y+grid.height+12
    end
    for _,s in ipairs(AIG.optionSchema) do
        if s.page==self.group and s.key~="Seed" and s.key~="Revision" and s.key~="JumboTrees" and string.sub(s.key,1,5)~="Floor" and (self.more or basic[s.key] or string.sub(s.key,1,5)=="Town_") then
            local row=Row:new(self,s,y,w);self:addWidget(row);row:makeChildren();self.rows[s.key]=row;y=y+row.height+6
        end
    end
    self:setScrollHeight(y+4);self:setScrollChildren(true)
    if not self.vscroll then self:addScrollBars() end
end
function Controls:sync() for _,row in pairs(self.rows) do row:sync() end end
function Controls:firstError() for _,s in ipairs(AIG.optionSchema) do if self.errors[s.key] then return self.errors[s.key] end end end
function AIG.newControls(preview,x,y,w,h) local panel=Controls:new(preview,x,y,w,h);panel:initialise();return panel end
function AIG.groupPreviewMode(group) return modes[group] or 0 end
function AIG.groupHint(group) return hints[group] or "Tan areas reserve communal town cells. Buildings are designed during play; this view shows town land, not exact floor plans. Drawn buildings reserve their entire 256-tile cells." end
