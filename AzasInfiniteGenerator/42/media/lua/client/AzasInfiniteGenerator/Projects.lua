require "ISUI/ISPanelJoypad"
require "ISUI/ISButton"
require "ISUI/ISComboBox"
require "ISUI/ISTextEntryBox"
require "AzasInfiniteGenerator/Windows"
AIG=AIG or {}
local Panel=ISPanelJoypad:derive("AIGMapLibrary")
function AIG.mapValues(wire)
    if not wire or string.sub(wire,1,6)=="ERROR:" then return nil,wire and string.sub(wire,7) or "Map could not be read." end
    local values,meta={},{}
    for key,value in string.gmatch(wire,"([^=\n]+)=([^\n]*)\n") do
        if string.sub(key,1,1)=="@" then meta[string.sub(key,2)]=value
        elseif AIG.optionKinds[key] then
            local kind=AIG.optionKinds[key];if kind=="boolean" then value=value=="true" elseif kind~="string" then value=tonumber(value) end;values[key]=value
        end
    end
    return values,meta
end
function AIG.mapSnapshot(p)
    local lines={};for key,value in pairs(p.values) do lines[#lines+1]=key.."="..tostring(value) end;table.sort(lines)
    local view=table.concat({math.floor(p.cx),math.floor(p.cy),p.step,p.mode,p.painter.selectedTool,p.painting and 1 or 0},",")
    return AzasInfiniteGenerator.exportPreset(p.values.Seed,table.concat(lines,"\n")),view,table.concat(lines,"\n").."\n@view="..view
end
function AIG.mapFileReady(p)
    if not AzasInfiniteGenerator or not AzasInfiniteGenerator.saveMap then return "Enable the matching Aza Infinite World Java mod, approve it, then restart." end
    if p.painter.vertices or p.painter.stroke then return "Finish or cancel the current outline before saving or leaving." end
    -- A failed image upload must not prevent saving valid work or leaving.
    return p:settingsError()
end
function AIG.applyMap(p,values,meta)
    for key,value in pairs(values) do p:setOption(key,value) end
    local v={};for n in string.gmatch(meta.view,"[^,]+") do v[#v+1]=tonumber(n) end
    p.cx=v[1];p.cy=v[2];p.step=v[3];p.mode=v[4];p.layer.selected=p.mode+1;p.painting=v[6]==1
    p.painter.undo={};p.painter.redo={};p.painter.vertices=nil;p.painter.stroke=nil;p.painter.editIndex=nil;p.painter.picking=nil;p.painter.settings={};p.painter.selectedTool=v[5];p.painter:rebuild()
    p.painter:setVisible(p.painting);p.controlPanel:setVisible(not p.painting);p.paintButton:setTitle(p.painting and "World settings" or "Paint mode")
    p.projectName=meta.name;p.projectRevision=meta.revision;p:refreshEditors();p:queueRefresh()
    local _,_,signature=AIG.mapSnapshot(p);p.savedSignature=signature
end
-- Before closing or opening another map, preserve unsaved finished work. No game
-- save is touched; these files are reusable recipes for fresh worlds only.
function AIG.recoverMap(p)
    if not p.savedSignature and not p.editorDirty then return end
    local problem=AIG.mapFileReady(p);if problem then return problem end
    local preset,view,signature=AIG.mapSnapshot(p);if signature==p.savedSignature then return end
    local title="Recovered "..tostring(getTimestampMs()).." "..tostring(ZombRand(1000000))
    local result=AzasInfiniteGenerator.saveMap(title,preset,view,"");local values,meta=AIG.mapValues(result)
    if not values then return meta end;p.savedSignature=signature
end
function Panel:new(p)
    local w=math.min(780,getCore():getScreenWidth()-40);local h=430
    local o=ISPanelJoypad.new(self,(getCore():getScreenWidth()-w)/2,(getCore():getScreenHeight()-h)/2,w,h)
    o.preview=p;o.backgroundColor={r=.04,g=.07,b=.055,a=1};return o
end
function Panel:button(x,y,w,label,fn) local b=ISButton:new(x,y,w,28,label,self,fn);b:initialise();self:addChild(b);return b end
function Panel:createChildren()
    self.name=ISTextEntryBox:new(self.preview.projectName or "",22,74,self.width-44,28);self.name:initialise();self.name:instantiate();self.name:setMaxTextLength(60);self:addChild(self.name)
    self:button(22,116,170,"Save as new map",function(p) p:save(false) end)
    self:button(204,116,180,"Save changes",function(p) p:save(true) end)
    self.saved=ISComboBox:new(22,194,self.width-44,28,self,nil);self.saved:initialise();self:addChild(self.saved)
    self:button(22,234,170,"Open selected map",function(p) p:open() end)
    self:button(204,234,180,"Copy folder path",function(p) Clipboard.setClipboard(AzasInfiniteGenerator.mapFolder());p.message="Folder path copied. Map files can be shared with other players." end)
    self:button(self.width-160,self.height-46,138,"Back to editor",AIG.closeDialog)
    self:refresh()
end
function Panel:refresh(selectName)
    self.saved:clear();self.saved:addOption("Choose a saved map...");self.saved.selected=1;self.names={}
    if not AzasInfiniteGenerator or not AzasInfiniteGenerator.listMaps then self.message="Enable the updated Java mod and restart first.";return end
    local list=AzasInfiniteGenerator.listMaps();if string.sub(list,1,6)=="ERROR:" then self.message=string.sub(list,7);return end
    for name in string.gmatch(list,"[^\n]+") do self.names[#self.names+1]=name;self.saved:addOption(name);if name==selectName then self.saved.selected=#self.names+1 end end
end
function Panel:save(update)
    local p=self.preview;local problem=AIG.mapFileReady(p);if problem then self.message=problem;return end
    if update and (not p.projectName or self.name:getText()~=p.projectName) then self.message="Open a map first to update it. For a different name, use Save as new map.";return end
    local preset,view,signature=AIG.mapSnapshot(p)
    local result=AzasInfiniteGenerator.saveMap(self.name:getText(),preset,view,update and p.projectRevision or "")
    local values,meta=AIG.mapValues(result);if not values then self.message=meta;return end
    p.projectName=meta.name;p.projectRevision=meta.revision;p.savedSignature=signature;self.name:setText(meta.name);self:refresh(meta.name)
    self.message="Saved "..meta.name..". It is now available in New Game's world list. Updates keep a .previous backup."
end
function Panel:open()
    local name=self.names[self.saved.selected-1];if not name then self.message="Choose a map first.";return end
    local values,meta=AIG.mapValues(AzasInfiniteGenerator.openMap(name));if not values then self.message=meta;return end
    local problem=AIG.recoverMap(self.preview);if problem then self.message=problem;return end
    AIG.applyMap(self.preview,values,meta);self.name:setText(meta.name);self.message="Opened "..meta.name..". Return to the editor to keep painting."
end
function Panel:render()
    ISPanelJoypad.render(self);self:drawText("AzasInfiniteGenerator - saved maps",22,18,.9,.95,.8,1,UIFont.Large)
    self:drawText("Map name",22,50,.8,.87,.8,1,UIFont.Small);self:drawText("Open an editable map",22,169,.8,.87,.8,1,UIFont.Small)
    local message=self.message or "Saves the seed, world rules, drawing, and current view. Aza Infinite World generates the map when playing; editing this file never repaints an existing save."
    for i,line in ipairs(AIG.wrapControlText(message,self.width-44)) do if i<=4 then self:drawText(line,22,284+(i-1)*19,.85,.88,.68,1,UIFont.Small) end end
end
function AIG.projects(preview) AIG.openDialog(preview,Panel:new(preview)) end
