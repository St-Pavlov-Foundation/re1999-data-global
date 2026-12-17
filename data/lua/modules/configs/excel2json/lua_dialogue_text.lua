-- chunkname: @modules/configs/excel2json/lua_dialogue_text.lua

module("modules.configs.excel2json.lua_dialogue_text", package.seeall)

local lua_dialogue_text = {}
local fields = {
	condition = 3,
	weight = 5,
	id = 2,
	actId = 1,
	desc = 4
}
local primaryKey = {
	"actId",
	"id"
}
local mlStringKey = {
	desc = 1
}

function lua_dialogue_text.onLoad(json)
	lua_dialogue_text.configList, lua_dialogue_text.configDict = JsonToLuaParser.parse(json, fields, primaryKey, mlStringKey)
end

return lua_dialogue_text
