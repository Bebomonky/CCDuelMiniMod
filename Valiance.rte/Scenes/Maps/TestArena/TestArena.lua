-- Lets you walk into a tournament ground and fight there, to try the maps out. The real campaign will have its own script.
ValianceTestArena = ValianceTestArena or {};

-- Everything below is counted from the corner of the 960 x 540 picture in the middle of the map
local CORNER = Vector(480, 270);
local WIDTH = 960;
local FLOOR = 432;

local GROUNDS = {
	["test-arena-1"] = {Herald = 10, Crowd = {{274, 264, "Peasant"}, {661, 264, "Peasant"}, {262, 282, "Peasant"}, {286, 282, "Peasant"}, {313, 282, "Peasant"}, {651, 282, "Peasant"}, {674, 282, "Peasant"}, {696, 282, "Peasant"}, {723, 282, "Peasant"}, {66, 240, "Commander"}, {900, 240, "Peasant"}}, Fronts = {{276, 296, "Plain"}, {684, 296, "Plain"}, {48, 257, "Tower Left"}, {912, 257, "Tower Right"}}},
	["test-arena-2"] = {Herald = 28, Crowd = {{268, 264, "Peasant"}, {665, 264, "Peasant"}, {787, 264, "Peasant"}, {431, 264, "Peasant"}, {455, 264, "Archer"}, {505, 264, "Peasant"}, {531, 264, "Peasant"}, {554, 264, "Archer"}, {135, 282, "Peasant"}, {184, 282, "Peasant"}, {234, 282, "Peasant"}, {255, 282, "Peasant"}, {309, 282, "Peasant"}, {654, 282, "Peasant"}, {675, 282, "Peasant"}, {699, 282, "Peasant"}, {727, 282, "Peasant"}, {747, 282, "Peasant"}, {775, 282, "Peasant"}, {796, 282, "Peasant"}, {824, 282, "Peasant"}, {396, 282, "Peasant"}, {418, 282, "Peasant"}, {493, 282, "Peasant"}, {514, 282, "Peasant"}, {537, 282, "Commander"}, {563, 282, "Archer"}, {66, 240, "Commander"}, {16, 240, "Peasant"}, {40, 240, "Peasant"}, {890, 240, "Peasant"}, {916, 240, "Peasant"}, {942, 240, "Peasant"}}, Fronts = {{174, 296, "Plain"}, {270, 296, "Plain"}, {690, 296, "Plain"}, {786, 296, "Plain"}, {432, 296, "Town"}, {528, 296, "Town"}, {48, 257, "Tower Left"}, {912, 257, "Tower Right"}}},
	["test-arena-3"] = {Herald = 47, Crowd = {{133, 264, "Peasant"}, {157, 264, "Peasant"}, {777, 264, "Peasant"}, {800, 264, "Peasant"}, {248, 264, "Crusader"}, {267, 264, "Archer"}, {320, 264, "Knight"}, {343, 264, "Crusader"}, {389, 264, "Commander"}, {569, 264, "Musketeer"}, {591, 264, "Knight"}, {640, 264, "Musketeer"}, {664, 264, "Musketeer"}, {692, 264, "Knight"}, {717, 264, "Archer"}, {458, 240, "Knight"}, {483, 240, "Commander"}, {506, 240, "Knight"}, {123, 282, "Peasant"}, {143, 282, "Peasant"}, {167, 282, "Peasant"}, {194, 282, "Peasant"}, {769, 282, "Peasant"}, {788, 282, "Peasant"}, {813, 282, "Peasant"}, {838, 282, "Peasant"}, {234, 282, "Archer"}, {258, 282, "Crusader"}, {282, 282, "Knight"}, {305, 282, "Commander"}, {331, 282, "Archer"}, {351, 282, "Crusader"}, {381, 282, "Knight"}, {403, 282, "Commander"}, {560, 282, "Knight"}, {582, 282, "Musketeer"}, {609, 282, "Musketeer"}, {632, 282, "Archer"}, {656, 282, "Knight"}, {679, 282, "Musketeer"}, {705, 282, "Musketeer"}, {729, 282, "Archer"}, {444, 258, "Commander"}, {471, 258, "Knight"}, {491, 258, "Crusader"}, {519, 258, "Knight"}, {66, 240, "Commander"}, {16, 240, "Peasant"}, {40, 240, "Peasant"}, {890, 240, "Peasant"}, {916, 240, "Peasant"}, {942, 240, "Peasant"}}, Fronts = {{158, 296, "Town"}, {802, 296, "Town"}, {270, 296, "Cloth"}, {366, 296, "Cloth"}, {594, 296, "Cloth"}, {690, 296, "Cloth"}, {480, 272, "Cloth"}, {48, 257, "Tower Left"}, {912, 257, "Tower Right"}}},
};
local FIGHTERS = {{"Peasant", "Peasant Fork"}, {"Crusader", "Greatsword"}, {"Commander", "Maul"}, {"Knight", "Longsword"}};
local START_OUTSIDE = 70; -- How far off the screen fighters start
local START_INSIDE = 300; -- How far in they walk before the fight begins
local EDGE = 114; -- Nobody gets closer to the towers than this once the drawbridges are up
local ENTRANCE_LIMIT = 15000; -- Start anyway if somebody is stuck on the way in
local GATE_TIME = 2300; -- The drawbridges are down by then
local CHAIN = {X = 92, Y = 296, Along = 80, Link = 3}; -- Where the chains leave the towers, and where they hold the bridge
local NEXT_FIGHT_DELAY = 4000;
local SHOUT_TIME = 2500;
local CLIMB_OUT = "Valiance.rte/Scenes/Maps/TestArena/ClimbOut.lua";
local WALK_IN = "Valiance.rte/Scenes/Maps/TestArena/WalkIn.lua";

local function At(x, y)
	return CORNER + Vector(x, y);
end

function ValianceTestArena:StartActivity()
	-- A map saved under a new name still works, it just has no crowd
	self.Ground = GROUNDS[SceneMan.Scene.PresetName] or {Crowd = {}, Fronts = {}};
	self.FightTimer = Timer();
	self.Round = 0;
	self.Fighters = {};
	self.Gates = {};
	for i, spot in ipairs(self.Ground.Crowd) do
		local watcher = CreateAHuman(spot[3], "Valiance.rte");
		watcher.Pos = At(spot[1], spot[2]);
		watcher.Team = Activity.NOTEAM;
		watcher.HFlipped = spot[1] > WIDTH / 2;
		watcher.PinStrength = 1000;
		watcher.HUDVisible = false;
		watcher.PlayerControllable = false;
		watcher.AIMode = Actor.AIMODE_NONE;
		watcher:GetController().InputMode = Controller.CIM_DISABLED;
		-- They stand behind the fence, so weapons go past them
		watcher.GetsHitByMOs = false;
		watcher.HitsMOs = false;
		for part in watcher.Attachables do
			part.GetsHitByMOs = false;
			part.HitsMOs = false;
		end
		-- As a particle: those are drawn behind the fighters, and nobody mistakes them for an opponent
		watcher.RestThreshold = -1;
		-- They only stand there, and a full crowd would slow the game down
		watcher:EnableOrDisableAllScripts(false);
		local capes = {};
		for part in watcher.Attachables do
			part:EnableOrDisableAllScripts(false);
			if string.find(part.PresetName, "Cape") then
				table.insert(capes, part);
			end
		end
		-- Capes hang by script, without it they stick out
		for _, cape in ipairs(capes) do
			watcher:RemoveAttachable(cape, false, false);
		end
		MovableMan:AddParticle(watcher);
		if i == self.Ground.Herald then
			self.Herald = watcher;
		end
	end
	-- After the crowd, so they cover their legs
	for _, spot in ipairs(self.Ground.Fronts) do
		local front = CreateMOSRotating("Tournament Front " .. spot[3], "Valiance.rte");
		front.Pos = At(spot[1], spot[2]);
		MovableMan:AddParticle(front);
	end
	self:StartEntrance();
end

function ValianceTestArena:PauseActivity() end

function ValianceTestArena:EndActivity() end

-- The drawbridges come with the gatehouses on the map
function ValianceTestArena:FindGates()
	for _, list in ipairs({MovableMan.Actors, MovableMan.AddedActors}) do
		for actor in list do
			if actor.PresetName == "Tournament Drawbridge" then
				table.insert(self.Gates, ToADoor(actor));
			end
		end
	end
end

function ValianceTestArena:DrawChains()
	for _, gate in ipairs(self.Gates) do
		if MovableMan:ValidMO(gate) and gate.Door then
			local left = gate.Pos.X < CORNER.X + WIDTH / 2;
			local from = At(left and CHAIN.X or WIDTH - CHAIN.X, CHAIN.Y);
			local along = gate.Door.Pos - gate.Pos;
			local chain = gate.Pos + along:SetMagnitude(CHAIN.Along) - from;
			local step = chain / math.max(1, math.floor(chain.Magnitude / CHAIN.Link));
			for i = 0, math.floor(chain.Magnitude / CHAIN.Link) - 1 do
				PrimitiveMan:DrawLinePrimitive(from + step * i, from + step * (i + 0.7), i % 2 == 0 and 249 or 251);
			end
		end
	end
end

function ValianceTestArena:SetGates(open)
	for _, gate in ipairs(self.Gates) do
		if MovableMan:ValidMO(gate) then
			gate:SetClosedByDefault(not open);
			if open then
				gate:OpenDoor();
			else
				gate:CloseDoor();
			end
		end
	end
end

function ValianceTestArena:Shout(text)
	self.ShoutText = text;
	self.ShoutTimer = Timer();
end

function ValianceTestArena:SpawnFighter(which, side)
	local fighter = CreateAHuman(which[1], "Valiance.rte");
	fighter.Pos = At(side == 1 and -START_OUTSIDE or WIDTH + START_OUTSIDE, FLOOR - 30);
	fighter.Team = side == 1 and Activity.TEAM_1 or Activity.TEAM_2;
	fighter.HFlipped = side == 2;
	fighter.PlayerControllable = false;
	fighter:AddInventoryItem(CreateHDFirearm(which[2], "Valiance.rte"));
	fighter.AIMode = Actor.AIMODE_SENTRY;
	-- Walked in by a script: the computer's own route finding hesitates on the drawbridges
	fighter:SetNumberValue("TournamentWalkTo", At(side == 1 and START_INSIDE or WIDTH - START_INSIDE, 0).X);
	fighter:AddScript(WALK_IN);
	MovableMan:AddActor(fighter);
	return fighter;
end

function ValianceTestArena:StartEntrance()
	for _, fighter in ipairs(self.Fighters) do
		if MovableMan:ValidMO(fighter) then
			fighter.ToDelete = true;
		end
	end
	self.Round = self.Round + 1;
	self.Fighting = false;
	self:SetGates(true);
	self.Fighters = {};
	self.EntranceTimer = Timer();
	self:Shout("Make way for the fighters!");
end

function ValianceTestArena:StartFight()
	self.Fighting = true;
	self:SetGates(false);
	self:Shout("Fight!");
	self.FightTimer:Reset();
	for _, fighter in ipairs(self.Fighters) do
		if MovableMan:ValidMO(fighter) then
			fighter:DisableScript(WALK_IN);
			fighter.PlayerControllable = true;
		end
	end
	if MovableMan:ValidMO(self.Fighters[2]) and MovableMan:ValidMO(self.Fighters[1]) then
		self.Fighters[2].PlayerControllable = false;
		self.Fighters[2]:SetNumberValue("TournamentFloor", At(0, FLOOR).Y);
		self.Fighters[2]:AddScript(CLIMB_OUT);
		self.Fighters[2].AIMode = Actor.AIMODE_GOTO;
		self.Fighters[2]:AddAIMOWaypoint(self.Fighters[1]);
	end
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self:PlayerActive(player) and self:PlayerHuman(player) and MovableMan:ValidMO(self.Fighters[1]) then
			self:SwitchToActor(self.Fighters[1], player, Activity.TEAM_1);
			break;
		end
	end
end

-- An invisible wall: the fence is low enough to climb
function ValianceTestArena:KeepInside(fighter)
	local left, right = CORNER.X + EDGE, CORNER.X + WIDTH - EDGE;
	if fighter.Pos.X < left then
		fighter.Pos = Vector(left, fighter.Pos.Y);
		fighter.Vel = Vector(math.max(fighter.Vel.X, 0), fighter.Vel.Y);
	elseif fighter.Pos.X > right then
		fighter.Pos = Vector(right, fighter.Pos.Y);
		fighter.Vel = Vector(math.min(fighter.Vel.X, 0), fighter.Vel.Y);
	end
end

function ValianceTestArena:UpdateActivity()
	self.ActivityState = Activity.RUNNING;
	CameraMan:SetScrollTarget(CORNER + Vector(WIDTH, 540) / 2, 1, 0);

	if self.ShoutText and self.Herald and MovableMan:ValidMO(self.Herald) then
		if self.ShoutTimer:IsPastSimMS(SHOUT_TIME) then
			self.ShoutText = nil;
		else
			PrimitiveMan:DrawTextPrimitive(self.Herald.Pos + Vector(24, -34), self.ShoutText, false, 0);
		end
	end

	if #self.Gates == 0 then
		self:FindGates();
		self:SetGates(true);
	end
	self:DrawChains();

	local over, inside = false, true;
	for side, fighter in ipairs(self.Fighters) do
		if not MovableMan:ValidMO(fighter) or fighter.Health <= 0 then
			over = true;
		else
			local x = fighter.Pos.X - CORNER.X;
			inside = inside and (side == 1 and x > START_INSIDE - 60 or side == 2 and x < WIDTH - START_INSIDE + 60);
			if self.Fighting then
				self:KeepInside(fighter);
			end
		end
	end
	if #self.Fighters == 0 then
		if self.EntranceTimer:IsPastSimMS(GATE_TIME) then
			self.Fighters = {self:SpawnFighter({"Knight", "Longsword"}, 1), self:SpawnFighter(FIGHTERS[(self.Round - 1) % #FIGHTERS + 1], 2)};
		end
	elseif not self.Fighting and not over then
		local late = self.EntranceTimer:IsPastSimMS(ENTRANCE_LIMIT);
		if late and not inside then
			self.Fighters[1].Pos = At(START_INSIDE, FLOOR - 30);
			self.Fighters[2].Pos = At(WIDTH - START_INSIDE, FLOOR - 30);
		end
		if inside or late then
			self:StartFight();
		end
	elseif not over then
		self.FightTimer:Reset();
	elseif self.FightTimer:IsPastSimMS(NEXT_FIGHT_DELAY) then
		self:StartEntrance();
	end
end
