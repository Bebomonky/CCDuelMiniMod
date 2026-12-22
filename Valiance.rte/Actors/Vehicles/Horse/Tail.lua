-- The horse's tail: three pieces that hang from each other. Gravity pulls them down and the air pushes them back,
-- so it streams out behind at a gallop, and every piece follows a bit later than the one above it.
-- Not from Mordhau, where horses didn't have one.
local Tail = {};

local PIECES = {
	-- rest: how far back from straight down it hangs, in radians. dead: the same once it lies on the ground.
	-- speed: how quickly it follows. swing: how much it takes part in swishing
	{name = "Horse Tail Base",		rest = 0.55,	dead = 0.8,	speed = 14,	swing = 0.35},
	{name = "Horse Tail Middle",	rest = 0.2,		dead = 1.2,	speed = 10,	swing = 0.8},
	{name = "Horse Tail Tip",		rest = 0.05,	dead = 1.6,	speed = 7,	swing = 1.2}
};
-- How hard the air pushes, compared to gravity, for every m/s
local AIR = 0.13;
local MIN_ANGLE, MAX_ANGLE = -0.15, 1.75;
local SWISH_DURATION = 900;

function Tail.Create(self)
	self.HorseTailAngles = {};
	for i, piece in ipairs(PIECES) do
		self.HorseTailAngles[i] = piece.rest;
	end
	self.HorseTailSwishTimer = Timer();
	self.HorseTailSwishDelay = math.random(1000, 5000);
end

-- Now and then it flicks away a fly
local function getSwish(self)
	local time = self.HorseTailSwishTimer.ElapsedSimTimeMS - self.HorseTailSwishDelay;
	if time < 0 then
		return 0;
	elseif time > SWISH_DURATION then
		self.HorseTailSwishTimer:Reset();
		self.HorseTailSwishDelay = math.random(2500, 9000);
		return 0;
	end
	local progress = time / SWISH_DURATION;
	return math.sin(progress * math.pi * 4) * math.sin(progress * math.pi) * 0.7;
end

-- getPart is the one from Body.lua. All angles here are how far a piece points back from straight down, whichever way the horse faces
function Tail.Update(self, getPart, dt)
	local butt = getPart(self, "Horse Torso Butt");
	if not butt then
		return;
	end
	
	local back = self.HorseVel.X * self.FlipFactor * AIR;
	local down = math.max(1 - self.HorseVel.Y * AIR, 0.15);
	local air = math.atan2(back, down);
	local speed = math.min(math.abs(self.HorseVel.X) / 13, 1);
	-- It bounces along with the steps, and moves a little even when standing
	local swing = math.sin(self.HorseStep * math.pi * 2) * 0.22 * speed + math.sin(self.Age / 900 + self.UniqueID) * 0.06 + getSwish(self) * (1 - speed);
	
	local parentAngle = self.RotAngle * self.FlipFactor + butt.InheritedRotAngleOffset;
	for i, piece in ipairs(PIECES) do
		local target = piece.dead;
		if not self.HorseDead then
			-- Never quite flat, and the end hangs a bit lower
			target = piece.rest + air * (1 - 0.12 * i) + swing * piece.swing;
			target = math.max(MIN_ANGLE, math.min(target, MAX_ANGLE));
		end
		local angle = self.HorseTailAngles[i];
		angle = angle + (target - angle) * math.min(dt * piece.speed, 1);
		self.HorseTailAngles[i] = angle;
		
		local part = getPart(self, piece.name);
		if not part then
			return;
		end
		part.InheritedRotAngleOffset = -angle - parentAngle;
		parentAngle = -angle;
	end
end

return Tail;
