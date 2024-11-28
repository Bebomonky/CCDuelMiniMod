local gameplay = {};

function gameplay:Initialize(activity)
	self.Activity = activity;
end

function gameplay:Create(map, level, gamemode)
	MusicMan:ResetMusicState();
	local BASE_PATH = self.Activity.ModuleName .. "/";

	-- This is for the levels to use, since levels only need certain amount of data any way
	self.Data = {};
	self.Data.Map = table.Copy(map);

	self.Map = map;
	self.Level = level;
	self.Data.Gamemode = gamemode;
	self.Data.CPU = self.Activity.CPUTeam;
	-- Positions to place each actor
	self.Data.PlayerPos = {}; -- This gets overwritten by level

	-- Scene Info
	self.Data.MatchEnded = false; -- Whether the match has ended.

	self.Data.RoundTime = Timer() --Time since the match has started.  This way music can be set and AI can be told to stay in place.

	self.Data.CampaignLevel = self.Map.CampaignLevel or false;
	self.Data.ChallengeLevel = self.Map.ChallengeLevel or false;

	-- During Setup
	self.Data.RoundSetup = false; -- What happens pre game
	self.Data.RoundStart = false; -- Whether the round has started.

	-- We do important checks to see if we can even play,
	local checks = {
		["Create()"] = self.Level.Create ~= nil,
		["Update()"] = self.Level.Update ~= nil,
		["PlayerPositions()"] = self.Level.PlayerPositions ~= nil,
	};

	-- Check if we passed everything to properly play
	local passed = true;
	for name, check in pairs(checks) do
		if check == false then
			passed = false;
			break;
		end
	end

	if passed then
		self.Level:Create(self.Activity, self.Data);

		ExtensionMan.print_done("Custom script for scene: " .. self.Map.SceneName);

		for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
			if self.Activity:PlayerHuman(player) then
				self.Activity:SetViewState(Activity.NORMAL, player);
			end
		end
	else
		ExtensionMan.print_notice("loading failed", "Your level is missing some propertys");

		for name, check in pairs(checks) do
			if check == false then
				ExtensionMan.print_warn(name);
			end
		end
		
		MusicMan:PlayDynamicSong("Generic Ambient Music");
		for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
			if self.Activity:PlayerHuman(player) then
				self.Activity:SetViewState(Activity.OBSERVE, player);
			end
		end
	end

	-- Information per player
	self.Data.GhostPlayer = {}; -- CreateActor() Camera
	self.Data.Actor = {}; -- AHuman() Current Actor
	self.Data.NewGameChar = {}; -- AHuman() Respawning
	self.Data.Spawns = {}; -- Vector() Actor Location
	self.Data.DisplaySpawns = {}; -- Vector() NEW Actor Location
	self.Data.IsDead = {}; -- Bool
	self.Data.RespawnTimer = {}; -- Timer()
	self.Data.WaitTimer = {}; -- Timer()
	self.Data.WaitCount = {}; -- Number

	self.Data.EnemyCount = 0;

	-- Setup player positions
	self.Level:PlayerPositions(self.Activity, self.Data);

	-- Make a copy since we are going to be modifying it in certain conditions
	local spawns = table.Copy(self.Data.PlayerPos);

	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);

			if spawns.Random then
				local i = math.random(1, #spawns.Random);
				local pos = spawns.Random[i];
				self.Data.Spawns[player] = pos;
				table.remove(spawns.Random, i);
			elseif spawns.Static then
				local pos = spawns[player];
				self.Data.Spawns[player] = pos;
			end

			self:SpawnActor(player, team, "Longsword");
		end
	end

	--TODO Check for CPU count in menu
end

function gameplay:Update()

	if self.Gamemode == "campaign" then

	elseif self.Gamemode == "challenge" then

	elseif self.Gamemode == "sandbox" then
		
	end

	if self.Level.Update then
		self.Level:Update();
	end

	self:WinConditions();
end

function gameplay:SpawnActor(player, team, device)
	-- Setup the actor.
	local actor = CreateAHuman("Soldier Light");
	actor:AddToGroup("Brains");
	actor.Pos = self.Data.Spawns[player];
	actor.Team = team;
	actor.PieMenu = CreatePieMenu("Empty Pie Menu");
	actor:AddInventoryItem(CreateHDFirearm(device));
	MovableMan:AddActor(actor);
	if team ~= self.CPU then
		self.Data.Actor[player] = actor;
	end

	if team == self.CPU then
		ExtensionMan.print_done("Creating CPU actor");
	else
		ExtensionMan.print_done("Creating (Player: " .. player .. ") actor");
	end
end

function gameplay:End()

end

function gameplay:Victory()

end

function gameplay:WinConditions()

end

return gameplay;