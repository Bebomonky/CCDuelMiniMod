-- Everything the horse says: breathing, pain, fear and dying. The rider often answers. From Mordhau.
local Body = require("Actors/Vehicles/Horse/Body");
local Voice = {};

local WALKING_GAITS = 3;
local FAST_GAITS = 4;

local SOUNDS = {
	breathIdle = "Breath Idle", breathInFast = "Breath InFast", breathInSlow = "Breath InSlow", breathOutFast = "Breath OutFast", breathOutSlow = "Breath OutSlow",
	gruntAggressive = "Grunt Aggressive", gruntScared = "Grunt Scared", neighAggressive = "Neigh Aggressive", neighScared = "Neigh Scared",
	snortFast = "Snort Fast", snortSlow = "Snort Slow"
};

local function chance(percent)
	return math.random(1, 100) <= percent;
end

function Voice.Create(self)
	self.HorseVoiceSounds = {};
	for key, name in pairs(SOUNDS) do
		self.HorseVoiceSounds[key] = CreateSoundContainer("Horse " .. name, "Valiance.rte");
	end
	-- What it's saying, how important that is, and the breath it's taking
	self.HorseVoice = nil;
	self.HorseVoicePriority = 0;
	self.HorseBreath = nil;
	self.HorseBreathedIn = true;
	
	-- Running costs it, and getting it back takes loud breathing. It doesn't make the horse any slower
	self.HorseStamina = 100;
	self.HorseStaminaTimer = Timer();
	
	self.HorseLastHealth = self.Health;
	self.HorseHealthTimer = Timer();
	self.HorseHeadWounds = 0;
	
	self.HorseFear = 0;
	self.HorseScared = false;
	self.HorseFearTimer = Timer();
	self.HorseFearVoiceTimer = Timer();
	self.HorseFearVoiceDelay = 8000;
end

-- See Ride.lua for how riders say it
local function letRiderSay(rider, line, percent)
	if rider and chance(percent) then
		rider:SendMessage("Valiance_RiderLine", line);
	end
end

local function isTalking(self)
	return self.HorseVoice ~= nil and self.HorseVoice:IsBeingPlayed();
end

-- Only something more important can interrupt what's being said
local function say(self, name, priority)
	if isTalking(self) then
		if self.HorseVoicePriority >= priority then
			return;
		end
		self.HorseVoice:Stop(-1);
	end
	self.HorseVoice = self.HorseVoiceSounds[name];
	self.HorseVoicePriority = priority;
	self.HorseVoice:Play(self.Pos);
end

-- In and out take turns
local function breathe(self, fast)
	if isTalking(self) then
		return;
	end
	local speed = fast and "Fast" or "Slow";
	local name = (self.HorseBreathedIn and "breathOut" or "breathIn") .. speed;
	if self.HorseBreathedIn and chance(3) then
		name = "snort" .. speed;
	end
	if self.HorseBreath then
		self.HorseBreath:FadeOut(50);
	end
	self.HorseBreath = self.HorseVoiceSounds[name];
	self.HorseBreath:Play(self.Pos);
	self.HorseBreathedIn = not self.HorseBreathedIn;
end

local function updatePain(self)
	local lost = self.HorseLastHealth - self.Health;
	if lost <= 5 and not self.HorseHealthTimer:IsPastSimMS(750) then
		return;
	end
	self.HorseLastHealth = self.Health;
	self.HorseHealthTimer:Reset();
	if lost > 40 then
		if chance(20) then
			say(self, self.Health < 5 and "neighScared" or "neighAggressive", 5);
		end
		self.HorseFear = self.HorseFear + 100;
	elseif lost > 20 then
		if chance(50) then
			say(self, self.Health < 25 and "gruntScared" or "gruntAggressive", 5);
		end
		self.HorseFear = self.HorseFear + 50;
	elseif lost > 5 then
		if chance(70) then
			say(self, "gruntAggressive", 5);
		end
		self.HorseFear = self.HorseFear + math.random(15, 25);
	end
end

local function updateStamina(self, rider)
	-- At speed it breathes with its legs
	if self.HorseGait > WALKING_GAITS then
		if self.HorseStepped[1] and self.HorseBreathedIn or self.HorseStepped[4] and not self.HorseBreathedIn then
			breathe(self, true);
		end
	end
	if not self.HorseStaminaTimer:IsPastSimMS(1000) then
		return;
	end
	self.HorseStaminaTimer:Reset();
	if self.HorseGait > WALKING_GAITS then
		self.HorseStamina = math.max(self.HorseStamina - 5, 0);
	elseif self.HorseStamina < 100 then
		if self.HorseStamina < 20 and chance(20) then
			say(self, "gruntAggressive", 5);
			letRiderSay(rider, "HorseSoothe", 50);
		else
			breathe(self, false);
		end
		self.HorseStamina = math.min(self.HorseStamina + 4, 100);
	end
end

local function updateFear(self, rider)
	if not self.HorseFearTimer:IsPastSimMS(1500) then
		return;
	end
	self.HorseFearTimer:Reset();
	local canTalk = self.HorseFearVoiceTimer:IsPastSimMS(self.HorseFearVoiceDelay) and not isTalking(self);
	local isScared = self.HorseFear > 25;
	if canTalk then
		if self.HorseFear > 99 then
			say(self, "neighScared", 6);
			letRiderSay(rider, "HorseControl", 50);
		elseif self.HorseFear > 55 then
			say(self, "gruntScared", 5);
			letRiderSay(rider, "HorseSoothe", 50);
		elseif isScared and not self.HorseScared then
			say(self, "gruntAggressive", 5);
			letRiderSay(rider, chance(40) and "HorseSoothe" or "HorseControl", 70);
		elseif not isScared and self.HorseDirection == 0 and chance(35) then
			say(self, "breathIdle", 2);
		elseif not isScared and self.HorseDirection ~= 0 and chance(15) then
			say(self, "snortSlow", 2);
		end
		self.HorseFearVoiceTimer:Reset();
	end
	self.HorseScared = isScared;
	self.HorseFear = math.max(math.min(self.HorseFear, 100) - 2.5, 0);
end

-- Once at full speed, and once when it stops after that
local function updateSpeed(self, rider)
	if self.HorseDirection == 0 or not rider then
		if self.HorseWasFast then
			self.HorseWasFast = false;
			letRiderSay(rider, "HorseDecelerate", 50);
		end
	elseif self.HorseGait > FAST_GAITS and not self.HorseWasFast then
		self.HorseWasFast = true;
		letRiderSay(rider, "HorseInitiate", 50);
	end
end

local function updateDying(self, head)
	if not self.HorseDied then
		self.HorseDied = true;
		-- A big enough hit to the head and it doesn't make a sound
		if self.HorseLastHealth - self.Health > 40 and head.WoundCount > self.HorseHeadWounds + 1 then
			self.HorseSilenced = true;
		else
			say(self, (self.HorseLastHealth - self.Health > 20 or chance(20)) and "neighScared" or "gruntScared", 15);
		end
	elseif head.WoundCount > self.HorseHeadWounds then
		self.HorseSilenced = true;
	end
end

function Voice.Update(self, rider)
	local head = Body.GetPart(self, "Horse Head");
	if head and not self.HorseSilenced then
		if self.Health > 0 then
			updatePain(self);
			updateStamina(self, rider);
			updateFear(self, rider);
			updateSpeed(self, rider);
		else
			updateDying(self, head);
		end
		self.HorseHeadWounds = head.WoundCount;
	else
		self.HorseSilenced = true;
	end
	
	for _, sound in ipairs({self.HorseVoice or false, self.HorseBreath or false}) do
		if sound then
			if self.HorseSilenced then
				sound:Stop(-1);
			else
				sound.Pos = self.Pos;
			end
		end
	end
end

function Voice.Destroy(self)
	-- Its last cry may finish after the body has settled
	if self.HorseVoice and (self.Health > 0 or not self.ToSettle) then
		self.HorseVoice:Stop(-1);
	end
	if self.HorseBreath then
		self.HorseBreath:Stop(-1);
	end
end

return Voice;
