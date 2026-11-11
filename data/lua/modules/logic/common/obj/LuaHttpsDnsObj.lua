-- chunkname: @modules/logic/common/obj/LuaHttpsDnsObj.lua

local ti = table.insert
local tc = table.concat
local tonumber = tonumber
local sf = string.format
local string_rep = string.rep

module("modules.logic.common.obj.LuaHttpsDnsObj", package.seeall)

local kTimeoutSec = 5
local kTimeoutMs = kTimeoutSec * 1000
local kHTTPDNS_Token = 954446855
local kHTTPDNS_Api = "https://119.29.29.99/d?"
local kTTL = 1
local kMaxRetrySendGetReqCnt = 1
local CSSLWebRequest = SLFramework.SLWebRequest
local LuaHttpsDnsObj = class("LuaHttpsDnsObj", UserDataDispose)

function LuaHttpsDnsObj:ctor(optDNS)
	self:__onInit()
	self:clear()

	if optDNS then
		self:resetGET(optDNS)
	end
end

function LuaHttpsDnsObj:clear()
	self._dns = nil

	self:setCompletedCb(nil, nil)
	self:_release()
end

function LuaHttpsDnsObj:onDestroy()
	self:onDestroyView()
end

function LuaHttpsDnsObj:onDestroyView()
	self:clear()
	self:__onDispose()
end

function LuaHttpsDnsObj:setCompletedCb(cb, cbObj)
	self._onCompletedCb = cb
	self._onCompletedCbObj = cbObj
end

function LuaHttpsDnsObj:setTimeoutMs(newTimeoutMs)
	self._timeoutMs = newTimeoutMs
end

function LuaHttpsDnsObj:timeoutMs()
	return self._timeoutMs or kTimeoutMs
end

function LuaHttpsDnsObj:timeoutSec()
	return self:timeoutMs() / 1000
end

function LuaHttpsDnsObj:setUseTTL(bUseTTL)
	self._ttl = bUseTTL and 1 or 0
end

function LuaHttpsDnsObj:ttl()
	return self._ttl or kTTL
end

function LuaHttpsDnsObj:setToken(newToken)
	self._token = newToken
end

function LuaHttpsDnsObj:token()
	return self._token or kHTTPDNS_Token
end

function LuaHttpsDnsObj:setDNS(newDNS)
	self._dns = newDNS
end

function LuaHttpsDnsObj:dns()
	return self._dns
end

function LuaHttpsDnsObj:_release()
	TaskDispatcher.cancelTask(self._onHTTPDNSTimeout, self)
	self:_disposeReq()
end

function LuaHttpsDnsObj:_disposeReq()
	if self._reqId then
		CSSLWebRequest.Instance:Stop(self._reqId)

		self._reqId = nil
	end
end

function LuaHttpsDnsObj:_reqUrl()
	local strBuf = {}

	ti(strBuf, kHTTPDNS_Api .. sf("dn=%s", self:dns()))
	ti(strBuf, sf("token=%s", self:token()))
	ti(strBuf, sf("ttl=%s", self:ttl()))
	ti(strBuf, sf("timeout=%s", self:timeoutMs()))

	local reqUrl = tc(strBuf, "&")

	return reqUrl
end

function LuaHttpsDnsObj:_reqUrlForDebug()
	local strBuf = {}

	ti(strBuf, kHTTPDNS_Api .. sf("dn=%s", self:dns()))
	ti(strBuf, sf("ttl=%s", self:ttl()))
	ti(strBuf, sf("timeout=%s", self:timeoutMs()))

	local reqUrl = tc(strBuf, "&")

	return reqUrl
end

function LuaHttpsDnsObj:resetGET(optDns)
	self._retrySendReqCnt = 0
	self._isValid = false

	self:_release()

	local dns = optDns or self:dns()

	if string.nilorempty(dns) then
		logError("[LuaHttpsDnsObj] Invalid Input: An empty Dns parameter")
		self:_execCb(self._onCompletedCb, self._onCompletedCbObj)

		return
	end

	self:setDNS(dns)
	self:_retrySendReq(true)
end

function LuaHttpsDnsObj:_retrySendReq(bNoAddRetryCnt)
	self:_release()

	if not bNoAddRetryCnt then
		self._retrySendReqCnt = (self._retrySendReqCnt or 0) + 1
	end

	local reqUrl = self:_reqUrl()

	logNormal("[LuaHttpsDnsObj] reqUrl: " .. tostring(reqUrl))

	self._reqId = CSSLWebRequest.Instance:Get(reqUrl, self._onWebReqCb, self)

	self:_checkHTTPDNSTimeout()
end

function LuaHttpsDnsObj:_onWebReqCb(isSuccess, resultStr)
	TaskDispatcher.cancelTask(self._onHTTPDNSTimeout, self)

	if isDebugBuild then
		local tbl = {
			[1] = "[LuaHttpsDnsObj:_onWebReqCb] =========== begin",
			[4] = "[LuaHttpsDnsObj:_onWebReqCb] =========== end",
			[2] = "isSuccess: " .. tostring(isSuccess),
			[3] = "resultStr:\n" .. tostring(resultStr)
		}

		logWarn(tc(tbl, "\n"))
	end

	logNormal("[LuaHttpsDnsObj] GET Succ: " .. tostring(isSuccess) .. " resultStr:\n" .. tostring(resultStr))

	self._reqId = nil
	self._ipList = nil
	self._ttlExpireTs = nil
	self._isValid = false

	if isSuccess and not string.nilorempty(resultStr) then
		resultStr = string.trim(resultStr)

		self:_onSuccGetReqData(resultStr)
	else
		local errmsg

		errmsg = isSuccess and "GET Succ but empty resultStr" or "GET Failed and resultStr: " .. tostring(resultStr)

		self:_onFailGetReqData(errmsg)
	end
end

local function _parseIpAndTtl(resp)
	if string.nilorempty(resp) or resp == "0" then
		return {}, nil
	end

	local ipPart, ttl = resp
	local comma = resp:find(",", 1, true)

	if comma then
		ipPart = resp:sub(1, comma - 1)

		local ttlStr = resp:sub(comma + 1)

		ttl = tonumber(ttlStr:match("^%s*(%d+)"))
	end

	local ipList = {}

	for ip in ipPart:gmatch("[^;]+") do
		ipList[#ipList + 1] = ip
	end

	return ipList, ttl
end

function LuaHttpsDnsObj:_onSuccGetReqData(resultStr)
	local ipList, ttlMaxSec = _parseIpAndTtl(resultStr)

	if not next(ipList) then
		local errmsg = "Invalid parsing resultStr: " .. tostring(resultStr)

		self:_onFailGetReqData(errmsg)

		return
	end

	local strBufIPList = {}

	for i, ipStr in ipairs(ipList) do
		ti(strBufIPList, sf("\t%s: %s", i, ipStr))
	end

	local ipListStr = tc(strBufIPList, "\n")

	if isDebugBuild then
		local tbl = {
			"[LuaHttpsDnsObj:_onSuccGetReqData] =========== begin",
			"Parserd IP List:",
			ipListStr,
			"[LuaHttpsDnsObj:_onSuccGetReqData] =========== end"
		}

		logWarn(tc(tbl, "\n"))
	end

	logNormal("[LuaHttpsDnsObj] Parserd ipList:\n" .. tostring(ipListStr) .. "\nttlMaxSec:" .. tostring(ttlMaxSec))

	self._ipList = ipList
	self._ttlExpireTs = os.time() + ttlMaxSec
	self._isValid = true

	self:_execCb(self._onCompletedCb, self._onCompletedCbObj)
end

function LuaHttpsDnsObj:_onFailGetReqData(optMsg)
	self._isValid = false

	if self._retrySendReqCnt < kMaxRetrySendGetReqCnt then
		self:_retrySendReq(false)
	else
		local reqUrlForDebug = self:_reqUrlForDebug()

		logError("[LuaHttpsDnsObj] Reach Max Retry Count!! reqUrlForDebug: " .. tostring(reqUrlForDebug) .. "\n" .. tostring(optMsg or ""))
		self:_execCb(self._onCompletedCb, self._onCompletedCbObj)
	end
end

function LuaHttpsDnsObj:_checkHTTPDNSTimeout()
	TaskDispatcher.cancelTask(self._onHTTPDNSTimeout, self)
	TaskDispatcher.runDelay(self._onHTTPDNSTimeout, self, self:timeoutSec())
end

function LuaHttpsDnsObj:_onHTTPDNSTimeout()
	self:_onTimeout()
end

function LuaHttpsDnsObj:_onTimeout()
	self._isValid = false

	self:_release()
	self:_onFailGetReqData("Timeout Access HTTPSDNS")
end

function LuaHttpsDnsObj:_execCb(cb, cbObj)
	if not cb then
		return
	end

	if cbObj then
		callWithCatch(cb, cbObj, self)
	else
		callWithCatch(cb, self)
	end
end

function LuaHttpsDnsObj:isValid()
	return self._isValid
end

function LuaHttpsDnsObj:ipList()
	return self._ipList or {}
end

function LuaHttpsDnsObj:bExpired()
	if not self._ttlExpireTs then
		return true
	end

	return self._ttlExpireTs <= os.time()
end

function LuaHttpsDnsObj:_dump(refStrBuf, depth)
	depth = depth or 0

	local tab = string_rep("\t", depth)

	if isDebugBuild then
		ti(refStrBuf, tab .. sf("self._reqUrl=%s", tostring(self:_reqUrl())))
	else
		ti(refStrBuf, tab .. sf("self._reqUrlForDebug=%s", tostring(self:_reqUrlForDebug())))
	end

	ti(refStrBuf, tab .. sf("self._isValid=%s", tostring(self._isValid)))
	ti(refStrBuf, tab .. "IP List:")
	self:_dump_ipList(refStrBuf, depth + 1)

	if self:isValid() then
		ti(refStrBuf, tab .. sf("self._ttlExpireTs=%s", tostring(self._ttlExpireTs)))

		if self:bExpired() then
			ti(refStrBuf, tab .. "already expired")
		else
			local remainTTLSec = os.time() - self._ttlExpireTs

			ti(refStrBuf, tab .. sf("remainTTLSec=%s", tostring(remainTTLSec)))
		end
	end
end

function LuaHttpsDnsObj:_dump_ipList(refStrBuf, depth)
	depth = depth or 0

	local tab = string_rep("\t", depth)

	for i, ipStr in ipairs(self._ipList or {}) do
		ti(refStrBuf, sf("%s: %s", i, ipStr))
	end
end

return LuaHttpsDnsObj
