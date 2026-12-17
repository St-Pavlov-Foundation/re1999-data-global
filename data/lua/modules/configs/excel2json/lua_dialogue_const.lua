-- chunkname: @modules/configs/excel2json/lua_dialogue_const.lua

module("modules.configs.excel2json.lua_dialogue_const", package.seeall)

local lua_dialogue_const = {}
local fields = {
	id = 1,
	strValue = 2
}
local primaryKey = {
	"id"
}
local mlStringKey = {}

function lua_dialogue_const.onLoad(json)
	lua_dialogue_const.configList, lua_dialogue_const.configDict = JsonToLuaParser.parse(json, fields, primaryKey, mlStringKey)
end

return lua_dialogue_const
