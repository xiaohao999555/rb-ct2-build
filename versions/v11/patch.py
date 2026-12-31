from pathlib import Path

p = Path(__file__).parent
s = (p / 'baseline_v10.luau').read_text()

def replace(old, new, count=1):
    global s
    if s.count(old) != count:
        raise ValueError(f'Expected {count} occurrences: {old[:100]!r}, got {s.count(old)}')
    s = s.replace(old, new)

def section(start, end, new):
    global s
    a = s.index(start)
    b = s.index(end, a)
    s = s[:a] + new + '\n' + s[b:]

replace('Bridge.catchPending=function()return false end\n', '''-- Serious errors only: bounded categories, no history or file persistence.
local criticalAt={}
local function critical(key,message)
 local now=os.clock()
 if criticalAt[key]and now-criticalAt[key]<30 then return end
 criticalAt[key]=now
 warn("[S0L]["..key.."] "..tostring(message):sub(1,300))
end
if type(shared.S0LEquipProbeStop)=="function"then pcall(shared.S0LEquipProbeStop)end
Bridge.catchPending=function()return false end
''')
section('local function equipNamed(name,alive)', 'gui.Enabled=false\nreturn {state=state,lease=lease', (p/'capture_equipment.luau').read_text())
replace('equipNamed=equipNamed,', '')
replace('''    state.stop=true;state.stopVersion=(state.stopVersion or 0)+1''', '''    state.stop=true;state.stopVersion=(state.stopVersion or 0)+1
    if state.releaseCaptureKey then
        local released,why=state.releaseCaptureKey()
        if not released then critical("capture-key-release",why)end
    end''')
replace('''    local equipped,equipWhy=env.equip(config.toolName)
    if not equipped then self:notice(equipWhy or"捕捉工具恢复失败，继续搜索")end''', '''    local equipped,equipWhy''')
replace('''     if not equipped then self:notice(equipWhy or"装备失败，重新搜索")
     else''', '''     if not equipped then
      s.lastOutcome="equip_failed"
      critical("capture-equip",equipWhy or"到位后未确认LassoBall手持，未发捕捉请求")
      self:notice("捕捉工具未就绪；本目标结束，继续监听")
      return
     else''')
section('Wild.env.equip=function(name)', 'local function inventorySnapshot()', '''Wild.env.equip=function(_)
 local generation=Wild.state.generation;local epoch=Bridge.epoch
 local function alive()return not Bridge.closed and Bridge.epoch==epoch and Wild.controller:alive(generation)end
 return Fish.equipCaptureSlot(alive)
end''')

# Stop recording logs, response histories and unsolicited runtime files.
section('local function recordEvent(kind,message)', 'local function eventReport()', '''local function recordEvent(kind,message)
 if kind=="异常"then critical("breed-error",message)end
end''')
section('local function retain(list,text,n)', 'local function child(parent,name)', '''local function log(kind,text)
 if kind=="异常"or(kind=="任务暂停"and tostring(text):find("输入",1,true))then critical("fish-error",text)end
end''')
replace('result=function(reply)retain(state.returns,Core.describe(reply),4);log("Catch真实返回",Core.describe(reply))end}', 'result=function()end}')
replace('''                if outcome.gold and outcome.gold>0 then retain(state.golden,"黄金字段变化+"..outcome.gold.."；"..Core.describe(outcome.reply),4) end''', '')
replace('''  table.insert(s.logs,{at=env.now(),text=Core.clip(message,300)})
  while #s.logs>40 do table.remove(s.logs,1)end''', '''  s.lastNotice=Core.clip(message,180)''')
replace('''  table.insert(s.results,{at=env.now(),method=method,id=id,status=result.status,returns=env.sanitize(result.returns),error=result.error})
  while #s.results>12 do table.remove(s.results,1)end''', '')
replace('''  table.insert(s.events,e);while #s.events>20 do table.remove(s.events,1)end''', '')
replace('''    Wild.state.missed=Wild.state.missed or{}
    table.insert(Wild.state.missed,{at=os.clock(),count=Wild.state.unconfirmed,lastTarget=Wild.state.lastTarget,reason=Wild.state.lastOutcome or"未确认完成"})
    while #Wild.state.missed>20 do table.remove(Wild.state.missed,1)end''', '')
section('local function report()\n local s=controller.state', 'shared.S0LWildCatchGetReport=report', '''local function report()
 local data={version=11,enabled=controller.state.enabled,busy=controller.state.busy,phase=controller.state.phase}
 local ok,result=pcall(function()return Http:JSONEncode(data)end)
 return ok and result or"状态编码失败"
end''')
replace('''   env.lease.review=true
   self:stop("请求未确认："..method''', '''   env.lease.review=true
   critical("capture-rpc",method.." / "..tostring(result.status))
   self:stop("请求未确认："..method''')
replace('''    if not ok then env.lease.review=env.lease.holding~=nil or env.lease.review;self:stop("任务错误："..Core.clip(err,180));break end''', '''    if not ok then critical("capture-error",err);env.lease.review=env.lease.holding~=nil or env.lease.review;self:stop("任务错误："..Core.clip(err,180));break end''')
section('local health={started=os.clock()', 'local redraw\nlocal Coordinator=', 'local health={captureStarted=nil,stallReported=false}')
replace(''' local now=os.clock();health.maxTickGap=math.max(health.maxTickGap,now-health.lastTick);health.lastTick=now''', ' local now=os.clock()')
section(' if now>=health.nextSave then', ' Coordinator:tick();redraw();timer=task.delay(.5,tick)', '')
replace('''   health.stallReported=true
   Wild.stop''', '''   health.stallReported=true
   critical("capture-timeout","捕捉超过240秒，停止后续动作并保留在途请求")
   Wild.stop''')
section('local function report()\n local data={version=10', 'track(collect.Activated:', '''local function report()
 local data={version=11,phase=Wild.state.phase,catchEnabled=Bridge.link,
  fishBusy=Fish.state.busy,handConfirmed=Fish.captureHeld(),
  refill=Fish.state.lowRefillEnabled,sell=Fish.state.autoSell}
 local ok,text=pcall(function()return Http:JSONEncode(data)end)
 return ok and text or tostring(text)
end''')
section('local function reportText()', 'local function stopJob()', '''local function reportText()
 return string.format("v11 · 钓鱼%s · 渔获%d · 补饵%s · 出售%s",
  state.busy and"运行"or"停止",state.catches,tostring(state.lowRefillEnabled),tostring(state.autoSell))
end''')
# Keep the single status-copy control for optional manual inspection, not bulk logs.
replace('"CopyReport","报告"', '"CopyReport","状态"')
replace('"手持：自动第一格；工具名可留空"', '"手持：自动装备并验证 LassoBall"')
replace('出售结果保留在面板日志；AFK 效果待实测。', '严重错误显示在执行器；AFK 效果待实测。')
replace('查看状态 / 复制日志', '查看当前状态')
replace('最近事件（最多20条）:', '历史日志采集已关闭')
replace('Coordinator:note("完整联动报告已复制")', 'Coordinator:note("当前状态已复制")')
replace('Coordinator:note("剪贴板不可用，用shared.S0LFieldHubGetReport()读取")', 'Coordinator:note("剪贴板不可用")')
replace('local focused=UIS:GetFocusedTextBox()\n if focused~=tool then tool.Text=Wild.settings.toolName end', 'tool.Text="LassoBall · 自动装备验证";tool.TextEditable=false')
section('track(tool.FocusLost:Connect(function()', 'for r,b in pairs(filterButtons)do track(', '')
replace('S0L v10 ·', 'S0L v11 ·')
replace('请复制报告', '请查看执行器错误', count=2)
replace('目标移动或未靠近到4.5以内', '目标移动或未靠近到8以内')
(p/'IncubationHub_v11.client.luau').write_text(s)
