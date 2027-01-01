local function runFeedSelected()
    if state.feedRunning then return end
    if state.feedPending then setFeedStatus("上一喂食请求仍在途，未重发");return end
    local item=state.selectedItem
    if not item then setFeedStatus("请先选择物品");return end
    local quantity=parsePositiveInteger(feedQuantityBox.Text,1000000000)
    if not quantity then setFeedStatus("每只数量须为正整数");return end
    if not feedRF or not feedRF.Parent then
        local service=knitServices:FindFirstChild("PenPetService")
        local rf=service and service:FindFirstChild("RF")
        feedRF=rf and rf:FindFirstChild("Feed")
    end
    if not feedRF or not feedRF:IsA("RemoteFunction")then setFeedStatus("缺少PenPetService.RF.Feed，未发送");return end
    if state.feedTargetIndex<0 or(state.feedTargetIndex>0 and not state.pets[state.feedTargetIndex])then
        setFeedStatus("原目标已离开围栏，请重新选择");return
    end
    if #state.pets==0 then setFeedStatus("宠物列表为空，请等待围栏数据同步");return end
    local targets={}
    if state.feedTargetIndex>0 then
        targets[1]=state.pets[state.feedTargetIndex].uuid
    else
        for _,pet in ipairs(state.pets)do table.insert(targets,pet.uuid)end
    end
    local itemId,label=item.item,item.label
    state.feedQuantity=quantity;state.feedRunning=true;state.feedCancelled=false
    updateButtons()
    local sent,confirmed=0,0
    local message
    local ok,err=pcall(function()
        for index,id in ipairs(targets)do
            for n=1,quantity do
                if isStopped()or state.feedCancelled then return end
                if not waitTeleportLock(function()return state.feedCancelled end)then return end
                if isStopped()or state.feedCancelled then return end
                if not petSource then message="宠物数据源尚未就绪";return end
                local valid,why=petSource:validate(id)
                if not valid then message="宠物已离开本玩家围栏："..tostring(why);return end
                setFeedStatus(string.format("%s · 宠物%d/%d · 每只%d/%d",label,index,#targets,n,quantity))
                local ticket={done=false}
                state.feedPending=ticket
                sent+=1
                task.spawn(function()
                    ticket.result=table.pack(pcall(function()return invokePetAction(feedRF,id,itemId)end))
                    ticket.done=true
                    if state.feedPending==ticket then state.feedPending=nil end
                end)
                while not ticket.done do
                    if isStopped()or state.feedCancelled then return end
                    if ticket.startedAt and os.clock()-ticket.startedAt>=15 then
                        message="喂食15秒未返回；停止后续发送，等待在途请求结束"
                        critical("feed-timeout",message);return
                    end
                    task.wait(.05)
                end
                if isStopped()or state.feedCancelled then return end
                local r=ticket.result
                if not r[1]then
                    message="喂食调用异常："..clipped(r[2],180)
                    critical("feed-error",message);return
                end
                if r[2]~=true then
                    message="喂食未明确成功："..clipped(r[3]or r[2],180).."；已停止本轮"
                    return
                end
                confirmed+=1
                if not waitInterruptible(FEED_DELAY,function()return state.feedCancelled end)then return end
            end
        end
    end)
    if not ok then message="喂食流程异常："..clipped(err,180);critical("feed-error",message)end
    state.feedRunning=false
    if message or state.feedPending then state.feedCancelled=true end
    if not isStopped()then
        setFeedStatus(message or(state.feedCancelled and("已停止；确认"..confirmed.."/尝试"..sent)or("完成；确认"..confirmed.."/尝试"..sent)))
        updateButtons()
    end
end
