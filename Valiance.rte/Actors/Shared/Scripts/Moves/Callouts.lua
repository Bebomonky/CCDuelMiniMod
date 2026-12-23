-- What warriors say about how the fight is going: someone comes into view, arrows land nearby, they're almost beaten, or they've won.
-- Not everyone has a line for everything. Lines are played by ValianceAHuman.lua.
local Callouts = {};

-- Anyone closer than this is no news, and only gets a grunt
local SPOT_MIN_RANGE = 50;
-- How long nobody has to be in sight before the next one is worth mentioning
local SPOT_COOLDOWN = 15000;
-- After one of them has pointed somebody out the others keep quiet about them for a while, with some exceptions (in percent)
local SPOT_SHARED_MIN, SPOT_SHARED_MAX = 4000, 8000;
local SPOT_IGNORE_SHARED_CHANCE = 10;

local LOSING_HEALTH = 20;
local LOSING_DELAY = 8000;
-- In percent, each time
local LOSING_CHANCE = 50;
-- Wounded this recently still counts as fighting
local LOSING_FIGHT_TIME = 10000;

function Callouts.Create(self)
	self.ValianceSpotTimer = Timer();
	self.ValianceSpotAllowed = true;
	self.ValianceLosingTimer = Timer();
	self.ValianceCheerTimer = Timer();
	self.ValianceCheerDelay = 0;
end

local function say(self, line, priority)
	self:SendMessage("Valiance_Say", {line = line, priority = priority});
end

local function isTalking(self)
	return self.ValianceAHumanVoiceSound ~= nil and self.ValianceAHumanVoiceSound:IsBeingPlayed();
end

function Callouts.OnMessage(self, message)
	if message == "Valiance_ArrowNearby" then
		say(self, "Archers", 3);
	elseif message == "Valiance_Victory" and not self.ValianceVictorious then
		self.ValianceVictorious = true;
		self.ValianceCheerTimer:Reset();
		self.ValianceCheerDelay = RangeRand(300, 800);
	end
end

local function spotEnemies(self)
	-- Only the computer has one, players do their own spotting
	local target = self.AI and self.AI.Target;
	if not target or not MovableMan:ValidMO(target) or not IsAHuman(target) then
		if self.ValianceSpotTimer:IsPastSimMS(SPOT_COOLDOWN) then
			self.ValianceSpotAllowed = true;
		end
		self.ValianceSpotTarget = nil;
		return;
	end
	self.ValianceSpotTimer:Reset();
	if self.ValianceSpotTarget or not self.ValianceSpotAllowed then
		return;
	end
	self.ValianceSpotTarget = target.UniqueID;
	
	-- Kept on the one who's been seen, for all of their enemies
	if target:NumberValueExists("Valiance_SpottedUntil") and target.Age < target:GetNumberValue("Valiance_SpottedUntil") and math.random(1, 100) > SPOT_IGNORE_SHARED_CHANCE then
		return;
	end
	target:SetNumberValue("Valiance_SpottedUntil", target.Age + RangeRand(SPOT_SHARED_MIN, SPOT_SHARED_MAX));
	self.ValianceSpotAllowed = false;
	local distance = SceneMan:ShortestDistance(self.Pos, target.Pos, SceneMan.SceneWrapsX).Magnitude;
	if distance < SPOT_MIN_RANGE then
		say(self, "BlockMedium", 4);
	else
		say(self, "Spot", 3);
	end
end

local function despair(self)
	if self.Health >= LOSING_HEALTH or self.ValianceAHumanWoundTimer:IsPastSimMS(LOSING_FIGHT_TIME) then
		-- The first one comes soon after it gets this bad
		self.ValianceLosingDelay = RangeRand(1000, 2500);
		self.ValianceLosingTimer:Reset();
	elseif self.ValianceLosingTimer:IsPastSimMS(self.ValianceLosingDelay) and not (isTalking(self) and self.ValianceAHumanLastVoicePriority > 2) then
		self.ValianceLosingDelay = LOSING_DELAY;
		self.ValianceLosingTimer:Reset();
		if math.random(1, 100) <= LOSING_CHANCE then
			say(self, "Losing", 5);
		end
	end
end

local function cheer(self)
	if isTalking(self) then
		self.ValianceCheerTimer:Reset();
	elseif self.ValianceCheerTimer:IsPastSimMS(self.ValianceCheerDelay) then
		self.ValianceCheerTimer:Reset();
		self.ValianceCheerDelay = RangeRand(500, 2000);
		self:SendMessage("Valiance_Cheer");
		self.ValianceRaiseWeapon = true;
	end
end

function Callouts.Update(self)
	if self.Status ~= Actor.STABLE or self.Health <= 0 then
		return;
	end
	if self.ValianceVictorious then
		cheer(self);
	else
		spotEnemies(self);
		despair(self);
	end
end

return Callouts;
