-- How warriors work a ballista. See Actors/Shared/Scripts/Moves/Crew.lua.
local Aim = require("Actors/Emplacements/Ballista/Aim");
local Crewing = {};

-- How far away the computer shoots at people, in pixels
local MAX_RANGE = 1200;

Crewing.GunnerX = -27;
Crewing.BackX = -27;
Crewing.HasPassenger = false;
Crewing.Aims = true;
Crewing.PieSlices = {};
Crewing.UseText = {Gunner = "Pick Up: use the ballista"};
Crewing.Hints = {
	Gunner = {"Attack: shoot   Aim up and down to turn it", "Aim further: look ahead   Pick Up: leave"}
};

Crewing.GetMuzzle = Aim.GetMuzzle;

local function isClear(from, to)
	return SceneMan:CastStrengthSumRay(from, to, 4, rte.grassID) < 100;
end

-- Returns the angle to hit the closest enemy in front that it can reach
function Crewing.FindShot(self, ballista)
	local best, bestDistance = nil, MAX_RANGE;
	local from = Aim.GetMuzzle(ballista);
	for actor in MovableMan.Actors do
		if actor.Team ~= self.Team and actor.Team ~= Activity.NOTEAM and actor.Health > 0 then
			local offset = SceneMan:ShortestDistance(from, actor.Pos, SceneMan.SceneWrapsX);
			-- The ballista might stand on a slope
			offset:RadRotate(-ballista.RotAngle);
			local distance = offset.X * ballista.FlipFactor;
			if distance > 0 and distance < bestDistance then
				local angle, time = Aim.FindAngle(distance, offset.Y);
				if angle and isClear(from, actor.Pos) then
					-- Where they'll be by then
					best = Aim.FindAngle(math.max(distance + actor.Vel.X * ballista.FlipFactor * time * GetPPM(), 1), offset.Y) or angle;
					bestDistance = distance;
				end
			end
		end
	end
	-- Nobody's perfect
	return best and best + RangeRand(-0.02, 0.02);
end

-- Returns whether to fire, once it has turned far enough. There's nothing to draw
function Crewing.Think(ballista, shot)
	return math.abs(ballista:GetNumberValue("Valiance_EngineAim") - math.max(-Aim.Range, math.min(Aim.Range, shot))) < 0.01, false;
end

-- On the handle at the back, going around with it while there's something to pull. hand is 1 or 2
function Crewing.GetGrip(self, ballista, hand)
	local angle = ballista.RotAngle + ballista:GetNumberValue("Valiance_EngineAim") * ballista.FlipFactor;
	local grip = ballista.Pos + Vector(Aim.Pivot.X * ballista.FlipFactor, Aim.Pivot.Y):RadRotate(ballista.RotAngle) + Vector((-19 + hand * 3) * ballista.FlipFactor, -3):RadRotate(angle);
	if ballista:GetStringValue("Valiance_EngineState") == "Pulling" then
		grip = grip + Vector(4, 0):RadRotate(self.Age * 0.006 + hand * math.pi);
	end
	return grip;
end

return Crewing;
