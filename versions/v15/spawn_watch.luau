-- Two root connections plus a bounded catch-up sweep. No workspace-wide scan.
local function makeSpawnWatcher(env)
 local w={root=nil,connections={},observed=setmetatable({},{__mode="k"}),nextScan=0,closed=false,status="等待SPAWN数据"}
 local function clearConnections()
  for _,c in ipairs(w.connections)do c:Disconnect()end;table.clear(w.connections)
 end
 function w:observe(obj)
  if self.closed or not env.enabled()or obj.Parent~=self.root then return end
  if env.island(obj:GetAttribute("Zone"))~="Spawn"then return end
  local rarity=env.rarity(obj:GetAttribute("Rarity"))
  if not rarity or not env.selected(rarity)then self.observed[obj]=nil;return end
  local id,name=obj.Name,obj:GetAttribute("PetName")
  if not env.uuid(id)or type(name)~="string"or name==""then return end
  local lifetime=obj:GetAttribute("Lifetime");local serverNow=env.serverNow()
  if type(lifetime)=="number"and serverNow and lifetime<=serverNow then return end
  local fingerprint=id.."|"..name.."|"..rarity
  if self.observed[obj]==fingerprint or env.known(id,name)then return end
  if env.hasLocation and not env.hasLocation(obj)then return end
  if env.enqueue({TargetId=id,PetName=name,Rarity=rarity,Place="on Spawn Island"})then
   self.observed[obj]=fingerprint
  end
 end
 function w:step()
  if self.closed then return end
  local root=env.root()
  if root~=self.root then
   clearConnections();self.root=root;self.observed=setmetatable({},{__mode="k"});self.nextScan=0
   if root then
    table.insert(self.connections,root.ChildAdded:Connect(function(o)self:observe(o)end))
    table.insert(self.connections,root.ChildRemoved:Connect(function(o)self.observed[o]=nil end))
   end
  end
  if not root then self.status="等待WildPets同步";return end
  local enabled=env.enabled()
  if enabled~=self.wasEnabled then
   self.wasEnabled=enabled;self.observed=setmetatable({},{__mode="k"});self.nextScan=0
  end
  if not enabled then self.status="随自动捕捉关闭";return end
  if env.now()<self.nextScan then return end
  self.nextScan=env.now()+2;local count=0
  for i,obj in ipairs(root:GetChildren())do
   if i>2000 then break end
   if env.island(obj:GetAttribute("Zone"))=="Spawn"then count+=1 end
   self:observe(obj)
  end
  self.status=count>0 and("SPAWN已同步 "..count.." 个条目")or"未发现Zone=SPAWN的同步条目"
 end
 function w:destroy()self.closed=true;clearConnections();self.root=nil;table.clear(self.observed)end
 return w
end
