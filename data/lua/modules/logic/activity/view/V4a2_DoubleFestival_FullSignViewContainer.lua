-- chunkname: @modules/logic/activity/view/V4a2_DoubleFestival_FullSignViewContainer.lua

module("modules.logic.activity.view.V4a2_DoubleFestival_FullSignViewContainer", package.seeall)

local V4a2_DoubleFestival_FullSignViewContainer = class("V4a2_DoubleFestival_FullSignViewContainer", BaseViewContainer)

function V4a2_DoubleFestival_FullSignViewContainer:buildViews()
	self._actId = self.viewParam and self.viewParam.actId or ActivityEnum.Activity.DoubleFestivalSign_4_2

	local views = {}

	self._talkView = ActivitySignInTalk.New()
	self._mainView = V4a2_DoubleFestival_FullSignView.New()

	table.insert(views, self._mainView)
	table.insert(views, self._talkView)

	return views
end

function V4a2_DoubleFestival_FullSignViewContainer:onPlayTalk(type, params)
	self._talkView:onPlayTalk(type, params)
end

function V4a2_DoubleFestival_FullSignViewContainer:getTalkTextComp()
	return self._mainView:getTalkTextComp()
end

function V4a2_DoubleFestival_FullSignViewContainer:onOpenFinishTalk()
	if self:_isPlaySpecialTalk() then
		local param = self:_getSpecialParam()

		self:onPlayTalk(ActivitySignInEnum.DialogId.DoubleFestival.ClaimBouns, param)

		return
	end

	self:onPlayTalk(ActivitySignInEnum.DialogId.DoubleFestival.Default)
end

function V4a2_DoubleFestival_FullSignViewContainer:_isPlaySpecialTalk()
	local co = self:_getLastDaySignInCo()

	if not co then
		return
	end

	local day = co.id
	local isCanClaim = ActivityType101Model.instance:isType101RewardCouldGet(self._actId, day)
	local isGot = ActivityType101Model.instance:isType101RewardGet(self._actId, day)

	return isCanClaim or isGot
end

function V4a2_DoubleFestival_FullSignViewContainer:onStartTalk()
	self._mainView:onStartTalk()
end

function V4a2_DoubleFestival_FullSignViewContainer:onFinishTalk()
	self._mainView:onFinishTalk()
end

function V4a2_DoubleFestival_FullSignViewContainer:onClaimBouns(isSpecial)
	self._isSpecialClaimBouns = isSpecial
end

function V4a2_DoubleFestival_FullSignViewContainer:onClaimBounsFinish()
	local param = self._isSpecialClaimBouns and self:_getSpecialParam() or nil

	self:onPlayTalk(ActivitySignInEnum.DialogId.DoubleFestival.ClaimBouns, param)
end

function V4a2_DoubleFestival_FullSignViewContainer:_getSpecialParam()
	local co = self:_getLastDaySignInCo()

	if not co then
		return
	end

	local rewardlist = ItemModel.instance:getItemDataListByConfigStr(co.bonus)
	local bouns = rewardlist and rewardlist[1]
	local param = bouns and {
		bouns.materilType,
		bouns.materilId
	} or nil

	return param
end

function V4a2_DoubleFestival_FullSignViewContainer:_getLastDaySignInCo()
	local cos = lua_activity101.configDict[self._actId]

	if not cos then
		return
	end

	local co = cos[#cos]

	return co
end

function V4a2_DoubleFestival_FullSignViewContainer:getTalkShowSpeed()
	local constCo = ActivityType101Config.instance:getActivitySignInDialogConst(ActivitySignInEnum.DialogConst.ShowDialogTime_DoubleFestival)

	if constCo and not string.nilorempty(constCo.strValue) then
		return tonumber(constCo.strValue)
	end

	return 0.1
end

function V4a2_DoubleFestival_FullSignViewContainer:getTalkStayTime()
	local constCo = ActivityType101Config.instance:getActivitySignInDialogConst(ActivitySignInEnum.DialogConst.ShowDialogStayTime_DoubleFestival)

	if constCo and not string.nilorempty(constCo.strValue) then
		return tonumber(constCo.strValue)
	end

	return 1
end

return V4a2_DoubleFestival_FullSignViewContainer
