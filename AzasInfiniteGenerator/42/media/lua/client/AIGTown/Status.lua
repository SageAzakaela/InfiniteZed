require 'ISUI/ISPanel'
require 'ISUI/ISRichTextPanel'
require 'ISUI/ISButton'
local R=require 'AIGTown/Runtime'
local Panel=ISPanel:derive('AIGTownStatus')
function Panel:onRecovery(button)
 R.chooseRecovery(button.choiceIndex)
end
function Panel:prerender()
 self:setX(math.max(10,(getCore():getScreenWidth()-self.width)/2))
 self.backgroundColor.a=R.waiting and .94 or .5
 ISPanel.prerender(self)
 local title=R.error and 'Aza Infinite Generator - generation stopped' or 'Aza Infinite Generator - growing as you explore'
 if R.recovery then title='Aza Infinite Generator - choose your starting settings' end
 self:drawText(title,12,8,1,.9,.68,1,UIFont.Small)
 local message=R.stage or 'Starting'
 if R.error then
  message=message..' <LINE> '..string.gsub(R.error,'[<>]','')
  if R.recovery then
   message=message..' <LINE> <LINE> No town has been built yet. Choose an adjustment below to start this save. All changes are listed; your other settings stay the same.'
   for i,choice in ipairs(R.recovery) do
    message=message..' <LINE> <LINE> '..i..'. '..choice.title
    for _,change in ipairs(choice.changes) do message=message..' <LINE> '..string.gsub(change,'[<>]','') end
   end
  else message=message..' <LINE> <LINE> Preparation has stopped; waiting longer will not finish it. Press Esc to return to the menu. The error above explains what needs attention.' end
 elseif R.waiting then message=message..' <LINE> Preparing the area ahead. Time resumes when it is ready.'
 else message=message..' <LINE> '..R.completed..' new map sections this session.' end
 if not R.error and (R.skippedBlocks or 0)>0 then
  message=message..' <LINE> <LINE> '..R.skippedBlocks..' skipped block(s) in this save.'
  if R.warning then message=message..' <LINE> '..string.gsub(R.warning,'[<>]','') end
  message=message..' <LINE> Details are in the game log.'
 end
 if message~=self.lastMessage then
  self.lastMessage=message;self.body.text=message;self.body:paginate()
  local y=math.max(70,self.body:getHeight()+38)
  for i,button in ipairs(self.buttons) do
   local choice=R.recovery and R.recovery[i]
   button:setVisible(choice~=nil)
   if choice then button:setTitle(choice.button);button:setY(y);y=y+36 end
  end
  self:setHeight(y+12)
 end
end
Events.OnGameStart.Add(function()
 if not R.enabled then return end
 local panel=Panel:new(10,40,math.min(620,getCore():getScreenWidth()-20),82);panel:initialise();panel:addToUIManager()
 panel.backgroundColor={r=.05,g=.08,b=.06,a=.94};panel.borderColor={r=.25,g=.4,b=.3,a=.8}
 panel.body=ISRichTextPanel:new(12,30,panel.width-24,40);panel.body:initialise();panel.body.background=false;panel.body.autosetheight=true;panel:addChild(panel.body)
 panel.buttons={}
 for i=1,2 do
  local button=ISButton:new(12,70,panel.width-24,28,'',panel,Panel.onRecovery)
  button.choiceIndex=i;button:initialise();button:setVisible(false);panel:addChild(button);panel.buttons[i]=button
 end
end)
