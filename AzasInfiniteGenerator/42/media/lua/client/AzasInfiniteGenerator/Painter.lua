require "ISUI/ISPanel"
require "ISUI/ISLabel"
require "RadioCom/ISUIRadio/ISSliderPanel"

AIG=AIG or {}
local Panel=ISPanel:derive("AIGPaintTools")
local tools={
    {"Ground","g",2,{"Water","Dark grass","Medium grass","Light grass","Dirt","Sand","Dirt grass"}},
    {"Elevation","h",1},
    {"Vegetation","v",3,{"Clear","Scrub","Meadow","Open forest","Forest","Deep forest","Wet plants"}},
    {"Road / path","r",4,{"Clear roads","Dirt","Gravel","Asphalt"}},
    {"Lot footprint","l",5,{"Residential","Commercial","Industrial","Misc"}},
    {"Ground details","d",6,{"Clear extra details","Flowers","Leaves","Twigs","Papers","Trash","Cracks","Blood","Sprouts"}},
    {"Barrier","b",0,{"Log wall","Plank wall","Fence"}},
    {"Erase drawing","e",0},
}
local families={"Beds","Seating","Tables","Kitchen","Bathroom","Storage","Office","Industry"}
function AIG.drawing(values) local out={};for i=1,8 do out[i]=values["Design"..i] or "" end;return table.concat(out) end
function AIG.drawingMarks(text)
    local marks={};for record in string.gmatch(text,"[^;]+") do local values={};for value in string.gmatch(record,"[^,]+") do values[#values+1]=tonumber(value) or value end;marks[#marks+1]={raw=record,values=values} end;return marks
end
function AIG.installDrawing(preview,text)
    if #text>32768 then return "Drawing exceeds 32 KB. Remove or simplify some edits." end
    if not AzasInfiniteGenerator or not AzasInfiniteGenerator.validateDesign then return "Paint mode needs the matching Java mod. Restart after installing both files." end
    local error=AzasInfiniteGenerator.validateDesign(text);if error and error~="" then return error end
    for i=1,8 do preview:setOption("Design"..i,string.sub(text,(i-1)*4096+1,i*4096)) end
    preview:queueRefresh();return nil
end
function Panel:new(preview,x,y,w,h)
    local o=ISPanel.new(self,x,y,w,h);o.fontHeight=getTextManager():getFontHeight(UIFont.Small);o.controlHeight=math.max(28,o.fontHeight+10);o.preview=preview;o.selectedTool=1;o.undo={};o.redo={};o.widgets={};o.settings={};o.backgroundColor={r=.055,g=.09,b=.07,a=1};return o
end
function Panel:widget(c) c:initialise();self:addChild(c);self.widgets[#self.widgets+1]=c;return c end
function Panel:button(x,y,w,label,fn) return self:widget(ISButton:new(x,y,w,self.controlHeight,label,self,fn)) end
function Panel:label(y,text,height)
    local lines=AIG.wrapControlText(text,self.width-46)
    local c=ISPanel:new(12,y,self.width-46,height or #lines*self.fontHeight);c.background=false;c.lines=lines;c.fontHeight=self.fontHeight
    function c:setName(value) self.lines=AIG.wrapControlText(value,self.width) end
    function c:render() for i,line in ipairs(self.lines) do self:drawText(line,0,(i-1)*self.fontHeight,.8,.9,.8,1,UIFont.Small) end end
    return self:widget(c)
end
function Panel:heading(y,text) return y+self:label(y,text).height+6 end
function Panel:slider(y,label,key,lo,hi,value)
    local lines=math.max(#AIG.wrapControlText(label..": "..lo,self.width-46),#AIG.wrapControlText(label..": "..hi,self.width-46))
    local text=self:label(y,label..": "..tostring(value),lines*self.fontHeight);local cy=y+text.height+6
    local slider=self:widget(ISSliderPanel:new(12,cy,self.width-45,self.controlHeight,self,function(_,n) self.settings[self.selectedTool][key]=math.floor(n+.5);text:setName(label..": "..math.floor(n+.5)) end))
    slider:setValues(lo,hi,1,10);slider:setCurrentValue(value);return cy+self.controlHeight+10
end
function Panel:prerender() ISPanel.prerender(self);self:setStencilRect(0,0,self.width,self.height) end
function Panel:render() ISPanel.render(self);self:clearStencilRect() end
function Panel:onMouseWheel(delta) self:setYScroll(math.max(math.min(0,self.height-self:getScrollHeight()),math.min(0,self:getYScroll()-delta*48)));return true end
function Panel:tool() return tools[self.selectedTool] end
function Panel:options()
    local i=self.selectedTool
    if not self.settings[i] then self.settings[i]={type=({3,0,3,1,0,1,0,0})[i],radius=i==5 and 8 or 12,strength=100,variation=0,height=65,pool=255} end
    return self.settings[i]
end
function Panel:select(i)
    self.selectedTool=i;self.vertices=nil;self.stroke=nil;self.editIndex=nil;self.picking=nil;self.preview.mode=tools[i][3];self.preview.layer.selected=self.preview.mode+1;self.preview:queueRefresh();self:rebuild()
end
function Panel:rebuild()
    for _,c in ipairs(self.widgets) do self:removeChild(c) end;self.widgets={};self:setYScroll(0)
    local w=self.width-34;local ch=self.controlHeight;local fh=self.fontHeight
    self.choose=self:widget(ISComboBox:new(12,10,w,ch,self,function(p) p:select(p.choose.selected) end))
    for _,tool in ipairs(tools) do self.choose:addOption(tool[1]) end;self.choose.selected=self.selectedTool
    self:button(12,18+ch,(w-8)/2,"Undo",function(p) p:history(false) end)
    self:button(20+(w-8)/2,18+ch,(w-8)/2,"Redo",function(p) p:history(true) end)
    local y=28+2*ch;local tool=self:tool();local option=self:options();local kind=tool[2]
    if tool[4] then
        self.material=self:widget(ISComboBox:new(12,y,w,ch,self,function(p) p:options().type=p.material.selected-1 end))
        for _,name in ipairs(tool[4]) do self.material:addOption(name) end;self.material.selected=option.type+1;y=y+ch+10
    end
    if kind~="e" and kind~="b" then
        y=self:slider(y,kind=="l" and "Room size (tiles)" or "Brush radius (tiles)","radius",kind=="l" and 4 or 1,kind=="l" and 16 or 128,option.radius)
        if kind=="h" then y=self:slider(y,"Target height (% of hill range)","height",0,100,option.height) end
        y=self:slider(y,kind=="l" and "Furnishing amount (%)" or "Brush strength (%)","strength",0,100,option.strength)
        if kind~="l" then y=self:slider(y,"Variation in this stroke (%)","variation",0,100,option.variation) end
    end
    if kind=="l" then
        local prep=self:widget(ISTickBox:new(12,y,w,ch,"",self,function(p,index,value)
            p.preview:setOption("LotEarthworks",value);p.preview:queueRefresh()
        end))
        prep:addOption("Level lot ground");prep.selected[1]=self.preview.values.LotEarthworks~=false;y=y+ch+6
        self:button(12,y,w,"Edit a placed building",function(p) p.vertices=nil;p.editIndex=nil;p.picking=true;p.message="Click inside a drawn building to edit its outline, roof, room size or furnishing." end);y=y+ch+10
        y=self:heading(y,"Roof style")
        self.roof=self:widget(ISComboBox:new(12,y,w,ch,self,function(p) p:options().variation=p.roof.selected-1 end))
        for _,name in ipairs({"Match building use","Dark shingles","Alternate shingles","Weathered panels","Flat with parapets"}) do self.roof:addOption(name) end
        self.roof.selected=math.min(4,option.variation)+1;y=y+ch+10
        y=self:heading(y,"Allowed furniture groups")
        local pool=self:widget(ISTickBox:new(12,y,w,#families*(fh+8),"",self,function(p,index,value)
            local bit=2^(index-1);local selected=math.floor(p:options().pool/bit)%2==1
            if value~=selected then p:options().pool=p:options().pool+(value and bit or -bit) end
        end))
        for i,name in ipairs(families) do pool:addOption(name);pool.selected[i]=math.floor(option.pool/2^(i-1))%2==1 end;y=y+#families*(fh+8)+8
    end
    if kind=="r" then
        local prep=self:widget(ISTickBox:new(12,y,w,ch,"",self,function(p,index,value)
            p.preview:setOption("RoadEarthworks",value);p.preview:queueRefresh()
        end))
        prep:addOption("Roadbed and shoulders");prep.selected[1]=self.preview.values.RoadEarthworks~=false;y=y+ch+6
    end
    if kind=="l" or kind=="b" then
        self:button(12,y,w,"Finish outline",function(p) p:finishOutline() end);y=y+ch+6
        self:button(12,y,w,"Remove last corner",function(p) if p.vertices and #p.vertices>=2 then table.remove(p.vertices);table.remove(p.vertices) end end);y=y+ch+6
        self:button(12,y,w,"Cancel outline",function(p) p.vertices=nil;p.editIndex=nil;p.picking=nil;p.message="Outline cancelled. The placed building is unchanged." end);y=y+ch+10
        self:button(12,y,w,"Zoom to building scale",function(p) p.preview.step=1;p.preview:queueRefresh() end);y=y+ch+10
    end
    y=self:heading(y,"Variation over the whole drawing (%)")
    local amount=self:widget(ISSliderPanel:new(12,y,w-10,ch,self,function(_,value) self.preview:changeOption("DesignVariation",math.floor(value+.5)) end));amount:setValues(0,100,1,10);amount:setCurrentValue(self.preview.values.DesignVariation or 0);y=y+ch+14
    self:button(12,y,w,"Save / open map project",function(p) AIG.projects(p.preview) end);y=y+ch+12
    self:button(12,y,w,"Clear drawing (undoable)",function(p) p:commit("") end);y=y+ch+12
    self:setScrollHeight(y);self:setScrollChildren(true);if not self.vscroll then self:addScrollBars() end
end
function Panel:commit(text)
    local old=AIG.drawing(self.preview.values);if text==old then return true end
    local error=AIG.installDrawing(self.preview,text);if error then self.message=error;return false end
    self.undo[#self.undo+1]=old;if #self.undo>40 then table.remove(self.undo,1) end;self.redo={}
    self.message="Drawing saved in this world's settings. Preview updating...";return true
end
function Panel:history(redo)
    self.vertices=nil;self.stroke=nil;self.editIndex=nil;self.picking=nil;local from=redo and self.redo or self.undo;local to=redo and self.undo or self.redo
    if #from==0 then self.message=redo and "Nothing to redo." or "Nothing to undo.";return end
    local text=from[#from];local old=AIG.drawing(self.preview.values);local error=AIG.installDrawing(self.preview,text)
    if error then self.message=error;return end;table.remove(from);to[#to+1]=old;self.message=redo and "Edit restored." or "Edit undone."
end
function Panel:append(points)
    local o=self:options();local kind=self:tool()[2];local extra=0
    if kind=="l" then local x,y=0,0;for i=1,#points,2 do x=x+points[i];y=y+points[i+1] end;x=x/(#points/2);y=y/(#points/2);extra=self.editIndex and self.editExtra or math.floor(AzasInfiniteGenerator.heightAt(x,y)/math.max(.001,self.preview.values.Hills)*100+.5) end
    local fields={kind,kind=="h" and o.height or o.type,o.radius,o.strength,o.variation,o.pool,math.max(0,math.min(100,extra))}
    for _,n in ipairs(points) do fields[#fields+1]=n end
    local text=AIG.drawing(self.preview.values);local record=table.concat(fields,",")
    if kind=="l" and self.editIndex then
        local marks=AIG.drawingMarks(text);if not marks[self.editIndex] or marks[self.editIndex].raw~=self.editOriginal then self.message="The drawing changed. Pick the building again before editing.";return false end
        marks[self.editIndex].raw=record;local out={};for _,m in ipairs(marks) do out[#out+1]=m.raw..";" end
        if self:commit(table.concat(out)) then self.editIndex=nil;return true end;return false
    end
    return self:commit(text..record..";")
end
function Panel:worldPoint(x,y)
    local p=self.preview;if not p.displayStep or x<p.mapLeft or y<p.mapTop or x>=p.mapLeft+p.mapSize or y>=p.mapTop+p.mapSize then return end
    return math.max(1,math.min(64254,math.floor(p.displayX+(x-p.mapLeft)/p.mapSize*p.n*p.displayStep))),math.max(1,math.min(64254,math.floor(p.displayY+(y-p.mapTop)/p.mapSize*p.n*p.displayStep)))
end
local function distance(x,y,ax,ay,bx,by)
    local dx,dy=bx-ax,by-ay;local den=dx*dx+dy*dy;local f=den==0 and 0 or math.max(0,math.min(1,((x-ax)*dx+(y-ay)*dy)/den));return math.sqrt((x-ax-f*dx)^2+(y-ay-f*dy)^2)
end
function Panel:erase(x,y)
    local marks=AIG.drawingMarks(AIG.drawing(self.preview.values));local found
    for i=#marks,1,-1 do local a=marks[i].values;local hit=false
        if a[1]=="l" then local inside=false;local j=#a-1;for k=8,#a,2 do if (a[k+1]>y)~=(a[j+1]>y) and x<(a[j]-a[k])*(y-a[k+1])/(a[j+1]-a[k+1])+a[k] then inside=not inside end;j=k end;hit=inside
        else for k=10,#a,2 do if distance(x,y,a[k-2],a[k-1],a[k],a[k+1])<=math.max(2,a[3]) then hit=true end end end
        if hit then found=i;break end
    end
    if not found then self.message="No drawn edit here.";return end;table.remove(marks,found);local out={};for _,m in ipairs(marks) do out[#out+1]=m.raw..";" end;self:commit(table.concat(out))
end
function Panel:down(x,y)
    local wx,wy=self:worldPoint(x,y);if not wx then return false end
    if not self.preview:canContinue() then self.message="Wait for the preview to finish before drawing.";return true end
    local kind=self:tool()[2]
    if self.picking then
        local marks=AIG.drawingMarks(AIG.drawing(self.preview.values))
        for index,m in ipairs(marks) do local a=m.values;if a[1]=="l" then
            local inside=false;local j=#a-1;for k=8,#a,2 do if (a[k+1]>wy)~=(a[j+1]>wy) and wx<(a[j]-a[k])*(wy-a[k+1])/(a[j+1]-a[k+1])+a[k] then inside=not inside end;j=k end
            if inside then self.editIndex=index;self.editOriginal=m.raw;self.editExtra=a[7];self.vertices={};for k=8,#a do self.vertices[#self.vertices+1]=a[k] end
                self.settings[5]={type=a[2],radius=a[3],strength=a[4],variation=a[5],pool=a[6],height=65};self.picking=nil;self:rebuild();self.message="Building selected. Change its settings, or remove/add corners; Finish outline applies your changes.";return true
            end
        end end;self.message="Click inside a drawn building.";return true
    end
    if kind=="e" then self:erase(wx,wy)
    elseif kind=="l" or kind=="b" then
        if self.preview.displayStep>1 then self.message="Zoom to building scale before drawing lots or barriers.";return true end
        local points=self.vertices or {};self.vertices=points
        if #points>=2 then local ax,ay=points[#points-1],points[#points];if math.abs(wx-ax)>=math.abs(wy-ay) then wy=ay else wx=ax end;if wx==ax and wy==ay then return true end end
        if #points>=64 then self.message="Use at most 32 outline corners.";return true end
        points[#points+1]=wx;points[#points+1]=wy;self.message="Click corners; edges snap to right angles. Finish outline when ready."
    else self.stroke={wx,wy};self.lastMouse={wx,wy} end
    return true
end
function Panel:move(x,y)
    local wx,wy=self:worldPoint(x,y);self.hover=wx and {wx,wy} or nil
    if self.stroke and wx then self.lastMouse={wx,wy};local a=self.stroke;local dx,dy=wx-a[#a-1],wy-a[#a]
        if dx*dx+dy*dy>=math.max(2,self:options().radius*.6)^2 and #a<62 then
            if #a>=4 and (a[#a-1]-a[#a-3])*dy==(a[#a]-a[#a-2])*dx then a[#a-1]=wx;a[#a]=wy else a[#a+1]=wx;a[#a+1]=wy end
        end
    end
end
function Panel:up()
    if not self.stroke then return false end;local points=self.stroke;self.stroke=nil
    local last=self.lastMouse;points[#points+1]=last[1];points[#points+1]=last[2]
    if #points<4 then return true end;self:append(points);return true
end
function Panel:finishOutline()
    if not self.vertices or #self.vertices<4 then self.message="Draw an outline first.";return end
    local points={};for i,n in ipairs(self.vertices) do points[i]=n end
    if self:tool()[2]=="l" then
        if points[#points-1]==points[1] and points[#points]==points[2] then table.remove(points);table.remove(points) end
        if points[#points-1]~=points[1] and points[#points]~=points[2] then points[#points+1]=points[1];points[#points+1]=points[#points-1] end
    end
    if self:append(points) then self.vertices=nil end
end
function Panel:hint()
    return self.message or "Drag to paint. Lots and barriers use clicks for corners. Erase removes a whole drawn edit. Edits affect a new world; they do not repaint explored saves."
end
function Panel:overlay()
    local p=self.preview;if not p.displayStep then return end;local scale=p.mapSize/(p.n*p.displayStep)
    local text=AIG.drawing(p.values);if self.overlayText~=text then self.overlayText=text;self.overlayMarks=AIG.drawingMarks(text) end
    local function dot(x,y,r,g,b,size)
        local sx=p.mapLeft+(x-p.displayX)*scale;local sy=p.mapTop+(y-p.displayY)*scale
        if sx>=p.mapLeft and sy>=p.mapTop and sx<p.mapLeft+p.mapSize-2 and sy<p.mapTop+p.mapSize-2 then p:drawRect(sx,sy,size or 2,size or 2,.9,r,g,b) end
    end
    local function line(ax,ay,bx,by,r,g,b)
        local span=p.n*p.displayStep
        if math.max(ax,bx)<p.displayX or math.min(ax,bx)>p.displayX+span or math.max(ay,by)<p.displayY or math.min(ay,by)>p.displayY+span then return end
        local n=math.min(1000,math.max(1,math.ceil(math.max(math.abs(bx-ax),math.abs(by-ay))*scale/2)));for i=0,n do dot(ax+(bx-ax)*i/n,ay+(by-ay)*i/n,r,g,b) end
    end
    for _,m in ipairs(self.overlayMarks) do local a=m.values;if a[1]=="l" or a[1]=="b" then
        for i=10,#a,2 do line(a[i-2],a[i-1],a[i],a[i+1],.95,a[1]=="l" and .65 or .9,.25) end
        if a[1]=="l" then line(a[#a-1],a[#a],a[8],a[9],.95,.65,.25) end
    end end
    local pending=self.vertices or self.stroke;if pending then for i=3,#pending,2 do line(pending[i-2],pending[i-1],pending[i],pending[i+1],1,1,1) end;for i=1,#pending,2 do dot(pending[i],pending[i+1],1,1,1,3) end end
    if self.hover and self:tool()[2]~="l" and self:tool()[2]~="b" then local radius=self:options().radius
        for i=0,48 do local a=i*math.pi/24;dot(self.hover[1]+math.cos(a)*radius,self.hover[2]+math.sin(a)*radius,.9,.95,1) end
    end
end
function AIG.newPainter(preview,x,y,w,h) local panel=Panel:new(preview,x,y,w,h);panel:initialise();return panel end
