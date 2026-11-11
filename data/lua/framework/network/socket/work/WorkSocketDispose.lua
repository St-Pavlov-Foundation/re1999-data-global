-- chunkname: @framework/network/socket/work/WorkSocketDispose.lua

module("framework.network.socket.work.WorkSocketDispose", package.seeall)

local WorkSocketDispose = class("WorkSocketDispose", BaseWork)

function WorkSocketDispose:onStart(context)
	if ConnectAliveMgr.instance:getUseAccelerating() and (SDKMgr.instance:isAccelerating() == false or ConnectAliveMgr.instance:isAcceleratingFailToMuch()) then
		ConnectAliveMgr.instance:setUseAccelerating(false)
	end

	LuaSocketMgr.instance:reInit()
	self:onDone(true)
end

return WorkSocketDispose
