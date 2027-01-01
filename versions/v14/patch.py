from pathlib import Path
p=Path(__file__).parent
s=(p/'baseline_v13.luau').read_text()
def replace(old,new,count=1):
 global s
 if s.count(old)!=count:raise ValueError((old[:80],s.count(old)))
 s=s.replace(old,new)
replace('S0L v13 ·','S0L v14 ·')
replace('fill=.05,holdSeconds=.15,maxAttempts=5','fill=.97,holdSeconds=.15,maxAttempts=10')
replace('Fill默认0.05、Hold默认0.15秒','Fill默认0.97、Hold默认0.15秒')
replace('local data={version=13,phase=Wild.state.phase','local data={version=14,phase=Wild.state.phase')
replace('local function remote(name)return child(child(service("CatchService"),"RF"),name)end','''local function remote(name)
 return child(child(service(name=="Drop"and"BaitService"or"CatchService"),"RF"),name)
end''')
replace('''  local lastResponse=nil
  local target=nil''','''  local lastResponse=nil
  local target=nil
  local failedCaptures,baited={},{}''')
replace('''        s.stats.failed+=1;self:notice("本次未捕获，刷新位置后重试")''','''        s.stats.failed+=1;self:notice("本次未捕获，刷新位置后重试")
        failedCaptures[target.Id]=(failedCaptures[target.Id]or 0)+1
        if failedCaptures[target.Id]>=5 and not baited[target.Id]then
         baited[target.Id]=true -- At most one two-request plan per target/event.
         if env.baitAvailable()then
          self:phase("连续5次未捕获 · 投放CrystalPear")
          for drop=1,2 do
           if not self:check(g,event)then return end
           local fresh=env.get(target.Id)
           if not fresh or(Core.finite(fresh.Lifetime)and env.serverNow()and fresh.Lifetime<=env.serverNow())then break end
           local response=self:rpc("Drop",{"CrystalPear"},g)
           if not response then return end -- Unknown/in-flight result is never replayed.
           if response[1]==false then self:notice("CrystalPear投放被拒绝，继续捕捉");break end
           if not self:wait(.4,g)then return end
          end
         else self:notice("CrystalPear投放接口未同步，继续捕捉")end
        end''')
replace('''local streamTicket=nil''','''env.baitAvailable=function()local r=remote("Drop");return r~=nil and r:IsA("RemoteFunction")end
local streamTicket=nil''')
# env is created later; install the optional capability immediately before export.
replace('''env.baitAvailable=function()local r=remote("Drop");return r~=nil and r:IsA("RemoteFunction")end
local streamTicket=nil''','''local streamTicket=nil''')
replace('''gui.Enabled=false
return {controller=controller''','''gui.Enabled=false
env.baitAvailable=function()local r=remote("Drop");return r~=nil and r:IsA("RemoteFunction")end
return {controller=controller''')
(p/'IncubationHub_v14.client.luau').write_text(s)
