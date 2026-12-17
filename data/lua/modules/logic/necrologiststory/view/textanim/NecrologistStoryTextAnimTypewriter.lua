-- chunkname: @modules/logic/necrologiststory/view/textanim/NecrologistStoryTextAnimTypewriter.lua

module("modules.logic.necrologiststory.view.textanim.NecrologistStoryTextAnimTypewriter", package.seeall)

local NecrologistStoryTextAnimTypewriter = class("NecrologistStoryTextAnimTypewriter", NecrologistStoryTextAnimBase)

function NecrologistStoryTextAnimTypewriter:_onSetMarksTop()
	if self._txtmarktop and not gohelper.isNil(self._txtmarktopGo) then
		self._txtConMark:SetMarksTop(self.markTopList)
	end
end

function NecrologistStoryTextAnimTypewriter:_setMarksTop(isClear)
	FrameTimerController.instance:unregister(self._fTimer)

	if isClear or #self.markTopList == 0 then
		gohelper.setActive(self._txtmarktopGo, false)
	else
		self._fTimer = FrameTimerController.instance:register(function()
			self:_onSetMarksTop()
		end, nil, 2)

		self._fTimer:Start()
	end
end

function NecrologistStoryTextAnimTypewriter:_onPlay()
	self.textComponent.text = self.metaText
	self.textComponent.maxVisibleCharacters = 0
	self.charIndex = 0
	self.charCount = -1

	local tickInterval = self:getTickInterval()

	TaskDispatcher.runRepeat(self._tick, self, tickInterval)
end

function NecrologistStoryTextAnimTypewriter:isDone()
	if self.charCount == -1 then
		return false
	end

	return NecrologistStoryTextAnimTypewriter.super.isDone(self)
end

function NecrologistStoryTextAnimTypewriter:stop()
	self:_setMarksTop(true)
	TaskDispatcher.cancelTask(self._tick, self)
end

function NecrologistStoryTextAnimTypewriter:_tick()
	if self.charCount == -1 then
		self.charCount = self.textComponent.textInfo.characterCount
	end

	if self:isDone() then
		self:onTextFinish()

		return
	end

	self.textComponent.maxVisibleCharacters = self.charIndex
	self.charIndex = self.charIndex + 1
end

function NecrologistStoryTextAnimTypewriter:onTextFinish()
	self:stop()

	if not self.charCount then
		self.charCount = 0
	end

	self.charIndex = self.charCount + 1
	self.textComponent.maxVisibleCharacters = 199999999

	self:setText(self.metaText)
	self:_setMarksTop()
	self:doFinishCallback()
end

return NecrologistStoryTextAnimTypewriter
