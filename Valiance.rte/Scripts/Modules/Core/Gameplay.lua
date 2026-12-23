local gameplay = {};

function gameplay:Initialize(activity)
	self.Activity = activity;
	self.HUDHandler = self.Activity.HUDHandler;
	self.DEBUG = self.Activity.DEBUG;
	self.BASE_PATH = self.Activity.ModuleName .. "/";
	self.GameNav = self.Activity.menu.GameNav;
	self.MenuActor = self.Activity.playerActors;
end

function gameplay:Create(map, level, gamemode)
	MusicMan:ResetMusicState();
	self.Activity:ResetFakeBanner();
	self.Level = level;

	-- We do important checks to see if we can even play,
	local checks = {
		["PlayerSpawns()"] = self.Level.PlayerSpawns ~= nil,
	};

	-- Check if we passed everything to properly play
	local passed = true;
	for name, check in pairs(checks) do
		if check == false then
			passed = false;
			break;
		end
	end

	local function errorState()
		MusicMan:PlayDynamicSong("Generic Ambient Music");
		for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
			if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
				self.Activity:SetViewState(Activity.OBSERVE, player);
			end
		end
	end

	if not passed then
		ExtensionMan.print_notice("gameplay", "Your level is missing some propertys");

		for name, check in pairs(checks) do
			if check == false then
				ExtensionMan.print_warn(name);
			end
		end

		errorState();
		return;
	end

	ExtensionMan.print_notice("gameplay", "Setting up Data");

	-- This is for the levels to use, since levels only need certain amount of data any way
	self.Data = {}; -- Levels use this for read / doing stuff
	self.Map = map;
	self.Data.Map = table.Copy(map); -- We copy it so we don't mess up the original map data
	ExtensionMan.print_notice("gameplay", "Getting map data: " .. self.Data.Map.DisplayName);

	-- Information for game

	self.Data.Gamemode = gamemode;

	-- This is because you always start with one team, and modified if playing multiplayer
	-- It will not count extra CPU because there can only be one CPU
	-- Unless I am missing something and you CAN add multiple CPU's but I don't know how so we do this for now
	self.Data.ActiveTeams = {};
	-- Store the amount of teams for win conditions
	self.Data.WinnerTeam = {};
	-- View the actor that won on said team at random
	self.Data.VictorCamera = {};
	-- View the actor that just died
	self.Data.DeathCameraActive = false;

	-- Just for incase, make sure we are fighting an actual team
	if self.Data.Gamemode == "campaign" or self.Data.Gamemode == "challenge" then
		self.Activity.CPUTeam = 1;
		self.Data.ActiveTeams[self.Activity.CPUTeam] = true;

		self.Data.WinnerTeam[self.Activity.CPUTeam] = {
			Victory = false
		};
	end

	self.Data.CPUTeam = self.Activity.CPUTeam;
	self.Data.CPUPlayer = {}; -- AHuman() Stores the amount of CPU actors for the game
	self.Data.CPUSkills = {}; -- float Melee skills from the level still to be handed over, by UniqueID
	self.Data.CPUIsDead = {}; -- bool See if the CPU is truely dead
	self.Data.CPUCount = 0; -- This keeps track based on CPUPlayers that are left
	self.Data.CPUDeathCount = 0; -- This is to eventually equal to the amount of TotalCPU
	self.Data.TotalCPU = 0; -- Total CPU's so that if the CPUDeathCount reaches this, we are at the end
	self.Data.CPUAllowed = false; -- Modified by gamemode

	self.Data.PlayerCount = self.Activity.PlayerCount; -- Store the amount of players for losses

	-- Positions to place each actor
	self.Data.Spawns = {}; -- Vector() This gets overwritten by level

	self.Data.MatchEnded = false; -- Whether the match has ended.

	self.Data.RoundTimer = Timer(); -- Time since the match has started.  This way music can be set and AI can be told to stay in place.

	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);
			if not self.Data.ActiveTeams[team] then
				self.Data.ActiveTeams[team] = true;

				self.Data.WinnerTeam[team] = {
					Victory = false
				};
			end
		end
	end

	-- Information per player
	self.Data.Player = {}; -- AHuman() Current Actor
	self.Data.Spawns = {}; -- Vector() Actor Location
	self.Data.IsDead = {}; -- Bool

	self.Data.IntroStage = 0; -- 0 Players | 1 CPU | 2 Middle of scene

	-- Store the amount of actors that are on the winning side
	self.TeamActors = {};

	-- During Setup
	self.RoundSetup = false; -- What happens pre game
	self.RoundStart = false; -- Whether the round has started.
	self.SetupTimer = Timer(); -- Amount of time to setup before starting
	self.SetupTimer:SetSimTimeLimitMS(10000);
	self.RestartTimer = Timer(); -- Amount of time till we start again
	self.RestartTimer:SetSimTimeLimitMS(10000);
	self.IntroSequence = false; -- This is so that we can create a pan event once

	self.SetToRestart = false; -- When it's time to restart the round, used until it's over

	self.SlowMotionTimer = Timer(); -- Timer for when a actor dies
	self.OriginalTimeScale = TimerMan.TimeScale;
	self.OriginalDeltaTimeSecs = TimerMan.DeltaTimeSecs;

	--[[---------------------------------------------------------
		Name: CreateCPU( Preset, Info (Table) )
		Desc: Creates a enemy actor and stores it in CPUPlayer
			returns the latest index from the table
		Table_Args:
					Pos Vector()
					IsHFlipped Bool
					Primary String
					OffHand String
					Skill Float
					MaxHealth Number
	------------------------------------------------------------]]
	function self.Data:CreateCPU(preset, info)

		local actor = CreateAHuman(preset);
		actor.Pos = info.Pos;
		actor.Team = self.CPUTeam;
		actor.HFlipped = info.IsHFlipped;

		-- Set special actor propertys
		actor.Health = info.MaxHealth;
		actor.MaxHealth = info.MaxHealth;

		if info.Skill then
			self.CPUSkills[actor.UniqueID] = info.Skill;
	
			actor.FGArm.GripStrength = math.max(actor.FGArm.GripStrength, actor.FGArm.GripStrength * (info.Skill * 5));
			actor.BGArm.GripStrength = math.max(actor.BGArm.GripStrength, actor.BGArm.GripStrength * (info.Skill * 5));	
		end

		gameplay:NeverGib(actor);

		if info.Primary then
			ValianceMasterList.GivePrimary(actor, info.Primary, true, gameplay.PrepareWeapon);
		end

		if info.OffHand then
			local device = CreateHeldDevice(info.OffHand);
			gameplay:NeverGib(device);
			actor:AddInventoryItem(device);
			actor:EquipShieldInBGArm();
		end

		actor.MissionCritical = true;
		table.insert(self.CPUPlayer, actor);
		table.insert(self.CPUIsDead, false);

		ExtensionMan.print_done("Creating CPU actor");

		return #self.CPUPlayer;
	end

	function self.Data:SpawnCPU(i)
		if self.CPUPlayer[i] then
			local actor = self.CPUPlayer[i];
			MovableMan:AddActor(actor);
			self.CPUCount = self.CPUCount + 1;
			ExtensionMan.print_done("Spawning CPU actor");
			return true;
		end

		return false;
	end

	ExtensionMan.print_done("Gameplay Data");

	local totalCPU = 0;
	for preset, enemyTable in pairs(self.Map.Enemies) do
		for i in ipairs(self.Map.Enemies[preset]) do
			totalCPU = totalCPU + 1;
		end
	end
	self.Data.TotalCPU = totalCPU;

	-- Setup player positions
	ExtensionMan.print_notice("gameplay", "Creating player spawn points");
	self.Level:PlayerSpawns(self.Data);

	if self.Data.Spawns ~= nil and type(self.Data.Spawns) ~= "table" then
		ExtensionMan.print_warn("Spawns is supposed to be a table!");
		errorState();
		return;
	elseif self.Data.Spawns == nil then
		ExtensionMan.print_warn("Spawns table is nil");
		errorState();
		return;
	end
	ExtensionMan.print_done("Level spawn points");

	-- Make a copy since we are going to be modifying it in certain conditions
	local spawns = table.Copy(self.Data.Spawns);

	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);

			if spawns.DistanceBetweenPlayers then
				self.Data.Spawns[player] = spawns.Pos + Vector((player * spawns.DistanceBetweenPlayers), 0);
			elseif spawns.Random then
					local i = table.Random(spawns.Random);
					local pos = spawns.Random[i];
					self.Data.Spawns[player] = pos;
					table.remove(spawns.Random, i);
			elseif spawns.Static then
				local pos = spawns[player];
				self.Data.Spawns[player] = pos;
			end

			self.Data.IsDead[player] = false;

			local presetName = self.MenuActor[player + 1].PresetName;
			local primary = self.MenuActor[player + 1].Primary;
			local offHand = self.MenuActor[player + 1].OffHand;
			self:CreatePlayer(player, presetName, team, primary, offHand);
		end
	end

	if self.Level.Create then
		self.Level:Create(self.Data);
		ExtensionMan.print_notice("gameplay", "Creating the level");
	end

	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			self.Activity:SetViewState(Activity.NORMAL, player);
		end
	end

	ExtensionMan.print_done(self.Map.DisplayName .. " setup");

	ExtensionMan.print_notice("gameplay", "Setting up Round");

	self.Activity:HideHud(false); self.Activity.shouldShowHud = true;
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);
			self.HUDHandler:SetCinematicBars(team, not self.Activity.saveLoadSystem.Settings.SkipCutscenes, 100);
		end
	end
end

function gameplay:NeverGib(att)
	att.GibWoundLimit = 999;
	att.MissionCritical = true;
	for part in att.Attachables do
		part.GibWoundLimit = 999;
		part.MissionCritical = true;
		self:NeverGib(part);
	end
end

-- Weapons shouldn't break in a match, except for thrown ones, which are supposed to
function gameplay.PrepareWeapon(device)
	if not IsThrownDevice(device) then
		gameplay:NeverGib(device);
	end
end

function gameplay:Update()

	self:CenterCameras();

	-- Game has is restarting so we prevent everything from running
	if self.SetToRestart then self:Restart(); return end;

	-- This is so we don't worry about things running when they aren't supposed to.
	if not self.RoundSetup then
		-- What we are doing during the Setup
		if not self.SetupTimer:IsPastSimTimeLimit() then

			if not self.IntroSequence then

				local function spawnPlayers()
					for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
						if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
							self:SpawnPlayer(self.Data.Player[player]);

							ExtensionMan.print_done("Spawning (Player: " .. player .. ") actor ");
						end
					end
					self.Data.IntroStage = 1;
				end

				local function spawnCPU()
					if self.Data.Gamemode == "campaign" or self.Data.Gamemode == "challenge" then
						self.Data:SpawnCPU(1);
					end
					self.Data.IntroStage = 2;
				end

				local function setupFinished()
					self.RoundSetup = true;
					self.Data.CPUPlayer[1]:GetController().InputMode = Controller.CIM_AI;
					ExtensionMan.print_done("Round setup");
				end

				local playerPos = self.Data.Player[0].Pos;
				local cpuPos = self.Data.CPUPlayer[1].Pos;
				self.Data.CPUPlayer[1]:GetController().InputMode = Controller.CIM_DISABLED;
				local centerScene = Vector(SceneMan.SceneWidth, SceneMan.SceneHeight) * 0.5;

				if self.Activity.saveLoadSystem.Settings.SkipCutscenes then
					spawnPlayers();
					spawnCPU();
					setupFinished();
					-- Start on the players, instead of gliding over from where the view was
					for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
						if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
							self.Activity:SetViewState(Activity.NORMAL, player);
							self.Activity:FollowWithCamera(player, self.Data.Player[player].Pos, 1);
						end
					end
				else
					self.HUDHandler:QueueCameraPanEvent(0, "ValianceIntroPan 0", centerScene, 1, 2000, false, true, false, spawnPlayers);

					self.HUDHandler:QueueCameraPanEvent(0, "ValianceIntroPan 1", playerPos, 1, 2000, false, true, false, spawnCPU);

					self.HUDHandler:QueueCameraPanEvent(0, "ValianceIntroPan 2", cpuPos, 1, 2000, false, true, false, setupFinished);
				end
				self.IntroSequence = true;
			end

			if self.Level.OnRoundSetup then
				self.Level:OnRoundSetup(self.Data);
			end
		else
			-- Mark that it's setup and that we shouldn't run this again after it's done.
			self.RoundSetup = true;
			ExtensionMan.print_done("Round setup");
		end
	else
		if not self.RoundStart then
			if self.Level.OnRoundStart then
				self.Level:OnRoundStart(self.Data);
			end
			for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
				if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
					local team = self.Activity:GetTeamOfPlayer(player);
					self.HUDHandler:SetCinematicBars(team, false, 100);
				end
			end
			self.Activity:HideHud(false); self.Activity.shouldShowHud = true;
			self.RoundStart = true;
			ExtensionMan.print_done("Round Start");
		end
	end

	-- Game hasn't started
	if not self.RoundStart then return end;
	-- Game has started

	if not self.Data.MatchEnded then
		if self.Data.Gamemode == "campaign" or self.Data.Gamemode == "challenge" then
			self:UpdateCPUList();
		elseif self.Data.Gamemode == "sandbox" then
			if self.Data.CPUAllowed then
				self:UpdateCPUList();
			end
		end

		self:UpdatePlayerList();

		if self.Level.Update then
			self.Level:Update(self.Data);
		end
		self:WinConditions();
	end

	if self.Data.MatchEnded then
		self:OnEnd();
	end
end

-- Keeps each living fighter in the middle of their screen. The game itself looks ahead to where you aim even when you're just standing there,
-- so leave that out, and only look ahead as far as aiming a bow or gun does. Camera pans and dead players have their own view.
function gameplay:CenterCameras()
	if not self.Data or not self.Data.Player then return end;
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		local actor = self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) and self.Data.Player[player];
		if actor and self.Activity:GetViewState(player) == Activity.NORMAL and MovableMan:ValidMO(actor) then
			-- So that riding a horse doesn't move the camera as well
			actor:SetNumberValue("Valiance_HasCamera", 1);
			local lookAhead = SceneMan:ShortestDistance(actor.Pos, actor.ViewPoint, SceneMan.SceneWrapsX);
			self.Activity:FollowWithCamera(player, actor.Pos + lookAhead:SetMagnitude(math.max(lookAhead.Magnitude - actor.AimDistance, 0)), 0.15);
		else
			self.Activity:StopCameraFollow(player);
		end
	end
end

function gameplay:OnEnd()
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);

			if self.Data.WinnerTeam[team].Victory == true then
				self.Activity:FakeBanner(player, "YELLOW", self.Activity.bannerTimer[player].Win, "VICTORY", GUIBanner.FLYBYRIGHTWARD);
			else
				self.Activity:FakeBanner(player, "RED", self.Activity.bannerTimer[player].Fail, "FAILED", GUIBanner.FLYBYLEFTWARD);
			end
		end
	end

	for team = Activity.TEAM_1, Activity.MAXTEAMCOUNT - 1 do
		if self.Data.ActiveTeams[team] == true then
			if self.Data.VictorCamera[team] == nil then
				if self.Data.WinnerTeam[team].Victory == false then
					local winnerActor = table.Random(self.TeamActors);
					self.Data.VictorCamera[team] = winnerActor.Pos;
				end
			end
		end
	end

	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);
			local screen = self.Activity:ScreenOfPlayer(player);

			if self.Data.WinnerTeam[team].Victory == false then
				CameraMan:SetScrollTarget(self.Data.VictorCamera[team], 0.12, screen);
			end
		end
	end

	local ctrl = self.Activity:GetPlayerController(self.GameNav);
	if ctrl:IsState(Controller.PRIMARY_ACTION) then
		self.Activity:StartActivity(self.Activity); --:sunglasses:
	else
		FrameMan:SetScreenText("Press FIRE/ACTIVATE to restart", self.Activity:ScreenOfPlayer(self.GameNav), 2000, -1, false);
	end

	if self.Level.OnEnd then
		self.Level:OnEnd(self.Data);
	end
end

function gameplay:Victory()
	if self.Level.OnVictory then
		self.Level:OnVictory(self.Data);
	end
end

function gameplay:WinConditions()
	if self.Data.Gamemode == "campaign" or self.Data.Gamemode == "challenge" then
		local failCount = 0; -- If it equals to all players then we truely lose
		for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
			if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
				if self.Data.IsDead[player] == true then
					failCount = failCount + 1;
				end
			end
		end
		if self.Data.CPUDeathCount == self.Data.TotalCPU then
			self:SetTeamVictory(0);
		elseif failCount == self.Data.PlayerCount then
			self:SetTeamVictory(1);
		end
	elseif self.Data.Gamemode == "sandbox" then
	end
end


-- Misc gameplay functions
function gameplay:UpdateCPUList()
	for i, actor in ipairs(self.Data.CPUPlayer) do
		if MovableMan:ValidMO(actor) then
			if not actor:IsDead() then
				-- The script that listens to this only gets added by the weapon once the actor is in the scene
				local skill = self.Data.CPUSkills[actor.UniqueID];
				if skill and actor:HasScript("0CompliSoundEmporium.rte/Scripts/MordhauMeleeAI.lua") then
					local varTable = {};
					varTable.varName = "skill";
					varTable.newValue = skill;
					actor:SendMessage("Mordhau_AIChangeVar", varTable);
					self.Data.CPUSkills[actor.UniqueID] = nil;
				end
				
				local closestEnemy = MovableMan:GetClosestEnemyActor(actor.Team, actor.Pos, 600, Vector());
				if closestEnemy then
					if actor.AIMode ~= Actor.AIMODE_BRAINHUNT then
						actor.AIMode = Actor.AIMODE_BRAINHUNT;
					end
				else
					if actor.AIMode ~= Actor.AIMODE_GOTO then
						actor.AIMode = Actor.AIMODE_GOTO;
						local player = table.Random(self.Data.Player);
						local playerPos = Vector(player.Pos.X, player.Pos.Y);
						actor:AddAISceneWaypoint(playerPos);
					end
					actor:GetController():SetState(Controller.MOVE_FAST, true);
				end
			else
				if self.Data.CPUIsDead[i] then
					if self.SlowMotionTimer:IsPastRealMS(2000) then
						self.Data.DeathCameraActive = false;
						TimerMan.TimeScale = self.OriginalTimeScale;
						TimerMan.DeltaTimeSecs = self.OriginalDeltaTimeSecs;
						self.Data.CPUDeathCount = self.Data.CPUDeathCount + 1;
						self.Data.CPUCount = self.Data.CPUCount - 1;
	
						if self.Data.Gamemode == "campaign" or self.Data.Gamemode == "challenge" then
							if self.Data.CPUCount == 0 and self.Data.CPUDeathCount ~= self.Data.TotalCPU then
								self.RestartTimer:Reset();
								self.SetToRestart = true;
							end
						elseif self.Data.Gamemode == "sandbox" then
						end
					else
						TimerMan.TimeScale = math.max(TimerMan.TimeScale - self.OriginalDeltaTimeSecs * 0.8, 0.1);
						TimerMan.DeltaTimeSecs = math.max(TimerMan.DeltaTimeSecs - self.OriginalDeltaTimeSecs * 0.15, self.OriginalDeltaTimeSecs * 0.05);
						for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
							if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
								local team = self.Activity:GetTeamOfPlayer(player);
								if not self.Data.DeathCameraActive then
									self.HUDHandler:QueueCameraPanEvent(team, "ValianceDeath", actor.Pos, 0.5, 1000, true, false, false);
									self.Data.DeathCameraActive = true;
								end
							end
						end
					end
				else
					self.SlowMotionTimer:Reset();
					self.Data.CPUIsDead[i] = true;
				end
			end
		end
	end
end

function gameplay:Restart()
	if self.RestartTimer:IsPastSimTimeLimit() then

		self.RoundSetup = false;
		self.SetupTimer:Reset();
		self.IntroSequence = false;
		self.RoundStart = false;
		self.Data.IntroStage = 0;
		self.Data.MatchEnded = false;
		self.Data.CPUCount = 0;

		for i = 1, #self.Data.CPUIsDead do
			if self.Data.CPUIsDead[i] then
				self.Data.CPUPlayer[i].ToDelete = true;
				table.remove(self.Data.CPUPlayer, i);
				table.remove(self.Data.CPUIsDead, i);
			end
		end
	
		for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
			if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
				local team = self.Activity:GetTeamOfPlayer(player);
				if not self.Data.IsDead[player] then
					self.Activity:SetViewState(Activity.OBSERVE, player);
					self.Data.Player[player] = MovableMan:RemoveActor(self.Data.Player[player]);
					self.Data.Player[player].Pos = self.Data.Spawns[player];
				end
			end
		end

		self.SetToRestart = false;
		self.RestartTimer:Reset();
	else
		--[[
		for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
			if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
				local team = self.Activity:GetTeamOfPlayer(player);
	
				if self.Data.WinnerTeam[team].Victory == true then
					self.Activity:FakeBanner(player, "YELLOW", self.Activity.bannerTimer[player].Win, "VICTORY", GUIBanner.FLYBYRIGHTWARD);
				else
					self.Activity:FakeBanner(player, "RED", self.Activity.bannerTimer[player].Fail, "FAILED", GUIBanner.FLYBYLEFTWARD);
				end
			end
		end
		]]
	end
end

function gameplay:UpdatePlayerList()
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerActive(player) and self.Activity:PlayerHuman(player) then
			local actor = self.Data.Player[player];
			if MovableMan:ValidMO(actor) and not actor:IsDead() then
				self.Activity:SetActorSelectCursor(actor.Pos, player);
				self.Activity:SetObservationTarget(actor.Pos, player);
			else
				if not self.Data.IsDead[player] then
					self.Activity:SetViewState(Activity.OBSERVE, player);
					self.Data.IsDead[player] = true;
				end
			end
		end
	end
end

function gameplay:CreatePlayer(player, presetName, team, primary, offHand)
	local actor = CreateAHuman(presetName);
	actor:AddToGroup("Brains");
	actor.Pos = self.Data.Spawns[player];
	actor.Team = team;
	actor.HUDVisible = self.DEBUG and false or true;
	actor.PieMenu = CreatePieMenu("Empty Pie Menu");

	actor:DisableScript("Base.rte/AI/HumanAI.lua");

	gameplay:NeverGib(actor);

	if primary then
		ValianceMasterList.GivePrimary(actor, primary, true, gameplay.PrepareWeapon);
	end

	if offHand then
		local device = CreateHeldDevice(offHand);
		gameplay:NeverGib(device);
		actor:AddInventoryItem(device);
		actor:EquipShieldInBGArm();
	end

	actor.MissionCritical = true;
	self.Data.Player[player] = actor;
	ExtensionMan.print_done("Creating (Player: " .. player .. ") actor");
end

function gameplay:SpawnPlayer(actor)
	MovableMan:AddActor(actor);
end

function gameplay:SetTeamVictory(team)
	self.Data.WinnerTeam[team].Victory = true;

	self.TeamActors = {};
	for actor in MovableMan.Actors do
		if actor.Team == team then
			table.insert(self.TeamActors, actor);
			actor:SendMessage("Valiance_Victory");
		end
	end

	self:Victory();
	self.Data.MatchEnded = true;
end

return gameplay;