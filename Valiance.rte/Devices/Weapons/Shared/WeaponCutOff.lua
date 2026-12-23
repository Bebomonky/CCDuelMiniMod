-- Tells whoever gets hit that this was a cut, so that it can take off what it hit if it kills them. See Actors/Shared/Scripts/Moves/CutOff.lua.
-- Needs to be listed between the weapon's MordhauStats.lua and MordhauSystem.lua in the .ini.
function Create(self)
	local hitEffects = self.HitMOFXFunction;
	if not hitEffects then
		return;
	end
	-- MordhauSystem calls this right before it deals the damage
	self.HitMOFXFunction = function (self, hitTarget, hitPos)
		hitEffects(self, hitTarget, hitPos);
		local victim = hitTarget:GetRootParent();
		if self.CurrentPhaseData.dismemberInsteadOfGibbing and IsAHuman(victim) then
			victim:SendMessage("Valiance_CutHit", {partID = hitTarget.UniqueID, direction = self.FlipFactor});
		end
	end
end
