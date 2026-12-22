-- Throwing the weapon that's held: the auxiliary actor hotkey (O, or left on the d-pad).
-- This only decides when it can be done. The rest is in Devices/Weapons/Shared/WeaponThrow.lua, and weapons without that script can't be thrown.
local Throw = {};

function Throw.Create(self)
	self.ValianceThrowInput = false;
end

function Throw.ThreadedUpdate(self)
	self.ValianceThrowInput = self:IsPlayerControlled() and self:GetController():IsState(Controller.ACTOR_AUXILIARY_HOTKEYSTART);
end

function Throw.Update(self)
	if self.ValianceThrowInput and self.EquippedItem and self.Status == Actor.STABLE and self.Health > 0
	and not self.ValianceKicking and not self.ValianceCharging and not self.ValianceLedgeGrabbing then
		self.EquippedItem:SetNumberValue("Valiance_ThrowInput", 1);
	end
end

return Throw;
