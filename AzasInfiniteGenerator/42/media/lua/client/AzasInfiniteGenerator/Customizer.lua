require "ISUI/ISPanelJoypad"
require "ISUI/ISButton"
require "ISUI/ISComboBox"
require "ISUI/ISTextEntryBox"
require "AzasInfiniteGenerator/Defaults"
require "AzasInfiniteGenerator/Windows"
require "AzasInfiniteGenerator/Palette"
local Panel=ISPanelJoypad:derive("AIGCustomizer")
local roles={"Dark grass","Medium grass","Light grass","Dirt","Sand","Dirt grass"}
function Panel:new(preview,mode)
    local w=math.min(900,getCore():getScreenWidth()-30);local h=math.min(640,getCore():getScreenHeight()-30)
    local o=ISPanelJoypad.new(self,(getCore():getScreenWidth()-w)/2,(getCore():getScreenHeight()-h)/2,w,h)
    o.preview=preview;o.mode=mode;o.page=0;o.textures={};o.cols=math.max(1,math.floor((w-44)/100));o.rows=math.max(1,math.min(4,math.floor((h-245)/80)));o.perPage=o.cols*o.rows;o.backgroundColor={r=.05,g=.075,b=.06,a=1};return o
end
function Panel:createChildren()
    local function button(x,y,w,label,fn) local b=ISButton:new(x,y,w,28,label,self,fn);b:initialise();self:addChild(b);return b end
    button(self.width-140,self.height-44,120,"Back",AIG.closeDialog)
    if self.mode=="palette" then
        self.role=ISComboBox:new(22,60,240,28,self,nil);self.role:initialise();for _,name in ipairs(roles) do self.role:addOption(name) end;self:addChild(self.role)
        button(280,60,180,"Use native variations",function(p) p.preview:changeOption("Floor"..p.role.selected,"");p.message="Native tile family restored." end)
        button(22,self.height-44,100,"Previous",function(p) p.page=math.max(0,p.page-1) end)
        button(130,self.height-44,100,"Next",function(p) p.page=math.min(math.floor((#AIG.groundTiles-1)/p.perPage),p.page+1) end)
    else
        self.scope=ISComboBox:new(90,60,250,28,self,nil);self.scope:initialise();self.scope:addOption("Whole world (includes seed)")
        for _,group in ipairs(AIG.controlGroups) do self.scope:addOption(group.." only") end;self.scope:addOption("Drawing only");self:addChild(self.scope)
        self.name=ISTextEntryBox:new("",90,100,330,28);self.name:initialise();self.name:instantiate();self.name:setMaxTextLength(60);self:addChild(self.name)
        self.saved=ISComboBox:new(90,140,330,28,self,nil);self.saved:initialise();self:addChild(self.saved)
        self.entry=ISTextEntryBox:new("",22,204,self.width-44,self.height-304);self.entry:initialise();self.entry:instantiate();self.entry:setMultipleLine(true);self.entry:setMaxTextLength(80000);self:addChild(self.entry)
        button(352,60,155,"Export to text",function(p) p:exportCurrent() end)
        button(519,60,125,"Copy text",function(p) Clipboard.setClipboard(p.entry:getText());p.message="Text copied. Share it or keep a copy in a text file." end)
        button(656,60,150,"Paste clipboard",function(p) p.entry:setText(Clipboard.getClipboard() or "");p.message="Pasted into the box. Apply preset to use it; saving does not apply it." end)
        button(432,100,170,"Save text locally",function(p)
            if not p:libraryReady() then return end
            local result=AzasInfiniteGenerator.savePreset(p.name:getText(),p.entry:getText())
            if p:failed(result) then return end
            p:refreshSaved(p.name:getText());p.message=result
        end)
        button(432,140,170,"Load saved into text",function(p)
            if not p:libraryReady() then return end
            local name=p.savedNames[p.saved.selected-1];if not name then p.message="Choose a saved preset first.";return end
            local text=AzasInfiniteGenerator.loadPreset(name);if p:failed(text) then return end
            p.entry:setText(text);p.name:setText(name);p.message="Loaded into the box. Apply preset to use these settings."
        end)
        button(618,140,188,"Apply preset",function(p)
            if not AzasInfiniteGenerator or not AzasInfiniteGenerator.importPreset then p.message="Enable the matching Java mod and restart first.";return end
            local result=AzasInfiniteGenerator.importPreset(p.entry:getText());if p:failed(result) then return end
            for key,value in string.gmatch(result,"([^=\n]+)=([^\n]*)\n") do
                local kind=AIG.optionKinds[key];if kind=="boolean" then value=value=="true" elseif kind~="string" then value=tonumber(value) end
                p.preview:setOption(key,value)
            end
            if p.preview.painter then p.preview.painter.undo={};p.preview.painter.redo={};p.preview.painter.vertices=nil end
            p.preview:refreshEditors();p.preview:queueRefresh();p.message="Preset applied. Return to the preview to inspect it."
        end)
        self:refreshSaved();self:exportCurrent()
    end
end
function Panel:failed(result)
    if result and string.sub(result,1,6)~="ERROR:" then return false end
    self.message=result and string.sub(result,7) or "The preset could not be read.";return true
end
function Panel:libraryReady()
    if AzasInfiniteGenerator and AzasInfiniteGenerator.listPresets and AzasInfiniteGenerator.savePreset and AzasInfiniteGenerator.loadPreset then return true end
    self.message="Preset library needs the matching Aza Infinite World Java mod. Enable it and restart.";return false
end
function Panel:refreshSaved(selectName)
    self.saved:clear();self.saved:addOption("Choose a saved preset...");self.savedNames={};self.saved.selected=1
    if not self:libraryReady() then return end
    local names=AzasInfiniteGenerator.listPresets();if self:failed(names) then return end
    for name in string.gmatch(names,"[^\n]+") do
        self.savedNames[#self.savedNames+1]=name;self.saved:addOption(name)
        if selectName and string.lower(name)==string.lower(selectName) then self.saved.selected=#self.savedNames+1 end
    end
end
function Panel:exportCurrent()
    if not AzasInfiniteGenerator or not AzasInfiniteGenerator.exportSection then self.message="Preset sharing needs the matching Java mod. Enable it and restart.";return end
    local problem=self.preview:errorMessage();if problem then self.message=problem;return end
    local lines={};for key,value in pairs(self.preview.values) do lines[#lines+1]=key.."="..tostring(value) end
    local group=AIG.controlGroups[self.scope.selected-1] or (self.scope.selected==10 and "Design" or "")
    local text=AzasInfiniteGenerator.exportSection(self.preview.values.Seed,table.concat(lines,"\n"),group);if self:failed(text) then return end
    local checked=AzasInfiniteGenerator.importPreset(text);if self:failed(checked) then return end
    self.entry:setText(text);self.message=group=="" and "Whole world exported, including seed. Name and save it, or copy the text to share." or group.." exported. Applying it keeps your seed and other sections."
end
function Panel:onMouseDown(x,y)
    if self.mode~="palette" or y<115 or y>=115+self.rows*80 or x<22 or x>=22+self.cols*100 then return false end
    local col=math.floor((x-22)/100);local row=math.floor((y-115)/80);local name=AIG.groundTiles[self.page*self.perPage+row*self.cols+col+1]
    if name then self.preview:changeOption("Floor"..self.role.selected,name);self.message=roles[self.role.selected]..": "..name end
    return true
end
function Panel:render()
    ISPanelJoypad.render(self);self:drawText(self.mode=="palette" and "Vanilla ground palette" or "Save and share your world rules",22,18,.9,.95,.8,1,UIFont.Large)
    if self.mode=="palette" then
        for i=1,self.perPage do local name=AIG.groundTiles[self.page*self.perPage+i];if name then
            local x=22+(i-1)%self.cols*100;local y=115+math.floor((i-1)/self.cols)*80;self:drawRect(x,y,96,76,.85,.12,.16,.12)
            if self.textures[name]==nil then self.textures[name]=getTexture(name) or false end
            local texture=self.textures[name];if texture then self:drawTextureScaled(texture,x+5,y+3,86,43,1,1,1,1) end
            self:drawText(string.match(name,"_(%d+)$") or "",x+10,y+51,.8,.9,.8,1,UIFont.Small)
        end end
        self:drawText("Choose a ground band, then click a tile. Only base-game floors are offered.",22,125+self.rows*80,.8,.85,.8,1,UIFont.Small)
        self:drawText("Overrides use one tile; Native variations restores the original family.",22,149+self.rows*80,.8,.85,.8,1,UIFont.Small)
    end
    if self.mode~="palette" then
        self:drawText("Export",22,66,.8,.85,.8,1,UIFont.Small)
        self:drawText("Name",22,106,.8,.85,.8,1,UIFont.Small)
        self:drawText("Saved",22,146,.8,.85,.8,1,UIFont.Small)
        self:drawText("Shareable text - the preset itself decides which sections Apply changes.",22,181,.7,.8,.7,1,UIFont.Small)
    end
    if self.message then
        for i,line in ipairs(AIG.wrapControlText(self.message,self.width-44)) do
            if i<=2 then self:drawText(line,22,self.height-88+(i-1)*18,.95,.85,.6,1,UIFont.Small) end
        end
    end
end
function AIG.customizer(preview,mode) AIG.openDialog(preview,Panel:new(preview,mode)) end
