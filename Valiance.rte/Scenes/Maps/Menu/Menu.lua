local menu = {};

-- Text and pictures lose or repeat a line of pixels when they are drawn between two pixels, so always draw them on whole ones
local function wholePixels(pos)
	return Vector(math.floor(pos.X), math.floor(pos.Y));
end

local function drawText(screen, pos, ...)
	PrimitiveMan:DrawTextPrimitive(screen, wholePixels(pos), ...);
end

local function drawBitmap(screen, pos, ...)
	PrimitiveMan:DrawBitmapPrimitive(screen, wholePixels(pos), ...);
end

function menu:Initialize(activity)
	self.Activity = activity;
	self.HUDHandler = self.Activity.HUDHandler;
	self.BASE_PATH = self.Activity.ModuleName .. "/";
	self.SaveLoadSystem = self.Activity.saveLoadSystem;
	self.HUD = self.Activity.HUD;
	self.Maps = self.Activity.maps;
	self.PlayerCount = self.Activity.PlayerCount;

	self.GameNav = Activity.PLAYER_1; -- Only one player at a time! Don't you dare add more!
	self:InitializeTables();

	self.Sounds = {};
	for _, name in ipairs({"Move", "Open", "Close", "Scroll", "To Battle"}) do
		self.Sounds[name] = CreateSoundContainer("Menu " .. name .. " UI Valiance", self.Activity.ModuleName);
	end

	self.WeaponPicker = self.Activity:LoadModule("Menu/WeaponPicker.lua");
	self.WeaponPicker:Initialize(self);

	self:Load();
end

function menu:InitializeTables()
	-- Input per player
	self.Ctrl = {}; -- PlayerController
	self.LastInputVector = {}; -- Vector based on controller input
	self.LastInputPress = {}; -- Updates based off InputPress
	self.InputPress = {}; -- Current press signal
	self.JustPressed = {}; -- true only if LastInputPress and InputPress passes

	-- Menu
	self.MenuData = {}; -- All information about the menu
	self.MenuCenter = {}; -- Positions entire menu (aka used with MenuPos)
	self.MenuHistory = {}; -- Keeps a history of menu's going forward
	self.MenuHistoryExists = {}; -- To check if it exists or not to allow various history types to work
	self.MenuCurrent = {}; -- Current menu table from MenuData
	self.MenuPos = {}; -- Position for menu
	self.MenuCurrentButton = {}; -- Selected button for menu
	self.MenuSelectAnimationFactor = {};
	self.TempText = {}; -- Mainly for confirmations
	self.Tooltip = {}; -- Revealed when button hovering
	self.MenuActor = {}; -- The actor represeting the player

	-- Character creation
	self.Warriors = {}; -- Playable actors
	self.PrimaryWeapons = {}; -- i.e. Swords
	self.OffhandWeapons = {}; -- i.e. Shields

	-- Keep track of the selected item
	self.SelectedWarriors = {};
	self.SelectedPrimaryWeapons = {};
	self.SelectedOffhandWeapons = {};

	-- Text to display the selected item
	self.WarriorsText = {};
	self.PrimaryWeaponsText = {};
	self.OffhandWeaponsText = {};

	-- To check if everyone is ready
	self.LockedIn = {};

	-- Button designs
	self.MenuDrawBoxColors = {
		{	-- Default
			Normal = { 70, 76, 246, 245, 246 },
			Selected = { 110, 5, 5, 250, 247 }
		},
		{	-- Level
			Normal = { 70, 76, 246, 245, 246 },
			Selected = { 218, 122, 87, 177, 122 }
		},
		{	-- Error
			Normal = { 248, 1, 249, 248, 249 },
			Selected = { 247, 13, 13, 250, 247 }
		}
	};

	-- This is to visually show what you are using to play (valid only in multiplayer)
	self.InputDevices = {
		[InputDevice.DEVICE_KEYB_ONLY] = "Data/Base.rte/GUIs/Controllers/Keyboard.png",
		[InputDevice.DEVICE_MOUSE_KEYB] = "Data/Base.rte/GUIs/Controllers/Mouse.png",
		[InputDevice.DEVICE_GAMEPAD_1] = "Data/Base.rte/GUIs/Controllers/Gamepad1.png",
		[InputDevice.DEVICE_GAMEPAD_2] = "Data/Base.rte/GUIs/Controllers/Gamepad2.png",
		[InputDevice.DEVICE_GAMEPAD_3] = "Data/Base.rte/GUIs/Controllers/Gamepad3.png",
		[InputDevice.DEVICE_GAMEPAD_4] = "Data/Base.rte/GUIs/Controllers/Gamepad4.png"
	};
end

function menu:PlaySound(name)
	self.Sounds[name]:Play();
end

-- Whether a shield can be held along with this entry of ValianceMasterList.PrimaryWeapons
function menu:IsOneHanded(weapon)
	self.OneHanded = self.OneHanded or {};
	if self.OneHanded[weapon.ID] == nil then
		local device = ValianceMasterList.CreatePrimary(weapon.TechName .. "/" .. weapon.PresetName);
		self.OneHanded[weapon.ID] = ToHeldDevice(device):IsOneHanded();
		DeleteEntity(device);
	end
	return self.OneHanded[weapon.ID];
end

function menu:LoadSaveFileEquipment()
	local function checkRequirement(saveTable, menuTable)
		local itemIDs = {};
		for id, requirement in pairs(saveTable) do
			for i, item in ipairs(menuTable) do
				if id == item.ID then
					local completeCount = 0;
					for _, completed in pairs(requirement) do
						if completed == true then
							completeCount = completeCount + 1;
						end
					end
					-- Items without a RequireCount are always unlocked
					if item.RequireCount == nil or completeCount == item.RequireCount then
						menuTable[i].MetRequirements = true;
					else
						menuTable[i].MetRequirements = false;
					end
				end
			end
		end
	end
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			checkRequirement(self.SaveLoadSystem.SaveFile.Warriors, self.Warriors[player]);
			checkRequirement(self.SaveLoadSystem.SaveFile.Primary, self.PrimaryWeapons[player]);
			checkRequirement(self.SaveLoadSystem.SaveFile.OffHand, self.OffhandWeapons[player]);
		end
	end
end

-- Start with what the player last went to battle with. Whatever isn't there anymore, or is locked, stays on the first choice
function menu:RestoreLoadout(player)
	local loadout = self.SaveLoadSystem.Loadouts[player];
	if type(loadout) ~= "table" then return end

	local function select(selected, items, id)
		for i, item in ipairs(items) do
			if id ~= nil and item.ID == id and item.MetRequirements ~= false then
				selected[player] = i - 1;
			end
		end
	end
	select(self.SelectedWarriors, self.Warriors[player], loadout.Warrior);
	select(self.SelectedPrimaryWeapons, self.PrimaryWeapons[player], loadout.Primary);
	select(self.SelectedOffhandWeapons, self.OffhandWeapons[player], loadout.OffHand);

	self.WarriorsText[player][1] = self.Warriors[player][self.SelectedWarriors[player] + 1].DisplayName;
end

function menu:SaveLoadouts()
	for player, warriors in pairs(self.Warriors) do
		self.SaveLoadSystem:SetLoadout(player,
		warriors[self.SelectedWarriors[player] + 1].ID,
		self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1].ID,
		self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].ID);
	end
	self.SaveLoadSystem:SaveLoadouts();
end

function menu:Load()
	MusicMan:ResetMusicState();

	self.InitiateGame = false;

	self.CanReturn = true;

	-- Menu
	self.MenuFlybyAnimation = 0;
	self.MenuIntroFactor = 0;
	self.MenuOutroFactor = 0;
	self.MaxOutroFactor = 2.5; -- DeltaTimeSecs till we switch to a scene
	self.FadeOutFactor = 100; -- Fades to black
	self.FadeOutTimer = Timer(); -- To delay to then start transition
	self.FadeOutTimer:SetSimTimeLimitMS(500);

	-- Will contain the table of the map
	self.MapToLoad = {};
	self.Gamemode = "";

	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			-- Character creation
			self.Warriors[player] = table.Copy(ValianceMasterList.Warriors);

			self.PrimaryWeapons[player] = table.Copy(ValianceMasterList.PrimaryWeapons);

			self.OffhandWeapons[player] = {};
			self.OffhandWeapons[player][1] = {["DisplayName"] = "EMPTY"};
			for i, offhand in ipairs(ValianceMasterList.OffHandWeapons) do
				table.insert(self.OffhandWeapons[player], offhand);
			end

			self.SelectedWarriors[player] = 0;
			self.SelectedPrimaryWeapons[player] = 0;
			self.SelectedOffhandWeapons[player] = 0;

			self.WarriorsText[player] = { self.Warriors[player][self.SelectedWarriors[player] + 1].DisplayName };
			self.PrimaryWeaponsText[player] = { self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1].DisplayName };
			self.OffhandWeaponsText[player] = { self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].DisplayName };
		end
	end

	self:LoadSaveFileEquipment();

	local sceneHeightAdd = self.PlayerCount > 1 and 120 or 0;
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);
			local screen = self.Activity:ScreenOfPlayer(player);

			self.HUDHandler:SetCinematicBars(team, false, 650);

			self.Activity:SetTeamFunds(0, team);

			self.LastInputVector[player] = Vector(0, 0);

			self.LastInputPress[player] = {
				Continue = false,
				Cancel = false,
				Left = false,
				Right = false,
				Up = false,
				Down = false
			};

			self.JustPressed[player] = {
				Continue = false,
				Cancel = false,
				Left = false,
				Right = false,
				Up = false,
				Down = false
			};

			self.LockedIn[player] = false;

			-- Menu
			-- Center Vector(SceneMan.SceneWidth, SceneMan.SceneHeight + sceneHeightAdd) * 0.5;
			self.MenuCenter[player] = Vector(960, 920);
			self.MenuData[player] = self:BuildMenu(player);

			self.MenuHistory[player] = {};
			self.MenuHistoryExists[player] = {};
			self.MenuCurrent[player] = self.MenuData[player].Main;
			self.MenuCurrentButton[player] = 0;
			self.MenuSelectAnimationFactor[player] = 0;
			self.TempText[player] = 0;

			local lines = {};
			self.Tooltip[player] = {
				Tip = "",
				Outlines = function(w, h)
					return {
						{ Vector(w + 2, h + 1), Vector(w + 2, 0),     21 }, -- Right down line
						{ Vector(0, h + 2),     Vector(w + 2, h + 2), 21 }, -- Bottom line
						{ Vector(),             Vector(0, h),         21 }, -- Left up inner Line
						{ Vector(),             Vector(w, 0),         21 }, -- Top inner line
						{ Vector(w, h),         Vector(w, 1),         59 }, -- Right inner line
						{ Vector(w, h),         Vector(1, h),         59 } 	-- Bottom inner line
					};
				end,
				DrawLine = function(i, screen, world_pos)
					local line = lines[i];
					if line then
						local startPos = world_pos + line[1];
						local endPos = world_pos + line[2];
						local color = line[3];
						PrimitiveMan:DrawLinePrimitive(screen, startPos, endPos, color, 1);
					end
				end,
				Update = function(self, tooltipPos, buttonPos, buttonWidth, hint, isSmall, w, h)
					-- This is the greatest tooltip of all time
					if self.Tip ~= hint then
						lines = self.Outlines(w, h);
						self.Tip = hint;
					end

					local world_pos = buttonPos + Vector((buttonWidth / 2) + 20, 0);
					local pos = wholePixels(world_pos + (tooltipPos or Vector()));
					local size = Vector(w, h);

					self.DrawLine(1, screen, pos);

					self.DrawLine(2, screen, pos);

					local thickness = 1;
					PrimitiveMan:DrawBoxFillPrimitive(screen,
					pos - Vector(thickness, thickness),
					pos + size + Vector(thickness, thickness),
					70);

					PrimitiveMan:DrawBoxFillPrimitive(screen, pos, pos + size, 93);

					self.DrawLine(3, screen, pos);

					self.DrawLine(4, screen, pos);

					self.DrawLine(5, screen, pos);

					self.DrawLine(6, screen, pos);

					drawText(screen, pos + Vector((w / 2) + (isSmall and 1 or 0), isSmall and 3 or 0), self.Tip, isSmall, 1);
				end
			};

			self:RestoreLoadout(player);

			-- Create the actor so that all we do is remove and add them back
			local presetName = self.Warriors[player][self.SelectedWarriors[player] + 1].PresetName;
			local techName = self.Warriors[player][self.SelectedWarriors[player] + 1].TechName;
			local actor = CreateAHuman(presetName, techName);
			actor.Pos = Vector((player * 30) + 1600, 1190);
			actor.Team = 0;
			actor.HUDVisible = false;
			actor.PlayerControllable = false;
			actor.PinStrength = 1000;
			actor:GetController().InputMode = Controller.CIM_DISABLED;
			table.insert(self.MenuActor, actor);
			self:ReplacePrimary(player);
			self:ReplaceOffHand(player);
		else
			CameraMan:SetScrollTarget(Vector(SceneMan.SceneWidth, SceneMan.SceneHeight + sceneHeightAdd) * 0.5, 1, player);
		end
	end
end

function menu:Update()
	self.MenuIntroFactor = math.min(self.MenuIntroFactor + TimerMan.DeltaTimeSecs * 0.3, 1);
	self.MenuFlybyAnimation = (self.MenuFlybyAnimation - TimerMan.DeltaTimeSecs * 3) % 2;

	local allLockedIn = true;
	for player, checkedIn in pairs(self.LockedIn) do
		if not checkedIn then
			allLockedIn = false;
		end
	end

	if allLockedIn and not self.InitiateGame then
		for i, actor in ipairs(self.MenuActor) do
			actor.PinStrength = 0;
			actor:GetController().InputMode = Controller.CIM_AI;
			actor.AIMode = Actor.AIMODE_GOTO;
			-- Far enough that nobody gets there before the screen is black
			actor:AddAISceneWaypoint(SceneMan:MovePointToGround(Vector(2800, 0), 0, 0));
		end
		self.Activity:SendMessage("InitiateGame", self.MenuActor);
		self:SaveLoadouts();
		self.InitiateGame = true;
	end

	if self.InitiateGame and self.SaveLoadSystem.Settings.SkipCutscenes then
		self.Activity:LaunchLevel(self.MapToLoad, self.Gamemode);
		self.InitiateGame = false;
		return;
	end

	if self.InitiateGame then
		for player, actor in ipairs(self.MenuActor) do
			player = player - 1;
			local screen = self.Activity:ScreenOfPlayer(player);
			self.Activity:FollowWithCamera(player, actor.Pos, 0.1);

			local world_pos = CameraMan:GetOffset(player);
			PrimitiveMan:DrawPrimitives(DrawBlendMode.Multiply, self.FadeOutFactor, {
			BoxFillPrimitive(screen, world_pos, world_pos + Vector(FrameMan.PlayerScreenWidth, FrameMan.PlayerScreenHeight), 245)});
		end
		if self.FadeOutTimer:IsPastSimTimeLimit() then
			self.MenuOutroFactor = math.min(self.MenuOutroFactor + TimerMan.DeltaTimeSecs, self.MaxOutroFactor);
			self.FadeOutFactor = math.max(self.FadeOutFactor - TimerMan.DeltaTimeSecs * 100 / self.MaxOutroFactor, 0);
		end
		if self.MenuOutroFactor == self.MaxOutroFactor then
			self.Activity:LaunchLevel(self.MapToLoad, self.Gamemode);
			self.InitiateGame = false;
		end
		return;
	end

	self.FadeOutTimer:Reset();

	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);
			local screen = self.Activity:ScreenOfPlayer(player);

			FrameMan:ClearScreenText(screen);
			self.Activity:GetBanner(GUIBanner.YELLOW, player):ClearText();
			self.Activity:GetBanner(GUIBanner.RED, player):ClearText();

			self.Activity:SetViewState(Activity.OBSERVE, player);

			self:MenuLogic(screen, player); -- Draws all primitives
		end
	end
	self.HUDHandler:UpdateHUDHandler();
end

function menu:MenuLogic(screen, player)

	self.MenuPos[player] = self.MenuCenter[player]
	+ Vector(0, -FrameMan.PlayerScreenHeight * -1.5 * math.pow(1 - self.MenuIntroFactor, 3))
	+ Vector(0, FrameMan.PlayerScreenHeight * 1.1 * math.pow(self.MenuOutroFactor, 3));

	self:DrawBitmaps(screen, self.MenuPos[player]);

	self.Ctrl[player] = self.Activity:GetPlayerController(player);

	self.InputPress[player] = {
		Continue = self.Ctrl[player]:IsState(Controller.PRIMARY_ACTION),
		Cancel = self.Ctrl[player]:IsState(Controller.SECONDARY_ACTION) or self.Ctrl[player]:IsState(Controller.PIE_MENU_ACTIVE),
		Left = self.Ctrl[player]:IsState(Controller.MOVE_LEFT),
		Right = self.Ctrl[player]:IsState(Controller.MOVE_RIGHT),
		Up = self.Ctrl[player]:IsState(Controller.BODY_JUMP),
		Down = self.Ctrl[player]:IsState(Controller.MOVE_DOWN)
	};

	local inputVector = Vector(
		(self.Ctrl[player]:IsState(Controller.MOVE_RIGHT) and 1 or 0) - (self.Ctrl[player]:IsState(Controller.MOVE_LEFT) and 1 or 0),
		(self.Ctrl[player]:IsState(Controller.MOVE_DOWN) and 1 or 0) - (self.Ctrl[player]:IsState(Controller.BODY_JUMP) and 1 or 0)
	);

	-- The picker takes all input while it's open, including the press that closes it
	local pickerWasOpen = self.WeaponPicker:IsOpen(player);

	for name, press in pairs(self.InputPress[player]) do
		self.JustPressed[player][name] = false;

		-- Just pressed signal!
		if self.LastInputPress[player][name] ~= self.InputPress[player][name] then
			self.LastInputPress[player][name] = self.InputPress[player][name];

			if self.InputPress[player][name] then
				self.JustPressed[player][name] = true;

				if pickerWasOpen then
					if self.WeaponPicker:IsOpen(player) then
						self.WeaponPicker:Press(player, name);
					end
				else for i, button in ipairs(self.MenuCurrent[player].Buttons) do
					if i == (self.MenuCurrentButton[player] + 1) then
						if button.MetRequirements == nil or button.MetRequirements == true then
							if name == "Continue" and button.OnPress then
								button.OnPress();
							elseif name == "Continue" and button.RightPress then
								-- Buttons that lead further also react to firing
								button.RightPress();
							elseif name == "Left" and button.LeftPress then
								button.LeftPress();
							elseif name == "Right" and button.RightPress then
								button.RightPress();
							elseif name == "Up" and button.UpPress then
								button.UpPress();
							elseif name == "Down" and button.DownPress then
								button.DownPress();
							end
						end
						-- We might be in another menu now, so don't press its buttons too
						break;
					end
				end end
			end
		end
	end

	if self.LastInputVector[player].X ~= inputVector.X
	or self.LastInputVector[player].Y ~= inputVector.Y
	then
		self.LastInputVector[player] = Vector(inputVector.X, inputVector.Y);

		-- Special credits behaviour
		if self.MenuCurrent[player] == self.MenuData[player].Credits then
			self.MenuCurrent[player].TextScrollTimer:Reset();
			self.MenuCurrent[player].TextScroll = (self.MenuCurrent[player].TextScroll + inputVector.Y) % #self.MenuCurrent[player].Text;
		end

		-- Navigate around!
		if pickerWasOpen then
			-- Not while the picker is open
		elseif self.MenuCurrent[player].Mode == "Vertical" then

			if inputVector.Y ~= 0 then
				self:PlaySound("Move");
				self.MenuCurrentButton[player] = (self.MenuCurrentButton[player] + inputVector.Y) % #self.MenuCurrent[player].Buttons;
				self.MenuSelectAnimationFactor[player] = 0;
			end

		elseif self.MenuCurrent[player].Mode == "Horizontal" then

			if inputVector.X ~= 0 then
				self:PlaySound("Move");
				self.MenuCurrentButton[player] = (self.MenuCurrentButton[player] + inputVector.X) % #self.MenuCurrent[player].Buttons;
				self.MenuSelectAnimationFactor[player] = 0;
			end

		elseif self.MenuCurrent[player].Mode == "Rows" then

			if inputVector.X ~= 0 or inputVector.Y ~= 0 then
				self:PlaySound("Move");
				self.MenuCurrentButton[player] = (
					self.MenuCurrentButton[player]
					+ inputVector.X
					+ inputVector.Y * self.MenuCurrent[player].PerRow
				) % #self.MenuCurrent[player].Buttons;
				self.MenuSelectAnimationFactor[player] = 0;
			end
		end
	end

	if self.MenuCurrent[player] == self.MenuData[player].Credits and self.MenuCurrent[player].TextScrollTimer:IsPastSimMS(200) then
		self.MenuCurrent[player].TextScrollTimer:Reset();
		self.MenuCurrent[player].TextScroll = (self.MenuCurrent[player].TextScroll + inputVector.Y) % #self.MenuCurrent[player].Text;
	end

	self.MenuSelectAnimationFactor[player] = math.min(self.MenuSelectAnimationFactor[player] + TimerMan.DeltaTimeSecs * 5, 1);

	local existsInHistory = false;
	for k, previousMenuCurrent in ipairs(self.MenuHistory[player]) do
		if previousMenuCurrent == self.MenuCurrent[player] then
			existsInHistory = true;
		end
		for i, button in ipairs(previousMenuCurrent.Buttons) do

			local buttonWidth = 0;
			local buttonHeight = 0;
			local buttonPos = Vector();

			if button.IsLevel then
				buttonWidth = 112;
				buttonHeight = 53;
				buttonPos = self.MenuPos[player] + previousMenuCurrent.Offset + Vector(10, 10);

			elseif button.MiniButton then

				buttonWidth = 39;
				buttonHeight = 28.9;
				buttonPos = self.MenuPos[player] + previousMenuCurrent.Offset + Vector(-90, previousMenuCurrent.PerRowPosY or 40);

			else

				buttonWidth = 25 + 6 * 20;
				buttonHeight = 28.9;
				buttonPos = self.MenuPos[player] + previousMenuCurrent.Offset;
			end

			if button.Width then buttonWidth = buttonWidth + button.Width; end
			if button.Height then buttonHeight = buttonHeight + button.Height; end
			if button.Pos then buttonPos = buttonPos + button.Pos; end

			local dist = previousMenuCurrent.Dist or nil;

			if previousMenuCurrent.Mode == "Vertical" then

				buttonPos = buttonPos + Vector(
				(dist and dist.X or 0),
				(buttonHeight + (dist and dist.Y or 20)) * (i - 1)
				);

			elseif previousMenuCurrent.Mode == "Horizontal" then

				buttonPos = buttonPos + Vector((buttonWidth * 1.25 + 20) * ((i - #previousMenuCurrent.Buttons * 0.5) - 0.5), 0);

			elseif previousMenuCurrent.Mode == "Rows" then

				local perRow = previousMenuCurrent.PerRow;
				local row = math.floor((i - 1) / perRow);
				local j = ((i - 1) % perRow) - (previousMenuCurrent.PerRowPosX or 0.5);

				buttonPos = buttonPos + Vector(
				((dist and dist.X or buttonWidth) * 1.25 + 20) * j,
				(buttonHeight + 20) * row + (dist and dist.Y or 0)
				);
			end

			local design = button.Design or 1;
			if button.IsLevel then
				design = 2;
			end

			if button.MetRequirements == false then
				design = 3;
			end

			self:MenuDrawBox(player,
			buttonPos + Vector(buttonWidth * -0.5, buttonHeight * -0.5),
			buttonPos + Vector(buttonWidth * 0.5, buttonHeight * 0.5),
			selected,
			design);

			if player == self.GameNav then
				if button.IsLevel then
					drawBitmap(screen, buttonPos, button.Preview, 0);
				end
			end

			local buttonText = type(button.Text) == "table" and button.Text[1] or button.Text;
			drawText(screen, buttonPos + Vector(0, -8) + (button.TextOffset or Vector()), buttonText, false, 1);
		end
	end

	-- Menu buttons
	local selectedButton = nil;
	local cameraTarget = nil;
	for i, button in ipairs(self.MenuCurrent[player].Buttons) do
		local selected = i == (self.MenuCurrentButton[player] + 1);
		local selectFactor = math.sin(math.sin(self.MenuSelectAnimationFactor[player] * math.pi * 0.5) * math.pi * 0.5) * 0.5;

		local buttonWidth = 0;
		local buttonHeight = 0;
		local buttonPos = Vector();

		if button.IsLevel then
			buttonWidth = 112;
			buttonHeight = 53;
			buttonPos = self.MenuPos[player] + self.MenuCurrent[player].Offset + Vector(10, 10);

		elseif button.MiniButton then

			buttonWidth = 39;
			buttonHeight = 28.9;
			buttonPos = self.MenuPos[player] + self.MenuCurrent[player].Offset + Vector(-90, self.MenuCurrent[player].PerRowPosY or 40);

		else
			buttonWidth = 25 + 6 * 20;
			buttonHeight = 28.9;
			buttonPos = self.MenuPos[player] + self.MenuCurrent[player].Offset;
		end

		if button.Width then buttonWidth = buttonWidth + button.Width; end
		if button.Height then buttonHeight = buttonHeight + button.Height; end
		if button.Pos then buttonPos = buttonPos + button.Pos; end

		local dist = self.MenuCurrent[player].Dist or nil;

		if self.MenuCurrent[player].Mode == "Vertical" then

			buttonPos = buttonPos + Vector(
			(dist and dist.X or 0),
			(buttonHeight + (dist and dist.Y or 20)) * (i - 1)
			);

		elseif self.MenuCurrent[player].Mode == "Horizontal" then

			buttonPos = buttonPos + Vector((buttonWidth * 1.25 + 20) * ((i - #self.MenuCurrent[player].Buttons * 0.5) - 0.5), 0);

		elseif self.MenuCurrent[player].Mode == "Rows" then

			local perRow = self.MenuCurrent[player].PerRow;
			local row = math.floor((i - 1) / perRow);
			local j = ((i - 1) % perRow) - (self.MenuCurrent[player].PerRowPosX or 0.5);

			buttonPos = buttonPos + Vector(
			((dist and dist.X or buttonWidth) * 1.25 + 20) * j,
			(buttonHeight + 20) * row + (dist and dist.Y or 0)
			);
		end

		if selected then
			if not button.IsLevel then
				buttonWidth = buttonWidth * (1 + 0.5 * selectFactor);
				cameraTarget = buttonPos;
			end
		end

		local design = button.Design or 1;
		if button.IsLevel then
			design = 2;
		end

		if button.MetRequirements == false then
			design = 3;
		end

		self:MenuDrawBox(player,
		buttonPos + Vector(buttonWidth * -0.5, buttonHeight * -0.5),
		buttonPos + Vector(buttonWidth * 0.5, buttonHeight * 0.5),
		selected,
		design,
		button);

		if button.IsLevel then
			drawBitmap(screen, buttonPos, button.Preview, 0);
			if selected then
				if self.MenuCurrent[self.GameNav] == self.MenuData[self.GameNav].LevelSelect and #self.MenuCurrent[player].Buttons > 1 then
					if self.MenuCurrentButton[player] == 0 then
						if button.MultiSelect.DownArrow.Visible ~= true then
							button.MultiSelect.UpArrow.Visible = false;
							button.MultiSelect.DownArrow.Visible = true;
						end
					elseif (self.MenuCurrentButton[player] + 1) ~= #self.MenuCurrent[player].Buttons then
						if button.MultiSelect.UpArrow.Visible ~= true then
							button.MultiSelect.UpArrow.Visible = true;
							button.MultiSelect.DownArrow.Visible = true;
						end
					elseif (self.MenuCurrentButton[player] + 1) == #self.MenuCurrent[player].Buttons then
						if button.MultiSelect.UpArrow.Visible ~= true then
							button.MultiSelect.UpArrow.Visible = true;
							button.MultiSelect.DownArrow.Visible = false;
						end
					end
				end
			end
		end

		if self.MenuCurrent[player] == self.MenuData[player].LevelInfo then
			if selected then
				if i == 1 and #self.Warriors[player] > 1 then
					if button.MultiSelect.DownArrow.Visible ~= true then
						button.MultiSelect.UpArrow.Visible = false;
						button.MultiSelect.DownArrow.Visible = true;
					end
				elseif i == 2 and #self.PrimaryWeapons[player] > 1 then
					if button.MultiSelect.DownArrow.Visible ~= true then
						button.MultiSelect.UpArrow.Visible = false;
						button.MultiSelect.DownArrow.Visible = true;
					end
				elseif i == 3 and #self.OffhandWeapons[player] > 1 then
					if button.MultiSelect.DownArrow.Visible ~= true then
						button.MultiSelect.UpArrow.Visible = false;
						button.MultiSelect.DownArrow.Visible = true;
					end
				end
			end

			if i == 1 then
				local icon = self.Warriors[player][self.SelectedWarriors[player] + 1].IconPath;
				if icon then
					drawBitmap(screen, buttonPos, icon, 0);
				end
			end
			if i == 2 then
				local icon = self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1].IconPath;
				if icon then
					drawBitmap(screen, buttonPos, icon, 0);
				end
			end
			if i == 3 then
				local icon = self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].IconPath;
				if icon then
					drawBitmap(screen, buttonPos, icon, 0);
				end
			end

			if i == 4 then
				if self.LockedIn[player] == true then
					if self.PlayerCount > 1 then
						drawText(screen, buttonPos + Vector(0, -35), "LOCKED IN!!", false, 1);
					end
				end
			end
		end

		local buttonText = type(button.Text) == "table" and button.Text[1] or button.Text;
		drawText(screen, buttonPos + Vector(0, -8) + (button.TextOffset or Vector()), buttonText, false, 1);

		if selected then
			if button.Hint then
				local hint = type(button.Hint) == "table" and button.Hint[1] or button.Hint;
				local w, h = FrameMan:CalculateTextWidth(hint, true), FrameMan:CalculateTextHeight(hint, 0, true);
				selectedButton = {button.TooltipPos, buttonPos, buttonWidth, hint, true, w + 5, h + 5};
			elseif button.BigHint then
				local hint = type(button.BigHint) == "table" and button.BigHint[1] or button.BigHint;
				local w, h = FrameMan:CalculateTextWidth(hint, false), FrameMan:CalculateTextHeight(hint, 0, false);
				selectedButton = {button.TooltipPos, buttonPos, buttonWidth, hint, false, w + 5, h};
			end

			if button.Update and not self.WeaponPicker:IsOpen(player) then
				button.Update(buttonPos, buttonWidth, buttonHeight);
			end
		end
	end

	if selectedButton ~= nil and not self.WeaponPicker:IsOpen(player) then
		local tooltipPos = selectedButton[1];
		local buttonPos = selectedButton[2];
		local buttonWidth = selectedButton[3];
		local hint = selectedButton[4];
		local isSmall = selectedButton[5];
		local w = selectedButton[6];
		local h = selectedButton[7];
		self.Tooltip[player]:Update(tooltipPos, buttonPos, buttonWidth, hint, isSmall, w, h);
	end

	if player == self.GameNav then
		if self.MenuCurrent[player] == self.MenuData[player].LevelSelect then
			cameraTarget = self.MenuData[player].LevelSelect.ScrollTargetPos;
		end
	end

	if self.MenuCurrent[player] == self.MenuData[player].LevelInfo then
		if self.PlayerCount > 1 then
			local pos = Vector((player * 30) + 1600, 1190) - Vector(-2, -40);
			drawText(screen, pos - Vector(0, 25), "\xCE", false, 1, 3.1);
			drawBitmap(screen, pos, self.InputDevices[UInputMan:GetInputDevice(player)], 0);
		end
	end

	if self.MenuCurrent[player] == self.MenuData[player].LevelInfo then
		local pos = self.MenuPos[player] + self.MenuCurrent[player].Offset - Vector(195, 98);
		local textWidth = self.HUD:CalculateTextWidth(self.MapToLoad.DisplayName, "White");
		self.HUD:DrawText(screen, pos, self.MapToLoad.DisplayName, "White");
		drawText(screen, pos + Vector(70, 20), self.MapToLoad.Description, true, 1);

		local pos2 = pos + Vector(200, 15);
		drawText(screen, pos2, "FOES", false, 1);

		for preset, enemyTable in pairs(self.MapToLoad.Enemies) do
			local count = #enemyTable;
			local name = preset:gsub(".+/", "");
			drawText(screen, pos2 + Vector(0, 12), count .. "x " .. name, true, 1);
		end
	end

	if self.WeaponPicker:IsOpen(player) then
		local center = self.MenuPos[player] + self.MenuCurrent[player].Offset + Vector(-80, 10);
		-- Look a bit lower, so the warriors stay visible under the picker in split screen
		-- Show the warrior below too, if the screen has the space
		cameraTarget = center + Vector(0, math.max(0, math.min(30, math.floor((FrameMan.PlayerScreenHeight - self.WeaponPicker.Height) / 2) - 3)));
		self.WeaponPicker:Draw(screen, player, center);
	end

	-- Pages of text
	if self.MenuCurrent[player].Text then
		local lines = {};
		-- Low enough to have both the text and the button in view, in split screen too
		cameraTarget = self.MenuPos[player] + Vector(0, 105);

		for i, line in ipairs(self.MenuCurrent[player].Text) do
			if i > (self.MenuCurrent[player].TextScroll or 0) and #lines < (self.MenuCurrent[player].TextScrollMaxLines or 9) then
				table.insert(lines, line);
			end
		end

		for i, line in ipairs(lines) do
			drawText(screen, self.MenuPos[player] + Vector(0, 15 + 14 * (i - 1)), line, false, 1);
		end
	end

	if cameraTarget then
		self.Activity:FollowWithCamera(player, cameraTarget, 0.1);
	end
end

-- Show the warriors that the players are dressing up
function menu:ShowActors()
	for i, actor in ipairs(self.MenuActor) do
		MovableMan:AddActor(actor);
	end
end

function menu:DrawBitmaps(screen, menuPos)
end

function menu:ReplaceActor(player)
	local metRequirements = self.Warriors[player][self.SelectedWarriors[player] + 1].MetRequirements;
	if metRequirements == false then
		self.WarriorsText[player][1] = "Keep playing to unlock!";
		self.MenuData[player].LevelInfo.Buttons[1].Design = 3;
		return;
	end
	self.MenuData[player].LevelInfo.Buttons[1].Design = 1;

	local lastActor = self.MenuActor[player + 1]:Clone();
	MovableMan:RemoveActor(self.MenuActor[player + 1]);
	lastActor = ToAHuman(lastActor);

	local presetName = self.Warriors[player][self.SelectedWarriors[player] + 1].PresetName;
	local techName = self.Warriors[player][self.SelectedWarriors[player] + 1].TechName;
	local actor = CreateAHuman(presetName, techName);
	actor.Pos = lastActor.Pos;
	actor.Team = lastActor.Team;
	actor.HUDVisible = lastActor.HUDVisible;
	actor.PlayerControllable = lastActor.PlayerControllable;
	actor.PinStrength = lastActor.PinStrength;
	actor:GetController().InputMode = Controller.CIM_DISABLED;

	if lastActor.EquippedItem then
		ValianceMasterList.GivePrimary(actor, lastActor.EquippedItem:GetModuleAndPresetName());
	end
	if lastActor.EquippedBGItem then
		actor:AddInventoryItem(CreateHeldDevice(lastActor.EquippedBGItem:GetModuleAndPresetName()));
	end

	self.WarriorsText[player][1] = self.Warriors[player][self.SelectedWarriors[player] + 1].DisplayName;

	self.MenuActor[player + 1] = actor;
	MovableMan:AddActor(self.MenuActor[player + 1]);
end

function menu:ReplacePrimary(player)
	local metRequirements = self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1].MetRequirements;
	if metRequirements == false then
		self.PrimaryWeaponsText[player][1] = "Keep playing to unlock!";
		self.MenuData[player].LevelInfo.Buttons[2].Design = 3;
		return;
	end
	self.MenuData[player].LevelInfo.Buttons[2].Design = 1;

	local presetName = self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1].PresetName;
	local techName = self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1].TechName;

	self.PrimaryWeaponsText[player][1] = self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1].DisplayName;

	local actor = self.MenuActor[player + 1];
	actor = ToAHuman(actor);
	if actor.EquippedItem then
		actor.EquippedItem:RemoveFromParent();
	end
	-- Otherwise a two-handed weapon would push the shield into the inventory
	if actor.EquippedBGItem then
		actor.EquippedBGItem:RemoveFromParent();
	end
	ValianceMasterList.GivePrimary(actor, techName .. "/" .. presetName);

	-- The shield might not fit anymore, or fit again
	self:ReplaceOffHand(player);
end

function menu:ReplaceOffHand(player)
	local metRequirements = self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].MetRequirements;
	if metRequirements == false then
		self.OffhandWeaponsText[player][1] = "Keep playing to unlock!";
		self.MenuData[player].LevelInfo.Buttons[3].Design = 3;
		return;
	end
	self.MenuData[player].LevelInfo.Buttons[3].Design = 1;

	local weapon = self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1];
	if self.SelectedOffhandWeapons[player] ~= 0 and weapon.MetRequirements ~= false and not self:IsOneHanded(weapon) then
		if self.MenuActor[player + 1].EquippedBGItem then self.MenuActor[player + 1].EquippedBGItem:RemoveFromParent(); end
		self.OffhandWeaponsText[player][1] = weapon.DisplayName .. " needs both hands!";
		self.MenuData[player].LevelInfo.Buttons[3].Design = 3;
		return;
	end

	if (self.SelectedOffhandWeapons[player] + 1) == 1 then
		if self.MenuActor[player + 1].EquippedBGItem then self.MenuActor[player + 1].EquippedBGItem:RemoveFromParent(); end
		self.OffhandWeaponsText[player][1] = self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].DisplayName;
		return;
	end

	local presetName = self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].PresetName;
	local techName = self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].TechName;
	local newOffHand = CreateHeldDevice(presetName, techName);

	self.OffhandWeaponsText[player][1] = self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].DisplayName;

	local actor = self.MenuActor[player + 1];
	actor = ToAHuman(actor);
	if actor.EquippedBGItem then
		actor.EquippedBGItem:RemoveFromParent();
	end
	actor:AddInventoryItem(newOffHand);
	actor:EquipShieldInBGArm();
end

function menu:BuildMenu(player)
	-- Everyone has this
	local data = {
		Main = {
			Offset = Vector(0, 30),
			Mode = "Vertical",
			Buttons = {
				{
					Text = "About",
					Hint = "Information regarding the mod.",
					OnPress = function()
						self:MenuOnMenuChange(player, "Info");
					end
				},
				{
					Text = "Credits",
					Hint = "Credits to everything\nthat particpated in this mod!\nIf you weren't credited let me know!",
					OnPress = function()
						self:MenuOnMenuChange(player, "Credits");
						self.MenuCurrent[player].TextScrollTimer:Reset();
					end
				},
			},
		},
		Info = {
			Offset = Vector(0, 190),
			Mode = "Horizontal",
			-- Up to 9 lines fit above the button
			Text = {
				"-- Valiance --",
				"Honr bfor gloy",
				"",
				"Pick a warrior, a weapon and perhaps a shield,",
				"then settle things the old-fashioned way.",
				"",
				"Many of the weapons, warriors and sounds come",
				"from Pawnis' Mordhau mod for Cortex Command.",
				"Fighting system: CompliSound Emporium",
			},
			Buttons = {
				{
					Text = "Go Back",
					OnPress = function()
						self:MenuOnMenuChange(player, "Main");
					end,
				},
			}
		},
		Credits = {
			Offset = Vector(0, 190),
			Mode = "Horizontal",
			Text = {
				"--Developed By--",
				"\xCD Bebomonky and Pawnis \xCD", -- \xC9 Third \xCA Second \xCB First
				"",
				"--Beta Testers--",
			},
			TextScroll = 0,
			TextScrollMaxLines = 9, -- 10
			TextScrollTimer = Timer(),
			Buttons = {
				{
					Text = "Go Back",
					Hint = "Use move keys (\xCF | \xCE) to scroll.",
					OnPress = function()
						self:MenuOnMenuChange(player, "Main");
					end,
				},
			}
		},
		LevelInfo = {
			Offset = Vector(800, 30),
			Mode = "Horizontal",
			-- The neighbours above and below the selected button, a bit narrower than it.
			-- Not see-through, because blended primitives are invisible or lose their icon in 7.0.0
			Draw = function(screen, pos, buttonWidth, buttonHeight, design, icon)
				local halfSize = Vector(math.floor(buttonWidth * 0.5) - 5, math.floor(buttonHeight * 0.5));
				self:MenuDrawBox(player, pos - halfSize, pos + halfSize, false, design);

				if icon then
					drawBitmap(screen, pos, icon, 0);
				end
			end,
			Buttons = {
				{
					Text = "Warrior",
					TextOffset = Vector(0, -32),
					MiniButton = true,
					Height = 6,
					Hint = self.WarriorsText[player],
					TooltipPos = Vector(-12, 28),
					Design = 1,
					MultiSelect = {
						UpArrow = {
							Pos = Vector(-19, -20),
							Visible = false,
						},
						DownArrow = {
							Pos = Vector(-29, 35),
							Visible = false,
						}
					},
					UpPress = function()
						self.SelectedWarriors[player] = self.SelectedWarriors[player] + 1;
						if self.SelectedWarriors[player] >= #self.Warriors[player] then
							self.SelectedWarriors[player] = 0;
						end

						self:ReplaceActor(player);
						self:PlaySound("Scroll");
					end,
					DownPress = function()
						self.SelectedWarriors[player] = self.SelectedWarriors[player] - 1;
						if self.SelectedWarriors[player] < 0 then
							self.SelectedWarriors[player] = #self.Warriors[player] - 1;
						end

						self:ReplaceActor(player);
						self:PlaySound("Scroll");
					end,
					LeftPress = function()
						for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
							if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
								self.LockedIn[player] = false;
							end
						end
						if player == self.GameNav then
							self:MenuOnMenuChange(player, "LevelSelect");
							self:MenuOnMenuChange_OtherPlayers("Main");
						end
					end,
					Update = function(buttonPos, buttonWidth, buttonHeight)
						local screen = self.Activity:ScreenOfPlayer(player);

						-------  ABOVE  -------
						local prevSelect = (self.SelectedWarriors[player] + 1) % #self.Warriors[player] + 1;
						local prevWarrior = self.Warriors[player][prevSelect];

						local design = 1;
						if prevWarrior.MetRequirements == false then
							design = 3;
						end

						local prevPos = buttonPos + Vector(0, -63);
						self.MenuCurrent[player].Draw(screen, prevPos, buttonWidth, buttonHeight, design, prevWarrior.IconPath);

						-------  BELOW  -------
						local nextSelect = (self.SelectedWarriors[player] - 1) % #self.Warriors[player] + 1;
						local nextWarrior = self.Warriors[player][nextSelect];

						local design = 1;
						if nextWarrior.MetRequirements == false then
							design = 3;
						end

						local nextPos = buttonPos + Vector(0, 63);
						self.MenuCurrent[player].Draw(screen, nextPos, buttonWidth, buttonHeight, design, nextWarrior.IconPath);
					end
				},
				{
					Text = "Weapon",
					TextOffset = Vector(0, -32),
					MiniButton = true,
					Height = 6,
					Hint = self.PrimaryWeaponsText[player],
					OnPress = function()
						self.WeaponPicker:Open(player);
					end,
					TooltipPos = Vector(-12, 28),
					Design = 1,
					MultiSelect = {
						UpArrow = {
							Pos = Vector(-19, -20),
							Visible = false,
						},
						DownArrow = {
							Pos = Vector(-29, 35),
							Visible = false,
						}
					},
					UpPress = function()
						self.SelectedPrimaryWeapons[player] = self.SelectedPrimaryWeapons[player] + 1;
						if self.SelectedPrimaryWeapons[player] >= #self.PrimaryWeapons[player] then
							self.SelectedPrimaryWeapons[player] = 0;
						end

						self:ReplacePrimary(player);
						self:PlaySound("Scroll");
					end,
					DownPress = function()
						self.SelectedPrimaryWeapons[player] = self.SelectedPrimaryWeapons[player] - 1;
						if self.SelectedPrimaryWeapons[player] < 0 then
							self.SelectedPrimaryWeapons[player] = #self.PrimaryWeapons[player] - 1;
						end

						self:ReplacePrimary(player);
						self:PlaySound("Scroll");
					end,
					Update = function(buttonPos, buttonWidth, buttonHeight)
						local screen = self.Activity:ScreenOfPlayer(player);

						-------  ABOVE  -------
						local prevSelect = (self.SelectedPrimaryWeapons[player] + 1) % #self.PrimaryWeapons[player] + 1;
						local prevPrimaryWeapon = self.PrimaryWeapons[player][prevSelect];

						local design = 1;
						if prevPrimaryWeapon.MetRequirements == false then
							design = 3;
						end

						local prevPos = buttonPos + Vector(0, -63);
						self.MenuCurrent[player].Draw(screen, prevPos, buttonWidth, buttonHeight, design, prevPrimaryWeapon.IconPath);

						-------  BELOW  -------
						local nextSelect = (self.SelectedPrimaryWeapons[player] - 1) % #self.PrimaryWeapons[player] + 1;
						local nextPrimaryWeapon = self.PrimaryWeapons[player][nextSelect];

						local design = 1;
						if nextPrimaryWeapon.MetRequirements == false then
							design = 3;
						end

						local nextPos = buttonPos + Vector(0, 63);
						self.MenuCurrent[player].Draw(screen, nextPos, buttonWidth, buttonHeight, design, nextPrimaryWeapon.IconPath);
					end
				},
				{
					Text = "Shield",
					TextOffset = Vector(0, -32),
					MiniButton = true,
					Height = 6,
					Hint = self.OffhandWeaponsText[player],
					TooltipPos = Vector(-12, 28),
					Design = 1,
					MultiSelect = {
						UpArrow = {
							Pos = Vector(-19, -20),
							Visible = false,
						},
						DownArrow = {
							Pos = Vector(-29, 35),
							Visible = false,
						}
					},
					UpPress = function()
						self.SelectedOffhandWeapons[player] = self.SelectedOffhandWeapons[player] + 1;
						if self.SelectedOffhandWeapons[player] >= #self.OffhandWeapons[player] then
							self.SelectedOffhandWeapons[player] = 0;
						end

						self:ReplaceOffHand(player);
						self:PlaySound("Scroll");
					end,
					DownPress = function()
						self.SelectedOffhandWeapons[player] = self.SelectedOffhandWeapons[player] - 1;
						if self.SelectedOffhandWeapons[player] < 0 then
							self.SelectedOffhandWeapons[player] = #self.OffhandWeapons[player] - 1;
						end

						self:ReplaceOffHand(player);
						self:PlaySound("Scroll");
					end,
					Update = function(buttonPos, buttonWidth, buttonHeight)
						local screen = self.Activity:ScreenOfPlayer(player);

						-------  ABOVE  -------
						local prevSelect = (self.SelectedOffhandWeapons[player] + 1) % #self.OffhandWeapons[player] + 1;
						local prevOffHand = self.OffhandWeapons[player][prevSelect];

						local design = 1;
						if prevOffHand.MetRequirements == false then
							design = 3;
						end

						local prevPos = buttonPos + Vector(0, -63);
						self.MenuCurrent[player].Draw(screen, prevPos, buttonWidth, buttonHeight, design, prevOffHand.IconPath);

						-------  BELOW  -------
						local nextSelect = (self.SelectedOffhandWeapons[player] - 1) % #self.OffhandWeapons[player] + 1;
						local nextOffHand = self.OffhandWeapons[player][nextSelect];

						local design = 1;
						if nextOffHand.MetRequirements == false then
							design = 3;
						end

						local nextPos = buttonPos + Vector(0, 63);
						self.MenuCurrent[player].Draw(screen, nextPos, buttonWidth, buttonHeight, design, nextOffHand.IconPath);
					end
				},
				{
					Text = "TO\nBATTLE!",
					Pos = Vector(-50, 20),
					TextOffset = Vector(0, -8),
					Hint = "Start Game",
					TooltipPos = Vector(-15, 28),
					Height = 6,
					Width = -90,
					OnPress = function()
						self.LockedIn[player] = not self.LockedIn[player];
						self:PlaySound(self.LockedIn[player] and "To Battle" or "Close");
					end
				},
			}
		}
	};

	-- Only the navigator have this
	if player == self.GameNav then
		table.insert(data.Main.Buttons, 1, {
			Text = "Play",
			Hint = "Campaign, Challenges",
			OnPress = function()
				self:MenuOnMenuChange(player, "Gamemodes", 1);
			end,
			RightPress = function()
				self:MenuOnMenuChange(player, "Gamemodes", 1);
			end
		});

		table.insert(data.Main.Buttons, 2, {
			Text = "Multiplayer",
			MetRequirements = self.PlayerCount > 1,
			BigHint = "\xC2 Fun with Friends! \xC5",
			OnPress = function()
				self:MenuOnMenuChange(player, "Gamemodes");
			end
		});

		table.insert(data.Main.Buttons, 3, {
			Text = "Settings",
			Hint = "Change preferences to your liking.",
			OnPress = function()
				self:MenuOnMenuChange(player, "Settings");
			end
		});

		data.Settings = {
			Offset = Vector(0, 30),
			Mode = "Vertical",
			Buttons = {}
		};

		-- On/off switches. To add one, give it a default in Data/Game.lua and a line here
		for _, setting in ipairs({
			{ Name = "SkipCutscenes", Text = "Skip cutscenes", Hint = "Go straight into the fight, without\nthe run and the look around the map." }
		}) do
			local text = {};
			local function showState()
				text[1] = setting.Text .. ": " .. (self.SaveLoadSystem.Settings[setting.Name] and "ON" or "OFF");
			end
			local function switch()
				self.SaveLoadSystem.Cache.Settings[setting.Name] = not self.SaveLoadSystem.Settings[setting.Name];
				self.SaveLoadSystem:SaveSettings();
				showState();
				self:PlaySound("Scroll");
			end
			showState();
			table.insert(data.Settings.Buttons, {
				Text = text,
				Hint = setting.Hint,
				Width = 15,
				OnPress = switch,
				LeftPress = switch,
				RightPress = switch
			});
		end

		table.insert(data.Settings.Buttons, {
			Text = "Go Back",
			Hint = "Your settings are already saved.",
			OnPress = function()
				self:MenuOnMenuChange(player, "Main");
			end
		});

		data.Gamemodes = {
			Offset = Vector(150, 30),
			Mode = "Vertical",
			Buttons = {
				{
					Text = "Campaign",
					Hint = "Travel through various stages\nSpread your glory!",
					Width = -90,
					LeftPress = function()
						self:MenuOnMenuChange(player, "Main");
					end,
					RightPress = function()
						self.Gamemode = "campaign";

						self:ShowActors();
						self:MenuOnMenuChange(player, "LevelSelect", 1);
					end
				},
				{
					Text = "Challenges",
					Hint = "Test your might",
					Width = -90,
					LeftPress = function()
						self:MenuOnMenuChange(player, "Main");
					end,
					RightPress = function()
						self.Gamemode = "challenge";
						self:ShowActors();
						self:MenuOnMenuChange(player, "LevelSelect", 1);
					end
				},
				{
					Text = "Sandbox",
					Hint = "Your rules, your weapons. Figure it out",
					Width = -90,
					LeftPress = function()
						self:MenuOnMenuChange(player, "Main");
					end,
					RightPress = function()
						self.Gamemode = "sandbox";
						self:ShowActors();
						self:MenuOnMenuChange(player, "LevelSelect", 1);
					end
				},
			}
		};

		data.LevelSelect = {
			Offset = Vector(400, 30),
			Mode = "Vertical",
			ScrollTargetPos = Vector(1370, 960),
			SelectedIndex = 0,
			ShiftDistance = 73,
			OriginalOffsetY = 30,
			Buttons = {}
		};

		local levels = table.Copy(ValianceMasterList.Maps);
		for i = 1, #levels do
			local level = levels[i];
			local button = {
				Text = level.DisplayName,
				IsLevel = true,
				Preview = level.Preview,
				MetRequirements = true,
				TooltipPos = Vector(-5, 25),
				MultiSelect = {
					UpArrow = {
						Pos = Vector(-50, -30),
						Visible = false,
					},
					DownArrow = {
						Pos = Vector(-60, 45),
						Visible = false,
					}
				},
				LeftPress = function()
					self.MenuCurrent[player].Offset.Y = self.MenuCurrent[player].OriginalOffsetY;
					self.MenuCurrent[player].SelectedIndex = 0;

					-- We need to readd the removed actor so that we can add them back properly
					for i, actor in ipairs(self.MenuActor) do
						self.MenuActor[i] = MovableMan:RemoveActor(actor);
					end

					self:MenuOnMenuChange(player, "Gamemodes");
				end,
				RightPress = function()
					self.MapToLoad = level;
					self.MenuCurrent[player].SelectedIndex = i - 1;
					self:MenuOnMenuChange(player, "LevelInfo", 1);
					self:MenuOnMenuChange_OtherPlayers("LevelInfo", -1);
				end,
				UpPress = function()
					if self.MenuCurrentButton[player] ~= 0 then
						self.MenuCurrent[player].Offset.Y = self.MenuCurrent[player].Offset.Y + self.MenuCurrent[player].ShiftDistance;
					else
						self.MenuCurrent[player].Offset.Y = self.MenuCurrent[player].Offset.Y - (self.MenuCurrent[player].ShiftDistance * (#self.MenuCurrent[player].Buttons - 1));
					end
				end,
				DownPress = function()
					if (self.MenuCurrentButton[player] + 1) == #self.MenuCurrent[player].Buttons then
						self.MenuCurrent[player].Offset.Y = self.MenuCurrent[player].Offset.Y + (self.MenuCurrent[player].ShiftDistance * (#self.MenuCurrent[player].Buttons - 1));
					else
						self.MenuCurrent[player].Offset.Y = self.MenuCurrent[player].Offset.Y - self.MenuCurrent[player].ShiftDistance;
					end
				end,
				Update = function()
					local levelInfo = self.MenuData[player].LevelInfo;
					local screen = self.Activity:ScreenOfPlayer(player);

					local pos = self.MenuPos[player] + levelInfo.Offset - Vector(195, 98);
					local textWidth = self.HUD:CalculateTextWidth(level.DisplayName, "White");
					self.HUD:DrawText(screen, pos, level.DisplayName, "White");
					drawText(screen, pos + Vector(70, 20), level.Description, true, 1);

					local pos2 = pos + Vector(200, 15);
					drawText(screen, pos2, "FOES", false, 1);

					for preset, enemyTable in pairs(level.Enemies) do
						local count = #enemyTable;
						local name = preset:gsub(".+/", "");
						drawText(screen, pos2 + Vector(0, 12), count .. "x " .. name, true, 1);
					end

					for i, button in ipairs(levelInfo.Buttons) do
						local buttonWidth = 0;
						local buttonHeight = 0;
						local buttonPos = Vector();

						if button.MiniButton then

							buttonWidth = 39;
							buttonHeight = 28.9;
							buttonPos = self.MenuPos[player] + levelInfo.Offset + Vector(-90, levelInfo.PerRowPosY or 40);

						else
							buttonWidth = 25 + 6 * 20;
							buttonHeight = 28.9;
							buttonPos = self.MenuPos[player] + levelInfo.Offset;
						end

						if button.Width then buttonWidth = buttonWidth + button.Width; end
						if button.Height then buttonHeight = buttonHeight + button.Height; end
						if button.Pos then buttonPos = buttonPos + button.Pos; end

						local dist = levelInfo.Dist or nil;

						if levelInfo.Mode == "Vertical" then

							buttonPos = buttonPos + Vector(
							(dist and dist.X or 0),
							(buttonHeight + (dist and dist.Y or 20)) * (i - 1)
							);

						elseif levelInfo.Mode == "Horizontal" then

							buttonPos = buttonPos + Vector((buttonWidth * 1.25 + 20) * ((i - #levelInfo.Buttons * 0.5) - 0.5), 0);

						elseif levelInfo.Mode == "Rows" then

							local perRow = levelInfo.PerRow;
							local row = math.floor((i - 1) / perRow);
							local j = ((i - 1) % perRow) - (levelInfo.PerRowPosX or 0.5);

							buttonPos = buttonPos + Vector(
							((dist and dist.X or buttonWidth) * 1.25 + 20) * j,
							(buttonHeight + 20) * row + (dist and dist.Y or 0)
							);
						end

						local design = button.Design or 1;

						if button.MetRequirements == false then
							design = 3;
						end

						self:MenuDrawBox(player,
						buttonPos + Vector(buttonWidth * -0.5, buttonHeight * -0.5),
						buttonPos + Vector(buttonWidth * 0.5, buttonHeight * 0.5),
						selected,
						design,
						button);

						if i == 1 then
							local icon = self.Warriors[player][self.SelectedWarriors[player] + 1].IconPath;
							if icon then
								drawBitmap(screen, buttonPos, icon, 0);
							end
						end
						if i == 2 then
							local icon = self.PrimaryWeapons[player][self.SelectedPrimaryWeapons[player] + 1].IconPath;
							if icon then
								drawBitmap(screen, buttonPos, icon, 0);
							end
						end
						if i == 3 then
							local icon = self.OffhandWeapons[player][self.SelectedOffhandWeapons[player] + 1].IconPath;
							if icon then
								drawBitmap(screen, buttonPos, icon, 0);
							end
						end

						local buttonText = type(button.Text) == "table" and button.Text[1] or button.Text;
						drawText(screen, buttonPos + Vector(0, -8) + (button.TextOffset or Vector()), buttonText, false, 1);
					end
				end
			};
			
			table.insert(data.LevelSelect.Buttons, button);
		end
	end

	if self.PlayerCount > 1 then
		for name, menu in pairs(data) do
			if menu.Text then
				-- The button stays right below the text
			elseif self.PlayerCount == 2 then
				menu.Offset.Y = menu.Offset.Y * 4;
				if name == "LevelSelect" then
					menu.OriginalOffsetY = 120;
					menu.ScrollTargetPos = Vector(1370, 990);
				end
			elseif self.PlayerCount > 2 then
				menu.Offset.Y = menu.Offset.Y * 4;
				if name == "LevelSelect" then
					menu.OriginalOffsetY = 120;
					menu.ScrollTargetPos = Vector(1370, 990);
				end
			end
		end
	end
	return data;
end

function menu:MenuDrawBox(player, posA, posB, selected, design, button)
	local screen = self.Activity:ScreenOfPlayer(player);
	posA, posB = wholePixels(posA), wholePixels(posB);

	local colors;

	if selected then
		colors = self.MenuDrawBoxColors[design].Selected;
	else
		colors = self.MenuDrawBoxColors[design].Normal;
	end

	local arrowColor = 251;

	PrimitiveMan:DrawBoxFillPrimitive(screen, posA, posB, colors[1]);
	PrimitiveMan:DrawBoxPrimitive(screen, posA, posB, colors[4]);
	PrimitiveMan:DrawBoxPrimitive(screen, posA + Vector(-1, -1), posB + Vector(1, 1), colors[3]);
	PrimitiveMan:DrawBoxPrimitive(screen, posA + Vector(-1, -1) * 2, posB + Vector(1, 1) * 2, colors[2]);
	PrimitiveMan:DrawBoxPrimitive(screen, posA + Vector(-1, -1) * 3, posB + Vector(1, 1) * 3, colors[4]);
	PrimitiveMan:DrawBoxFillPrimitive(screen, posA + Vector(-1, -1), posA + Vector(-2, -2), colors[5]);

	PrimitiveMan:DrawBoxFillPrimitive(screen,
	Vector(posB.X, posA.Y) + Vector(1, -1),
	Vector(posB.X, posA.Y) + Vector(2, -2),
	colors[5]);

	PrimitiveMan:DrawBoxFillPrimitive(screen,
	Vector(posA.X, posB.Y) + Vector(-1, 1),
	Vector(posA.X, posB.Y) + Vector(-2, 2),
	colors[5]);

	PrimitiveMan:DrawBoxFillPrimitive(screen,
	posB + Vector(1, 1),
	posB + Vector(2, 2),
	colors[5]);

	if selected then
		local factor = math.sin(self.MenuSelectAnimationFactor[player] * math.pi * 0.5);
		local center = (posA.Y + posB.Y) * 0.5;

		-- Left
		PrimitiveMan:DrawTriangleFillPrimitive(screen,
		Vector(posA.X - 15 * factor, center - 5 * factor),
		Vector(posA.X - 15 * factor, center + 5 * factor),
		Vector(posA.X - 10 * factor, center),
		arrowColor);

		-- Right
		PrimitiveMan:DrawTriangleFillPrimitive(screen,
		Vector(posB.X + 15 * factor, center - 5 * factor),
		Vector(posB.X + 15 * factor, center + 5 * factor),
		Vector(posB.X + 10 * factor, center),
		arrowColor);


		if button and button.MultiSelect then

			if button.MultiSelect.UpArrow.Visible then
				local x = button.MultiSelect.UpArrow.Pos.X;
				local y = button.MultiSelect.UpArrow.Pos.Y;
	
				PrimitiveMan:DrawTriangleFillPrimitive(screen,
				Vector(posB.X + x, center + y - 5 * factor),
				Vector(posB.X + x - 10, center + y-  5 * factor),
				Vector(posB.X + x - 5, center + y - 10 * factor),
				arrowColor);
			end

			if button.MultiSelect.DownArrow.Visible then
				local x = button.MultiSelect.DownArrow.Pos.X;
				local y = button.MultiSelect.DownArrow.Pos.Y;
	
				PrimitiveMan:DrawTriangleFillPrimitive(screen,
				Vector(posB.X + x, center + y - 10 * factor),
				Vector(posB.X + x + 10, center + y - 10 * factor),
				Vector(posB.X + x + 5, center + y - 5 * factor),
				arrowColor);
			end
		end
	end
end

--[[---------------------------------------------------------
	Name: MenuOnMenuChange( Player, NewMenu, History )
	Desc: When changing menus, we do a variety of things in a specific order.
			1. Set the current selected button to be the first button.
			2. if history is applicable, grab the last menu name first before checking the specified history option.
			2.5. Check if the last menu already exists to prevent duplicates or issues.
			3. Do things for a specific new menu that we are entering.
			4. Finally we set the current menu to the new menu.
	Usage: Provide a valid player, NewMenu string, History type.
-----------------------------------------------------------]]
function menu:MenuOnMenuChange(player, newMenu, history)

	if self.MenuData[player][newMenu] == nil then
		ExtensionMan.print_warn(newMenu .. " Doesn't exist");
		return;
	end

	if player == self.GameNav then
		local depth = {Main = 0, Gamemodes = 1, Credits = 1, LevelSelect = 2, LevelInfo = 3};
		local current = 0;
		for menuName, menu in pairs(self.MenuData[player]) do
			if self.MenuCurrent[player] == menu then
				current = depth[menuName] or 1;
			end
		end
		self:PlaySound((depth[newMenu] or 1) > current and "Open" or "Close");
	end

	self.MenuCurrentButton[player] = 0;

	if history ~= nil then
		local lastMenu = "";
		for menuName, menu in pairs(self.MenuData[player]) do
			if self.MenuCurrent[player] == menu then
				lastMenu = menuName;
				break;
			end
		end
		if history == 1 then -- Add to history
			if self.MenuHistoryExists[player][lastMenu] == nil then
				table.insert(self.MenuHistory[player], self.MenuCurrent[player]);
				self.MenuHistoryExists[player][lastMenu] = true;
			end
		elseif history == 0 then -- Remove from history
			if self.MenuHistoryExists[player][lastMenu] == true then
				table.remove(self.MenuHistory[player]);
				self.MenuHistoryExists[player][lastMenu] = false;
			end
		elseif history == -1 then -- Clear history
			self.MenuHistory[player] = {};
			self.MenuHistoryExists[player] = {};
		end
	end

	if newMenu == "Main" then
		self.Gamemode = "";
		self.MapToLoad = {};
		self.MenuHistory[player] = {};
		self.MenuHistoryExists[player] = {};
	elseif newMenu == "LevelInfo" then
		-- Pressing right also moves one button to the right, so start one earlier
		if player == self.GameNav and self.InputPress[player].Right then
			self.MenuCurrentButton[player] = -1;
		end
	elseif newMenu == "LevelSelect" then
		self.MenuCurrentButton[self.GameNav] = self.MenuData[self.GameNav].LevelSelect.SelectedIndex;
	end

	self.MenuCurrent[player] = self.MenuData[player][newMenu];
end
--[[---------------------------------------------------------
	Name: MenuOnMenuChange_OtherPlayers( NewMenu, History )
	Desc: Does the same as the regular function, but applies it to all players.
-----------------------------------------------------------]]
function menu:MenuOnMenuChange_OtherPlayers(newMenu, history)
	for otherPlayer = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(otherPlayer) and self.Activity:PlayerHuman(otherPlayer) then
			if otherPlayer ~= self.GameNav then
				self:MenuOnMenuChange(otherPlayer, newMenu, history);
			end
		end
	end
end

return menu;