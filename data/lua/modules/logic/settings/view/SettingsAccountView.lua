-- chunkname: @modules/logic/settings/view/SettingsAccountView.lua

module("modules.logic.settings.view.SettingsAccountView", package.seeall)

local SettingsAccountView = class("SettingsAccountView", BaseView)

function SettingsAccountView:onInitView()
	self._btnaccount = gohelper.findChildButtonWithAudio(self.viewGO, "Scroll View/Viewport/layout/accountInfo/content/#btn_account")
	self._btnaccountlogout = gohelper.findChildButtonWithAudio(self.viewGO, "Scroll View/Viewport/layout/accountlogout/content/#btn_accountlogout")
	self._btncdkey = gohelper.findChildButtonWithAudio(self.viewGO, "Scroll View/Viewport/layout/cdkey/content/#btn_cdkey")
	self._btnexit = gohelper.findChildButtonWithAudio(self.viewGO, "Scroll View/Viewport/layout/other/content/#btn_exit")
	self._btnPrivacy = gohelper.findChildClick(self.viewGO, "agreement/txtPrivacy")
	self._btnPersonal = gohelper.findChildClick(self.viewGO, "agreement/txtPersonal")
	self._btnThirdParty = gohelper.findChildClick(self.viewGO, "agreement/txtThirdParty")

	if self._editableInitView then
		self:_editableInitView()
	end
end

function SettingsAccountView:addEvents()
	self._btnaccount:AddClickListener(self._btnaccountOnClick, self)
	self._btnaccountlogout:AddClickListener(self._btnaccountlogoutOnClick, self)
	self._btncdkey:AddClickListener(self._btncdkeyOnClick, self)
	self._btnexit:AddClickListener(self._btnexitOnClick, self)
	self._btnPrivacy:AddClickListener(self._btnPrivacyOnClick, self)
	self._btnPersonal:AddClickListener(self._btnPersonalOnClick, self)
	self._btnThirdParty:AddClickListener(self._btnThirdPartyOnClick, self)
	self._btncheck:AddClickListener(self._btncheckOnClick, self)
end

function SettingsAccountView:removeEvents()
	self._btnaccount:RemoveClickListener()
	self._btnaccountlogout:RemoveClickListener()
	self._btncdkey:RemoveClickListener()
	self._btnexit:RemoveClickListener()
	self._btnPrivacy:RemoveClickListener()
	self._btnPersonal:RemoveClickListener()
	self._btnThirdParty:RemoveClickListener()
	self._btncheck:RemoveClickListener()
end

function SettingsAccountView:_btnaccountOnClick()
	if self.isShowUserCenter then
		SDKMgr.instance:showUserCenter()
	end
end

function SettingsAccountView:_btnaccountlogoutOnClick()
	SDKMgr.instance:unregisterSdk()
end

function SettingsAccountView:_btncdkeyOnClick()
	ViewMgr.instance:openView(ViewName.SettingsCdkeyView)
end

function SettingsAccountView:_btnexitOnClick()
	SDKController.instance:openSDKExitView()
end

function SettingsAccountView:_btncheckOnClick()
	ViewMgr.instance:openView(ViewName.SettingsCurrencyView)
end

function SettingsAccountView:_editableInitView()
	self.goAccountContainer = gohelper.findChild(self.viewGO, "Scroll View/Viewport/layout/accountInfo")
	self.goCdkContainer = gohelper.findChild(self.viewGO, "Scroll View/Viewport/layout/cdkey")
	self.goAccountLogoutContainer = gohelper.findChild(self.viewGO, "Scroll View/Viewport/layout/accountlogout")

	gohelper.setActive(self.goAccountLogoutContainer, false)

	if VersionValidator.instance:isInReviewing() and SLFramework.FrameworkSettings.IsIOSPlayer() then
		gohelper.setActive(self.goCdkContainer, false)
	end

	if not HotUpdateVoiceMgr.IsGuoFu then
		gohelper.setActive(self._btnPrivacy.gameObject, false)
		gohelper.setActive(self._btnPersonal.gameObject, false)
		gohelper.setActive(self._btnThirdParty.gameObject, false)
	end

	self._currencyInfoGo = gohelper.findChild(self.viewGO, "Scroll View/Viewport/layout/currencyInfo")
	self._btncheck = gohelper.findChildButtonWithAudio(self._currencyInfoGo, "#btn_check")

	gohelper.setActive(self._currencyInfoGo, GameBranchMgr.instance:isVer(4, 3) and SettingsModel.instance:isJpRegion())
	self:addEventCb(SettingsController.instance, SettingsEvent.OnChangeLangTxt, self._OnChangeLangTxt, self)
end

function SettingsAccountView:onUpdateParam()
	return
end

function SettingsAccountView:onOpen()
	self.isShowUserCenter = SDKMgr.instance:isShowUserCenter()

	gohelper.setActive(self.goAccountContainer, self.isShowUserCenter)
	logNormal("get sdk showCenter : " .. tostring(self.isShowUserCenter))
end

function SettingsAccountView:_btnPrivacyOnClick()
	GameUtil.openURL("https://m.sl916.com/protocol.html")
end

function SettingsAccountView:_btnPersonalOnClick()
	GameUtil.openURL("https://m.sl916.com/collected.html")
end

function SettingsAccountView:_btnThirdPartyOnClick()
	GameUtil.openURL("https://m.sl916.com/personal.html")
end

function SettingsAccountView:_OnChangeLangTxt()
	if LangSettings.instance:isEn() then
		recthelper.setAnchor(self._btnPrivacy.transform, -395, -375)
		recthelper.setAnchor(self._btnPersonal.transform, 112, -375)
		recthelper.setAnchor(self._btnThirdParty.transform, -225, -445)
	else
		recthelper.setAnchor(self._btnPrivacy.transform, -457, -445)
		recthelper.setAnchor(self._btnPersonal.transform, -122, -445)
		recthelper.setAnchor(self._btnThirdParty.transform, -312.67, -445)
	end
end

function SettingsAccountView:onClose()
	return
end

function SettingsAccountView:onDestroyView()
	return
end

return SettingsAccountView
