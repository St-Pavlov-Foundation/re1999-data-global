-- chunkname: @modules/logic/activity/view/V4a2_DoubleFestival_FullSignView.lua

module("modules.logic.activity.view.V4a2_DoubleFestival_FullSignView", package.seeall)

local V4a2_DoubleFestival_FullSignView = class("V4a2_DoubleFestival_FullSignView", BaseView)

function V4a2_DoubleFestival_FullSignView:onInitView()
	self._txtLimitTime = gohelper.findChildText(self.viewGO, "root/LimitTime/image_LimitTimeBG/#txt_LimitTime")
	self._goitem = gohelper.findChild(self.viewGO, "root/content/#go_item")
	self._goitem7 = gohelper.findChild(self.viewGO, "root/content/pos7/#go_item")
	self._gorewardName = gohelper.findChild(self.viewGO, "root/content/pos7/#go_item/#go_rewardName")
	self._txtname = gohelper.findChildText(self.viewGO, "root/content/pos7/#go_item/#go_rewardName/#txt_name")
	self._txtdesc = gohelper.findChildText(self.viewGO, "root/txt_desc")
	self._txtTalkdesc = gohelper.findChildText(self.viewGO, "root/Talk/chat/bg/#txt_desc")
	self._goChat = gohelper.findChild(self.viewGO, "root/Talk/chat")
	self._gomojing = gohelper.findChild(self.viewGO, "root/Talk/mojing")
	self._btnmojing = gohelper.findChildButtonWithAudio(self.viewGO, "root/Talk/mojing/#btn_click")

	if self._editableInitView then
		self:_editableInitView()
	end
end

function V4a2_DoubleFestival_FullSignView:addEvents()
	self:addEventCb(ActivityController.instance, ActivityEvent.RefreshNorSignActivity, self._refresh, self)
	self:addEventCb(ViewMgr.instance, ViewEvent.OnCloseViewFinish, self.onCloseViewFinish, self)
	self._btnmojing:AddClickListener(self._btnmojingOnClick, self)
end

function V4a2_DoubleFestival_FullSignView:removeEvents()
	self:removeEventCb(ActivityController.instance, ActivityEvent.RefreshNorSignActivity, self._refresh, self)
	self:removeEventCb(ViewMgr.instance, ViewEvent.OnCloseViewFinish, self.onCloseViewFinish, self)
	self._btnmojing:RemoveClickListener()
end

local SpecialRewardDay = {
	[7] = true
}

function V4a2_DoubleFestival_FullSignView:onCloseViewFinish(viewName)
	if viewName == ViewName.CommonPropView then
		self.viewContainer:onClaimBounsFinish()
	end
end

function V4a2_DoubleFestival_FullSignView:_btnmojingOnClick()
	self:_onPlayTalk(ActivitySignInEnum.DialogId.DoubleFestival.Click)
end

function V4a2_DoubleFestival_FullSignView:_editableInitView()
	self._items = self:getUserDataTb_()

	gohelper.setActive(self._goitem, false)
	gohelper.setActive(self._goChat, false)

	self._chatAnim = self._goChat:GetComponent(typeof(UnityEngine.Animator))
	self._mojingAnim = self._gomojing:GetComponent(typeof(UnityEngine.Animator))
end

function V4a2_DoubleFestival_FullSignView:getTalkTextComp()
	return self._txtTalkdesc
end

function V4a2_DoubleFestival_FullSignView:onStartTalk()
	gohelper.setActive(self._goChat, true)
	self._mojingAnim:Play("talk", 0, 0)
	self._chatAnim:Play("open", 0, 0)
end

function V4a2_DoubleFestival_FullSignView:onFinishTalk()
	self._mojingAnim:Play("idle", 0, 0)
	self._chatAnim:Play("close", 0, 0)
end

function V4a2_DoubleFestival_FullSignView:onOpen()
	self._actId = self.viewParam and self.viewParam.actId or ActivityEnum.Activity.DoubleFestivalSign_4_2

	local parentGO = self.viewParam and self.viewParam.parent

	if parentGO then
		gohelper.addChild(parentGO, self.viewGO)
	end

	self:_refreshData()
	self:_refreshTimeTick()
	TaskDispatcher.runRepeat(self._refreshTimeTick, self, 1)

	local actCo = ActivityConfig.instance:getActivityCo(self._actId)

	self._txtdesc.text = actCo.actDesc
end

function V4a2_DoubleFestival_FullSignView:_onPlayTalk(type)
	self.viewContainer:onPlayTalk(type)
end

function V4a2_DoubleFestival_FullSignView:_refreshData()
	for id, co in pairs(lua_activity101.configDict[self._actId]) do
		local item = self:_getItem(id)

		item.item:onUpdateMO(co, SpecialRewardDay[id])
	end
end

function V4a2_DoubleFestival_FullSignView:_getItem(index)
	local item = self._items[index]

	if not item then
		item = self:getUserDataTb_()
		item.root = gohelper.findChild(self.viewGO, "root/content/pos" .. index)

		local go = gohelper.findChild(item.root, "#go_item")

		go = go or gohelper.clone(self._goitem, item.root)

		gohelper.setActive(go, true)

		item.item = MonoHelper.addLuaComOnceToGo(go, V4a2_DoubleFestival_FullSignItem)
		item.item.viewContainer = self.viewContainer
		self._items[index] = item
	end

	return item
end

function V4a2_DoubleFestival_FullSignView:_refresh()
	for _, item in ipairs(self._items) do
		item.item:refresh()
	end
end

function V4a2_DoubleFestival_FullSignView:_refreshTimeTick()
	self._txtLimitTime.text = ActivityModel.getRemainTimeStr(self._actId)
end

function V4a2_DoubleFestival_FullSignView:onClose()
	TaskDispatcher.cancelTask(self._refreshTimeTick, self)
end

function V4a2_DoubleFestival_FullSignView:onDestroyView()
	return
end

return V4a2_DoubleFestival_FullSignView
