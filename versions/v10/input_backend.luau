-- Down/up ownership is transactional. Only duplicate-state errors are normalized.
local function inputBackend()
 if state.inputRouter then return state.inputRouter,"VirtualInput"end
 local candidates={}
 local function add(name,send)table.insert(candidates,{name=name,send=send})end
 local ok,value=pcall(function()return UIS:CreateVirtualInput()end)
 if ok and value then
  pcall(function()value.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets end)
  local input=value
  add("VirtualInput",function(p,down)input:SendMouseButton(p,Enum.UserInputType.MouseButton1,down,0)end)
 end
 local got,vim=pcall(function()return game:GetService("VirtualInputManager")end)
 if got and vim then add("VirtualInputManager",function(p,down)
  local inset=game:GetService("GuiService"):GetGuiInset()
  vim:SendMouseButtonEvent(p.X+inset.X,p.Y+inset.Y,0,down,game,0)
 end)end
 state.inputDiagnostics={touch=UIS.TouchEnabled,keyboard=UIS.KeyboardEnabled,available={},errors={},recoveries=0}
 for _,c in ipairs(candidates)do table.insert(state.inputDiagnostics.available,c.name)end
 if #candidates==0 then return nil,"没有可用输入接口"end
 local function duplicate(err)return tostring(err):lower():find("duplicate button state",1,true)~=nil end
 local router={active=nil,point=nil}
 function router:releaseOwned()
  if not self.active then return true end
  local yes,why=pcall(self.active.send,self.point,false)
  if yes or duplicate(why)then
   if not yes then state.inputDiagnostics.recoveries+=1 end
   self.active=nil;self.point=nil;return true
  end
  state.inputDiagnostics.errors[self.active.name]=Core.clip(why,180)
  return false,why
 end
 function router:SendMouseButton(point,_,down)
  if not down then
   local yes,why=self:releaseOwned();if not yes then error(tostring(why))end;return
  end
  if self.active then
   local yes,why=self:releaseOwned()
   if not yes then error("按键释放调用失败："..tostring(why))end
  end
  for _,c in ipairs(candidates)do
   local yes,why=pcall(c.send,point,true)
   if not yes and duplicate(why)then
    -- Recover on this backend. Do not mix a held button with another backend.
    local released,releaseWhy=pcall(c.send,point,false)
    if not released and not duplicate(releaseWhy)then
     self.active=c;self.point=point
     error("按键状态恢复失败："..tostring(releaseWhy))
    end
    state.inputDiagnostics.recoveries+=1
    yes,why=pcall(c.send,point,true)
    if not yes then
     -- Retry did not establish a known down state; finish cleanup before returning.
     self.active=c;self.point=point
     local cleared,clearWhy=self:releaseOwned()
     if not cleared then error(tostring(clearWhy))end
     error("输入状态尚未稳定："..tostring(why))
    end
   end
   if yes then self.active=c;self.point=point;state.inputDiagnostics.selected=c.name;return end
   state.inputDiagnostics.errors[c.name]=Core.clip(why,180)
  end
  error("所有输入接口均调用失败，请复制报告")
 end
 function router:Release()
  local yes,why=self:releaseOwned();if not yes then error(tostring(why))end
 end
 state.inputRouter=router
 return router,"VirtualInput"
end
