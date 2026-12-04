-- Actual installed slider logic, with doubles for the window and game state.
function require(_) end
local map="Aza Infinite World"
local sw,sh,clock=1280,900,0
local fontHeight=16
function getTimestampMs() return clock end
function getWorld() return {getMap=function() return map end,getGameMode=function() return "Sandbox" end} end
function getCore() return {getScreenWidth=function() return sw end,getScreenHeight=function() return sh end} end
function getTextManager() return {getFontHeight=function() return fontHeight end,MeasureStringX=function(_,font,text) return #text*7*fontHeight/16 end} end
function getText(s) return s end
local randomState=9173
function ZombRand(n) randomState=(randomState*16807)%2147483647;return randomState%n end
UIFont={Large=1,Medium=2,Small=3}
local base={}
local roots={}
function base:derive(_) local c={};setmetatable(c,{__index=self});c.__index=c;return c end
function base:new(x,y,w,h,text,target,fn) local o={x=x,y=y,width=w,height=h,text=text,target=target,fn=fn,selected=1};setmetatable(o,{__index=self});return o end
function base:initialise() end
function base:addChild(c) self.children=self.children or {};table.insert(self.children,c);c.parent=self;if c.createChildren then c:createChildren() end end
function base:removeChild(c) for i,v in ipairs(self.children or {}) do if v==c then table.remove(self.children,i);break end end end
function base:instantiate() end
function base:setTitle(s) self.text=s end
function base:setName(s) self.text=s end
function base:setText(s) self.text=s end
function base:getText() return self.text end
function base:bringToTop()
 for i,v in ipairs(roots) do if v==self then table.remove(roots,i);break end end
 roots[#roots+1]=self
end

function base:addToUIManager() currentPreview=self;if self.createChildren then self:createChildren() end;self:bringToTop() end
function base:removeFromUIManager() self.removed=true;for i,v in ipairs(roots) do if v==self then table.remove(roots,i);break end end end
function base:setVisible(v) self.visible=v end
function base:getIsVisible() return self.visible~=false end
function base:setEnable(v) self.enabled=v;self.enable=v end
function base:addOption(text) self.options=self.options or {};table.insert(self.options,text) end
function base:clear() self.options={};self.selected=1 end
function base:update() end
function base:prerender() end
function base:render() end
function base:drawRect(...) end
function base:drawText(...) end
function base:drawTextureScaled(...) end
function base:setMultipleLine(...) end
function base:setMaxTextLength(...) end
function base:getHeight() return self.height end
function base:getWidth() return self.width end
function base:setScrollChildren(...) end
function base:setScrollHeight(h) self.scrollHeight=h end
function base:getScrollHeight() return self.scrollHeight or 0 end
function base:setYScroll(y) self.scroll=y end
function base:getYScroll() return self.scroll or 0 end
function base:addScrollBars() self.vscroll={} end
function base:setStencilRect(...) end
function base:clearStencilRect() end
function base:isMouseOver() return false end
Clipboard={setClipboard=function(text) clipboard=text end,getClipboard=function() return clipboard end}
function getTexture(name) return {name=name} end
ISLabel=base:derive("Label")
function ISLabel:new(x,y,h,text,...) return base.new(self,x,y,200,h,text) end
ISPanelJoypad=base;ISPanel=base;ISButton=base
assert(loadstring(buttonSource))();local nativeButton=ISButton;ISButton=base
function getSoundManager() return {playUISound=function() end} end
ISComboBox=base:derive('Combo')
function ISComboBox:new(x,y,w,h,target,fn) return base.new(self,x,y,w,h,nil,target,fn) end
ISTickBox=base:derive('TickBox')
function ISTickBox:new(...) local o=base.new(self,...);o.selected={};return o end
ISTextEntryBox=base:derive('TextEntry')
function ISTextEntryBox:new(text,x,y,w,h) local o=base.new(self,x,y,w,h);o.text=text;return o end
assert(loadstring(sliderSource))()
local calls,commits,builds=0,0,0
SandboxOptionsScreen={onOptionMouseDown=function() calls=calls+1 end}
MapSpawnSelect={clickNext=function() end}
local s=setmetatable({controls={}}, {__index=SandboxOptionsScreen})
function s:setVisible(v) self.visible=v end
function s:setSandboxVars()
    commits=commits+1;SandboxVars.AzasInfiniteGenerator={}
    for key,kind in pairs(AIG.optionKinds) do local c=self.controls['AzasInfiniteGenerator.'..key]
        local value=c.value;if kind=='boolean' then value=c.selected[1] elseif kind=='enum' then value=c.selected end
        SandboxVars.AzasInfiniteGenerator[key]=value
    end
end
for key,value in pairs(AIG.defaults) do
    s.controls['AzasInfiniteGenerator.'..key]={value=value,setText=function(self,v) self.value=tonumber(v) or v end,selected=AIG.optionKinds[key]=='enum' and value or {value}}
end
s.controls['AzasInfiniteGenerator.Seed'].value='UI seed'
AIG.groundTiles={"blends_natural_01_0","blends_natural_01_1"}
SandboxVars={AzasInfiniteGenerator={},WaterShutModifier=123,ElecShutModifier=456}
AIG.map=map;AIG.configure=function() builds=builds+1;return AzasInfiniteGenerator~=nil end;AIG.hillStatus=function() return "Hills ready" end
AzasInfiniteGenerator={previewRow=function(...) return "96:5000000;" end,heightAt=function() return 9 end}
assert(loadstring(windowsSource))();assert(loadstring(layersSource))();assert(loadstring(customizerSource))();assert(loadstring(profilesSource))();assert(loadstring(controlsSource))();assert(loadstring(painterSource))();assert(loadstring(projectsSource))();assert(loadstring(previewSource))()
local function finish(p) clock=clock+200;for i=1,34 do p:update() end;assert(p:canContinue()) end
local function button(panel,label) for _,c in ipairs(panel.children) do if c.text==label then return c end end error('Missing button '..label) end
local function click(panel,label)
 local c=button(panel,label);c.onclick=c.fn;c.onClickArgs={};c.enable=c.enabled~=false;c.sounds={activate='UIActivateButton'}
 nativeButton.onMouseDown(c,1,1);nativeButton.onMouseUp(c,1,1)
end
-- Coordinate/stack routing is a double; button press/release is installed B42 Lua.
local function hit(root,x,y)
 if not root:getIsVisible() or root.removed or x<root.x or y<root.y or x>=root.x+root.width or y>=root.y+root.height then return end
 for i=#(root.children or {}),1,-1 do local child=hit(root.children[i],x-root.x,y-root.y);if child then return child end end
 return root
end
local function pointerClick(panel,label)
 local c=button(panel,label);local x,y=c.x+c.width/2,c.y+c.height/2;local parent=panel
 while parent do x=x+parent.x;y=y+parent.y;parent=parent.parent end
 local target;for i=#roots,1,-1 do target=hit(roots[i],x,y);if target then break end end
 assert(target==c,'Pointer blocked at '..label..' by '..tostring(target and target.text));click(panel,label)
end
s:onOptionMouseDown({internal='PLAY'},0,0)
local p=currentPreview;assert(calls==0 and not s.visible);finish(p);p:render()
local oldRows=p.rows;local oldBuilds=builds;local oldCommits=commits
local slider=p.controlPanel.rows.Water.control
slider:setCurrentValue(.6);slider:setCurrentValue(.55)
assert(p:getOption('Water')==.55 and p:getOption('DarkThreshold')>=.55)
assert(not p:canContinue() and p.rows==oldRows)
p:update();assert(builds==oldBuilds and commits==oldCommits)
finish(p);assert(builds==oldBuilds+1 and p.rows~=oldRows)
assert(SandboxVars.WaterShutModifier==123 and SandboxVars.ElecShutModifier==456)
assert(s.controls['AzasInfiniteGenerator.Water'].value==.55)
local entry=p.controlPanel.rows.Water.entry
entry:setText('-');entry.onTextChangeFunction(entry.target,entry);p:update();assert(not p:canContinue());p:close(true);assert(calls==0)
entry:setText('0.2');entry.onTextChangeFunction(entry.target,entry);finish(p)
p:selectGroup('Vegetation');assert(p.mode==7);local rows=p.controlPanel.rows
rows.Vegetation.control.fn(rows.Vegetation,1,false);assert(not p:getOption('Vegetation') and not s.controls['AzasInfiniteGenerator.Vegetation'].selected[1])
rows.VegetationMode.control.selected=2;rows.VegetationMode.control.fn(rows.VegetationMode,rows.VegetationMode.control);assert(p:getOption('VegetationMode')==2 and s.controls['AzasInfiniteGenerator.VegetationMode'].selected==2)
assert(not rows.TreeSpacing and rows.TreeLayout and rows.TreeNeighbors and rows.ForestPatchiness)
rows.TreeNeighbors.control:setCurrentValue(3);assert(p:getOption('TreeNeighbors')==3)
rows.ForestPatchiness.control:setCurrentValue(.85);assert(p:getOption('ForestPatchiness')==.85)
assert(rows.ForestAge and rows.ForestAgeMix and rows.TreeMinSize and rows.TreeMaxSize and rows.SaplingShare)
rows.ForestAge.control:setCurrentValue(90);rows.ForestAgeMix.control:setCurrentValue(0);rows.SaplingShare.control:setCurrentValue(.2)
rows.TreeMinSize.control.selected=5;rows.TreeMinSize.control.fn(rows.TreeMinSize,rows.TreeMinSize.control)
assert(p:getOption('TreeMinSize')==5 and p:getOption('TreeMaxSize')==5)
rows.TreeMaxSize.control.selected=2;rows.TreeMaxSize.control.fn(rows.TreeMaxSize,rows.TreeMaxSize.control)
assert(p:getOption('TreeMinSize')==2 and p:getOption('TreeMaxSize')==2)
assert(SandboxVars.AzasInfiniteGenerator.SaplingShare==.2 and SandboxVars.AzasInfiniteGenerator.ForestAge==90)
p:applyProfile('Vegetation',AIG.vegetationPresets[3]);assert(p:getOption('ForestAge')==90 and p:getOption('TreeMinSize')==3 and p:getOption('SaplingShare')==.08)
p:resetGroup();assert(p:getOption('ForestAge')==60 and p:getOption('SaplingShare')==.12)

-- Every numeric slider has valid endpoints and callbacks, including rare probabilities.
for _,group in ipairs(AIG.controlGroups) do
 p:selectGroup(group);p.controlPanel:rebuild(nil,true)
 for key,row in pairs(p.controlPanel.rows) do
  if row.entry then
   local schema=AIG.schemaByKey[key];row.control:setCurrentValue(AIG.sliderValue(schema,schema.min));assert(math.abs(p:getOption(key)-schema.min)<.00001,key)
   row.control:setCurrentValue(AIG.sliderValue(schema,schema.max));assert(math.abs(p:getOption(key)-schema.max)<.00001,key)
  end
 end
 p.controlPanel:prerender();p.controlPanel:render();p:render();p:resetGroup()
end
p:selectGroup('Roads');p.controlPanel:rebuild(nil,true)
p:changeOption('HighwayMinLength',1024);assert(p:getOption('HighwayMaxLength')>=1024)
p:changeOption('HighwayMaxLength',256);assert(p:getOption('HighwayMinLength')<=256)
p:changeOption('Town_BusinessLots',95);p:changeOption('Town_MixedLots',20)
assert(p:getOption('Town_BusinessLots')==80 and p:getOption('Town_MixedLots')==20)
p:changeOption('Town_BusinessLots',100);assert(p:getOption('Town_MixedLots')==0)
p:selectGroup('Town buildings');p:resetGroup();assert(p:getOption('Town_SettlementStyle')==2)
p:selectGroup('Vegetation');p:resetGroup();AIG.editLayers(p,true);local editor=currentPreview
assert(#editor.rows==6);editor.widgets[1][2]:setText('2');assert(not editor:readRows())
editor.widgets[1][2]:setText('0.25');assert(editor:readRows());editor:close(true)
assert(string.find(s.controls['AzasInfiniteGenerator.VegetationLayers'].value,'1|0.25|70',1,true));finish(p)
p:selectGroup('Palette');local grid;for _,item in ipairs(p.controlPanel.items) do if item.cols then grid=item end end;assert(grid:onMouseDown(4,4));assert(p:getOption('Floor1')==AIG.groundTiles[1])
-- Every profile and random roll is section-scoped, keeps seed/revision, and
-- goes through the same controls/refresh path as hand edits.
presetFixtures={};local profileCount=0
local function fixture(group,profile)
 local before={};for k,v in pairs(p.values) do before[k]=v end
 for key,_ in pairs(profile[2]) do assert(AIG.schemaByKey[key] and AIG.schemaByKey[key].page==group,group.."/"..key) end
 p:applyProfile(group,profile)
 local lines={}
 for _,row in ipairs(AIG.optionSchema) do
  local v=p:getOption(row.key)
  if row.page~=group or row.key=="Seed" or row.key=="Revision" then assert(v==before[row.key],"Leaked "..row.key) end
  if row.kind~="string" and row.kind~="boolean" then assert(v>=row.min-.000001 and v<=row.max+.000001,row.key) end
  lines[#lines+1]=row.key.."="..tostring(v)
 end
 assert(p.values.Water<=p.values.DarkThreshold and p.values.DarkThreshold<=p.values.MediumThreshold and p.values.MediumThreshold<=p.values.LightThreshold and p.values.LightThreshold<=p.values.SandThreshold)
 assert(p.values.TreeMinSize<=p.values.TreeMaxSize)
 presetFixtures[#presetFixtures+1]={group.." / "..profile[1],table.concat(lines,"\n")}
end
for _,group in ipairs(AIG.controlGroups) do
 p:selectGroup(group);local profiles=AIG.sectionPresets[group];assert(#profiles>=(group=="Lots" and 3 or string.sub(group,1,4)=="Town" and 1 or 6))
 for _,profile in ipairs(profiles) do fixture(group,profile);profileCount=profileCount+1 end
 for i=1,20 do fixture(group,AIG.randomSection(group)) end
 p:resetGroup();click(p.controlPanel,'Randomize this section');finish(p)
end
assert(profileCount==69)
AzasInfiniteGenerator.exportSection=function(seed,settings,group) return group=="" and 'world text' or 'section text' end
AzasInfiniteGenerator.importPreset=function(text)
 if text=='bad' then return 'ERROR:bad preset' end
 if text=='section text' then return 'DetailDensity=1.5\n' end
 return 'DetailDensity=2\nFloor1=blends_natural_01_1\n'
end
local library={}
AzasInfiniteGenerator.listPresets=function() local names={};for name in pairs(library) do names[#names+1]=name end;table.sort(names);return table.concat(names,"\n") end
AzasInfiniteGenerator.savePreset=function(name,text) if name=='' then return 'ERROR:Name required' end;if library[name] then return 'ERROR:Name exists' end;library[name]=text;return 'Saved locally: '..name end
AzasInfiniteGenerator.loadPreset=function(name) return library[name] or 'ERROR:Not found' end
AIG.customizer(p,'share');local share=currentPreview
assert(share.entry:getText()=='world text');click(share,'Copy text');assert(clipboard==share.entry:getText())
local before=p:getOption('DetailDensity');share.entry:setText('bad');click(share,'Apply preset');assert(share.message=='bad preset' and p:getOption('DetailDensity')==before)
share.entry:setText('world text');share.name:setText('My forest');click(share,'Save text locally');assert(library['My forest']=='world text' and p:getOption('DetailDensity')==before)
share.entry:setText('different');click(share,'Save text locally');assert(share.message=='Name exists' and library['My forest']=='world text')
share.saved.selected=2;click(share,'Load saved into text');assert(share.entry:getText()=='world text' and p:getOption('DetailDensity')==before)
click(share,'Apply preset');assert(p:getOption('DetailDensity')==2 and p:getOption('Floor1')==AIG.groundTiles[2])
share.scope.selected=6;click(share,'Export to text');assert(share.entry:getText()=='section text')
local seed=p.values.Seed;click(share,'Apply preset');assert(p.values.DetailDensity==1.5 and p.values.Seed==seed and p.values.Floor1==AIG.groundTiles[2])
clipboard='pasted test';click(share,'Paste clipboard');assert(share.entry:getText()=='pasted test');share:render()
click(share,'Back');finish(p)
-- Draw against the displayed viewport, not pending pan/zoom coordinates.
AzasInfiniteGenerator.validateDesign=function(text) if string.find(text,"reject",1,true) then return "Rejected drawing" end;return "" end
local paint=p.painter;p.painting=true
-- Construction switches are live recipe controls, not cosmetic painter state.
local function constructionSwitch(tool,label,key)
 paint:select(tool)
 local switch
 for _,widget in ipairs(paint.widgets) do
  if widget.options and widget.options[1]==label then switch=widget;break end
 end
 assert(switch,'Missing painter construction control: '..label)
 switch.fn(switch.target,1,false);assert(p.values[key]==false)
 switch.fn(switch.target,1,true);assert(p.values[key]==true)
 finish(p)
end
constructionSwitch(5,'Level lot ground','LotEarthworks')
constructionSwitch(4,'Roadbed and shoulders','RoadEarthworks')
paint:select(1);finish(p)
local mx,my=p.mapLeft+p.mapSize/2,p.mapTop+p.mapSize/2
paint:down(mx,my);paint:move(mx+30,my+5);paint:up();finish(p)
local drawn=AIG.drawing(p.values);assert(string.sub(drawn,1,1)=="g" and #drawn>10)
local record=AIG.drawingMarks(drawn)[1].values
assert(record[8]==math.floor(p.displayX+p.n*p.displayStep/2))
paint:history(false);finish(p);assert(AIG.drawing(p.values)=="")
paint:history(true);finish(p);assert(AIG.drawing(p.values)==drawn)
assert(not paint:commit("reject"));assert(AIG.drawing(p.values)==drawn and paint.message=="Rejected drawing")
p.preset.selected=2;p:applyPreset();finish(p);assert(AIG.drawing(p.values)==drawn,"World style must preserve authored layout")
paint:select(5);p.step=1;p:queueRefresh();finish(p)
local sx,sy=p.mapLeft+20,p.mapTop+20;local tile=p.mapSize/p.n
paint:down(sx,sy);paint:down(sx+20*tile,sy);paint:down(sx+20*tile,sy+16*tile);paint:finishOutline();finish(p)
local withLot=AIG.drawing(p.values);local marks=AIG.drawingMarks(withLot);assert(#marks==2 and marks[2].values[1]=="l")
local a=marks[2].values;assert(a[8]==a[#a-1] and a[9]==a[11])
paint:erase(a[8]+2,a[9]+2);finish(p);assert(AIG.drawing(p.values)==drawn)
paint:history(false);finish(p);assert(AIG.drawing(p.values)==withLot)
click(paint,'Edit a placed building');paint:down(p.mapLeft+(a[8]+2-p.displayX)/p.displayStep/p.n*p.mapSize,p.mapTop+(a[9]+2-p.displayY)/p.displayStep/p.n*p.mapSize)
assert(paint.editIndex==2);paint:options().variation=4;paint:options().strength=25;paint:finishOutline();finish(p)
local edited=AIG.drawingMarks(AIG.drawing(p.values));assert(#edited==2 and edited[2].values[5]==4 and edited[2].values[4]==25 and edited[1].raw==marks[1].raw)
paint:history(false);finish(p);assert(AIG.drawing(p.values)==withLot)
drawingFixtures={withLot}
paint.vertices={32000,32000,32010,32000};p:close(true);assert(not p.removed and paint.message=="Finish or cancel your outline before starting.")
paint.vertices=nil;p.painting=false
assert(commits==oldCommits,'Preview changes must not reroll unrelated Sandbox settings')
p:close(false);assert(calls==0 and s.visible)
-- Exercise actual setting rows and native slider logic at multiple text sizes.
local layouts=0
for _,fh in ipairs({16,24,32}) do for _,size in ipairs({{1024,768},{1280,900},{1920,1080},{2560,1440}}) do
 fontHeight=fh;sw,sh=size[1],size[2];s:onOptionMouseDown({internal='PLAY'},0,0);local p=currentPreview
 assert(p.controlPanel.height>=140,'No usable scrolling settings area')
 assert(p.mapTop+p.mapSize+p.controlHeight+10<p.statusY,'Map navigation overlaps status')
 assert(p.controlPanel.y>=p.more.y+p.more.height+8,'Settings cover the header')
 assert(p.noteY+2*fh<p.footerTop,'Text overlaps footer')
 for i,a in ipairs(p.children) do if a:getIsVisible() then
  assert(a.x>=0 and a.x+a.width<=p.width and a.y>=0 and a.y+a.height<=p.height,'Root widget outside screen: '..tostring(a.text))
  for j,b in ipairs(p.children) do if j>i and b:getIsVisible() then
   assert(a.x+a.width<=b.x or b.x+b.width<=a.x or a.y+a.height<=b.y or b.y+b.height<=a.y,'Overlapping root widgets: '..tostring(a.text)..' / '..tostring(b.text))
  end end
 end end
 for _,group in ipairs(AIG.controlGroups) do
  p:selectGroup(group);p.controlPanel:rebuild(nil,true)
  for key,row in pairs(p.controlPanel.rows) do
   assert(row.control.y>=#row.labelLines*fh+4,key..' label overlap')
   assert(row.rangeY>=row.control.y+row.control.height+4,key..' slider overlap')
   assert(row.rangeY+#row.rangeLines*fh+4<=row.height,key..' range overlap')
   for _,line in ipairs(row.labelLines) do assert(getTextManager():MeasureStringX(UIFont.Small,line)<=row.width-8,key..' wide label') end
   for _,line in ipairs(row.rangeLines) do assert(getTextManager():MeasureStringX(UIFont.Small,line)<=row.width-8,key..' wide range') end
   if row.entry then
    assert(row.control.x+row.control.width+8<=row.entry.x,key..' entry overlap')
    assert(row.entry.x+row.entry.width<=row.width,key..' entry outside row')
    row.control:setCurrentValue(AIG.sliderValue(row.schema,row.schema.default));assert(row.entry:getText()==AIG.controlFormat(p:getOption(key)))
   end
  end
 end
 for tool=1,8 do
  p.painter:select(tool)
  for i,a in ipairs(p.painter.widgets) do
   assert(a.x+a.width<=p.painter.width,'Paint widget exceeds sidebar')
   for j,b in ipairs(p.painter.widgets) do if j>i then
    assert(a.x+a.width<=b.x or b.x+b.width<=a.x or a.y+a.height<=b.y or b.y+b.height<=a.y,'Paint controls overlap')
   end end
  end
 end
 p:close(false);layouts=layouts+1
end end
fontHeight=16;print('PASS responsive settings: '..layouts..' screen/font combinations, all groups and slider callbacks')
for _,size in ipairs({{1024,768},{1280,900},{1920,1080}}) do
 sw,sh=size[1],size[2];s:onOptionMouseDown({internal='PLAY'},0,0);p=currentPreview
 assert(p.mapLeft+p.mapSize<p.controlsX and p.mapTop+p.mapSize+38<=p.height-126)
 assert(p.controlPanel.y+p.controlPanel.height<=p.height-130)
 finish(p);p:render()
 AIG.customizer(p,'share');local panel=currentPreview
 for _,child in ipairs(panel.children) do assert(child.x>=0 and child.y>=0 and child.x+child.width<=panel.width and child.y+child.height<=panel.height) end
 panel:render();click(panel,'Back');p:close(false)
end
s:onOptionMouseDown({internal='PLAY'},0,0);p=currentPreview;finish(p);p:close(true);assert(calls==1 and p.removed)
map='Muldraugh, KY';s:onOptionMouseDown({internal='PLAY'},0,0);assert(calls==2)
map='Aza Infinite World';AzasInfiniteGenerator=nil;s:onOptionMouseDown({internal='PLAY'},0,0);p=currentPreview;p:update();assert(not p.go.enabled);p:close(false);assert(calls==2)

-- Dedicated editor, reusable map library, and the real hook contract for WorldSelect.
function base:getX() return self.x end
function base:getY() return self.y end
function base:setY(y) self.y=y end
function base:setHeight(h) self.height=h end
function base:setWidth(w) self.width=w end
function base:getChildren() return self.children or {} end
local menuEvent
Events={OnMainMenuEnter={Add=function(fn) menuEvent=fn end}}
local bottom=base:new(10,10,260,600);local solo=ISLabel:new(0,80,32,"Solo")
bottom:addChild(solo)
local main=base:new(0,0,sw,sh);main.inGame=false;main.bottomPanel=bottom;main.survivalOption=solo;main.sandOptions=s;main.createWorld=true;main:addChild(bottom);main:addToUIManager()
MainScreen={instance=main,onMenuItemMouseDownMainMenu=function() end,onGainJoypadFocus=function(self) self.joypadButtonsY={} end}
SandboxOptionsScreen.setVisible=function(self,v) self.visible=v end
s.setVisible=nil
local dirs={size=function() return 1 end,get=function() return AIG.map end}
local selectedBase
WorldSelect={fillList=function(self) self.listbox.items={{item={name='Vanilla',world=1,mapDirs={size=function() return 1 end,get=function() return 'Kentucky' end}}},{item={name=AIG.map,world=2,mapDirs=dirs}}} end,
 clickNext=function(self) selectedBase=self.listbox.selected;self:setVisible(false);map=self.listbox.selected==2 and AIG.map or 'Kentucky' end,render=function() end}
local maps,sequence={},0
AzasInfiniteGenerator={previewRow=function() return '96:5000000;' end,heightAt=function() return 9 end,validateDesign=function() return '' end,
 exportPreset=function(seed,settings) return settings end,mapFolder=function() return 'temporary test library' end,
 listMaps=function() local names={};for name in pairs(maps) do names[#names+1]=name end;table.sort(names);return table.concat(names,'\n') end,
 openMap=function(name) return maps[name] or 'ERROR:Missing map' end,
 saveMap=function(name,settings,view,revision)
  if maps[name] and revision=='' then return 'ERROR:Map exists' end
  sequence=sequence+1;maps[name]='@name='..name..'\n@revision='..sequence..'\n@view='..view..'\n'..settings..'\n';return maps[name]
 end}
assert(loadstring(editorSource))();menuEvent();local count=#bottom.children;menuEvent();assert(#bottom.children==count and MainScreen.instance.aigEditorOption.text=="Aza's Infinite Generator Editor")
local oldVars=SandboxVars.AzasInfiniteGenerator;local priorSeed=s.controls['AzasInfiniteGenerator.Seed'].value
AIG.openEditor();local editor=AIG.editor;finish(editor);assert(editor.editor and editor.painting and not bottom.visible and not main:getIsVisible())
editor:changeOption('Trees',.27);editor.cx=32010;editor.cy=32012;editor.step=1;editor.mode=5;editor.painter.selectedTool=5;editor:queueRefresh();finish(editor)
assert(SandboxVars.AzasInfiniteGenerator==oldVars and s.controls['AzasInfiniteGenerator.Seed'].value==priorSeed,'Editing must not mutate a game setup')
AIG.projects(editor);local files=currentPreview;files.name:setText('My town');click(files,'Save as new map');assert(editor.projectName=='My town' and maps['My town'])
local originalMap=maps['My town'];click(files,'Save as new map');assert(files.message=='Map exists' and maps['My town']==originalMap)
click(files,'Back to editor');editor:changeOption('Trees',.7);finish(editor)
AIG.projects(editor);files=currentPreview;click(files,'Save changes');assert(maps['My town']~=originalMap)
click(files,'Back to editor');editor:changeOption('Trees',.9);finish(editor);AIG.projects(editor);files=currentPreview
files.saved.selected=2;click(files,'Open selected map');finish(editor);assert(editor.values.Trees==.7 and editor.cx==32010 and editor.cy==32012 and editor.step==1)
assert(sequence==3,'Unsaved edits should be recoverable before opening a map')
editor.painter.vertices={32000,32000,32010,32000};click(files,'Save changes');assert(string.find(files.message,'Finish or cancel'))
editor.painter.vertices=nil;files:render();click(files,'Back to editor');editor:close(false);assert(AIG.editor==nil and bottom.visible and main:getIsVisible())
local chooser=setmetatable({listbox={selected=1,items={},addItem=function(self,text,item) self.items[#self.items+1]={item=item} end},setVisible=base.setVisible},{__index=WorldSelect})
chooser:fillList();assert(#chooser.listbox.items==4);chooser.listbox.selected=3;chooser:clickNext();assert(selectedBase==2 and AIG.pendingMap and map==AIG.map)
s:setVisible(true);assert(not AIG.pendingMap and s.controls['AzasInfiniteGenerator.Trees'].value==.7 and s.aigMapMeta.name=='My town')
s:onOptionMouseDown({internal='PLAY'},0,0);local ready=currentPreview;finish(ready);assert(ready.projectName=='My town' and ready.values.Trees==.7 and ready.cx==32010);ready:close(false)
chooser.listbox.selected=1;chooser:clickNext();assert(not AIG.pendingMap and not s.aigMapMeta and selectedBase==1)
chooser.listbox.selected=3;maps['My town']=nil;chooser:clickNext();assert(chooser.visible and chooser.aigMapError=='Missing map' and not AIG.pendingMap)
local held=AzasInfiniteGenerator;AzasInfiniteGenerator=nil;AIG.openEditor();assert(AIG.editor);AIG.editor:close(false);assert(not AIG.editor and bottom.visible,tostring(AIG.editor and AIG.editor.painter.message).." dirty="..tostring(AIG.editor and AIG.editor.editorDirty));AzasInfiniteGenerator=held
map=AIG.map

-- Reproduce the screenshot: the parent menu can be raised again when its launch
-- click finishes. It must stay invisible, including its Scenarios/debug children.
AzasInfiniteGenerator.exportPreview=function() return 'Exported test images' end
for _,size in ipairs({{1024,768},{1280,900},{1920,1080},{2560,1440}}) do
 sw,sh=size[1],size[2];main.width=sw;main.height=sh
 AIG.openEditor();local e=AIG.editor;finish(e);main:bringToTop()
 assert(not main:getIsVisible())
 pointerClick(e,'Export map images');assert(e.exportMessage=='Exported test images')
 pointerClick(e,'Presets / sharing');local share=currentPreview
 assert(not e:getIsVisible() and not main:getIsVisible() and roots[#roots]==share)
 pointerClick(share,'Back');assert(roots[#roots]==e and e:getIsVisible())
 pointerClick(e,'Save / open map');local library=currentPreview
 assert(not main:getIsVisible() and roots[#roots]==library)
 library.name:setText('Pointer map '..sw);pointerClick(library,'Save as new map');assert(e.projectName=='Pointer map '..sw)
 pointerClick(library,'Back to editor');assert(roots[#roots]==e)
 AIG.editLayers(e,true);local layers=currentPreview;assert(not main:getIsVisible() and roots[#roots]==layers)
 layers:close(false);assert(roots[#roots]==e and e:getIsVisible())
 -- Incomplete work must keep the editor open and the native menu hidden.
 e.painter.vertices={32000,32000,32010,32000};pointerClick(e,'Main menu')
 assert(AIG.editor==e and not main:getIsVisible() and e:getIsVisible())
 e.painter.vertices=nil;pointerClick(e,'Main menu');assert(not AIG.editor and main:getIsVisible() and bottom:getIsVisible())
 -- The new-world preview owns the same native root and restores Sandbox on Back.
 s:onOptionMouseDown({internal='PLAY'},0,0);local setup=currentPreview;finish(setup)
 main:bringToTop();assert(not main:getIsVisible());pointerClick(setup,'Back to Sandbox');assert(main:getIsVisible() and s.visible)
end

-- New Java path: stale responses cannot move the drawing under the brush, and
-- the map costs one texture draw while controls/brush overlays stay interactive.
local nextId,closed=0,0;local jobs={}
AzasInfiniteGenerator.requestPreview=function(x,y,step,size,mode)
 nextId=nextId+1;jobs[nextId]={state='pending',texture={id=nextId}};return nextId
end
AzasInfiniteGenerator.previewState=function(id) return jobs[id].state end
AzasInfiniteGenerator.previewTexture=function(id) return jobs[id].texture end
AzasInfiniteGenerator.previewLow=function() return 4 end
AzasInfiniteGenerator.previewHigh=function() return 44 end
AzasInfiniteGenerator.cancelPreview=function(id) jobs[id].cancelled=true end
AzasInfiniteGenerator.closePreview=function() closed=closed+1 end
AIG.openEditor();local fast=AIG.editor;local first=fast.previewId
fast:update();assert(not fast:canContinue() and fast.row==0)
jobs[first].state='ready';fast:update();assert(fast:canContinue() and fast.previewTexture==jobs[first].texture)
local textureDraws,rects=0,0
fast.drawTextureScaled=function() textureDraws=textureDraws+1 end
fast.drawRect=function() rects=rects+1 end
fast:render();assert(textureDraws==1 and rects<8,'Map must not redraw thousands of row rectangles')
local shown=fast.displayX;fast.cx=fast.cx+48;fast:queueRefresh()
assert(jobs[first].cancelled and not fast:canContinue());clock=clock+101;fast:update()
local second=fast.previewId;assert(second~=first and fast.displayX==shown)
fast:changeOption('Trees',.34);clock=clock+101;fast:update();local third=fast.previewId
assert(jobs[second].cancelled);jobs[second].state='ready';fast:update();assert(fast.displayX==shown)
jobs[third].state='ready';fast:update();assert(fast:canContinue() and fast.displayX~=shown and fast.displayLow==4 and fast.displayHigh==44)
AIG.projects(fast);assert(closed==0);click(currentPreview,'Back to editor');assert(fast.previewTexture)
fast:changeOption('Trees',.36);clock=clock+101;fast:update();jobs[fast.previewId].state='ERROR:Test worker failure';fast:update()
assert(not fast:canContinue() and fast:errorMessage()=='Test worker failure')
fast:changeOption('Trees',.37);clock=clock+101;fast:update();jobs[fast.previewId].state='ready';fast:update();assert(fast:canContinue())
fast:queueRefresh();fast:close(false);assert(closed==1 and not AIG.editor and not fast.previewTexture)
AIG.openEditor();local failed=AIG.editor;failed:changeOption('Trees',.28);clock=clock+101;failed:update()
jobs[failed.previewId].state='ERROR:Image unavailable';failed:update();assert(not failed:canContinue())
failed:close(false);assert(not AIG.editor and closed==2,'Image failure must not trap the editor or lose recoverable settings')

-- Detailed images must not change the world span, saved view or brush coordinates.
AzasInfiniteGenerator.requestDetailedPreview=function(x,y,span,size,mode)
 nextId=nextId+1;jobs[nextId]={state='pending',texture={id=nextId},x=x,y=y,span=span,size=size,mode=mode};return nextId
end
for _,screen in ipairs({{1280,900},{2560,1440}}) do
 sw,sh=screen[1],screen[2];AIG.openEditor();local p=AIG.editor
 p.step=32;p:rebuild();local request=jobs[p.previewId]
 assert(p.n==96 and request.span==3072 and request.size>96 and request.size<=768)
 request.state='ready';p:update()
 local mx,my=p.mapLeft+p.mapSize/2,p.mapTop+p.mapSize/2
 local wx,wy=p.painter:worldPoint(mx,my);assert(wx==32771 and wy==32771)
 local savedX,savedStep=p.displayX,p.displayStep
 p.step=1;p.cx=p.cx+96;p:queueRefresh();clock=clock+101;p:update()
 assert(p.displayX==savedX and p.displayStep==savedStep,'Pending zoom moved the displayed map')
 local stillX,stillY=p.painter:worldPoint(mx,my);assert(stillX==wx and stillY==wy)
 request=jobs[p.previewId];assert(request.span==96 and request.size==96)
 request.state='ready';p:update();wx,wy=p.painter:worldPoint(mx,my)
 assert(wx==32867 and wy==32771 and p.displayStep==1,'Detailed zoom moved the brush off its world coordinate')
 p:close(false)
end
