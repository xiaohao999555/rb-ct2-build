-- Capability-based AFK; successful API calls are not proof against disconnection.
state.afkStatus="等待空闲";state.afkBackend=nil;state.afkRetryAt=0;state.afkDue=false
state.afkRejected={}
local function afkDuplicate(value)
 local s=tostring(value):lower()
 return s:find("duplicate key state",1,true)or s:find("duplicate button state",1,true)
end
local function afkCandidates()
 local out={}
 local function keyboard()
  local ok,vi=pcall(function()return UIS:CreateVirtualInput()end)
  if ok and vi then table.insert(out,{name="VirtualInput F13",send=function(down)vi:SendKey(down,Enum.KeyCode.F13,false)end})end
  local got,vim=pcall(function()return game:GetService("VirtualInputManager")end)
  if got and vim then table.insert(out,{name="VirtualInputManager F13",send=function(down)vim:SendKeyEvent(down,Enum.KeyCode.F13,false,game)end})end
 end
 local function virtualUser()
  local ok,vu=pcall(function()return game:GetService("VirtualUser")end)
  if ok and vu then table.insert(out,{name="VirtualUser",send=function(down)
   local camera=workspace.CurrentCamera;local cf=camera and camera.CFrame or CFrame.new()
   if down then vu:CaptureController();vu:Button2Down(Vector2.zero,cf)else vu:Button2Up(Vector2.zero,cf)end
  end})end
 end
 if UIS.TouchEnabled and not UIS.KeyboardEnabled then virtualUser();keyboard()else keyboard();virtualUser()end
 return out
end
local function afkStep(atBoundary)
 if state.closed then return end
 if not state.afkOn then
  local owner=state.afkOwner
  if owner and owner.down then
   local ok=pcall(owner.send,false)
   if ok then owner.down=false;state.afkOwner=nil end
  end
  return
 end
 local now=os.clock()
 if now<(state.afkRetryAt or 0)or(not state.afkDue and now<state.afkNext)then return end
 if (state.busy and not atBoundary)or state.mouseSending or lease.pending or Bridge.catchPending()or Bridge.owner or Bridge.manualRequested
  or UIS:GetFocusedTextBox()or(state.userTouchCount or 0)>0 then
  state.afkStatus="等待当前操作结束";return
 end
 local pressed,held=pcall(function()return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)end)
 if pressed and held then state.afkStatus="等待用户松开按键";return end
 local owner=state.afkOwner
 if owner and owner.down then
  local ok=pcall(owner.send,false)
  if not ok then state.afkStatus="等待旧输入释放";state.afkRetryAt=now+60;return end
  owner.down=false;state.afkOwner=nil
 end
 local cached=state.afkBackend
 local candidates=cached and{cached}or afkCandidates()
 for _,backend in ipairs(candidates)do
  if (state.afkRejected[backend.name]or 0)>now then continue end
  local ok,why=pcall(backend.send,true)
  if not ok and afkDuplicate(why)then
   local released,releaseWhy=pcall(backend.send,false)
   if not released and not afkDuplicate(releaseWhy)then
    state.afkOwner={send=backend.send,down=true};state.afkStatus="等待重复输入释放";state.afkRetryAt=now+60;return
   end
   -- Retry on the next scheduler pass after clearing the stale held state.
   state.afkBackend=nil;state.afkDue=true;state.afkRetryAt=now+1;return
  end
  if ok then
   owner={send=backend.send,down=true};state.afkOwner=owner
   local released,releaseWhy=pcall(backend.send,false)
   if not released then
    state.afkStatus="输入释放失败";state.afkRetryAt=now+60
    critical("afk-release",releaseWhy);return
   end
   owner.down=false;state.afkOwner=nil;state.afkBackend=backend
   state.afkStatus="已发送 · "..backend.name;state.afkDue=false;state.afkRetryAt=0
   state.afkLastSent=now;state.afkIdleAtSend=state.afkIdleSeconds
   state.afkNext=now+math.random(600,720);afkInfo.Text=state.afkStatus;return
  end
  state.afkBackend=nil
  if cached then
   for _,fallback in ipairs(afkCandidates())do
    if fallback.name~=cached.name then table.insert(candidates,fallback)end
   end
   cached=nil
  end
 end
 -- Keep the requested switch on; retry capabilities later instead of disabling AFK.
 state.afkStatus="无可用输入后端，稍后重试";state.afkDue=false
 state.afkRetryAt=now+60;state.afkNext=now+60
 afkInfo.Text=state.afkStatus;critical("afk-unavailable",state.afkStatus)
end
local idleOK,idled=pcall(function()return player.Idled end)
if idleOK and idled then track(idled:Connect(function(seconds)
 if not state.closed and state.afkOn then
  local now=os.clock()
  if type(seconds)=="number"then
   if state.afkBackend and state.afkLastSent and state.afkIdleAtSend
    and now-state.afkLastSent>=15 and seconds>state.afkIdleAtSend+10 then
    state.afkRejected[state.afkBackend.name]=now+600
    state.afkBackend=nil;state.afkRetryAt=0;state.afkStatus="空闲计时仍增长，切换后端"
   end
   state.afkIdleSeconds=seconds
  end
  state.afkDue=true
 end
end))end
local function afkTick()
 if state.closed then return end
 afkStep()
 if not state.closed then state.afkTimer=task.delay(1,afkTick)end
end
state.afkTimer=task.delay(1,afkTick)
