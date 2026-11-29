package pr2.page;

import openfl.display.Sprite;
import openfl.events.Event;
import openfl.text.TextField;
import pr2.gameplay.PrizePopup;
import pr2.lobby.account.LoadoutsPopup;
import pr2.lobby.dialogs.ConfirmPopup;
import pr2.lobby.dialogs.CreditsPopup;
import pr2.lobby.dialogs.MessagePopup;
import pr2.lobby.dialogs.PMRFCodesPopup;
import pr2.lobby.dialogs.LevelInfoView;
#if !pr2_mobile_ui
import pr2.lobby.dialogs.PlayerView;
#end
import pr2.lobby.account.AccountCharacter;
#if !pr2_mobile_ui
import pr2.lobby.players.PlayerEntry;
import pr2.lobby.players.PlayersTabListView;
#end
import pr2.lobby.level.LevelItem;
import pr2.net.CampaignLevelInfo;
import pr2.ui.view.StatusPopupView;

/** Deterministic visual-parity route: `?screen=popup&popup=<variant>`. */
class PopupPreview extends Sprite {
	private final variant:String;

	public function new(variant:Null<String>) {
		super();
		this.variant = variant == null ? "message" : variant;
		graphics.beginFill(0x88A6C5);
		graphics.drawRect(0, 0, 550, 400);
		graphics.endFill();
		addEventListener(Event.ADDED_TO_STAGE, show);
	}

	private function show(_:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, show);
		switch (variant) {
			case "html-message": pr2.app.ScreenFactory.message("Welcome to Platform Racing 2!<br><br><b>Your session is ready.</b><br>Have fun racing!");
			case "confirm": pr2.app.ScreenFactory.confirm("Are you sure you want to continue?",function(){});
			case "outfit":
				var preset = new pr2.lobby.account.Preset();
				preset.hat = 3; preset.head = 20; preset.body = 17; preset.feet = 16;
				preset.hatColor = 0x990000; preset.headColor = 0x990000; preset.bodyColor = 0x990000; preset.feetColor = 0x990000;
				preset.speed = 60; preset.acceleration = 45; preset.jumping = 45;
				new pr2.lobby.dialogs.OutfitPopup(function() {}, preset.getOutfitFormat(),
					"Are you sure you want to apply this loadout? This will clear your current stats and character style.");
			case "nested":
				pr2.app.ScreenFactory.confirm("This parent must remain dimmed behind its child.",function(){});
				pr2.app.ScreenFactory.message("Nested popup focus and stacking check.");
			case "finished":
				pr2.app.PageViewport.apply(pr2.app.ScreenFactory.isMobile);
				var finished = pr2.app.ScreenFactory.results(6497936, null, null, 1842, null, "Newbieland 2", "Race complete");
				finished.award("Level Completed", "+ 26");
				finished.setExpGain(520, 546, 546);
			case "prize": pr2.app.ScreenFactory.prize("hat", 4, "Propeller Hat", "Hold up while wearing this hat to float!", true, false);
			case "send-message": pr2.app.ScreenFactory.composeMessage("Jiggmin", "Hello from Platform Racing 2!");
			case "codes": new PMRFCodesPopup();
			case "login-title": addChild(new LoginTitle());
			case "credits": pr2.app.ScreenFactory.credits();
			case "loadouts": new LoadoutsPopup(null, null, null);
			case "login": addChild(new LoginFlashPopup("LoginPopupGraphic"));
			case "connecting": addChild(new LoginFlashPopup("ConnectingPopupGraphic"));
			case "forgot-password": mountCentered(new ForgotPasswordView("Jiggmin"));
			case "create-account": mountCentered(new CreateAccountView("Jiggmin", "", "", ""));
			case "logging-in": mountCentered(new StatusPopupView("Logging In..."));
			#if !pr2_mobile_ui
			case "player-lists": showPlayerLists();
			#end
			case "level-items": showLevelItems();
			case "level-info": pr2.app.ScreenFactory.levelInfo(6497936);
			case "level-info-data": showLevelInfoData();
			case "color-pickers": showColorPickers();
			case "store-listings": showStoreListings();
			case "store": new pr2.lobby.store.StorePopup(storeFixture());
			case "store-quantity":
				new pr2.lobby.store.StorePopup(storeFixture());
				new pr2.lobby.store.QuantityPopup(new pr2.lobby.store.StoreListingData(storeItem("rank_rental", "Rank Token Rental", 50, false, 10)),
					function(_:Int):Void {});
			#if !pr2_mobile_ui
			case "player-info": showPlayerInfo();
			#end
			case linkage if (StringTools.startsWith(linkage, "editor-graphic-")):
				// One level-editor linkage graphic at the stage centre, for art comparisons.
				var graphic = new pr2.levelEditor.EditorNativeGraphic(linkage.substr(15));
				graphic.x = 275;
				graphic.y = 200;
				addChild(graphic);
			case object if (StringTools.startsWith(object, "object-")):
				// One level object by code, registered at the stage centre, for art comparisons.
				var display = com.jiggmin.data.Objects.getFromCode(Std.parseInt(object.substr(7)));
				if (display != null) {
					display.x += 275;
					display.y += 200;
					addChild(display);
				}
			default: pr2.app.ScreenFactory.message("This is a representative popup message.");
		}
	}

	private static function storeItem(slug:String, title:String, price:Int, sale:Bool, maxQuantity:Int = 1, available:Bool = true):Dynamic {
		return {slug: slug, title: title, description: "A lovely thing for your racer.", faq: "FAQ", img_url: "", price: price,
			available: available, max_quantity: maxQuantity, rented_tokens: 0, sale: {active: sale, value: sale ? 25 : 0, expires: 0}};
	}

	/** Offline Vault catalogue: coins, a sale title and a full page of listings. **/
	private static function storeFixture():Dynamic {
		return {success: true, info: {user: {coins: 1234}, title: {title: "Vault of Magics", flashing: false}}, listings: [
			storeItem("rank_rental", "Rank Token Rental", 50, false, 10), storeItem("guild_fred", "Fred Guild", 0, false),
			storeItem("epic_everything", "Epic Everything", 2500, true), storeItem("stats_boost", "Super Booster", 0, false),
			storeItem("happy_hour", "Happy Hour", 150, false), storeItem("sold_out", "Sold Out", 300, false, 1, false)
		]};
	}

	/** Vault of Magics listings: free, priced, four-digit and on-sale prices. **/
	private function showStoreListings():Void {
		var specs:Array<Dynamic> = [
			{title: "Free Item", price: 0, sale: {active: false, value: 0, expires: 0}},
			{title: "Rank Token", price: 150, sale: {active: false, value: 0, expires: 0}},
			{title: "Big Item", price: 2500, sale: {active: false, value: 0, expires: 0}},
			{title: "Sale Item", price: 1000, sale: {active: true, value: 25, expires: 0}}
		];
		for (i in 0...specs.length) {
			var spec = specs[i];
			var listing = new pr2.lobby.store.StoreListing(new pr2.lobby.store.StoreListingData({slug: "item" + i, title: spec.title,
				description: "Description", faq: "FAQ", img_url: "", price: spec.price, available: true, max_quantity: 1, rented_tokens: 0,
				sale: spec.sale}));
			listing.x = 10 + i * 133;
			listing.y = 60;
			addChild(listing);
		}
	}

	/** Colour swatches at the sizes the game uses: My Racer (20), editor (30), text (0.4). **/
	private function showColorPickers():Void {
		var colors = [0xFF0000, 0x00CC00, 0x0000FF, 0x000000, 0xFFFF00];
		var sizes:Array<Float> = [20, 30, 12];
		for (row in 0...sizes.length) {
			for (column in 0...colors.length) {
				var picker = new pr2.lobby.account.ColorPicker();
				picker.setColor(colors[column]);
				picker.width = picker.height = sizes[row];
				picker.x = 40 + column * 50 + 0.3 * row;
				picker.y = 40 + row * 50 + 0.45 * column;
				addChild(picker);
			}
		}
	}

	#if !pr2_mobile_ui
	private function showPlayerInfo():Void {
		var view = new PlayerView();
		view.x = 275;
		view.y = 200;
		view.loadingGraphic.visible = false;
		view.playerInfo.visible = true;
		setDirectText(view, "nameBox", "-- Jiggmin --");
		setDirectText(view.playerInfo, "statusBox", "Online on Derron");
		setDirectText(view.playerInfo, "groupBox", "Administrator");
		setDirectText(view.playerInfo, "guildBox", "Jiggmin's Guild");
		setDirectText(view.playerInfo, "rankBox", "52");
		setDirectText(view.playerInfo, "hatBox", "8");
		setDirectText(view.playerInfo, "registerBox", "17/Sep/2013");
		setDirectText(view.playerInfo, "activeBox", "today");
		setDirectText(view.playerInfo, "supplText", "123,456 / 150,000 EXP");
		var character = new AccountCharacter(1, 1, 1, 1);
		character.scaleX = character.scaleY = 2;
		character.x = -75;
		character.y = 135;
		view.playerInfo.addChildAt(character, 1);
		var kick = view.playerInfo.getChildByName("kickButton");
		var kickBg = view.playerInfo.getChildByName("kickBg");
		var invite = view.playerInfo.getChildByName("inviteButton");
		if (kick != null) kick.visible = false;
		if (kickBg != null) kickBg.visible = false;
		if (invite != null) invite.visible = false;
		addChild(view);
	}

	#end
	private function setDirectText(parent:openfl.display.DisplayObjectContainer, name:String, value:String):Void {
		var field = Std.downcast(parent.getChildByName(name), TextField);
		if (field != null) field.text = value;
	}

	/** Level info populated offline with sample data, for hover/hit-area checks. */
	private function showLevelInfoData():Void {
		pr2.lobby.dialogs.LevelInfoPopup.autoLoadOnCreate = false;
		var popup = new pr2.lobby.dialogs.LevelInfoPopup(6497936);
		popup.applyReturnData({
			live: true, has_pass: false, user_id: 456, title: "Mf's, Fantasy Race", note: "Racing on floating islands? Sounds fun, but don't fall.",
			version: 5, play_count: 1642759, min_rank: 4, user_name: "Mfs finest", user_group: "1", rating: 4.52, time: 1397779200,
			gravity: 1, max_time: 120, items: "Laser Gun`Mine`Lightning", song: "2", gameMode: "race", cowboyChance: 5, badHats: ""
		});
		pr2.lobby.dialogs.LevelInfoPopup.autoLoadOnCreate = true;
	}

	private function showLevelItems():Void {
		var modes = ["r", "d", "e", "o", "h"];
		for (i in 0...modes.length) {
			var info = new CampaignLevelInfo(9000 + i, 1, ["Race", "Deathmatch", "Alien Eggs", "Objective", "Hat Attack"][i],
				"Jiggmin", i == 2 ? 99 : 0, 1 + i, 12345, "3", "", i == 1, modes[i]);
			var item = new LevelItem(info);
			item.x = 15 + i * 107;
			item.y = 120;
			addChild(item);
		}
	}

	#if !pr2_mobile_ui
	private function showPlayerLists():Void {
		var players = new PlayersTabListView(false);
		players.x = 80;
		players.y = 25;
		addChild(players);
		var playerRows = [
			new PlayerEntry("Jiggmin", "3", 52, 8, "Derron"),
			new PlayerEntry("Member", "1", 18, 2),
			new PlayerEntry("Guest", "0", 0, 0)
		];
		for (i in 0...playerRows.length) {
			playerRows[i].y = i * 16;
			players.listHolder.addChild(playerRows[i]);
		}

		var guilds = new PlayersTabListView(true);
		guilds.x = 296;
		guilds.y = 25;
		addChild(guilds);
	}
	#end

	private function mountCentered(view:openfl.display.DisplayObject):Void {
		view.x = 275;
		view.y = 200;
		addChild(view);
	}
}
