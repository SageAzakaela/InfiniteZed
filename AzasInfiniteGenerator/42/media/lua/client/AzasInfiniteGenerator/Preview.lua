require "OptionScreens/SandboxOptions"
require "OptionScreens/MapSpawnSelect"
require "ISUI/ISPanelJoypad"
require "ISUI/ISButton"
require "ISUI/ISComboBox"
require "ISUI/ISTextEntryBox"
require "ISUI/ISTickBox"
require "AzasInfiniteGenerator/Config"
require "AzasInfiniteGenerator/Defaults"
require "AzasInfiniteGenerator/Windows"
require "AzasInfiniteGenerator/Layers"
require "AzasInfiniteGenerator/Customizer"
require "AzasInfiniteGenerator/Controls"
require "AzasInfiniteGenerator/Painter"
require "AzasInfiniteGenerator/Projects"

local Preview=ISPanelJoypad:derive("AIGPreview")
AIG.Preview=Preview
function Preview:open()
    self:initialise()
    self:addToUIManager()
    -- The native main menu is a full-screen root, including its logo and debug
    -- scenarios panel. Hiding only bottomPanel leaves it above us taking clicks.
    self.menuRoot=MainScreen and MainScreen.instance
    if self.menuRoot then
        self.menuWasVisible=self.menuRoot:getIsVisible()
        self.menuRoot:setVisible(false)
    end
    AIG.showWindow(self)
end
function Preview:restoreMenu()
    if not self.menuRoot then return end
    self.menuRoot:setVisible(self.menuWasVisible)
    if self.menuWasVisible then self.menuRoot:bringToTop() end
    self.menuRoot=nil
end
local palettes={"Landscape","Terrain height","Ground types","Vegetation zones","Road network","Building sites","Detail placement","Trees & ground cover"}
local presets={
    {"Reclaimed highlands",{LocalTerrain=true,Hills=20,HillScale=384,HillContrast=1.5,HillRoughness=.12,RoadAngles=3,RoadMaxSlope=30,Trees=.5,TreeSpacing=4}},
    {"Contour trails",{RoadFollowHills=true,RoadPlanner=2,RoadAngles=3,RoadMaxSlope=18,RoadSlopePenalty=8,RoadSurface=1,RoadWidth=3,SideRoadWidth=2,HighwayCount=0,MajorCount=1,MainCount=2,SideCount=2,LocalTerrain=true,Hills=12,HillScale=320,HillRoughness=.1,Water=.18}},
    {"Infinit - classic bands",{TerrainScale=60,Water=.25,DarkThreshold=.45,MediumThreshold=.70}},
    {"Infinit - lakes",{TerrainScale=55,Water=.30,DarkThreshold=.50,MediumThreshold=.72}},
    {"Infinit - islands",{TerrainScale=85,Water=.35,DarkThreshold=.52,MediumThreshold=.72,Roads=false}},
    {"Infinit - dry",{TerrainScale=60,Water=.15,DarkThreshold=.42,MediumThreshold=.68,Moisture=-.3}},
    {"Overgrown world",{VegetationScale=45,VegetationPersistence=.6,VegetationLacunarity=2.1,CoverBias=.13,Trees=1.3,TreeSpacing=2,Plants=1.5,Bushes=1.5,Leaves=2}},
    {"Open rolling hills",{LocalTerrain=true,Hills=12,HillScale=320,HillContrast=1.4,HillRoughness=.1,Trees=.35,TreeSpacing=4,CoverBias=-.14,VegetationMode=1,Water=.18,BeachWidth=1,SandThreshold=.95}},
    {"Quiet rural wilderness",{VegetationScale=65,VegetationOctaves=4,VegetationPersistence=.5,Trees=.6,TreeSpacing=4,Hills=12,RoadSpacing=384,SideBranches=5,Water=.22}},
}
local thresholdKeys={"Water","DarkThreshold","MediumThreshold","LightThreshold","SandThreshold"}
local function copy(t) local r={};for k,v in pairs(t) do r[k]=v end;return r end
function Preview:getOption(key) return self.values[key] end
function Preview:setOption(key,value)
    if self.editor then if self.values[key]~=value then self.editorDirty=true end;self.values[key]=value;return true end
    local c=self.screen.controls["AzasInfiniteGenerator."..key]
    if not c then self.bridgeError="Missing Sandbox control: "..key..". Restart with the matching mod files.";return false end
    if type(value)=="boolean" then c.selected[1]=value elseif AIG.optionKinds[key]=="enum" then c.selected=value else c:setText(tostring(value)) end
    self.values[key]=value;return true
end
function Preview:syncSettings()
    -- Update only this mod. Calling setSandboxVars for every slider movement also
    -- rerolls the game's water/electricity shutoff dates and unrelated settings.
    if not self.editor then SandboxVars.AzasInfiniteGenerator=copy(self.values) end
end
function Preview:queueRefresh()
    if self.previewId and AzasInfiniteGenerator.cancelPreview then AzasInfiniteGenerator.cancelPreview(self.previewId);self.previewId=nil end
    self:syncSettings();self.pendingAt=getTimestampMs()+100
    if self.go then self.go:setEnable(false) end
end
function Preview:changeOption(key,value)
    if self.values[key]==value then return end
    if not self:setOption(key,value) then return end
    for index,name in ipairs(thresholdKeys) do if name==key then
        for i=index-1,1,-1 do if self.values[thresholdKeys[i]]>value then self:setOption(thresholdKeys[i],value) end end
        for i=index+1,#thresholdKeys do if self.values[thresholdKeys[i]]<value then self:setOption(thresholdKeys[i],value) end end
    end end
    if key=="TreeMinSize" and value>self.values.TreeMaxSize then self:setOption("TreeMaxSize",value) end
    if key=="TreeMaxSize" and value<self.values.TreeMinSize then self:setOption("TreeMinSize",value) end
    if key=="Town_BusinessLots" and value+self.values.Town_MixedLots>100 then self:setOption("Town_MixedLots",100-value) end
    if key=="Town_MixedLots" and value+self.values.Town_BusinessLots>100 then self:setOption("Town_BusinessLots",100-value) end
    local tier=string.match(key,"^(%a+)MinLength$")
    if tier and value>self.values[tier.."MaxLength"] then self:setOption(tier.."MaxLength",value) end
    tier=string.match(key,"^(%a+)MaxLength$")
    if tier and value<self.values[tier.."MinLength"] then self:setOption(tier.."MinLength",value) end
    if self.controlPanel then self.controlPanel:sync() end
    self:queueRefresh()
end
function Preview:refreshEditors()
    self.seedError=nil
    if self.seedEntry then self.syncingSeed=true;self.seedEntry:setText(self.values.Seed);self.syncingSeed=false end
    if self.controlPanel then self.controlPanel:rebuild() end
end
function Preview:applyPreset()
    local preset=presets[self.preset.selected-1];if not preset then return end
    for key,value in pairs(AIG.defaults) do if key~="Seed" and string.sub(key,1,6)~="Design" then self:setOption(key,value) end end
    for key,value in pairs(preset[2]) do self:setOption(key,value) end
    self:refreshEditors();self:queueRefresh()
end
function Preview:applyProfile(group,profile)
    for _,row in ipairs(AIG.optionSchema) do
        if row.page==group and row.key~="Seed" and row.key~="Revision" then
            local value=profile[2][row.key];if value==nil then value=row.default end
            self:setOption(row.key,value)
        end
    end
    self:refreshEditors();self:queueRefresh()
end
function Preview:resetGroup()
    for _,s in ipairs(AIG.optionSchema) do if s.page==self.controlPanel.group and s.key~="Seed" and s.key~="Revision" then self:setOption(s.key,s.default) end end
    self:refreshEditors();self:queueRefresh()
end
function Preview:selectGroup(group)
    if self.painting then self.painting=false;self.painter:setVisible(false);self.controlPanel:setVisible(true);self.paintButton:setTitle("Paint mode") end
    if self.groupSelect then for i,g in ipairs(AIG.controlGroups) do if g==group then self.groupSelect.selected=i end end end
    self.controlPanel:rebuild(group);self.controlHint=AIG.groupHint(group)
    for name,b in pairs(self.groupButtons) do b.backgroundColor={r=name==group and .22 or .08,g=name==group and .32 or .13,b=.14,a=1} end
    self.mode=AIG.groupPreviewMode(group);self.layer.selected=self.mode+1;self:queueRefresh()
end
function Preview:new(screen,button,x,y)
    local o=ISPanelJoypad.new(self,0,0,getCore():getScreenWidth(),getCore():getScreenHeight())
    o.screen=screen;o.button=button;o.clickX=x;o.clickY=y;o.step=4;o.cx=32771;o.cy=32771;o.mode=0;o.n=96;o.row=0;o.rows={}
    o.values=copy(AIG.defaults);for key,value in pairs(SandboxVars.AzasInfiniteGenerator or {}) do if AIG.defaults[key]~=nil then o.values[key]=value end end
    o.controlsW=math.min(540,math.max(360,math.floor(o.width*.36)));o.controlsX=o.width-o.controlsW-20;o.leftW=o.controlsX-40
    o.fontHeight=getTextManager():getFontHeight(UIFont.Small);o.controlHeight=math.max(28,o.fontHeight+10)
    local ch=o.controlHeight;local fh=o.fontHeight
    o.headerY=math.max(50,20+getTextManager():getFontHeight(UIFont.Large)+10)
    local measure=function(s) return getTextManager():MeasureStringX(UIFont.Small,s)+24 end
    o.footerRows=(math.max(150,measure("Back to Sandbox"))+math.max(150,measure("Presets / sharing"))+math.max(145,measure("Export map images"))+math.max(180,measure("Save / open map"))+64>o.width) and 2 or 1
    o.footerY=o.height-ch-20;o.footerTop=o.footerY-(o.footerRows-1)*(ch+6);o.statusY=o.footerTop-4*fh-20;o.noteY=o.statusY+2*fh+6
    o.mapTop=o.headerY+3*(ch+8)+4
    o.mapSize=math.max(64,math.min(o.leftW,o.statusY-o.mapTop-ch-24));o.mapLeft=20+(o.leftW-o.mapSize)/2
    local widest=0;for _,g in ipairs(AIG.controlGroups) do widest=math.max(widest,getTextManager():MeasureStringX(UIFont.Small,g)+20) end
    o.groupCols=math.max(1,math.min(4,math.floor((o.controlsW+6)/(widest+6))))
    o.compactGroups=o.groupCols<3 or o.height<820
    o.groupsY=o.headerY;o.moreY=o.groupsY+(o.compactGroups and 1 or math.ceil(#AIG.controlGroups/o.groupCols))*(ch+6)
    o.panelY=o.moreY+ch+10;o.hintY=o.footerTop-4*fh-14
    o.backgroundColor={r=.035,g=.05,b=.045,a=1};return o
end
function Preview:rebuild()
    self.pendingAt=nil;self.previewError=nil;self:syncSettings();self.ready=AIG.configure(self.values);self.row=0;self.buildRows={}
    self.low=100000;self.high=-100000;self.hillStatus=AIG.hillStatus()
    local half=self.step*self.n/2;self.cx=math.max(half,math.min(64255-half,self.cx));self.cy=math.max(half,math.min(64255-half,self.cy))
    self.x0=math.floor(self.cx-half);self.y0=math.floor(self.cy-half)
    self.previewId=nil
    if self.ready and AzasInfiniteGenerator.requestDetailedPreview then
        -- World span stays separate from image resolution; saved views and brush
        -- coordinates retain the same framing while the image gains real detail.
        self.imageSize=math.min(self.n*self.step,math.max(256,math.min(768,math.floor(self.mapSize/64)*64)))
        self.previewId=AzasInfiniteGenerator.requestDetailedPreview(self.x0,self.y0,self.n*self.step,self.imageSize,self.mode)
    elseif self.ready and AzasInfiniteGenerator.requestPreview then
        self.previewId=AzasInfiniteGenerator.requestPreview(self.x0,self.y0,self.step,self.n,self.mode)
    end
    if self.controlPanel then self.controlPanel:sync() end
    if self.go then self.go:setEnable(false) end
end
function Preview:createChildren()
    local function button(x,y,w,text,fn)
        local b=ISButton:new(x,y,w,self.controlHeight,text,self,fn);b:initialise();self:addChild(b);return b
    end
    local goWidth=math.max(180,getTextManager():MeasureStringX(UIFont.Small,self.editor and "Save / open map" or "Use this world")+24)
    self.go=button(self.width-20-goWidth,self.footerY,goWidth,self.editor and "Save / open map" or "Use this world",function(p) if p.editor then AIG.projects(p) elseif p:canContinue() then p:close(true) end end)
    local backWidth=math.max(150,getTextManager():MeasureStringX(UIFont.Small,self.editor and "Main menu" or "Back to Sandbox")+24)
    local shareWidth=math.max(150,getTextManager():MeasureStringX(UIFont.Small,"Presets / sharing")+24)
    button(20,self.footerY,backWidth,self.editor and "Main menu" or "Back to Sandbox",function(p) p:close(false) end)
    button(28+backWidth,self.footerY,shareWidth,"Presets / sharing",function(p) AIG.customizer(p,"share") end)
    self.exportButton=button(self.footerRows==2 and 20 or 36+backWidth+shareWidth,self.footerTop,math.max(145,getTextManager():MeasureStringX(UIFont.Small,"Export map images")+24),"Export map images",function(p)
        if p:canContinue() then p.exportMessage=AzasInfiniteGenerator.exportPreview(p.x0,p.y0,p.step) end
    end)
    local ch=self.controlHeight;local sy=self.headerY
    local seedX=20+getTextManager():MeasureStringX(UIFont.Small,"Seed")+10
    local seedW=math.max(82,getTextManager():MeasureStringX(UIFont.Small,"New seed")+18)
    self.seedEntry=ISTextEntryBox:new(self.values.Seed,seedX,sy,20+self.leftW-seedW-8-seedX,ch);self.seedEntry:initialise();self.seedEntry:instantiate();self.seedEntry:setMaxTextLength(4096);self:addChild(self.seedEntry)
    self.seedEntry.target=self;self.seedEntry.onTextChangeFunction=function(p,entry)
        if p.syncingSeed then return end
        local value=entry:getText();p.seedError=not string.find(value,"%S") and "Enter a seed to preview this world." or nil
        if not p.seedError then p:changeOption("Seed",value) end
    end
    button(20+self.leftW-seedW,sy,seedW,"New seed",function(p)
        p:changeOption("Seed","Wilderness "..tostring(ZombRand(1000000000)));p.seedError=nil;p:refreshEditors()
    end)
    self.preset=ISComboBox:new(20,sy+ch+8,self.leftW,ch,self,Preview.applyPreset);self.preset:initialise();self.preset:addOption("Start from a landscape preset...")
    for _,preset in ipairs(presets) do self.preset:addOption(preset[1]) end;self:addChild(self.preset)
    local zoomW=math.max(62,getTextManager():MeasureStringX(UIFont.Small,"Zoom +")+16);local ly=sy+2*(ch+8)
    self.layer=ISComboBox:new(20,ly,self.leftW-2*(zoomW+8),ch,self,function(p) p.mode=p.layer.selected-1;p:queueRefresh() end)
    self.layer:initialise();for _,name in ipairs(palettes) do self.layer:addOption(name) end;self:addChild(self.layer)
    button(20+self.leftW-2*zoomW-8,ly,zoomW,"Zoom +",function(p) p.step=math.max(1,math.floor(p.step/2));p:queueRefresh() end)
    button(20+self.leftW-zoomW,ly,zoomW,"Zoom -",function(p) p.step=math.min(128,p.step*2);p:queueRefresh() end)
    local nav={{"West",-1,0},{"North",0,-1},{"Spawn",0,0},{"South",0,1},{"East",1,0}};local navWidth=(self.mapSize-24)/5
    for i,item in ipairs(nav) do button(self.mapLeft+(i-1)*(navWidth+6),self.mapTop+self.mapSize+10,navWidth,(getTextManager():MeasureStringX(UIFont.Small,item[1])+12>navWidth and string.sub(item[1],1,1) or item[1]),function(p)
        if item[1]=="Spawn" then p.cx=32771;p.cy=32771 else p.cx=p.cx+item[2]*p.step*48;p.cy=p.cy+item[3]*p.step*48 end;p:queueRefresh()
    end) end
    self.groupButtons={}
    if self.compactGroups then
        self.groupSelect=ISComboBox:new(self.controlsX,self.groupsY,self.controlsW,ch,self,function(p,c) p:selectGroup(AIG.controlGroups[c.selected]) end)
        self.groupSelect:initialise();for _,group in ipairs(AIG.controlGroups) do self.groupSelect:addOption(group) end;self:addChild(self.groupSelect)
    else
        local cols=self.groupCols;local gw=(self.controlsW-6*(cols-1))/cols
        for i,group in ipairs(AIG.controlGroups) do self.groupButtons[group]=button(self.controlsX+(i-1)%cols*(gw+6),self.groupsY+math.floor((i-1)/cols)*(ch+6),gw,group,function(p) p:selectGroup(group) end) end
    end
    local rw=math.max(132,getTextManager():MeasureStringX(UIFont.Small,"Reset group")+18)
    self.more=ISTickBox:new(self.controlsX,self.moreY,self.controlsW-rw-8,ch,"",self,function(p,index,value) p.controlPanel:rebuild(nil,value) end);self.more:initialise();self.more:addOption("Advanced");self:addChild(self.more)
    button(self.controlsX+self.controlsW-rw,self.moreY,rw,"Reset group",function(p) p:resetGroup() end)
    self.controlPanel=AIG.newControls(self,self.controlsX,self.panelY,self.controlsW,self.hintY-self.panelY-10);self:addChild(self.controlPanel);self.controlPanel:rebuild("Terrain")
    self.painter=AIG.newPainter(self,self.controlsX,self.panelY,self.controlsW,self.hintY-self.panelY-10);self:addChild(self.painter);self.painter:rebuild();self.painter:setVisible(false)
    self.paintButton=button(self.width-20-math.max(122,getTextManager():MeasureStringX(UIFont.Small,"World settings")+18),16,math.max(122,getTextManager():MeasureStringX(UIFont.Small,"World settings")+18),"Paint mode",function(p)
        p.painting=not p.painting;p.controlPanel:setVisible(not p.painting);p.painter:setVisible(p.painting);p.paintButton:setTitle(p.painting and "World settings" or "Paint mode")
        if p.painting and p.values.Revision==1 then p:setOption("Revision",2) end
        if p.painting then p.painter:select(p.painter.selectedTool) else p.painter.vertices=nil;p.painter.stroke=nil end
    end)
    self.controlHint=AIG.groupHint("Terrain");self:rebuild()
    if AzasInfiniteGenerator and AzasInfiniteGenerator.saveMap then local _,_,signature=AIG.mapSnapshot(self);self.savedSignature=signature end
end
function Preview:settingsError() return self.bridgeError or self.seedError or self.controlPanel and self.controlPanel:firstError() or (not self.ready and (AIG.error or "Enable and approve the Aza Infinite World Java mod, then restart.")) end
function Preview:errorMessage() return self:settingsError() or self.previewError end
function Preview:canContinue() return self.ready and not self.pendingAt and self.row>=self.n and not self:errorMessage() end
function Preview:finishImage()
    self.displayX=self.x0;self.displayY=self.y0;self.displayStep=self.step
    self.displayLow=self.low;self.displayHigh=self.high
end
function Preview:update()
    ISPanelJoypad.update(self)
    if self.pendingAt and getTimestampMs()>=self.pendingAt and not self.seedError and not self.controlPanel:firstError() then self:rebuild() end
    local error=self:errorMessage()
    if self.ready and not self.pendingAt and not error and self.row<self.n then
        if self.previewId then
            local state=AzasInfiniteGenerator.previewState(self.previewId)
            if state=="ready" then
                local texture=AzasInfiniteGenerator.previewTexture(self.previewId)
                if texture then
                    self.previewTexture=texture;self.rows={};self.row=self.n
                    self.low=AzasInfiniteGenerator.previewLow(self.previewId);self.high=AzasInfiniteGenerator.previewHigh(self.previewId);self:finishImage()
                end
            elseif string.sub(state,1,6)=="ERROR:" then self.previewError=string.sub(state,7) end
        else
        -- Compatibility with an older Java module. Bound UI work by elapsed time
        -- instead of imposing 32 frames of delay even on a trivial map.
        local deadline=getTimestampMs()+6
        for _=1,self.n do
            if self.row>=self.n then break end
            local encoded=AzasInfiniteGenerator.previewRow(self.x0,self.y0+self.row*self.step,self.step,self.n,self.mode)
            if self.mode==1 then for column=0,self.n-1,4 do
                local h=AzasInfiniteGenerator.heightAt(self.x0+column*self.step,self.y0+self.row*self.step);self.low=math.min(self.low,h);self.high=math.max(self.high,h)
            end end
            local runs={};for length,color in string.gmatch(encoded,"(%d+):(%d+);") do
                color=tonumber(color);runs[#runs+1]={tonumber(length),math.floor(color/65536)/255,math.floor(color/256)%256/255,color%256/255}
            end
            self.buildRows[self.row+1]=runs;self.row=self.row+1
            if getTimestampMs()>=deadline then break end
        end
        if self.row>=self.n then self.rows=self.buildRows;self.previewTexture=nil;self:finishImage() end
        end
    end
    self.go:setEnable(self:canContinue());self.exportButton:setEnable(self:canContinue())
end
function Preview:drawWrapped(text,x,y,width,r,g,b,maxLines)
    local h=getTextManager():getFontHeight(UIFont.Small)
    for i,line in ipairs(AIG.wrapControlText(text,width)) do if i>(maxLines or 4) then break end;self:drawText(line,x,y+(i-1)*h,r,g,b,1,UIFont.Small) end
end
function Preview:render()
    ISPanelJoypad.render(self)
    local title=self.editor and "Aza's Infinite Generator Editor" or "Aza's Infinite Generator"
    local font=UIFont.Large
    if getTextManager():MeasureStringX(font,title)>self.leftW then title="Infinite Generator";font=UIFont.Medium end
    self:drawText(title,20,16,.85,.93,.76,1,font)
    self:drawText("Seed",20,self.headerY+5,.68,.78,.7,1,UIFont.Small)
    self:drawText("Settings",self.controlsX,20,.85,.93,.76,1,UIFont.Medium)
    self:drawRect(self.mapLeft,self.mapTop,self.mapSize,self.mapSize,1,.06,.09,.075)
    local px=self.mapSize/self.n
    if self.previewTexture then
        self:drawTextureScaled(self.previewTexture,self.mapLeft,self.mapTop,self.mapSize,self.mapSize,1,1,1,1)
    else for row,runs in ipairs(self.rows) do
        local at=0;for _,run in ipairs(runs) do self:drawRect(self.mapLeft+at*px,self.mapTop+(row-1)*px,run[1]*px+.5,px+.5,1,run[2],run[3],run[4]);at=at+run[1] end
    end end
    if self.displayStep then
        local sx=(32771-self.displayX)/self.displayStep*px;local sy=(32771-self.displayY)/self.displayStep*px
        if sx>=0 and sy>=0 and sx<self.mapSize and sy<self.mapSize then self:drawRect(self.mapLeft+sx-3,self.mapTop+sy-3,6,6,1,1,1,1) end
    end
    if self.painting then self.painter:overlay() end
    local detail=self.imageSize and string.format(" Detail: %.1f tiles per pixel.",self.n*self.step/self.imageSize) or ""
    local error=self:errorMessage();local status=error or ((self.pendingAt or self.row<self.n) and "Updating preview..." or "Ready - preview spans "..self.n*self.step.." tiles."..detail.." White marks spawn.")
    self:drawWrapped(status,20,self.statusY,self.leftW,error and 1 or .8,error and .5 or .9,.65,2)
    local note=self.mode==1 and (string.format("Relief in view: %.1f to %.1f. ",self.displayLow or 0,self.displayHigh or 0)..self.hillStatus) or self.mode==7 and "Tree coverage estimate; zoom in for individual tree slots. Exact trees are rolled when chunks load." or "Thin roads are emphasized at regional scales. Zoom in to inspect tile widths."
    if self.exportMessage then self.exportMessage=AzasInfiniteGenerator.exportStatus();note=self.exportMessage end
    self:drawWrapped(note,20,self.noteY,self.leftW,.65,.76,.66,2)
    local hint=self.controlHint or AIG.groupHint(self.controlPanel.group)
    if self.controlPanel.group=="Terrain" and self.values.TerrainLayers~="" then hint="Custom terrain layers are active and paint over the basic bands. Enable Advanced to edit them. "..hint end
    if self.values.Revision==1 then hint="Legacy revision 1 is selected in Sandbox; many newer rules are not used. Choose revision 2 there for the full editor." end
    if self.painting then hint=self.painter:hint() end
    self:drawWrapped(hint,self.controlsX+8,self.hintY,self.controlsW-16,.72,.83,.73,4)
end
function Preview:onMouseDown(x,y)
    if self.painting then return self.painter:down(x,y) end
    return false
end
function Preview:onMouseMove(dx,dy)
    if self.painting then self.painter:move(self:getMouseX(),self:getMouseY()) end
end
function Preview:onMouseUp(x,y)
    if self.painting then return self.painter:up() end
    return false
end
function Preview:onMouseUpOutside(x,y) return self:onMouseUp(x,y) end
function Preview:releaseImage()
    self.previewId=nil;self.previewTexture=nil
    if AzasInfiniteGenerator and AzasInfiniteGenerator.closePreview then AzasInfiniteGenerator.closePreview() end
end
function Preview:close(accept)
    if accept and not self:canContinue() then return end
    if accept and self.painter and self.painter.vertices then self.painter.message="Finish or cancel your outline before starting.";return end
    if self.editor then
        local problem=AIG.recoverMap(self);if problem then self.painter.message=problem;self.painting=true;self.painter:setVisible(true);self.controlPanel:setVisible(false);return end
        self:setVisible(false);self:removeFromUIManager();self:releaseImage();self.screen.bottomPanel:setVisible(true);self:restoreMenu();AIG.editor=nil;AIG.configure();return
    end
    self:syncSettings();self:setVisible(false);self:removeFromUIManager();self:releaseImage();self:restoreMenu();self.screen:setVisible(true,self.screen.joyfocus)
    if accept then self.screen.aigApproved=true;self.screen:onOptionMouseDown(self.button,self.clickX,self.clickY) end
end
local original=SandboxOptionsScreen.onOptionMouseDown
function SandboxOptionsScreen:onOptionMouseDown(button,x,y)
    if button.internal=="PLAY" and getWorld():getMap()==AIG.map and not self.aigApproved then
        self:setSandboxVars();self:setVisible(false)
        local p=Preview:new(self,button,x,y);p:open();if self.aigMapMeta then AIG.applyMap(p,p.values,self.aigMapMeta) end;return
    end
    self.aigApproved=nil;return original(self,button,x,y)
end
local originalNext=MapSpawnSelect.clickNext
function MapSpawnSelect:clickNext()
    originalNext(self)
    if MainScreen.instance.createWorld and getWorld():getMap()==AIG.map and getWorld():getGameMode()~="Sandbox" and getWorld():getGameMode()~="Multiplayer" then
        MainScreen.instance.charCreationProfession:setVisible(false)
        MainScreen.instance.sandOptions.previousScreen="MapSpawnSelect"
        MainScreen.instance.sandOptions:setVisible(true,self.joyfocus)
    end
end
