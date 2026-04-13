## Holds global const definitions for the Api implementation.
class_name ApiConst
extends Object

const NO_SORTING := "- none -"

#region Api Config (Project Settings)
# Default Configuration Data
const CONFIG_DEFAULT_SERVERS := {
	"PROD":  { "root_url": "https://www.coldrock.games", "channel": "PROD" },
	"BETA":  { "root_url": "https://www.coldrock.games", "channel": "BETA" },
	"LOCAL": { "root_url": "http://localhost"          , "channel": "DEV" },
	"MIKE":  { "root_url": "http://192.168.0.99"       , "channel": "DEV" }
}

const CONFIG_DEFAULT_DEV_HOSTS := {
	"KELLERKIND": "MIKE",
	"RAPTOR"    : "MIKE"
}
#endregion

#region Lobby
const API_META_LOBBY_NAME       := "_api_lobby"
const API_META_LOBBY_CLONE_NAME := "_api_lobby_clone"
const API_META_FIELD_NAME       := "_api_game_field_name"
const API_META_COLUMN_NAME      := "_api_lobby_column_name"

const DEFAULT_LOBBY_HEADER_PANEL      := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyHeaderPanel.tscn")
const DEFAULT_LOBBY_HEADER_BUTTON     := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyHeaderButton.tscn")

const DEFAULT_LOBBY_ITEM_PANEL        := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyItemPanel.tscn")
const DEFAULT_LOBBY_ITEM_LABEL        := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyItemLabel.tscn")
const DEFAULT_LOBBY_ITEM_BUTTON       := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyItemButton.tscn")
const DEFAULT_LOBBY_ITEM_STATE        := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyItemStateLabel.tscn")
const DEFAULT_LOBBY_ITEM_DATE         := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyItemDateLabel.tscn")
const DEFAULT_LOBBY_ITEM_RESULT       := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyItemResultLabel.tscn")

const DEFAULT_LOBBY_ITEM_CONTROLS := {
	"name":    DEFAULT_LOBBY_ITEM_LABEL,
	"players": DEFAULT_LOBBY_ITEM_LABEL,
	"creator": DEFAULT_LOBBY_ITEM_LABEL,
	"join":    DEFAULT_LOBBY_ITEM_BUTTON,
	"result":  DEFAULT_LOBBY_ITEM_RESULT,
	"opens":   DEFAULT_LOBBY_ITEM_DATE,
	"closes":  DEFAULT_LOBBY_ITEM_DATE,
	"info":    DEFAULT_LOBBY_ITEM_BUTTON,
	"state":   DEFAULT_LOBBY_ITEM_STATE,
}
#endregion

#region LobbyToolbar
const API_META_TOOLBAR_NAME := "_api_toolbar"

const DEFAULT_TOOLBAR_NEWGAME_ITEM  := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyToolbarNewGameItem.tscn")
const DEFAULT_TOOLBAR_NAME_ITEM     := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyToolbarNameItem.tscn")
const DEFAULT_TOOLBAR_CREATOR_ITEM  := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyToolbarCreatorItem.tscn")
const DEFAULT_TOOLBAR_PAGE_ITEM     := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyToolbarPageItem.tscn")
const DEFAULT_TOOLBAR_REFRESH_ITEM  := preload("res://addons/coldrock-api3/nodes/sub-scenes/LobbyToolbarRefreshItem.tscn")

const DEFAULT_TOOLBAR_ITEM_CONTROLS := {
	"newgame": DEFAULT_TOOLBAR_NEWGAME_ITEM,
	"name":    DEFAULT_TOOLBAR_NAME_ITEM,
	"creator": DEFAULT_TOOLBAR_CREATOR_ITEM,
	"page":    DEFAULT_TOOLBAR_PAGE_ITEM,
	"refresh": DEFAULT_TOOLBAR_REFRESH_ITEM,
}
#endregion
