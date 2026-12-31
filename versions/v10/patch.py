from pathlib import Path
p=Path(__file__).parent
s=(p/'baseline_v9.luau').read_text()
a=s.index('local function inputBackend()');b=s.index('-- MOUSE_STATE_BEGIN',a)
s=s[:a]+(p/'input_backend.luau').read_text()+'\n'+s[b:]
s=s.replace('S0L v9 ·','S0L v10 ·')
s=s.replace('manualRequested:boolean, restartCatch:boolean,','runtimeReady:boolean, manualRequested:boolean, restartCatch:boolean,')
s=s.replace('manualRequested=false,restartCatch=false,','runtimeReady=false,manualRequested=false,restartCatch=false,')
s=s.replace('state.lowRefillEnabled=false;state.lowArmed={}','state.lowRefillEnabled=true;state.lowArmed={}',1)
s=s.replace('autoBuy=false,autoSell=false,merchant=true','autoBuy=false,autoSell=true,merchant=true',1)
s=s.replace('state.lowRefillEnabled=true;state.lowArmed={}','state.lowRefillEnabled=true;state.lowArmed={};state.nextSale=os.clock()+state.sellSeconds',1)
s=s.replace('if Bridge.owner~="catch" and not state.busy and maintenanceDue()', 'if Bridge.runtimeReady and Bridge.owner~="catch" and not state.busy and maintenanceDue()')
s=s.replace('Bridge.autoCatchArmed=true -- DEFAULT_CATCH_ON','Bridge.runtimeReady=true\nBridge.autoCatchArmed=true -- DEFAULT_CATCH_ON')
s=s.replace('''        elseif not retry then
                (env.nativeReview or env.review)();return false,"输入失败："..tostring(reason)''','''        elseif not retry then
                if clicks>0 then (env.nativeReview or env.review)()else env.outstanding(false)end
                return false,"输入失败："..tostring(reason)''')
s=s.replace('''  if Fish.state.castOutstanding or Fish.state.nativeRoundPending then
   Bridge.link=false;Wild.stop("钓鱼回合未确认结束，未传送捕捉")
   self:note("原钓鱼回合未结束；先在游戏中结束再开启捕捉");return false,self.last
  end''','''  if Fish.state.castOutstanding or Fish.state.nativeRoundPending then
   Bridge.fishUnsettled=true
   Bridge.fishUnsettledStat=env.fishStat and env.fishStat()or nil
   self:note("等待当前渔获确认，捕捉队列保留，未关闭自动捕捉")
   return true
  end''')
# A new user-started native run may finish the current round, not teleport away from it.
s=s.replace('''local function launch(kind)
    if state.closed then return end''','''local function launch(kind)
    if state.closed then return end
    if state.inputRouter then
        local released,why=pcall(function()state.inputRouter:Release()end)
        if not released then status.Text="输入释放未确认："..tostring(why);return end
    end''')
s=s.replace('(env.nativeReview or env.review)();return false,"40秒没有新增渔获', 'if clicks>0 then (env.nativeReview or env.review)()else env.outstanding(false)end;return false,"40秒没有新增渔获')
s=s.replace('autoCatchArmed:boolean,autoCatchNext:number,','autoCatchArmed:boolean,autoCatchNext:number,fishFinished:((string)->())?,')
s=s.replace('autoCatchArmed=false,autoCatchNext=0,','autoCatchArmed=false,autoCatchNext=0,fishFinished=nil,')
s=s.replace(''' function c:tick()''',''' Bridge.fishFinished=function(message)
  if not Bridge.closed then c:note(message)end
 end
 function c:tick()''')
s=s.replace('''            log(result and "任务完成" or "任务暂停",status.Text)
        end
    end)
end
local function lowRefillDue()''','''            log(result and "任务完成" or "任务暂停",status.Text)
        end
        if Bridge.fishFinished then Bridge.fishFinished(status.Text)end
    end)
end
local function lowRefillDue()''')
s=s.replace('S0L Fishing v3.4 分钟定时与低库存补充','S0L FieldHub v10 · 秒定时与低库存补充')
s=s.replace('local data={version=1,placeId=game.PlaceId','local data={version=10,placeId=game.PlaceId')
(p/'IncubationHub_v10.client.luau').write_text(s)
