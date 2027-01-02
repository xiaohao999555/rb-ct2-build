from pathlib import Path
p=Path(__file__).parent
s=(p/'baseline_v14.luau').read_text()
def replace(old,new,count=1):
 global s
 if s.count(old)!=count:raise ValueError((old[:100],s.count(old)))
 s=s.replace(old,new)
def section(start,end,new):
 global s
 a=s.index(start);b=s.index(end,a);s=s[:a]+new+'\n'+s[b:]
replace('S0L v14 ·','S0L v15 ·')
section('local function afkTick()', 'local function showPage(key)', (p/'afk_auto.luau').read_text())
replace(''' probeInput=inputBackend,equipCaptureSlot=''', ''' afkStep=afkStep,probeInput=inputBackend,equipCaptureSlot=''')
replace('''setAFK=function(v)state.afkOn=v;state.afkNext=os.clock()+math.random(600,1080);afkBtn.Text=v and"AFK：开"or"AFK：关"end''', '''setAFK=function(v)state.afkOn=v;state.afkDue=v;state.afkRetryAt=0;state.afkNext=os.clock()+math.random(600,720);afkBtn.Text=v and"AFK：开"or"AFK：关"end''')
replace('''  leviathan="Leviathan",reef="Reef"''', '''  spawn="Spawn",spawnisland="Spawn",leviathan="Leviathan",reef="Reef"''')
replace('''  key=p.PetName.."|"..r.."|"..place}''', '''  TargetId=Core.uuid(p.TargetId)and p.TargetId or nil,
  key=Core.uuid(p.TargetId)and p.TargetId or(p.PetName.."|"..r.."|"..place)}''')
replace('''  if Core.uuid(r.Id)and r.PetName==event.PetName''', '''  if Core.uuid(r.Id)and(not event.TargetId or r.Id==event.TargetId)and r.PetName==event.PetName''')
replace('''  if not s.enabled then env.changed(s);return end''', '''  if not s.enabled and not(env.listening and env.listening())then env.changed(s);return end''')
replace('''  s.enabled=false;s.generation+=1;table.clear(s.queue)''','''  s.enabled=false;s.generation+=1
  if not(env.listening and env.listening())then table.clear(s.queue)end''')
replace('''  self:pump()
 end
 function c:destroy()''', '''  self:pump();return true
 end
 function c:destroy()''')
replace('''    s.lastTarget=env.sanitize(target)''', '''    s.activeTargetId=target.Id
    s.lastTarget=env.sanitize(target)''')
replace('''   s.busy=false;s.target=nil''', '''   s.busy=false;s.target=nil;s.activeTargetId=nil''')
replace(''' if not eventRemote or not eventConnection then return false,"等待RareSpawned监听"end''', ''' if not Bridge.unified and(not eventRemote or not eventConnection)then return false,"等待RareSpawned监听"end''')
replace('''start=function()
 if not lease.pending and not controller.state.busy then''', '''start=function(automatic)
 if not automatic and not lease.pending and not controller.state.busy then''')
replace('''env.baitAvailable=function()''', '''env.listening=function()return Bridge.link end
env.baitAvailable=function()''')
replace('''returning=false,fishFailure=nil,preparing=false}''', '''returning=false,fishFailure=nil,preparing=false,retryAt=0}''')
replace('function c:setLink(value)', 'function c:setLink(value,automatic)')
replace('''  self:rememberBall()
  if Wild.lease.pending''','''  Bridge.link=true
  self:rememberBall()
  if Wild.lease.pending''')
replace('''  if not Wild.start()then Bridge.link=false;self:note("捕捉未启动，请查看状态或核对在途结果");return false end''', '''  if not Wild.start(automatic)then
   self.retryAt=os.clock()+5;self:note("自动捕捉保持开启 · "..(Wild.state.lastNotice or"等待接口、角色或请求恢复"))
   return true
  end''')
insert=''' function c:pauseActions(reason)
  -- Keep capture intent, while stopping unsafe movements/other work.
  Bridge.epoch+=1;Bridge.restartCatch=false;Bridge.captureRequested=false
  Wild.stop(reason);Fish.stop();if Breed then Breed.stop()end
  local t=Bridge.eggTicket
  if t and not t.started then t.done=true;t.result=table.pack(false,reason);Bridge.eggTicket=nil end
  self.retryAt=os.clock()+5;self:note(reason.." · 自动捕捉仍开启，等待恢复")
 end
'''
replace(' function c:startFishing()',insert+' function c:startFishing()')
replace('''  if Bridge.closed or Fish.cancelled()then return false,"已停止"end
  local ok,why=c:dispatch(true)''', '''  if Bridge.closed or Fish.cancelled()then return false,"已停止"end
  Fish.afkStep(true) -- Fishing stays busy across rounds; service AFK only at this safe boundary.
  local ok,why=c:dispatch(true)''')
replace('''   self.preparing=false;Bridge.captureRequested=false;Bridge.link=false;Wild.stop("未确定捕捉工具，未传送")''', '''   self.preparing=false;Bridge.captureRequested=false;Wild.stop("未确定捕捉工具，未传送")''')
# Only internal coordinator failure paths use pauseActions; manual stop/F8 stay stopAll.
a=s.index(' function c:dispatch(fromFish)');b=s.index(' Wild.controller.pump=function(self)',a)
chunk=s[a:b].replace('self:stopAll(', 'self:pauseActions(')
chunk=chunk.replace('then Wild.start()end','then Wild.start(true)end')
s=s[:a]+chunk+s[b:]
replace('''   Bridge.restartCatch=false;self:setLink(true)''', '''   Bridge.restartCatch=false;self:setLink(true,true)''')
replace('''  if not Bridge.restartCatch and not Wild.state.enabled and Bridge.link then Bridge.link=false;self:note("捕捉已暂停，查看回包")end''', '''  if Bridge.link and not Wild.state.enabled and not Wild.state.busy and not Bridge.captureBusy and not self.preparing
   and not Wild.lease.pending and os.clock()>=self.retryAt then
   self.retryAt=os.clock()+5
   if Wild.lease.review or Wild.lease.holding then self:note("自动捕捉保持开启 · 请求结果待核对，未重发")
   elseif Wild.start(true)then self:note("自动捕捉已恢复监听")
   else self:note("自动捕捉保持开启 · "..(Wild.state.lastNotice or"等待数据同步"))end
  end''')
replace('''Coordinator:setLink(true)then Bridge.autoCatchArmed=false''', '''Coordinator:setLink(true,true)then Bridge.autoCatchArmed=false''')
replace(''' afk.Text=fish.afkOn and"AFK 开"or"AFK 关"''', ''' afk.Text=fish.afkOn and(fish.afkBackend and"AFK 开"or"AFK 待测")or"AFK 关"''')
replace(''' link.Text=Bridge.link and"自动捕捉：开 · 钓鱼结算后交接"or"自动捕捉：关"''', ''' link.Text=Bridge.link and(Wild.state.enabled and"自动捕捉：开 · 含SPAWN"or"自动捕捉：开 · 等待恢复")or"自动捕捉：关"''')
watch=(p/'spawn_watch.luau').read_text()+'''
local spawnWatcher=makeSpawnWatcher({root=function()return workspace:FindFirstChild("WildPets")end,
 enabled=function()return Bridge.link and not Bridge.closed end,now=os.clock,
 island=function(v)return Wild.core.island(v,Wild.settings.aliases)end,
 rarity=Wild.core.rarity,uuid=Wild.core.uuid,serverNow=Wild.env.serverNow,
 selected=function(r)return Wild.settings.rarities[r]end,
 hasLocation=function(obj)
  local r=Wild.env.get(obj.Name);if not r then return false end
  local point=Wild.env.petPosition(r);return Wild.core.xyz(point)~=nil
 end,
 known=function(id,name)
  if Wild.state.done[id]or Wild.state.activeTargetId==id then return true end
  for _,e in ipairs(Wild.state.queue)do
   if e.TargetId==id or(e.PetName==name and e.Island=="Spawn")then return true end
  end
  return false
 end,enqueue=function(e)return Wild.controller:onEvent(e)end})
'''
replace('local originalPetPosition=Wild.env.petPosition',watch+'\nlocal originalPetPosition=Wild.env.petPosition')
replace(''' Wild.cleanup();Fish.cleanup();Breed.cleanup("hub close")''', ''' spawnWatcher:destroy();Wild.cleanup();Fish.cleanup();Breed.cleanup("hub close")''')
replace(''' Coordinator:tick();redraw();timer=task.delay(.5,tick)''', ''' local worked,why=pcall(function()spawnWatcher:step();Coordinator:tick();redraw()end)
 if not worked then critical("hub-tick",why)end
 if not Bridge.closed then timer=task.delay(.5,tick)end''')
replace('''local data={version=14,phase=Wild.state.phase''', '''local data={version=15,phase=Wild.state.phase''')
replace('''  feedBusy=Breed.state.feedRunning==true,feedPending=Breed.state.feedPending~=nil,''', '''  feedBusy=Breed.state.feedRunning==true,feedPending=Breed.state.feedPending~=nil,
  catchWorker=Wild.state.enabled,catchWait=Wild.state.lastNotice,
  spawn=spawnWatcher.status,afk={enabled=Fish.state.afkOn,status=Fish.state.afkStatus},''')
(p/'IncubationHub_v15.client.luau').write_text(s)
