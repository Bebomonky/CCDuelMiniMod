-- How far things fly, for launching them and for the computer to aim.
local Launch = {};

-- How high up the arm the spoon is
Launch.SpoonHeight = 72;
-- How far it's drawn back before anyone draws it further
Launch.BaseDraw = 0.5;

-- How long after letting go of the arm it takes to stop, in ms, for a draw from 0 to 1
function Launch.GetDuration(draw)
	return 630 * draw * (1 - draw * 0.5);
end

-- The arm swings in the last quarter of that. This is as fast as its spoon moves by then, halved, in m/s
function Launch.GetVelocity(draw, flipFactor)
	local swingTime = 0.1575 * (1 - draw * 0.5);
	local speed = Launch.SpoonHeight * math.pi * 0.5 / swingTime / GetPPM() * 0.5;
	return Vector(speed * flipFactor, -speed * 0.45);
end

-- People are heavier and go up more steeply
function Launch.GetPassengerVelocity(draw, flipFactor)
	return Vector(40 * draw * flipFactor, -20 * draw);
end

-- How much of its speed a payload loses to the air in a second. It's the AirResistance in the ini, 60 times over
local DRAG = 0.3;

-- How far it gets and how long that takes, if it lands drop pixels lower than where it left
local function getFlight(draw, drop)
	local vel = Launch.GetVelocity(draw, 1);
	local fallSpeed = SceneMan.GlobalAcc.Y / DRAG;
	drop = drop / GetPPM();
	-- Starts from after the landing, and closes in on it
	local time = 6;
	for i = 1, 8 do
		local left = math.exp(-DRAG * time);
		local height = (vel.Y - fallSpeed) * (1 - left) / DRAG + fallSpeed * time - drop;
		local speed = (vel.Y - fallSpeed) * left + fallSpeed;
		if speed <= 0 then
			return nil;
		end
		time = time - height / speed;
	end
	return vel.X * (1 - math.exp(-DRAG * time)) / DRAG * GetPPM(), time;
end

-- How far to draw it to hit something this far in front of it, and drop pixels lower than the top of the arm.
-- Returns nothing if it's too close or too far, and how long it'll fly otherwise.
function Launch.FindDraw(distance, drop)
	for draw = Launch.BaseDraw, 1, 0.01 do
		local reach, time = getFlight(draw, drop);
		if reach and reach >= distance then
			-- Too close for even the shortest one
			if draw == Launch.BaseDraw and reach > distance + 60 then
				return nil;
			end
			return draw, time;
		end
	end
	return nil;
end

return Launch;
