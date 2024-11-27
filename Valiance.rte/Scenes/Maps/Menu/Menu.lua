local menu = {};

function menu:Initialize(activity)
	self.Activity = activity;
	self.BASE_PATH = self.Activity.ModuleName .. "/";
	self.SaveLoadSystem = self.Activity.saveLoadSystem;
	self.Maps = self.Activity.maps;
	self.PlayerCount = self.Activity.PlayerCount;

	self.GameNav = Activity.PLAYER_1; -- Only one player at a time! Don't you dare add more!
	self:InitializeTables();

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
	self.MenuCurrent = {}; -- Current menu table from MenuData
	self.MenuPos = {}; -- Position for menu
	self.MenuCurrentButton = {}; -- Selected button for menu
	self.MenuSelectAnimationFactor = {};
	self.TempText = {}; -- Mainly for confirmations
	self.Tooltip = {}; -- Revealed when button hovering

	-- Designs
	self.MenuDrawBoxColors = {
		{	-- Default
			Normal = { 70, 76, 246, 245, 246 },
			Selected = { 110, 5, 5, 250, 247 }
		},
		{	-- Error
			Normal = { 248, 1, 249, 248, 249 },
			Selected = { 247, 13, 13, 250, 247 }
		}
	};

	self.MenuHistory = {}; --Keep a history on how to return backwards
end

function menu:Load()
	MusicMan:ResetMusicState();

	self.InitiateGame = false;

	self.CanReturn = true;

	--self.SaveLoadSystem:LoadSettings();

	-- Menu
	self.MenuFlybyAnimation = 0;
	self.MenuIntroFactor = 0;
	self.MenuOutroFactor = 0;

	local sceneHeightAdd = self.PlayerCount > 1 and 120 or 0;
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);
			local screen = self.Activity:ScreenOfPlayer(player);

			self.Activity:SetTeamFunds(0, team);

			self.LastInputVector[player] = Vector(0, 0);
			self.LastInputPress[player] = false;

			-- Menu

			self.MenuCenter[player] = Vector(SceneMan.SceneWidth, SceneMan.SceneHeight + sceneHeightAdd) * 0.5;
			self.MenuData[player] = self:BuildMenu(player);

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
						{ Vector(w, h),         Vector(1, h),         59 }, -- Bottom inner line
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
				Update = function(self, buttonPos, buttonWidth, hint, isSmall, w, h)
					--This is the greatest tooltip of all time
					if self.Tip == hint then
						local world_pos = buttonPos + Vector((buttonWidth / 2) + 20, 0);
						local size = Vector(w, h);

						self.DrawLine(1, screen, world_pos);

						self.DrawLine(2, screen, world_pos);

						local thickness = 1;
						PrimitiveMan:DrawBoxFillPrimitive(screen,
						world_pos - Vector(thickness, thickness),
						world_pos + size + Vector(thickness, thickness),
						70);
						
						PrimitiveMan:DrawBoxFillPrimitive(screen, world_pos, world_pos + size, 93);

						self.DrawLine(3, screen, world_pos);

						self.DrawLine(4, screen, world_pos);

						self.DrawLine(5, screen, world_pos);

						self.DrawLine(6, screen, world_pos);

						PrimitiveMan:DrawTextPrimitive(screen, world_pos + Vector((w / 2), isSmall and 3 or 0), self.Tip, isSmall, 1);
					else
						lines = self.Outlines(w, h);
						self.Tip = hint;
					end
				end
			};

		else
			CameraMan:SetScrollTarget(Vector(SceneMan.SceneWidth, SceneMan.SceneHeight + sceneHeightAdd) * 0.5, 1, player);
		end
	end
end

function menu:Update()
	self.MenuIntroFactor = math.min(self.MenuIntroFactor + TimerMan.DeltaTimeSecs * 0.3, 1);
	self.MenuFlybyAnimation = (self.MenuFlybyAnimation - TimerMan.DeltaTimeSecs * 3) % 2;

	if self.InitiateGame then
		self.MenuOutroFactor = math.min(self.MenuOutroFactor + TimerMan.DeltaTimeSecs, 3);
		if self.MenuOutroFactor > 2.60 then
			self.Activity:LaunchLevel(self.Maps["CaveCombat"], "sandbox");
			self.InitiateGame = false;
		end
		return;
	end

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
end

function menu:MenuLogic(screen, player)

	self.MenuPos[player] = self.MenuCenter[player]
	+ Vector(0, -FrameMan.PlayerScreenHeight * -1.5 * math.pow(1 - self.MenuIntroFactor, 3))
	+ Vector(0, FrameMan.PlayerScreenHeight * 1.1 * math.pow(self.MenuOutroFactor, 3));

	self:DrawBitmaps(screen, self.MenuPos[player]);

	self.Ctrl[player] = self.Activity:GetPlayerController(player);
	self.InputPress[player] = self.Ctrl[player]:IsState(Controller.PRIMARY_ACTION) -- Continue
	local inputVector = Vector(
		(self.Ctrl[player]:IsState(Controller.MOVE_RIGHT) and 1 or 0) - (self.Ctrl[player]:IsState(Controller.MOVE_LEFT) and 1 or 0),
		(self.Ctrl[player]:IsState(Controller.MOVE_DOWN) and 1 or 0) - (self.Ctrl[player]:IsState(Controller.BODY_JUMP) and 1 or 0)
	);

	self.JustPressed[player] = false;

	-- Just pressed signal!
	if self.LastInputPress[player] ~= self.InputPress[player] then
		self.LastInputPress[player] = self.InputPress[player];

		if self.InputPress[player] then
			self.JustPressed[player] = true;

			for i, button in ipairs(self.MenuCurrent[player].Buttons) do
				if i == (self.MenuCurrentButton[player] + 1) and button.OnPress then
					if button.Requirements == nil then
						button.OnPress();
					elseif button.Requirements ~= nil and button.Requirements == true then
						button.OnPress();
					end
				end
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
		if self.MenuCurrent[player].Mode == "Vertical" then
			if inputVector.Y ~= 0 then
				--self.MenuSoundMove:Play(-1);
				self.MenuCurrentButton[player] = (self.MenuCurrentButton[player] + inputVector.Y) % #self.MenuCurrent[player].Buttons;
				self.MenuSelectAnimationFactor[player] = 0;
			end
		elseif self.MenuCurrent[player].Mode == "Horizontal" then

			if inputVector.X ~= 0 then
				--self.MenuSoundMove:Play(-1);
				self.MenuCurrentButton[player] = (self.MenuCurrentButton[player] + inputVector.X) % #self.MenuCurrent[player].Buttons;
				self.MenuSelectAnimationFactor[player] = 0;
			end
		elseif self.MenuCurrent[player].Mode == "Rows" then
			if inputVector.X ~= 0 or inputVector.Y ~= 0 then
				--self.MenuSoundMove:Play(-1);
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

	-- Menu buttons
	for i, button in ipairs(self.MenuCurrent[player].Buttons) do
		local selected = i == (self.MenuCurrentButton[player] + 1);
		local selectFactor = math.sin(math.sin(self.MenuSelectAnimationFactor[player] * math.pi * 0.5) * math.pi * 0.5) * 0.5;

		local buttonWidth;
		local buttonHeight;
		local buttonPos;

		if button.IsLevel then
			buttonHeight = button.Height or 54;
			buttonWidth = button.Width or 88;
			buttonPos = self.MenuPos[player] + self.MenuCurrent[player].Offset + Vector(10, 10);

		elseif button.MiniButton then
			buttonHeight = self.MenuCurrent[player].ButtonHeight or 28.9;
			buttonWidth = self.MenuCurrent[player].ButtonWidth or 39;
			buttonPos = self.MenuPos[player] + self.MenuCurrent[player].Offset + Vector(-90, self.MenuCurrent[player].PerRowPosY or 40);

		else--if not (button.IsLevel and button.MiniButton) then

			buttonHeight = self.MenuCurrent[player].ButtonHeight or 28.9;
			buttonWidth = self.MenuCurrent[player].ButtonWidth or 25 + 6 * 20;
			buttonPos = self.MenuPos[player] + self.MenuCurrent[player].Offset;
		end

		if button.MiniButtonPos then
			buttonPos = self.MenuPos[player] + self.MenuCurrent[player].Offset + (button.MiniButtonPos or Vector());
		end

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
			buttonWidth = buttonWidth * (1 + 0.5 * selectFactor);

			CameraMan:SetScrollTarget(buttonPos, 0.2, player);
		end

		local design = 1;
		if button.Requirements ~= nil then
			if button.Requirements == false then
				design = 2;
			end
		end

		if button.IsLevel then
			if design ~= 2 then
				design = 3;
			end
			self:MenuDrawBox(player,
			buttonPos + Vector(buttonWidth * -0.5, buttonHeight * -0.5),
			buttonPos + Vector(buttonWidth * 0.5, buttonHeight * 0.5),
			selected,
			design);
		else
			self:MenuDrawBox(player,
			buttonPos + Vector(buttonWidth * -0.5, buttonHeight * -0.5),
			buttonPos + Vector(buttonWidth * 0.5, buttonHeight * 0.5),
			selected,
			design);
		end

		if not button.IsLevel then
			local buttonText = type(button.Text) == "table" and button.Text[1] or button.Text;
			PrimitiveMan:DrawTextPrimitive(screen, buttonPos + Vector(0, (button.TextOffsetY or -8)), buttonText, false, 1);
		end

		if selected then
			if button.Hint then
				local w, h = FrameMan:CalculateTextWidth(button.Hint, true), FrameMan:CalculateTextHeight(button.Hint, 0, true);
				self.Tooltip[player]:Update(buttonPos, buttonWidth, button.Hint, true, w + 5, h + 5);
			end
			if button.BigHint then
				local w, h = FrameMan:CalculateTextWidth(button.BigHint, false), FrameMan:CalculateTextHeight(button.BigHint, 0, false);
				self.Tooltip[player]:Update(buttonPos, buttonWidth, button.BigHint, false, w + 5, h);
			end
		end
	end

	if self.MenuCurrent[player] == self.MenuData[player].Credits then
		local lines = {};

		for i, line in ipairs(self.MenuCurrent[player].Text) do
			if i > self.MenuCurrent[player].TextScroll and #lines < self.MenuCurrent[player].TextScrollMaxLines then
				table.insert(lines, line);
			end
		end

		for i, line in ipairs(lines) do
			PrimitiveMan:DrawTextPrimitive(screen, self.MenuPos[player] + Vector(0, 15 + 14 * (i - 1)), line, false, 1);
		end
	end
end

function menu:DrawBitmaps(screen, menuPos)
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
					Hint = "Credits to everything that particpated in this mod!\n If you weren't credited let me know!",
					OnPress = function()
						self:MenuOnMenuChange(player, "Credits");
						self.MenuCurrent[player].TextScrollTimer:Reset();
					end
				},
			},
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
					Hint = "Use arrow keys (up | down) to scroll.",
					OnPress = function()
						self:MenuOnMenuChange(player, "Main");
					end,
				},
			}
		},
	};

	-- Only the navigator have this
	if player == self.GameNav then
		local button = {
			Text = "Play",
			Hint = "Campaign, Challenges",
			OnPress = function()
				self:MenuOnMenuChange(player, "NewGame");
			end
		};
		table.insert(data.Main.Buttons, 1, button);

		button = {
			Text = "Multiplayer",
			Requirements = self.PlayerCount > 1,
			BigHint = "\xC2 Fun with Friends! \xC5",
			OnPress = function()
				self:MenuOnMenuChange(player, "NewGame");
			end
		};
		table.insert(data.Main.Buttons, 2, button);

		button = {
			Text = "Settings",
			Hint = "Change preferences to your liking.",
			OnPress = function()
				self:MenuOnMenuChange(player, "Settings");
			end
		};
		table.insert(data.Main.Buttons, 3, button);

		data.NewGame = {
			Offset = Vector(0, 100),
			Mode = "Rows",
			PerRow = 2,
			Buttons = {
				{
					Text = "Go Back",
					Hint = "Go back",
					OnPress = function()
						self:MenuOnMenuChange(player, "Gamemodes");
					end,
				},
			}
		};

		data.Gamemodes = {
			Offset = Vector(0, 190),
			Mode = "Horizontal",
			Buttons = {
				{
					Text = "Go Back",
					Hint = "Go back",
					OnPress = function()
						self:MenuOnMenuChange(player, "NewGame");
					end,
				},
			}
		};
	end
	return data;
end

function menu:MenuDrawBox(player, posA, posB, selected, design)
	local screen = self.Activity:ScreenOfPlayer(player);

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

		PrimitiveMan:DrawTriangleFillPrimitive(screen,
		Vector(posA.X - 15 * factor, center - 5 * factor),
		Vector(posA.X - 15 * factor, center + 5 * factor),
		Vector(posA.X - 10 * factor, center),
		arrowColor);

		PrimitiveMan:DrawTriangleFillPrimitive(screen,
		Vector(posB.X + 15 * factor, center - 5 * factor),
		Vector(posB.X + 15 * factor, center + 5 * factor),
		Vector(posB.X + 10 * factor, center),
		arrowColor);
	end
end

function menu:MenuOnMenuChange(player, newMenu, addHistory, removeHistory)
	addHistory = addHistory or false;
	removeHistory = removeHistory or false;

	if self.MenuData[player][newMenu] == nil then
		ExtensionMan.print_warn(newMenu .. " Doesn't exist");
		return;
	end

	self.MenuCurrentButton[player] = 0;

	-- An extra layer so that it works with BlacklistedReturns table
	if addHistory then
		table.insert(self.MenuHistory, self.MenuCurrent);
	elseif removeHistory then
		table.remove(self.MenuHistory);
	end

	self.MenuCurrent[player] = self.MenuData[player][newMenu];
end

return menu;