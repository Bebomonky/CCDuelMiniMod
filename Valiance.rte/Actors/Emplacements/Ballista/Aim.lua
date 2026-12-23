-- Where a ballista's bolts leave from and where they go, for shooting them and for the computer to aim.
local Aim = {};

-- How far up and down it can turn, in radians
Aim.Range = 0.5;
-- What it turns around, facing right, and where on the bow that is
Aim.Pivot = Vector(0, -10);
Aim.BowJoint = Vector(0, 3);

-- The same as in Bolt.lua, and the AirResistance in the ini, 60 times over
local SPEED = 120;
local DRAG = 0.3;

-- The bolt starts close to the middle, so that nobody is too close to be hit
function Aim.GetMuzzle(self)
	return self.Pos + Vector(Aim.Pivot.X * self.FlipFactor, Aim.Pivot.Y - 5):RadRotate(self.RotAngle);
end

-- The angle to hit something this far in front of it, and drop pixels lower, and how long that takes. Returns nil if it can't turn that far.
function Aim.FindAngle(distance, drop)
	distance = distance / GetPPM();
	drop = drop / GetPPM();
	local angle, time = 0, 0;
	-- Every time around makes up for how far it falls on the way there
	for i = 1, 4 do
		local left = 1 - distance * DRAG / (SPEED * math.cos(angle));
		if left <= 0.2 then
			return nil;
		end
		time = -math.log(left) / DRAG;
		local fall = SceneMan.GlobalAcc.Y * (time / DRAG - (1 - left) / (DRAG * DRAG));
		angle = math.atan2(fall - drop, distance);
	end
	if math.abs(angle) > Aim.Range then
		return nil;
	end
	return angle, time;
end

return Aim;
