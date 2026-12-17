-- chunkname: @modules/logic/activity/view/ActivitySignInTalk.lua

module("modules.logic.activity.view.ActivitySignInTalk", package.seeall)

local ActivitySignInTalk = class("ActivitySignInTalk", BaseView)

function ActivitySignInTalk:onInitView()
	if self._editableInitView then
		self:_editableInitView()
	end
end

function ActivitySignInTalk:addEvents()
	return
end

function ActivitySignInTalk:removeEvents()
	return
end

function ActivitySignInTalk:_editableInitView()
	self._txtDesc = self.viewContainer:getTalkTextComp()
	self._showDialogSpeed = self.viewContainer:getTalkShowSpeed()
	self._showDialogStayTime = self.viewContainer:getTalkStayTime()
	self._charCount = 0
	self._charIndex = 0
end

function ActivitySignInTalk:onOpen()
	self._actId = self.viewParam and self.viewParam.actId or ActivityEnum.Activity.DoubleFestivalSign_4_2
	self._talking = false
end

function ActivitySignInTalk:onOpenFinish()
	if self.viewContainer.onOpenFinishTalk then
		self.viewContainer:onOpenFinishTalk()
	end
end

function ActivitySignInTalk:_tickCntent()
	if self._charIndex > self._charCount then
		TaskDispatcher.cancelTask(self._tickCntent, self)
		TaskDispatcher.cancelTask(self._onFinishTalk, self)
		TaskDispatcher.runDelay(self._onFinishTalk, self, self._showDialogStayTime)

		return
	end

	self._txtDesc.maxVisibleCharacters = self._charIndex
	self._charIndex = self._charIndex + 1
end

function ActivitySignInTalk:_getTalkDesc(type, params)
	local mos = ActivityType101Config.instance:getActivitySignInDialogMos(self._actId, type)
	local totalWeight = 0
	local list = {}

	if mos then
		for _, mo in ipairs(mos) do
			if self:_checkTalkCo(mo, params) then
				totalWeight = totalWeight + mo.co.weight

				table.insert(list, mo.co)
			end
		end
	end

	if #list == 1 then
		local co = list[1]

		if not string.nilorempty(co.desc) then
			return co.desc
		end
	elseif #list > 1 then
		local random = Mathf.Random(1, totalWeight)
		local remainWeight = totalWeight

		for _, co in ipairs(list) do
			remainWeight = remainWeight - co.weight

			if remainWeight < random then
				if not string.nilorempty(co.desc) then
					return co.desc
				end

				return
			end
		end
	end
end

function ActivitySignInTalk:_checkTalkCo(mo, params)
	if not mo or not mo.condition then
		return false
	end

	local paramsCount1 = #mo.condition
	local paramsCount2 = params and #params or 0

	if paramsCount2 ~= paramsCount1 - 1 then
		return false
	end

	for i = 2, paramsCount1 do
		if not LuaUtil.tableContains(params, mo.condition[i]) then
			return false
		end
	end

	return true
end

function ActivitySignInTalk:onPlayTalk(type, params)
	if self._talking then
		return
	end

	self._talkDesc = self:_getTalkDesc(type, params)

	self:_onPlayTalk()
end

function ActivitySignInTalk:_onPlayTalk()
	if string.nilorempty(self._talkDesc) or not self._txtDesc then
		self:_onFinishTalk()

		return
	end

	self._txtDesc.text = self._talkDesc

	self:_refreshTextInfo()
	self:_onStartTalk()
end

function ActivitySignInTalk:_refreshTextInfo()
	self._txtDesc:ForceMeshUpdate(true, true)

	self._charCount = self._txtDesc.textInfo.characterCount
end

function ActivitySignInTalk:_onStartTalk()
	self._charIndex = 0
	self._txtDesc.maxVisibleCharacters = 0
	self._talking = true

	if self.viewContainer.onStartTalk then
		self.viewContainer:onStartTalk()
	end

	TaskDispatcher.cancelTask(self._onFinishTalk, self)
	TaskDispatcher.cancelTask(self._tickCntent, self)
	TaskDispatcher.runRepeat(self._tickCntent, self, self._showDialogSpeed)
end

function ActivitySignInTalk:_onFinishTalk()
	self._talking = false

	if self.viewContainer.onFinishTalk then
		self.viewContainer:onFinishTalk()
	end
end

function ActivitySignInTalk:onClose()
	TaskDispatcher.cancelTask(self._tickCntent, self)
end

function ActivitySignInTalk:onDestroyView()
	TaskDispatcher.cancelTask(self._tickCntent, self)
	TaskDispatcher.cancelTask(self._onFinishTalk, self)
end

return ActivitySignInTalk
