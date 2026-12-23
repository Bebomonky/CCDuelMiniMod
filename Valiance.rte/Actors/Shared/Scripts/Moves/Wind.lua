-- Wind in the ears of a player who falls from high up, or rides fast. The faster, the louder.
local Wind = {};

-- In m/s. Running and jumping are slower than this
local MIN_SPEED = 9;
local FULL_SPEED = 25;

-- How much the volume changes in a second. It comes up slowly on a horse, but falls don't last long enough for that
local RISE = 0.1;
local FALLING_RISE = 0.8;
local FADE = 0.8;

-- The game can't make a sound louder again once its volume has been 0, so it's stopped instead
local MIN_VOLUME = 0.02;

function Wind.Create(self)
	self.ValianceWindSound = CreateSoundContainer("Wind Valiance", "Valiance.rte");
	self.ValianceWindVolume = 0;
end

function Wind.Update(self)
	local speed = self.Vel.Magnitude;
	local target = 0;
	if speed > MIN_SPEED and self.Health > 0 and self:IsPlayerControlled() then
		target = math.min(1, speed / FULL_SPEED);
	end
	
	local volume = self.ValianceWindVolume;
	if volume < target then
		local rise = self.Vel.Y > MIN_SPEED and FALLING_RISE or RISE;
		volume = math.min(target, volume + rise * TimerMan.DeltaTimeSecs);
	elseif volume > target then
		volume = math.max(target, volume - FADE * TimerMan.DeltaTimeSecs);
	end
	self.ValianceWindVolume = volume;
	
	local sound = self.ValianceWindSound;
	if volume < MIN_VOLUME then
		if sound:IsBeingPlayed() then
			sound:Stop();
		end
		return;
	end
	sound.Volume = volume;
	sound.Pitch = 0.9 + 0.1 * math.min(1, speed / FULL_SPEED);
	sound.Pos = self.Pos;
	if not sound:IsBeingPlayed() then
		sound:Play(self.Pos);
	end
end

function Wind.Destroy(self)
	self.ValianceWindSound:Stop();
end

return Wind;
