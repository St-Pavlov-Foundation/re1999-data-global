-- chunkname: @modules/logic/gm/lang/GMLangController.lua

module("modules.logic.gm.lang.GMLangController", package.seeall)

local GMLangController = class("GMLangController", BaseController)

GameUtil.getEventId()

local _getSubPlaceholderLuaLang = GameUtil.getSubPlaceholderLuaLang

function GMLangController.getSubPlaceholderLuaLang(text, fillParams)
	local langDic = GMLangController.instance:cur2AllLang(text)

	if fillParams and #fillParams > 0 then
		text = _getSubPlaceholderLuaLang(text, fillParams)

		if not GMLangController.instance:checkHasCache(text) then
			GMLangController.instance._inUseDic[text] = {}

			for shortcut, str in pairs(langDic or {}) do
				GMLangController.instance._inUseDic[text][shortcut] = _getSubPlaceholderLuaLang(str, fillParams)
			end

			GMLangController.instance:dispatchInUseUpdate(text)
		end
	end

	return text
end

function GMLangController.lang(id)
	local cur = LangSettings.instance:_lang(id)

	GMLangController.instance:updateInUseId(cur, id)

	return cur
end

function GMLangController.luaLang(key)
	local cur = LangSettings.instance:_luaLang(key)

	GMLangController.instance:updateInUse(cur, key)

	return cur
end

function GMLangController.formatLuaLang(...)
	local cur = LangSettings.instance:_formatLuaLang(...)

	GMLangController.instance:updateFormatInUse(cur, ...)

	return cur
end

function GMLangController:updateInUseId(cur, id)
	if self:checkHasCache(cur) then
		return
	end

	self._inUseDic[cur] = {}

	for shortcuts, v in pairs(self._langDic) do
		local str = self:getLangTxt(shortcuts, id)

		self._inUseDic[cur][shortcuts] = str
	end

	GMLangController.instance:dispatchInUseUpdate(cur)
end

function GMLangController:updateInUse(cur, key)
	if self:checkHasCache(cur) then
		return
	end

	self._inUseDic[cur] = {}

	for shortcuts, v in pairs(self._langDic) do
		local str = self:getLangTxtFromeKey(shortcuts, key)

		self._inUseDic[cur][shortcuts] = str
	end

	GMLangController.instance:dispatchInUseUpdate(cur)
end

function GMLangController:updateFormatInUse(cur, ...)
	if self:checkHasCache(cur) then
		return
	end

	self._inUseDic[cur] = {}

	for shortcuts, v in pairs(self._langDic) do
		local str = self:_formatLuaLang(shortcuts, ...)

		self._inUseDic[cur][shortcuts] = str
	end

	GMLangController.instance:dispatchInUseUpdate(cur)
end

function GMLangController:checkHasCache(cur)
	return self._inUseDic[cur] ~= nil
end

function GMLangController:cur2AllLang(cur)
	return self._inUseDic[cur] or {}
end

if GameResMgr.IsFromEditorDir then
	require("tolua.reflection")
	tolua.loadassembly("Assembly-CSharp-Editor")
	tolua.loadassembly("System.Core")

	local Type_String = tolua.findtype("System.String")
	local t = tolua.findtype("ZProjEditor.LangTextSearchWindows")

	GMLangController.AddMsg = tolua.getmethod(t, "AddMsg", Type_String)
end

function GMLangController:dispatchInUseUpdate(cur)
	if GameResMgr.IsFromEditorDir then
		GMLangController.AddMsg:Call(cur)
	end

	GMLangTxtModel.instance:addLangTxt(cur)
end

function GMLangController:print()
	for i, v in pairs(self._inUseDic) do
		logNormal(i, "===================================")

		for shortcuts, n in pairs(v) do
			logNormal(shortcuts, ":", n)
		end
	end
end

function GMLangController:getInUseDic()
	return self._inUseDic
end

function GMLangController:clearInUse()
	tabletool.clear(self._inUseDic)
	GMLangTxtModel.instance:clearAll()
end

function GMLangController:hasInit()
	return self._hasInit
end

function GMLangController:init()
	if self._hasInit then
		return self._hasInit
	end

	local t = LangSettings.zh

	self._hasInit = true

	setGlobal("lang", GMLangController.lang)
	setGlobal("luaLang", GMLangController.luaLang)
	setGlobal("formatLuaLang", GMLangController.formatLuaLang)

	GameUtil.getSubPlaceholderLuaLang = GMLangController.getSubPlaceholderLuaLang
	self._langDic = {}
	self._inUseDic = {}

	local curLang = GameConfig:GetCurLangShortcut()
	local _supportedLangShortcuts = GameConfig:GetSupportedLangShortcuts()

	self._supportedLangCount = _supportedLangShortcuts.Length

	for i = 0, self._supportedLangCount - 1 do
		local shortcut = _supportedLangShortcuts[i]

		if GameResMgr.IsFromEditorDir then
			local configPath = "configs/language/json_language_" .. shortcut .. ".json"

			loadNonAbAsset(configPath, SLFramework.AssetType.TEXT, self._onConfigAbCallback, self)
		else
			local abPath = "configs/language/json_language_" .. shortcut .. ".json.dat"

			loadNonAbAsset(abPath, SLFramework.AssetType.DATA, self._onConfigAbCallback, self)
		end
	end

	return self._hasInit
end

function GMLangController:changeLang(langeKey)
	LangSettings.instance:SetCurLangType(langeKey, self._onChangeLangTxtType2, self)
	GameGlobalMgr.instance:getLangFont():changeFontAsset()
	GameGlobalMgr.instance:getLangFont():ControlDoubleEn()

	local newDic = {}

	for i, v in pairs(self._inUseDic) do
		local newKey = v[langeKey]

		newDic[newKey] = v
	end

	self._inUseDic = newDic
end

function GMLangController:_onChangeLangTxtType2()
	local curLang = GameConfig:GetCurLangShortcut()
	local lanIndex = GameLanguageMgr.instance:getStoryIndexByShortCut(curLang)

	GameLanguageMgr.instance:setLanguageTypeByStoryIndex(lanIndex)
	PlayerPrefsHelper.setNumber("StoryTxtLanType", lanIndex - 1)
end

function GMLangController:_onConfigAbCallback(assetItem)
	local jsonString = ""

	if GameResMgr.IsFromEditorDir then
		jsonString = assetItem.TextAsset
	else
		jsonString = assetItem:GetNonAbTextAsset(true)
	end

	local json = cjson.decode(jsonString)
	local configName = json[1]
	local configText = json[2]
	local lua_language = {}
	local fields = {
		content = 2,
		key = 1
	}
	local primaryKey = {
		"key"
	}
	local mlStringKey = {}
	local shortcuts = configName.gsub(configName, "language_", "")

	if GameResMgr.IsFromEditorDir then
		configText = LangConfig.instance:onReplaceOV(configName, configText)
	end

	lua_language.configList, lua_language.configDict = JsonToLuaParser.parse(configText, fields, primaryKey, mlStringKey)
	self._langDic[shortcuts] = lua_language
end

function GMLangController:getLangTxtFromeKey(shortcut, key)
	local langIdCfg = lua_language_coder.configDict[key]

	langIdCfg = langIdCfg or lua_language_prefab.configDict[key]

	if not langIdCfg then
		logError("语言表key[language_coder.xlsx/language_prefab.xlsx]中找不到key = " .. key .. " 请检查！")

		return key
	end

	local lang = rawget(langIdCfg, 2)
	local ret = self:getLangTxt(shortcut, lang)

	if LuaUtil.isEmptyStr(ret) then
		return langIdCfg.lang
	end

	return ret
end

function GMLangController:getLangTxt(shortcut, id)
	local langConfig = self._langDic[shortcut]
	local cfg = langConfig.configDict[id]
	local content = cfg and cfg.content

	if not string.nilorempty(content) then
		return content
	end

	local state = string.find(id, "language_")

	if state then
		id = string.getLastNum(id)

		if id then
			return tostring(id)
		end
	end

	return ""
end

function GMLangController:_formatLuaLang(shortcut, ...)
	local args = ...

	if args == nil then
		logError("LangSettings._formatLuaLang args can not be nil!")

		return LangSettings.empty
	end

	args = {
		...
	}

	local key = args[1]

	if key == nil then
		logError("LangSettings._formatLuaLang key can not be nil!")

		return LangSettings.empty
	end

	local langTxtValue = self:getLangTxtFromeKey(shortcut, key)

	if langTxtValue == nil then
		logError(string.format("LangSettings._formatLuaLang langTxtValue not found: shortcut=%s, key=%s", shortcut, key))

		return LangSettings.empty
	end

	local success, result = xpcall(function()
		return string.format(langTxtValue, unpack(args, 2))
	end, function(errMsg)
		local tbl = {
			[1] = "[GMLangController:_formatLuaLang] =========== begin",
			[6] = "[GMLangController:_formatLuaLang] =========== end",
			[2] = "shortcut: " .. shortcut,
			[3] = "key: " .. key,
			[4] = "langTxtValue: " .. langTxtValue,
			[5] = "errMsg: " .. tostring(errMsg)
		}

		logError(table.concat(tbl, "\n"))

		return LangSettings.empty
	end)

	return success and result or LangSettings.empty
end

GMLangController.instance = GMLangController.New()

return GMLangController
