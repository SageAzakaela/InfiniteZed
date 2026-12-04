require "OptionScreens/MainScreen"
require "OptionScreens/WorldSelect"
require "AzasInfiniteGenerator/Preview"

function AIG.openEditor()
    local main=MainScreen.instance;if not main or main.inGame or AIG.editor then return end
    local p=AIG.Preview:new(main);p.editor=true;p.values={};for key,value in pairs(AIG.defaults) do p.values[key]=value end
    p.painting=true;p:open();main.bottomPanel:setVisible(false);AIG.editor=p
    p.controlPanel:setVisible(false);p.painter:setVisible(true);p.paintButton:setTitle("World settings");p.editorDirty=false
    if AzasInfiniteGenerator and AzasInfiniteGenerator.saveMap then local _,_,signature=AIG.mapSnapshot(p);p.savedSignature=signature end
end
local function addEditorEntry()
    local main=MainScreen.instance
    if not main or main.inGame or not main.bottomPanel or not main.survivalOption or main.aigEditorOption then return end
    local anchor=main.survivalOption;local y=anchor:getY()+anchor:getHeight();local h=anchor:getHeight()
    for _,child in pairs(main.bottomPanel:getChildren()) do if child:getY()>=y then child:setY(child:getY()+h) end end
    local item=ISLabel:new(anchor:getX(),y,h,"Aza's Infinite Generator Editor",.78,.91,.69,1,UIFont.Large,true);item:initialise()
    item.internal="AIG_EDITOR";item.onMouseDown=function() AIG.openEditor();return true end
    main.bottomPanel:addChild(item);main.bottomPanel:setHeight(main.bottomPanel:getHeight()+h)
    local width=math.max(main.bottomPanel:getWidth(),item:getWidth());main.bottomPanel:setWidth(width);main.maxMenuItemWidth=math.max(main.maxMenuItemWidth or 0,width);main.aigEditorOption=item
end
Events.OnMainMenuEnter.Add(addEditorEntry)
local originalMenuClick=MainScreen.onMenuItemMouseDownMainMenu
function MainScreen.onMenuItemMouseDownMainMenu(item,x,y)
    if item.internal=="AIG_EDITOR" then AIG.openEditor();return end
    return originalMenuClick(item,x,y)
end
local originalJoypadFocus=MainScreen.onGainJoypadFocus
function MainScreen:onGainJoypadFocus(joypadData)
    originalJoypadFocus(self,joypadData)
    if self.aigEditorOption and not self.inGame then
        table.insert(self.joypadButtonsY,{self.aigEditorOption})
    end
end

-- Append recipe choices that use the same blank-map group. The engine retains
-- its original map ID and hooks; all recipe data is copied into the new save.
local originalFill=WorldSelect.fillList
function WorldSelect:fillList()
    originalFill(self)
    if not MainScreen.instance.createWorld or getWorld():getGameMode()=="Multiplayer" or not AzasInfiniteGenerator or not AzasInfiniteGenerator.listMaps then return end
    local base,baseIndex
    for index,row in ipairs(self.listbox.items) do
        local dirs=row.item.mapDirs
        if dirs and dirs:size()==1 and dirs:get(0)==AIG.map then base=row.item;baseIndex=index;break end
    end
    if not base then return end
    local names=AzasInfiniteGenerator.listMaps();if string.sub(names,1,6)=="ERROR:" then return end
    for name in string.gmatch(names,"[^\n]+") do self.listbox:addItem("AzasInfiniteGenerator: "..name,{name="AzasInfiniteGenerator: "..name,world=base.world,mapDirs=base.mapDirs,aigMap=name,aigBaseIndex=baseIndex}) end
end
local originalNext=WorldSelect.clickNext
function WorldSelect:clickNext()
    local row=self.listbox.items[self.listbox.selected];local item=row and row.item
    AIG.pendingMap=nil;self.aigMapError=nil
    if MainScreen.instance.sandOptions then MainScreen.instance.sandOptions.aigMapMeta=nil end
    if item and item.aigMap then
        local values,meta=AIG.mapValues(AzasInfiniteGenerator.openMap(item.aigMap))
        if not values then self.aigMapError=meta;self:setVisible(true,self.joyfocus);return end
        AIG.pendingMap={values=values,meta=meta};local selected=self.listbox.selected
        self.listbox.selected=item.aigBaseIndex;originalNext(self);self.listbox.selected=selected;return
    end
    return originalNext(self)
end
local originalRender=WorldSelect.render
function WorldSelect:render()
    originalRender(self)
    if self.aigMapError then self:drawText(self.aigMapError,22,self.height-92,1,.55,.45,1,UIFont.Small) end
end
local originalVisible=SandboxOptionsScreen.setVisible
function SandboxOptionsScreen:setVisible(visible,joypadData)
    originalVisible(self,visible,joypadData)
    if not visible or not AIG.pendingMap or getWorld():getMap()~=AIG.map then return end
    local pending=AIG.pendingMap;AIG.pendingMap=nil
    for key,value in pairs(pending.values) do
        local c=self.controls["AzasInfiniteGenerator."..key]
        if c then if type(value)=="boolean" then c.selected[1]=value elseif AIG.optionKinds[key]=="enum" then c.selected=value else c:setText(tostring(value)) end end
    end
    self.aigMapMeta=pending.meta;self.aigApproved=nil
end
