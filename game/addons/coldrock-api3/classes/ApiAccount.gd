## Holds the account data of an api account
## if you connect to a game that requires an account.[br]
## [color=orange][b]ATTENTION![/b] This information must be presented to the player at any point
## to make a screenshot![/color][br][br]
## For any requests and questions about a game, coldrock needs
## this information to identify the account in the database.[br][br]
## To retrieve this [ApiAccount] data, invoke [member Api3.account].[br][br]
## The Api supports transfer/clone of account data through the functions[br]
## [member Api3.account.transfer_begin] and[br]
## [member Api3.account.transfer_commit][br]
## [color=yellow]Example implementation (it's just 2 function calls!):[/color]
## [codeblock]
## # Step 1: Start the transfer with the Api.
## # (This is the device where account is currently running).
## var token := Api.account.transfer_start()
## # You receive a transfer token like XFGG-JHDV
## # Present this token to the user, it's needed in step 2.
## # A transfer token is valid for 24 hours.
## OS.alert(token, 'Your transfer token')
## 
##
## # Step 2: Commit the transfer with the Api.
## # (This is the new device that shall receive the account).
## var res := await Api.account.transfer_commit(token)
## # At this point, if res.success==true, the new account is already set
## # And a .logout() of the Api has been performed.
## # Automatic reconnect will happen within ~10 seconds
## # Show the user a success message and inform him that
## # the new account will be active in a few seconds. That's it!
## 
## [/codeblock]
class_name ApiAccount
extends RefCounted

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

## Holds information whether this game requires an Api account.[br]
## If this is false, [member Api.account.transfer_start()] and
## [member Api.account.transfer_commit()] will not work.
var game_has_account := false
## The unique id on the server of this account.
var guid := ""
## The pin for this account.
var pin  := "":
	set(v): pin = format_pin(v)
	get: return format_pin(pin)
## The client token received from the server.
var client_token := ""
## The games' display name (if the game uses accounts).
var displayname := ""
## The accountid in the database (needed for various Api calls).
var accountid := 0
## Offline counted play time if the server is not reachable.
var playminutes := 0
## Contains the short name of the current game (from server db).
var gamename := ""
## Holds a value whether the [AccountInfoWindow] has ever been shown to the user.
var info_window_ever_shown := false
## If this is false, the [AccountInfoWindow] will not show the accept box
## and the "Close" button will be enabled by default.[br]
## [color=orange]When to use:[/color][br] If your game shows a global
## "Accept the ToS" dialog at game start and the user has already accepted.
var tos_required := true

func _init(
	accguid:String, 
	accpin:String, 
	token:String, 
	dispname:String, 
	accid:int,
	apiaccount:bool,
	minutes:int,
	game_name:String
) -> void:
	guid             = accguid
	pin              = accpin
	client_token     = token
	displayname      = dispname
	accountid        = accid
	game_has_account = apiaccount
	playminutes      = minutes
	gamename         = game_name


#region helpers
## Retrieve the data needed to be sent to the Api to transfer
## account data to another device.
func get_transfer_data() -> Dictionary:
	return {
		"ag": guid,
		"pin": pin,
		"ct": client_token,
		"dn": displayname
	}


## Formats a PIN with leading zeros if the integer value of the pin is < 1000.
func format_pin(unformatted_pin) -> String:
	var pin = str(int(unformatted_pin))
	while pin.length() < 4: pin = "0%s"%pin
	pin = pin.substr(0, 4)
	return pin


## [color=orange]awaitable[/color][br]
## Open the account info popup window.[br]
## It can be styled through the "AccountInfoPopup" type variation in the coldrock theme.[br]
func show_account_info_window() -> void:
	if Api.has_node("AccountInfoWindow"):
		return
	var scene := load("res://addons/coldrock-api3/nodes/sub-scenes/AccountInfoWindow.tscn") as PackedScene
	if !scene:
		push_error("Api: AccountInfoWindow.tscn not found!")
		return
	info_window_ever_shown = true
	var dlg := scene.instantiate() as AccountInfoWindow
	dlg.name = "AccountInfoWindow"
	Api.add_child(dlg)
	await dlg.tree_exited

## Extracts the account info data from the text file in the [code]user://[/code] root folder.[br]
## This file is automatically created when you use the [method show_account_info_window] function.[br]
## It returns a dictionary with this structure:
## [codeblock]
## {
##      "token": "ABCD-EFGH",
##      "pin"  : "1234",
##      "guid" : "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
## }
## [/codeblock]
func recover_account_info() -> Dictionary:
	var filename := "user://%s_account_info.txt"%gamename
	var text := await FileAsync.read_text(filename)
	var result: Dictionary = {
		"token": "",
		"pin": "",
		"guid": ""
	}
	for line in text.split("\n"):
		var clean_line := line.strip_edges()
		if clean_line.is_empty():
			continue
		if clean_line.begins_with("ACCOUNT-TOKEN"):
			result.token = clean_line.get_slice(":", 1).strip_edges()
		elif clean_line.begins_with("ACCOUNT-PIN"):
			result.pin = clean_line.get_slice(":", 1).strip_edges()
		elif clean_line.begins_with("ACCOUNT-UUID"):
			result.guid = clean_line.get_slice(":", 1).strip_edges()
	return result
#endregion


#region actions
## [color=orange]awaitable[/color][br]
## Change the pin code of the account.
func set_pin(newpin:String) -> ApiResult:
	var res:ApiResult = await Api.run("account/set_pin", {
		"oldpin": pin,
		"newpin": format_pin(newpin)
	})
	if res.success:
		pin = res.json.pin
		await Api._save_api_config_file()
	else:
		Api.error(res)
	return res


## [color=orange]awaitable[/color][br]
## Change the displayname of the account.
func set_displayname(newdisplayname:String) -> ApiResult:
	var res:ApiResult = await Api.run("account/set_displayname", {
		"pin": pin,
		"displayname": newdisplayname
	})
	if res.success:
		Api.account.displayname = res.json.displayname
		await Api._save_api_config_file()
	else:
		Api.error(res)
	return res


## [color=orange]awaitable[/color][br]
## If the current game requires an Api account, this account
## may also be used on other devices of the same user.
## The transfer/clone the account to another device, for security
## reasons, this is a 2-step-process:[br][br]
## [b]- Step 1[/b] is to call this function [member account.transfer_start()]
## on the device that currently holds the account. It returns a [i]transfer token[/i]
## which is needed in step 2.[br]
## [b]- Step 2[/b] is to call [member account.transfer_commit()] on the second
## device that shall retrieve the account.[br][br]
## The account is then active on both devices.[br]
## For an implementation example, see [ApiAccount].
func transfer_begin() -> String:
	if !game_has_account:
		Api.write_err("Account transfer not supported with this game. It has no Api account.")
		return ""
	var res:ApiResult = await Api.run("account/transfer_start", get_transfer_data())
	if !res.success:
		Api.error(res)
	return (res.json.token if res.success else "")


## [color=orange]awaitable[/color][br]
## This function is step 2 (retrieving) of an account transfer/clone.
## For an implementation example, see [ApiAccount].[br][br]
## This function requires an extra [param pin] parameter for security reasons.
## While you could (in theory) simply send the real account pin here, which is
## stored in [member ApiAccount.pin] (Api.account.pin), you [i][b]should[/b][/i] query the pin from
## the user and send the pin he entered to this function.[br][br]
## This adds another layer of security if you design your transfer UI in a way
## where the user has to enter the [color=lightblue]token[/color]
## [b]plus[/b] his [color=lightblue]account pin[/color].[br][br]
## Returns [code]true[/code] if the transfer was successful, otherwise [code]false[/code].
func transfer_commit(transfer_token:String, pin:String) -> bool:
	if !game_has_account:
		Api.write_err("Account transfer not support with this game. It has no Api account.")
		return false
	var res:ApiResult = await Api.run("account/transfer_commit", {
		"token": transfer_token,
		"pin": pin,
	})	
	if res.success && res.json.success:
		_save_account_transfer_data(
			res.json.ag,
			res.json.aid,
			format_pin(res.json.pin),
			res.json.ct
		)
	else:
		Api.error(res)
	return res.json.success


## Updates the local stored account information with the specified information.[br]
## Performs also a logout from the Api.[br]
## The [color=lightblue]automatic reconnect task[/color] 
## will perform a relog within roughly 10 seconds.
func _save_account_transfer_data(guid:String, accid:int, pin:String, token:String) -> void:
	Api.write_log("Storing account transfer data:\nguid=%s, pin=%s, token=%s"%[guid,pin,token])
	Api.logout()
	Api.account.guid = guid
	Api.account.pin = pin
	Api.account.client_token = token
	Api.account.accountid = accid
	await Api._save_api_config_file()

#endregion
