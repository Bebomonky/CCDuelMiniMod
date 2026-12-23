-- The Archer's cape: three pieces that hang from each other. Gravity pulls them down and the air pushes them back,
-- and every piece follows a bit later than the one above it. The pictures are from Mordhau, where it was never finished.
-- They were red there: to get that back, use the CapeRed pictures in Archer.ini.
-- All angles are how far a piece points back from straight down, in radians, whichever way she faces.

local PIECES = {
	-- length: in pixels, with some room to the ground for the last one. rest: how far back it hangs. riding: at least this far back, to lie on the horse behind her.
	-- air: how much the air moves it. The top stays close to her shoulders. speed: how quickly it follows. swing: how much it waves
	{name = "Archer Cape Top",		length = 6,		rest = 0.25,	riding = 0.25,	air = 0.3,	speed = 16,	swing = 0.2},
	{name = "Archer Cape Middle",	length = 9,		rest = 0.1,		riding = 0.6,	air = 0.7,	speed = 12,	swing = 0.6},
	{name = "Archer Cape End",		length = 12,	rest = 0.03,	riding = 1.1,	air = 0.9,	speed = 8,	swing = 1.1}
};
-- How hard the air pushes, compared to gravity, for every m/s
local AIR = 0.16;
local MAX_ANGLE = 1.9;
-- The most a piece can turn, in radians per second
local MAX_SPEED = 14;
-- Leaning back further than this means lying on her back
local ON_BACK = 0.9;
-- And leaning forward further than this means lying on her front
local LYING_DOWN = 0.9;

local function getPart(mo, name)
	for part in mo.Attachables do
		if part.PresetName == name then
			return part;
		end
	end
end

local function isInGround(pos)
	return SceneMan:GetTerrMatter(pos.X, pos.Y) ~= rte.airID;
end

function Create(self)
	self.CapeAngles = {};
	self.CapeSpeed = Vector();
	self.CapeWave = 0;
	for i, piece in ipairs(PIECES) do
		self.CapeAngles[i] = piece.rest;
	end
end

function Update(self)
	local dt = TimerMan.DeltaTimeSecs;
	local flip = self.FlipFactor;
	
	-- Smoothed, or every footstep would shake it
	self.CapeSpeed = self.CapeSpeed + (self.Vel - self.CapeSpeed) * math.min(dt * 8, 1);
	local air = math.atan2(self.CapeSpeed.X * flip * AIR, math.max(1 - self.CapeSpeed.Y * AIR, 0.15));
	local speed = math.min(self.CapeSpeed.Magnitude / 10, 1);
	self.CapeWave = self.CapeWave + dt * (1.5 + speed * 14);
	
	-- Where her own back points, so that it never hangs through her when she leans forward or lies down
	local back = -self.RotAngle * flip;
	local onBack = back < -ON_BACK;
	local isRiding = self:NumberValueExists("Valiance_RidingHorse");
	
	local parent, parentAngle, pos = self, nil, nil;
	for i, piece in ipairs(PIECES) do
		local part = getPart(parent, piece.name);
		if not part then
			return;
		end
		pos = pos or part.JointPos;
		
		local target = piece.rest + air * piece.air + math.sin(self.CapeWave - i * 0.9) * (0.04 + speed * 0.16) * piece.swing;
		if isRiding then
			target = math.max(target, piece.riding);
		end
		local lowest = math.max(back, -MAX_ANGLE);
		if back > LYING_DOWN then
			-- Sags down onto her legs
			lowest = lowest - (i - 1) * 0.14;
		end
		target = math.max(lowest, math.min(target, math.max(MAX_ANGLE, lowest)));
		
		local before = self.CapeAngles[i];
		local angle = math.max(before + (target - before) * math.min(dt * piece.speed, 1), lowest);
		
		-- Lies on the ground instead of going into it
		local step = onBack and -0.04 or 0.04;
		local tip = pos + Vector(-math.sin(angle) * flip, math.cos(angle)) * piece.length;
		for _ = 1, 45 do
			if not isInGround(tip) then
				break;
			end
			angle = angle + step;
			tip = pos + Vector(-math.sin(angle) * flip, math.cos(angle)) * piece.length;
		end
		angle = math.max(before - MAX_SPEED * dt, math.min(angle, before + MAX_SPEED * dt));
		tip = pos + Vector(-math.sin(angle) * flip, math.cos(angle)) * piece.length;
		self.CapeAngles[i] = angle;
		pos = tip;
		
		-- In the pictures it points straight back, a quarter turn from hanging
		local rotAngle = math.pi * 0.5 - angle;
		part.InheritedRotAngleOffset = rotAngle - (parentAngle or self.RotAngle * flip);
		parentAngle = rotAngle;
		parent = part;
	end
end
