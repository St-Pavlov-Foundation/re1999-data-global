-- chunkname: @modules/logic/activity/view/V4a2_DoubleFestival_FullSignItem.lua

module("modules.logic.activity.view.V4a2_DoubleFestival_FullSignItem", package.seeall)

local V4a2_DoubleFestival_FullSignItem = class("V4a2_DoubleFestival_FullSignItem", ListScrollCellExtend)

function V4a2_DoubleFestival_FullSignItem:onInitView()
	self._gorewardName = gohelper.findChild(self.viewGO, "#go_rewardName")
	self._txtname = gohelper.findChildText(self.viewGO, "#go_rewardName/#txt_name")
	self._gotomorrowtag = gohelper.findChild(self.viewGO, "go_tomorrowtag")
	self._gocanget = gohelper.findChild(self.viewGO, "go_canget")
	self._gohasget = gohelper.findChild(self.viewGO, "go_hasget")
	self._goreward = gohelper.findChild(self.viewGO, "go_reward")
	self._txtdate = gohelper.findChildText(self.viewGO, "datecn")
	self._txtdateEn = gohelper.findChildText(self.viewGO, "dateen")
	self._btnclick = gohelper.findChildButtonWithAudio(self._gocanget, "#btn_click")

	if self._editableInitView then
		self:_editableInitView()
	end
end

function V4a2_DoubleFestival_FullSignItem:addEvents()
	self._btnclick:AddClickListener(self._onItemClick, self)
end

function V4a2_DoubleFestival_FullSignItem:removeEvents()
	self._btnclick:RemoveClickListener()

	if self._btncheck then
		self._btncheck:RemoveClickListener()
	end
end

function V4a2_DoubleFestival_FullSignItem:_btncheckOnClick()
	local rewardlist = self:_getBouns()
	local bouns = rewardlist and rewardlist[1]

	if bouns then
		MaterialTipController.instance:showMaterialInfo(bouns.materilType, bouns.materilId)
	end
end

function V4a2_DoubleFestival_FullSignItem:_editableInitView()
	return
end

function V4a2_DoubleFestival_FullSignItem:_editableAddEvents()
	return
end

function V4a2_DoubleFestival_FullSignItem:_editableRemoveEvents()
	return
end

function V4a2_DoubleFestival_FullSignItem:onUpdateMO(co, special)
	self._co = co
	self._special = special

	local rewardName = ""

	self:refresh()

	if special then
		self._btncheck = gohelper.findChildButtonWithAudio(self.viewGO, "#btn_check")

		self._btncheck:RemoveClickListener()
		self._btncheck:AddClickListener(self._btncheckOnClick, self)

		local rewardlist = self:_getBouns()

		if rewardlist then
			for _, v in ipairs(rewardlist) do
				local itemCo = ItemModel.instance:getItemConfig(v.materilType, v.materilId)

				if itemCo then
					rewardName = itemCo.name
				end
			end
		end
	elseif self._goreward then
		local rewardlist = self:_getBouns()

		IconMgr.instance:getCommonPropItemIconList(self, self._onRewardItemShow, rewardlist, self._goreward)
	end

	self._txtdate.text = "0" .. self._co.id
	self._txtdateEn.text = string.format("DAY\n%s", GameUtil.getEnglishNumber(self._co.id))

	if self._txtname then
		self._txtname.text = rewardName
	end
end

function V4a2_DoubleFestival_FullSignItem:_getBouns()
	local rewardlist = ItemModel.instance:getItemDataListByConfigStr(self._co.bonus)

	return rewardlist
end

function V4a2_DoubleFestival_FullSignItem:_onRewardItemShow(item, data, index)
	item:onUpdateMO(data)
	item:setConsume(true)
	item:showStackableNum2()
	item:isShowEffect(true)
	item:setAutoPlay(true)
	item:setCountFontSize(48)
	item:setScale(0.6)
end

function V4a2_DoubleFestival_FullSignItem:_onItemClick()
	local actId = self._co.activityId
	local day = self._co.id

	AudioMgr.instance:trigger(AudioEnum.UI.Store_Good_Click)

	if not ActivityModel.instance:isActOnLine(actId) then
		GameFacade.showToast(ToastEnum.BattlePass)

		return
	end

	local couldGet = ActivityType101Model.instance:isType101RewardCouldGet(actId, day)
	local totalday = ActivityType101Model.instance:getType101LoginCount(actId)

	if couldGet then
		Activity101Rpc.instance:sendGet101BonusRequest(actId, day)
		self.viewContainer:onClaimBouns(self._special)
	end

	if totalday < day then
		GameFacade.showToast(ToastEnum.NorSign)
	end
end

function V4a2_DoubleFestival_FullSignItem:refresh()
	local actId = self._co.activityId
	local day = self._co.id
	local isCanClaim = ActivityType101Model.instance:isType101RewardCouldGet(actId, day)
	local isGot = ActivityType101Model.instance:isType101RewardGet(actId, day)
	local totalday = ActivityType101Model.instance:getType101LoginCount(actId)

	gohelper.setActive(self._gocanget, isCanClaim)
	gohelper.setActive(self._gohasget, isGot)

	local remainTimeSec = ActivityModel.instance:getRemainTimeSec(actId)
	local isTommorrowCanClaim = remainTimeSec >= TimeUtil.OneDaySecond

	gohelper.setActive(self._gotomorrowtag, day == totalday + 1 and isTommorrowCanClaim)
end

function V4a2_DoubleFestival_FullSignItem:onSelect(isSelect)
	return
end

function V4a2_DoubleFestival_FullSignItem:onDestroyView()
	return
end

return V4a2_DoubleFestival_FullSignItem
