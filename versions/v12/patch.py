from pathlib import Path

p = Path(__file__).parent
s = (p/'baseline_v11.luau').read_text()

def replace(old, new, count=1):
    global s
    if s.count(old) != count:
        raise ValueError(f'Expected {count} occurrences of {old[:90]!r}, got {s.count(old)}')
    s = s.replace(old, new)

replace('S0L v11 ·', 'S0L v12 ·')
replace('fishFinished:((string)->())?', 'fishFinished:((string,boolean?)->())?')
replace('''local function launch(kind)
    if state.closed then return end''', '''local function launch(kind)
    state.launchAccepted=false
    if state.closed then return end''')
replace('''    state.jobKind=kind;state.lastConfig=c;state.busy=true;state.stop=false;state.queuedPoint=nil;closePopup()''', '''    state.launchAccepted=true
    state.jobKind=kind;state.lastConfig=c;state.busy=true;state.stop=false;state.queuedPoint=nil;closePopup()''')
replace('if Bridge.fishFinished then Bridge.fishFinished(status.Text)end', 'if Bridge.fishFinished then Bridge.fishFinished(status.Text,ok and result==true)end')
replace('blockFish:(()->string?), maintenanceGate:(()->boolean)', 'blockFish:((string?)->string?), fishBusy:(()->boolean), maintenanceGate:(()->boolean)')
replace('blockFish=function()return nil end,maintenanceGate=', 'blockFish=function()return nil end,fishBusy=function()return false end,maintenanceGate=')
replace('local SELL_INTERVAL = 45 * 60', 'local SELL_INTERVAL = 1800')
replace('state.sellOn and "出售循环: 开" or "出售循环: 关"', 'state.sellOn and "自动删鸡蛋：开" or "自动删鸡蛋：关"')
replace('while state.teleporting or Bridge.captureRequested or Bridge.owner=="manual"or (petSource and not petSource.ready) do', 'while state.teleporting or Bridge.captureRequested or Bridge.owner~=nil or Bridge.fishBusy()or (petSource and not petSource.ready) do')
replace('''    local args = table.pack(...)
    if not petSource then error("宠物数据源尚未就绪",0) end''', '''    local args = table.pack(...)
    if not waitTeleportLock(function()
        return (remote==breedRF and state.breedCancelled)or(remote==feedRF and state.feedCancelled)
    end)then error("动作已停止，未发请求",0)end
    if not petSource then error("宠物数据源尚未就绪",0) end''')
replace('''        if state.breedRunning then return end
        state.breedOn = true''', '''        if state.breedRunning then return end
        if Bridge.fishBusy()or Bridge.owner~=nil or Bridge.manualRequested or Bridge.captureRequested then
            setBreedStatus("等待钓鱼/移动任务结束后再开启繁殖");return
        end
        state.breedOn = true''')
replace('''local deletePage=Instance.new("Frame");deletePage.BackgroundTransparency=1''', '''local deletePage=Instance.new("Frame");deletePage.Name="EggSale";deletePage.BackgroundTransparency=1
deletePage.Size=UDim2.fromScale(1,1)
amountBox.Name="EggSaleAmount"
sellBtn.Name="ToggleEggSale";sellBtn.Text="自动删鸡蛋：关"
intervalLabel.Text="间隔秒:"
 local eggNote=makeLabel(deletePage,"繁殖鸡蛋出售；宠物品质筛选在“删宠物”页。",UDim2.fromOffset(0,112),UDim2.new(1,0,0,38))''')
replace('pages={breed=breedPage,feed=feedPage,about=aboutPage}', 'pages={breed=breedPage,eggs=deletePage,feed=feedPage,about=aboutPage}')
replace(''' local c={last="就绪",returning=false}''', ''' local c={last="就绪",returning=false,fishFailure=nil}
 Bridge.fishBusy=function()return Fish.state.busy end''')
replace(''' Bridge.blockFish=function()''', ''' Bridge.blockFish=function(kind)''')
replace('''  if Bridge.owner~=nil then return"捕捉处理中，等待返回钓点"end''', '''  if Bridge.owner~=nil then return"移动任务进行中："..Bridge.owner end
  if kind=="fish"and Breed and Breed.state.breedOn then return"繁殖运行中；先关闭繁殖，再开启钓鱼"end''')
replace('''  Wild.stop(reason or"已全部停止");Fish.stop();if Breed then Breed.stop()end''', '''  Wild.stop(reason or"已全部停止");Fish.stop();if Breed then Breed.stop()end
  local t=Bridge.eggTicket
  if t and not t.started then t.done=true;t.result=table.pack(false,"全部停止，未执行删鸡蛋");Bridge.eggTicket=nil end''')
replace('''  local blocked=Bridge.blockFish();if blocked then self:note(blocked);return false end
  if Fish.state.busy then self:note("钓鱼或补给事务仍在进行");return false end''', '''  local blocked=Bridge.blockFish("fish")
  if blocked then self.fishFailure=blocked;self:note(blocked);return false end
  if Fish.state.busy then self.fishFailure="钓鱼或补给事务仍在进行";self:note(self.fishFailure);return false end
  self.fishFailure=nil''')
replace('''  self:note(Fish.state.busy and"钓鱼运行中"or"钓鱼未启动，查看当前状态")''', '''  if Fish.state.busy then self:note("钓鱼运行中")
  elseif not Fish.state.launchAccepted then self.fishFailure=Fish.status.Text;self:note(self.fishFailure)
  else self:note(Fish.status.Text)end''')
replace('''if Bridge.blockFish then local why=Bridge.blockFish();if why then status.Text=why;return end end''', '''if Bridge.blockFish then local why=Bridge.blockFish(kind);if why then status.Text=why;return end end''')
replace('''  local gateEpoch=Bridge.epoch
  while Breed and(Breed.state.teleporting or(Breed.state.actionCount or 0)>0)do
   if Bridge.closed or Bridge.epoch~=gateEpoch then Bridge.captureRequested=false;return false,"已停止"end
   env.wait(.05)
  end''', '''  local gateEpoch=Bridge.epoch;local drainDeadline=os.clock()+10
  while Breed and(Breed.state.teleporting or(Breed.state.actionCount or 0)>0)do
   if Bridge.closed or Bridge.epoch~=gateEpoch then Bridge.captureRequested=false;return false,"已停止"end
   if os.clock()>=drainDeadline then
    Bridge.captureRequested=false;self:note("繁殖/出售请求尚未退出，保留捕捉队列，未传送")
    return true
   end
   env.wait(.05)
  end''')
replace('''  local epoch=Bridge.epoch
  Bridge.captureBusy=true;Bridge.owner="catch"''', '''  local epoch=Bridge.epoch
  local returnToBreed=not fromFish and Breed and Breed.state.breedOn==true
  Bridge.captureBusy=true;Bridge.owner="catch"''')
replace('''   if fromFish then
    self.returning=true;self:note("捕捉结束 → 返回原钓鱼站位")''', '''   if fromFish or returnToBreed then
    self.returning=true;self:note(fromFish and"捕捉结束 → 返回原钓鱼站位"or"捕捉结束 → 返回原繁殖围栏站位")''')
replace('''    local equipped,reason=false,nil
    for _=1,3 do''', '''    if fromFish then
    local equipped,reason=false,nil
    for _=1,3 do''')
replace('''    self:note("已返回钓点，继续钓鱼")
   else self:note("独立捕捉结束，继续监听")end''', '''    self:note("已返回钓点，继续钓鱼")
    else
     if not Bridge.pause(2,5,function()return not Bridge.closed and Bridge.epoch==epoch end)then return end
     self:note(Breed.state.breedOn and not Breed.state.breedCancelled and"已返回围栏，繁殖按原开关继续"or"已返回围栏，繁殖保持关闭")
    end
   else self:note("独立捕捉结束，继续监听")end''')
replace('''  local ok,why=c:dispatch(true)
  if not ok then return false,why end

  return not Fish.cancelled(),"已停止"''', '''  local ok,why=c:dispatch(true)
  if not ok then return false,why end
  if not Fish.cancelled()then c:runEgg()end
  return not Fish.cancelled(),"已停止"''')
replace('''  local t=Bridge.eggTicket;if not t or t.done or Bridge.owner then return end''', '''  local t=Bridge.eggTicket;if not t or t.done or t.started or Bridge.owner then return end
  if Bridge.captureBusy or Bridge.captureRequested or Bridge.manualRequested then return end
  if Bridge.link and #Wild.state.queue>0 then return end
  if Fish.state.castOutstanding or Fish.state.nativeRoundPending or Fish.lease.pending or Wild.lease.pending then return end''')
replace('''  Bridge.owner="eggs"
  local result=table.pack(pcall(t.run))''', '''  t.started=true;Bridge.owner="eggs"
  local result=table.pack(pcall(t.run))''')
replace('''  if not Bridge.closed then c:note(message)end''', '''  if not Bridge.closed then
   if Fish.state.stop or success then c.fishFailure=nil else c.fishFailure=message end
   c:note(message)
  end''')
replace('Bridge.fishFinished=function(message)', 'Bridge.fishFinished=function(message,success)')
replace('本次目标未完成，记录失访；不计成功，保持后续监听', '本次目标未完成；不计成功，保持后续监听')
replace('''    recordEvent("出售", "成交="..tostring(sold).."；回位="..tostring(returned).."；"..outcome)''', '''    if shared.__AutomationSellReview or not returned then critical("egg-sale",outcome)end
    recordEvent("出售", "成交="..tostring(sold).."；回位="..tostring(returned).."；"..outcome)''')
replace('''   Wild.controller:pump()
  end
 end
 return c''', '''   Wild.controller:pump()
  end
  if not Fish.state.busy then self:runEgg()end
 end
 return c''')
replace('''if Bridge.runtimeReady and Bridge.owner~="catch" and not state.busy and maintenanceDue()''', '''if Bridge.runtimeReady and Bridge.owner==nil and Bridge.eggTicket==nil and not Bridge.captureRequested and not state.busy and maintenanceDue()''')
replace('''local nav=Instance.new("Frame");nav.Name="Navigation"''', '''local nav=Instance.new("ScrollingFrame");nav.CanvasSize=UDim2.fromOffset(0,272);nav.ScrollBarThickness=2;nav.BorderSizePixel=0;nav.Name="Navigation"''')
replace('''{{"delete","自动删除"},{"breed","孵化"},{"feed","喂食"},{"about","关于"},{"teleport","传送"}}''', '''{{"delete","删宠物"},{"breed","孵化"},{"eggs","删鸡蛋"},{"feed","喂食"},{"about","关于"},{"teleport","传送"}}''')
replace('''{"delete","breed","feed","about","teleport"}''', '''{"delete","breed","eggs","feed","about","teleport"}''')
replace('''content.Size=UDim2.fromOffset(306,336);nav.Size=UDim2.fromOffset(64,330)''', '''content.Size=UDim2.fromOffset(306,336);nav.Size=UDim2.fromOffset(64,330);nav.CanvasSize=UDim2.fromOffset(0,352)''')
replace('''local data={version=11,phase=Wild.state.phase,catchEnabled=Bridge.link,
  fishBusy=Fish.state.busy,handConfirmed=Fish.captureHeld(),
  refill=Fish.state.lowRefillEnabled,sell=Fish.state.autoSell}''', '''local data={version=12,phase=Wild.state.phase,catchEnabled=Bridge.link,
  fishBusy=Fish.state.busy,fishStatus=Fish.status.Text,fishFailure=Coordinator.fishFailure,
  blocker=Bridge.blockFish("fish"),owner=Bridge.owner,message=Coordinator.last,
  handConfirmed=Fish.captureHeld(),breed=Breed.state.breedOn==true,
  eggDelete=Breed.state.sellOn==true,eggInterval=Breed.state.sellInterval,
  refill=Fish.state.lowRefillEnabled,sell=Fish.state.autoSell}''')
# Reserve the handoff while draining a breeding request; a second pump must not
# start another capture coroutine during that wait.
replace('local c={last="就绪",returning=false,fishFailure=nil}', 'local c={last="就绪",returning=false,fishFailure=nil,preparing=false}')
replace('''  if Bridge.manualRequested then return"手动传送正在等待旧动作退出"end''', '''  if Bridge.manualRequested then return"手动传送正在等待旧动作退出"end
  if c.preparing then return"正在等待围栏动作退出，准备捕捉"end''')
replace('''  if Bridge.captureBusy then return false,"上一捕捉仍在结束"end''', '''  if Bridge.captureBusy or self.preparing then return false,"上一捕捉仍在交接或结束"end''')
replace('''  local gateEpoch=Bridge.epoch;local drainDeadline=os.clock()+10''', '''  self.preparing=true
  local gateEpoch=Bridge.epoch;local drainDeadline=os.clock()+10''')
replace('''Bridge.epoch~=gateEpoch then Bridge.captureRequested=false;return false,"已停止"end''', '''Bridge.epoch~=gateEpoch then self.preparing=false;Bridge.captureRequested=false;return false,"已停止"end''')
replace('''    Bridge.captureRequested=false;self:note("繁殖/出售请求尚未退出，保留捕捉队列，未传送")''', '''    self.preparing=false;Bridge.captureRequested=false;self:note("繁殖/出售请求尚未退出，保留捕捉队列，未传送")''')
replace('''  if not char or not saved then Bridge.captureRequested=false;return false,"角色未就绪"end''', '''  if not char or not saved then self.preparing=false;Bridge.captureRequested=false;return false,"角色未就绪"end''')
replace('''   Bridge.link=false;Wild.stop("未确定捕捉工具，未传送")''', '''   self.preparing=false;Bridge.captureRequested=false;Bridge.link=false;Wild.stop("未确定捕捉工具，未传送")''')
replace('''  Bridge.captureBusy=true;Bridge.owner="catch"''', '''  Bridge.captureBusy=true;self.preparing=false;Bridge.owner="catch"''')
replace('''  if Bridge.closed or Bridge.manualRequested or not Bridge.link or Bridge.captureBusy then return end''', '''  if Bridge.closed or Bridge.manualRequested or not Bridge.link or Bridge.captureBusy or c.preparing then return end''')
replace('''  if Bridge.captureBusy or Bridge.captureRequested or Bridge.manualRequested then return end''', '''  if Bridge.captureBusy or self.preparing or Bridge.captureRequested or Bridge.manualRequested then return end''')
(p/'IncubationHub_v12.client.luau').write_text(s)
