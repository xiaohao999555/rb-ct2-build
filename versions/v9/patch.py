from pathlib import Path
p=Path(__file__).parent
s=(p/'baseline_v8.luau').read_text()
s=s.replace('S0L v8 ·','S0L v9 ·')
s=s.replace('manualRequested:boolean, restartCatch:boolean, captureRequested:boolean,','manualRequested:boolean, restartCatch:boolean, captureRequested:boolean,autoCatchArmed:boolean,autoCatchNext:number,')
s=s.replace('manualRequested=false,restartCatch=false,captureRequested=false,','manualRequested=false,restartCatch=false,captureRequested=false,autoCatchArmed=false,autoCatchNext=0,')
s=s.replace('''local function captureHeld(name)''','''local function badCaptureName(name)
 local k=name:gsub("[%s_%-]",""):lower()
 return k:match("hammer$")or k:match("rod$")or k=="apple"or k=="heart"
end
local function knownCaptureName(name)
 local k=name:gsub("[%s_%-]",""):lower()
 return k:find("ball",1,true)or k:find("lasso",1,true)or k:find("capture",1,true)or k:find("catch",1,true)
end
local function captureHeld(name)''')
s=s.replace(''' local char=actor();if not char or rodEvidence(char)then return false end
 local key=name''',''' local char=actor();if not char or rodEvidence(char)or badCaptureName(name)then return false end
 for _,o in ipairs(char:GetChildren())do if(o:IsA("Tool")or o:IsA("Model"))and badCaptureName(o.Name)then return false end end
 local key=name''')
s=s.replace(''' local chosenKey=choice.name:gsub''',''' if badCaptureName(choice.name)then
  local safe={}
  for _,item in ipairs(options)do if not badCaptureName(item.name)and knownCaptureName(item.name)then table.insert(safe,item)end end
  if #safe~=1 then return false,"识别到非捕捉道具；没有唯一捕捉球，未点击Hammer或鱼竿"end
  choice=safe[1]
 end
 local chosenKey=choice.name:gsub''')
s=s.replace('''  while self:alive(g)and env.now()-event.created<config.eventTTL do
   attempt+=1
   if attempt>config.maxAttempts then
    self:notice("本组尝试未到账，原地冷却后重新搜索同一目标")
    if not self:wait(6,g)then return end
    attempt=1
   end''','''  while self:alive(g)and env.now()-event.created<config.eventTTL and attempt<math.min(10,config.maxAttempts)do
   attempt+=1
   s.totalAttempts=(s.totalAttempts or 0)+1''')
s=s.replace('''  s.lastOutcome="search_expired"''','''  s.lastOutcome=attempt>=math.min(10,config.maxAttempts)and"attempt_limit"or"search_expired"''')
s=s.replace('''  if not value then
   Bridge.link=false;''','''  if not value then
   Bridge.autoCatchArmed=false
   Bridge.link=false;''')
s=s.replace('''  Bridge.epoch+=1;Bridge.link=false;''','''  Bridge.autoCatchArmed=false
  Bridge.epoch+=1;Bridge.link=false;''')
# Instrumentation: bounded in-memory history, optional rotating local checkpoint, no network uploads.
pos=s.index('local redraw\n',s.index('-- HUB_COORDINATOR_END'))
s=s[:pos]+'''local health={started=os.clock(),lastTick=os.clock(),maxTickGap=0,samples={},nextSave=0}
local fileAPI=getfenv()
pcall(function()
 if type(fileAPI.readfile)=="function"and type(fileAPI.writefile)=="function"and type(fileAPI.isfile)=="function"and fileAPI.isfile("S0L_health.json")then
  local old=fileAPI.readfile("S0L_health.json");if #old<131072 then fileAPI.writefile("S0L_health.previous.json",old)end
 end
end)
'''+s[pos:]
s=s.replace('''  fishing=Fish.report(),wild=Wild.report(),''','''  health=health,fishing=Fish.report(),wild=Wild.report(),''')
s=s.replace(''' Coordinator:tick();redraw();timer=task.delay(.5,tick)''',''' local now=os.clock();health.maxTickGap=math.max(health.maxTickGap,now-health.lastTick);health.lastTick=now
 if Bridge.autoCatchArmed and now>=Bridge.autoCatchNext and not Bridge.manualRequested then
  Bridge.autoCatchNext=now+5
  if Coordinator:setLink(true)then Bridge.autoCatchArmed=false end
 end
 if Bridge.captureBusy then
  health.captureStarted=health.captureStarted or now
  if now-health.captureStarted>240 and not health.stallReported then
   health.stallReported=true
   Wild.stop("捕捉阶段超过240秒，终止后续动作并保留在途请求")
  end
 else health.captureStarted=nil;health.stallReported=false end
 if now>=health.nextSave then
  health.nextSave=now+60
  local inv=player:FindFirstChild("Inventory")
  local point={at=now,uptime=now-health.started,phase=Wild.state.phase,fishBusy=Fish.state.busy,
   owner=Bridge.owner,queue=#Wild.state.queue,attempts=Wild.state.totalAttempts or 0,
   inventory=inv and #inv:GetChildren()or 0,rpc=Wild.lease.pending and Wild.lease.pending.method or nil,
   rpcAge=Wild.lease.pending and(now-Wild.lease.pending.sentAt)or nil,maxTickGap=health.maxTickGap}
  table.insert(health.samples,point);while #health.samples>120 do table.remove(health.samples,1)end
  if type(fileAPI.writefile)=="function"then
   local ok=pcall(function()fileAPI.writefile("S0L_health.json",Http:JSONEncode(health))end)
   health.localCheckpoint=ok
  end
 end
 Coordinator:tick();redraw();timer=task.delay(.5,tick)''')
s=s.replace('''show();fit();tick()''','''Bridge.autoCatchArmed=true -- DEFAULT_CATCH_ON
show();fit();tick()''')
(p/'IncubationHub_v9.client.luau').write_text(s)
