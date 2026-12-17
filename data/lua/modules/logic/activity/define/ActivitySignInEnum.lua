-- chunkname: @modules/logic/activity/define/ActivitySignInEnum.lua

module("modules.logic.activity.define.ActivitySignInEnum", package.seeall)

local ActivitySignInEnum = _M

ActivitySignInEnum.DialogConst = {
	ShowDialogStayTime_DoubleFestival = 2,
	ShowDialogSpeed_DoubleFestival = 1
}
ActivitySignInEnum.DialogId = {
	DoubleFestival = {
		ClaimBouns = 2,
		Click = 3,
		Default = 1
	}
}

return ActivitySignInEnum
