-- How warriors work a catapult. See Actors/Shared/Scripts/Moves/Crew.lua.
local Launch = require("Actors/Emplacements/Catapult/Launch");
local Crewing = {};

Crewing.GunnerX = -48;
Crewing.BackX = -50;
Crewing.HasPassenger = true;
Crewing.Aims = false;
Crewing.PieSlices = {"Load Large Rock Valiance Catapult", "Load Rock Cluster Valiance Catapult", "Load Fire Barrel Valiance Catapult", "Load Nothing Valiance Catapult"};
Crewing.UseText = {Gunner = "Pick Up: use the catapult", Passenger = "Pick Up: climb into the spoon"};
Crewing.Hints = {
	Gunner = {"Attack: launch   Block (hold): draw further", "Pie menu: what to load   Pick Up: leave"},
	Passenger = {"Attack: launch yourself", "Block (hold): draw further   Pick Up: leave"}
};

local function isFriendAround(self, pos)
	for actor in MovableMan.Actors do
		if actor.Team == self.Team and actor.Health > 0 and SceneMan:ShortestDistance(pos, actor.Pos, SceneMan.SceneWrapsX):MagnitudeIsLessThan(150) then
			return true;
		end
	end
	return false;
end

-- Returns how far to draw the arm to hit the closest enemy in front that it can reach
function Crewing.FindShot(self, catapult)
	local best, bestDistance = nil, math.huge;
	local from = catapult.Pos + Vector(20 * catapult.FlipFactor, -10 - Launch.SpoonHeight);
	for actor in MovableMan.Actors do
		if actor.Team ~= self.Team and actor.Team ~= Activity.NOTEAM and actor.Health > 0 then
			local offset = SceneMan:ShortestDistance(from, actor.Pos, SceneMan.SceneWrapsX);
			local distance = offset.X * catapult.FlipFactor;
			if distance > 0 and distance < bestDistance then
				local draw, time = Launch.FindDraw(distance, offset.Y);
				if draw then
					-- Where they'll be by then
					draw = Launch.FindDraw(distance + actor.Vel.X * catapult.FlipFactor * time * GetPPM(), offset.Y) or draw;
					if not isFriendAround(self, actor.Pos) then
						best, bestDistance = draw, distance;
					end
				end
			end
		end
	end
	-- Nobody's perfect
	return best and math.min(best + RangeRand(-0.03, 0.03), 1);
end

-- Returns whether to fire, and whether to draw further
function Crewing.Think(catapult, shot)
	local drawn = catapult:GetNumberValue("Valiance_EngineDrawn");
	return drawn >= shot, drawn < shot;
end

-- On the roller at the back, going around with it while there's something to turn. hand is 1 or 2
function Crewing.GetGrip(self, catapult, hand)
	if self.ValianceCrewing == "Passenger" then
		-- Hold on tight
		return self.Pos + Vector((8 + hand * 2) * self.FlipFactor, 6):RadRotate(self.RotAngle);
	end
	local grip = catapult.Pos + Vector((-42 + hand * 3) * catapult.FlipFactor, -9):RadRotate(catapult.RotAngle);
	if catapult:GetStringValue("Valiance_EngineState") == "Winding" or self:NumberValueExists("Valiance_EngineDraw") then
		grip = grip + Vector(3, 0):RadRotate(self.Age * 0.012 + hand * math.pi);
	end
	return grip;
end

return Crewing;
