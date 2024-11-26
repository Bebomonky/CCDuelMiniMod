local gameplay = {};

function gameplay:Initialize(activity)
	self.Activity = activity;
end

function gameplay:Create(map, level, gamemode, hasCPU)
	MusicMan:ResetMusicState();
	local BASE_PATH = self.Activity.ModuleName .. "/";

	self.Map = map;
	self.Level = level;
	self.Gamemode = gamemode;
	self.CPU = self.Activity.CPUTeam;
	-- Positions to place each actor
	self.Positions = {};

	-- Scene Info
	self.MatchEnded = false; -- Whether the match has ended.

	self.RoundTime = Timer() --Time since the match has started.  This way music can be set and AI can be told to stay in place.

	-- During Setup
	self.RoundSetup = false; -- What happens pre game
	self.RoundStart = false; -- Whether the round has started.

	-- We do important checks to see if we can even play,
	local checks = {
		["CampaignLevel"] = self.Map.CampaignLevel ~= nil,
		["ChallengeLevel"] = self.Map.ChallengeLevel ~= nil,
		["Create()"] = self.Level.Create ~= nil,
		["Update()"] = self.Level.Update ~= nil,
		["SetupPositions"] = self.Map.SetupPositions ~= nil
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
		self.Positions = self.Map.SetupPositions(self.Activity);
		self.Level:Create(self.Activity);

		ExtensionMan.print_done("Custom script for scene: " .. self.Map.SceneName);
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
	self.GhostPlayer = {}; -- CreateActor() Camera
	self.GameChar = {}; -- AHuman() Current Actor
	self.NewGameChar = {}; -- AHuman() Respawning
	self.Spawns = {}; -- Vector() Actor Location
	self.DisplaySpawns = {}; -- Vector() NEW Actor Location
	self.IsDead = {}; -- Bool
	self.RespawnTimer = {}; -- Timer()
	self.WaitTimer = {}; -- Timer()
	self.WaitCount = {}; -- Number

	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self.Activity:PlayerHuman(player) then
			local team = self.Activity:GetTeamOfPlayer(player);

			if self.Gamemode == "campaign" then

			elseif self.Gamemode == "challenge" then

			elseif self.Gamemode == "sandbox" then
				if self.Positions.Random then
					local pos = self.Positions.Random[math.random(1, #self.Positions.Random)];
					self.Spawns[player] = pos;
				elseif self.Positions.Static then
					self.Spawns[player] = self.Positions.Static + (player * self.Positions.DistanceBetweenPlayers);
				end
			end
			self:CreateCharacter(player, team);
		end
	end

	hasCPU = true;
	if hasCPU then
		if self.Gamemode == "campaign" then

		elseif self.Gamemode == "challenge" then
	
		elseif self.Gamemode == "sandbox" then
			if self.Positions.Random then
				local pos = self.Positions.Random[math.random(1, #self.Positions.Random)];
				self.Spawns[self.CPU] = pos;
			elseif self.Positions.Static then
				self.Spawns[self.CPU] = self.Positions.Static + (player * self.Positions.DistanceBetweenPlayers);
			end

			self:CreateCharacter(-1, self.CPU);
		end
	end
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

function gameplay:CreateCharacter(player, team)
	-- Setup the actor.
	local actor = CreateAHuman("Soldier Light");
	actor.Pos = self.Spawns[player];
	actor.Team = team;
	actor.PieMenu = CreatePieMenu("Empty Pie Menu");
	actor:AddInventoryItem(CreateHDFirearm("Mordhau Longsword"))
	MovableMan:AddActor(actor);
	if team ~= self.CPU then
		self.GameChar[player] = actor;
	else
		-- TODO Better version of this crap.
		for other_actor in MovableMan.AddedActors do
			if actor.Team == self.CPU then
				if actor.AIMode ~= Actor.AIMODE_GOTO then
					if other_actor.UniqueID ~= actor.UniqueID and other_actor.Team ~= actor.Team then
						actor:AddAISceneWaypoint(other_actor.Pos);
						actor.AIMode = Actor.AIMODE_GOTO;
						break;
					end
				end
			end
		end
	end

	ExtensionMan.print_done("Character for player " .. player);
end

function gameplay:End()

end

function gameplay:Victory()

end

function gameplay:WinConditions()

end

return gameplay;