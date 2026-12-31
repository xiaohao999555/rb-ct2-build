-- The observed game uses LassoBall/CrystalRod/Hammer Models for hand state.
-- Selecting a ball grade and holding the capture device are separate operations.
local function captureKey(name)return name:gsub("[%s_%-]",""):lower()end
local function badCaptureName(name)
 local k=captureKey(name)
 return k:find("hammer",1,true)or k:match("rod$")or k=="apple"or k=="heart"
end
local function knownCaptureName(name)
 local k=captureKey(name)
 return k:find("ball",1,true)or k:find("lasso",1,true)or k:find("capture",1,true)or k:find("catch",1,true)
end
local function heldCapture(name)
 local char=actor();if not char then return nil end
 for _,o in ipairs(char:GetChildren())do
  if(o:IsA("Tool")or o:IsA("Model"))and badCaptureName(o.Name)then return nil end
 end
 local ball=char:FindFirstChild("LassoBall")
 if ball and(ball:IsA("Model")or ball:IsA("Tool"))then return ball end
 -- Retain support for actual standard Tools, not arbitrary same-named Models.
 local held
 for _,o in ipairs(char:GetChildren())do
  if o:IsA("Tool")and knownCaptureName(o.Name)and(not name or name==""or captureKey(o.Name)==captureKey(name))then
   if held then return nil end;held=o
  end
 end
 return held
end
local function captureHeld(name)return heldCapture(name)~=nil end
local function releaseCaptureKey()
 local owner=state.captureKeyOwner
 if not owner then return true end
 local ok,why=pcall(owner.send,false)
 local duplicate=tostring(why):lower():find("duplicate key state",1,true)or tostring(why):lower():find("duplicate button state",1,true)
 if ok or duplicate then state.captureKeyOwner=nil;return true end
 return false,tostring(why)
end
state.releaseCaptureKey=releaseCaptureKey
local function pressCaptureKey(alive)
 if UIS:GetFocusedTextBox()then return false,"输入框聚焦，未发送快捷键1"end
 if not alive()then return false,"已停止装备"end
 local released,releaseWhy=releaseCaptureKey();if not released then return false,releaseWhy end
 local candidates={}
 local ok,vi=pcall(function()return UIS:CreateVirtualInput()end)
 if ok and vi then
  local readable,method=pcall(function()return vi.SendKey end)
  if readable and type(method)=="function"then table.insert(candidates,function(down)vi:SendKey(down,Enum.KeyCode.One,false)end)end
 end
 local got,vim=pcall(function()return game:GetService("VirtualInputManager")end)
 if got and vim then table.insert(candidates,function(down)vim:SendKeyEvent(down,Enum.KeyCode.One,false,game)end)end
 for _,send in ipairs(candidates)do
  local downOK,downWhy=pcall(send,true)
  if downOK then
   state.captureKeyOwner={send=send}
   -- No yielding while the synthetic key is held; F8 cannot strand it.
   local upOK,why=releaseCaptureKey()
   if not upOK then return false,"快捷键1释放失败："..tostring(why)end
   return true
  end
  local duplicate=tostring(downWhy):lower():find("duplicate key state",1,true)or tostring(downWhy):lower():find("duplicate button state",1,true)
  if duplicate then
   state.captureKeyOwner={send=send}
   local cleaned,why=releaseCaptureKey()
   if not cleaned then return false,"快捷键1状态未释放："..tostring(why)end
  end
 end
 return false,"快捷键1接口不可用"
end
local function captureButton()
 local holder=child(child(playerGui,"ToolBar"),"Holder");if not holder then return nil end
 local options={}
 for index,item in ipairs(holder:GetChildren())do
  if index>48 then break end
  local slot=tonumber(item:GetAttribute("Slot")or item:GetAttribute("SlotIndex"))
  local name=item.Name:match("^[^:]+:(.+)$")or item.Name
  local stack={{o=item,depth=0}};local visited=0;local buttons={}
  while #stack>0 and visited<48 do
   local n=table.remove(stack);visited+=1;local o=n.o
   if o:IsA("GuiButton")then table.insert(buttons,o)end
   if(o:IsA("TextLabel")or o:IsA("TextButton"))and o.Text=="1"then
    local key=o.Name:lower()
    if key:find("slot",1,true)or key:find("key",1,true)or key:find("index",1,true)or key:find("number",1,true)then slot=1 end
   end
   if n.depth<3 then for _,c in ipairs(o:GetChildren())do table.insert(stack,{o=c,depth=n.depth+1})end end
  end
  if not badCaptureName(name)and(knownCaptureName(name)or slot==1)then
   local b=child(child(item,"Background"),"Button")
   if not b or not b:IsA("GuiButton")then b=#buttons==1 and buttons[1]or nil end
   if b then
    local point=b.AbsolutePosition+b.AbsoluteSize/2
    if visibleAt(b,point)then
     local score=captureKey(name)=="lassoball"and 3 or(knownCaptureName(name)and 2 or 1)
     table.insert(options,{button=b,name=name,score=score,slot=slot})
    end
   end
  end
 end
 table.sort(options,function(a,b)return a.score>b.score end)
 if #options==0 or(options[2]and options[2].score==options[1].score)then return nil end
 return options[1]
end
local function clickCaptureButton(choice,alive)
 local b=choice.button;local point=b.AbsolutePosition+b.AbsoluteSize/2
 local objects,why=objectsAt(point);if not objects then return false,why end
 local found=false
 for _,o in ipairs(objects)do
  if o==b or o:IsDescendantOf(b)then found=true;break end
  if blocksPoint(o,point)then return false,"捕捉按钮被其他界面遮挡"end
 end
 if not found then return false,"捕捉按钮未命中"end
 if not alive()then return false,"已停止装备"end
 local backend,kind=inputBackend();if not backend then return false,kind end
 return sendLeftClick(point,backend,kind)
end
local function equipCaptureSlot(alive)
 local char,_,hum=actor();if not char then return false,"角色不可用"end
 local function valid()return alive()and player.Character==char and hum.Health>0 end
 local function confirm(seconds)
  local deadline=os.clock()+seconds;local stable=0;local previous
  repeat
   if not valid()then return false end
   local held=heldCapture()
   if held and held==previous then stable+=1 else stable=held and 1 or 0;previous=held end
   if stable>=3 then
    state.captureSlot=state.captureSlot or{}
    state.captureSlot.name=held.Name;state.captureSlot.class=held.ClassName
    return true
   end
   task.wait(.08)
  until os.clock()>=deadline
  return false
 end
 if not valid()then return false,"已停止装备"end
 if heldCapture()and confirm(.4)then return true end
 local bag=player:FindFirstChildOfClass("Backpack");local tools={}
 if bag then for _,o in ipairs(bag:GetChildren())do
  if o:IsA("Tool")and not badCaptureName(o.Name)and knownCaptureName(o.Name)then table.insert(tools,o)end
 end end
 -- Prefer a mapped standard Tool if the game supplies one. Live Models use slot 1.
 local choice=captureButton();local tool
 for _,o in ipairs(tools)do
  if choice and captureKey(o.Name)==captureKey(choice.name)then tool=o;break end
 end
 if not tool and #tools==1 then tool=tools[1]end
 local lastWhy="未确认角色手持LassoBall"
 local keyTried=false
 for attempt=1,2 do
  if not valid()then return false,"装备期间停止或重生"end
  state.captureSlot={name=tool and tool.Name or"LassoBall",source="装备确认",attempt=attempt}
  if tool and tool.Parent==bag then
   state.captureSlot.source="Humanoid:EquipTool"
   local ok,why=pcall(function()hum:EquipTool(tool)end)
   if not ok then lastWhy=tostring(why)end
  elseif not keyTried then
   keyTried=true;state.captureSlot.source="快捷键1"
   local ok,why=pressCaptureKey(valid);if not ok then lastWhy=why end
  elseif choice then
   state.captureSlot.source="捕捉快捷栏按钮"
   local ok,why=clickCaptureButton(choice,valid);if not ok then lastWhy=why end
  else break end
  if state.captureKeyOwner then return false,lastWhy end
  if confirm(1.2)then return true end
  -- Refresh controls after streaming or a responsive layout change.
  choice=captureButton()
 end
 return false,lastWhy.."；未发送捕捉请求"
end
