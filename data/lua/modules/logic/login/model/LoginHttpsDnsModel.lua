-- chunkname: @modules/logic/login/model/LoginHttpsDnsModel.lua

local ti = table.insert
local tc = table.concat
local tonumber = tonumber
local sf = string.format
local string_rep = string.rep

module("modules.logic.login.model.LoginHttpsDnsModel", package.seeall)

local LoginHttpsDnsModel = class("LoginHttpsDnsModel", BaseModel)
local kMaxRetry = 0

function LoginHttpsDnsModel:onInit()
	self._gameSvrDNList = {}

	self:reInit()
end

function LoginHttpsDnsModel:reInit()
	self:clear()
end

function LoginHttpsDnsModel:cleanGameSvrDNList()
	self._gameSvrDNList = {}
end

function LoginHttpsDnsModel:clear()
	if self:bRunning() then
		GameUtil.onDestroyViewMember(self, "_httpsDNSObj")
	end

	if self._httpsDNSObj then
		self._httpsDNSObj:clear()
	else
		self._httpsDNSObj = LuaHttpsDnsObj.New()
	end

	self._httpsDNSObj:setCompletedCb(self._onCompleted, self)

	self._curSvrDNSIndex = 0
	self._gpRetryCnt = 0
	self._ipList = {}
	self._ipListIndex = 0
end

function LoginHttpsDnsModel:setCompletedCb(cb, cbObj)
	self._onCompletedCb = cb
	self._onCompletedCbObj = cbObj
end

function LoginHttpsDnsModel:setMaxRetryCb(cb, cbObj)
	self._onMaxRetryCb = cb
	self._onMaxRetryCbObj = cbObj
end

local function _isIPv4(s)
	if string.nilorempty(s) then
		return false
	end

	if s:find("%a") then
		return false
	end

	local a, b, c, d = s:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")

	if not a then
		return false
	end

	for _, n in ipairs({
		a,
		b,
		c,
		d
	}) do
		local v = tonumber(n)

		if not v or v > 255 then
			return false
		end
	end

	return true
end

local function _isIPv6(s)
	if string.nilorempty(s) then
		return false
	end

	if s:find("%a") then
		return false
	end

	if not s:find(":", 1, true) then
		return false
	end

	if s:find("[^%x:%.]") then
		return false
	end

	if select(2, s:gsub("::", "")) > 1 then
		return false
	end

	return true
end

local function _isRawIP(s)
	return _isIPv4(s) or _isIPv6(s)
end

function LoginHttpsDnsModel:appendSrvDNS(dns, port)
	if not dns or _isRawIP(dns) then
		logWarn("[LoginHttpsDnsModel] ignore raw ip: " .. tostring(dns) .. " port:" .. tostring(port))

		return
	end

	logNormal("[LoginHttpsDnsModel] append svr dns: " .. tostring(dns) .. " port:" .. tostring(port))
	ti(self._gameSvrDNList, {
		dns = dns,
		port = port
	})
end

function LoginHttpsDnsModel:getDNSByIndex(index)
	local dnsInfo = self._gameSvrDNList[index]

	return dnsInfo and dnsInfo.dns or nil
end

function LoginHttpsDnsModel:getSrvDNSCount()
	if not self._gameSvrDNList then
		return 0
	end

	return #self._gameSvrDNList
end

function LoginHttpsDnsModel:run(bReset)
	if bReset then
		self:clear()
	end

	self:runNext()
end

function LoginHttpsDnsModel:reRunCur()
	local index = self._curSvrDNSIndex

	if index == 0 then
		self:runNext()
	else
		self._httpsDNSObj:resetGET(self:getDNSByIndex(index))
	end
end

function LoginHttpsDnsModel:bValid()
	if not GameChannelConfig.isGpGlobal() and not GameChannelConfig.isGpJapan() then
		return false
	end

	return self:getSrvDNSCount() > 0
end

function LoginHttpsDnsModel:bRunning()
	return self:bValid() and self._curSvrDNSIndex > 0
end

function LoginHttpsDnsModel:runNext()
	if not self:bValid() then
		logWarn("[LoginHttpsDnsModel] no valid dns")
		self:_execOnMaxRetryCb()

		return
	end

	local index = self._curSvrDNSIndex + 1

	if index > self:getSrvDNSCount() then
		index = 1
		self._gpRetryCnt = self._gpRetryCnt + 1
	end

	if self:isNowMaxRetried() then
		self:_execOnMaxRetryCb()

		return
	end

	self._curSvrDNSIndex = index

	local dns = self:getDNSByIndex(index)

	self._httpsDNSObj:resetGET(dns)
end

function LoginHttpsDnsModel:_onCompleted(item)
	if not item:isValid() then
		self:runNext()

		return
	end

	local newIpList = item:ipList()

	for _, ipStr in ipairs(newIpList or {}) do
		ti(self._ipList, ipStr)
	end

	self:_execCb(self._onCompletedCb, self._onCompletedCbObj)
end

function LoginHttpsDnsModel:curDnsPort()
	local index = self._curSvrDNSIndex
	local dnsInfo = self._gameSvrDNList[index]

	if dnsInfo then
		return dnsInfo.dns, dnsInfo.port
	end
end

function LoginHttpsDnsModel:bCurExpired()
	return self._httpsDNSObj:bExpired()
end

function LoginHttpsDnsModel:bCurValid()
	return self._httpsDNSObj:isValid()
end

function LoginHttpsDnsModel:curDns()
	return self._httpsDNSObj:dns()
end

function LoginHttpsDnsModel:curTtl()
	return self._httpsDNSObj:ttl()
end

function LoginHttpsDnsModel:_dump__httpsDNSObj(...)
	return self._httpsDNSObj:_dump(...)
end

function LoginHttpsDnsModel:isNowMaxRetried()
	return self._gpRetryCnt > kMaxRetry
end

function LoginHttpsDnsModel:getNextIP()
	if self._ipListIndex > #self._ipList then
		return nil
	end

	local idx = self._ipListIndex + 1
	local ipStr = self._ipList[idx]

	self._ipListIndex = idx

	return ipStr
end

function LoginHttpsDnsModel:_execOnMaxRetryCb()
	self:_execCb(self._onMaxRetryCb, self._onMaxRetryCbObj)
end

function LoginHttpsDnsModel:_execCb(cb, cbObj)
	if not cb then
		return
	end

	if cbObj then
		callWithCatch(cb, cbObj, self)
	else
		callWithCatch(cb, self)
	end
end

function LoginHttpsDnsModel:_dump_ipList(refStrBuf, depth)
	depth = depth or 0

	local tab = string_rep("\t", depth)

	for i, ipStr in ipairs(self._ipList or {}) do
		ti(refStrBuf, sf("%s: %s", i, ipStr))
	end
end

function LoginHttpsDnsModel:_dump(refStrBuf, depth)
	depth = depth or 0

	local tab = string_rep("\t", depth)

	ti(refStrBuf, tab .. sf("LoginModel.instance.userName=%s", tostring(LoginModel.instance.userName)))
	ti(refStrBuf, tab .. sf("self._gpRetryCnt=%s", tostring(self._gpRetryCnt)))
	ti(refStrBuf, tab .. sf("self._ipListIndex=%s", tostring(self._ipListIndex)))
	ti(refStrBuf, tab .. "Visited IP List:")
	self:_dump_ipList(refStrBuf, depth + 1)
end

LoginHttpsDnsModel.instance = LoginHttpsDnsModel.New()

return LoginHttpsDnsModel
