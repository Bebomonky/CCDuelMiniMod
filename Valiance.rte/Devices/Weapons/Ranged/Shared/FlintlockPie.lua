-- Pie menu: swap between shooting a flintlock and swinging it. The two are separate devices.
-- The slice belongs to the gun that's about to go away, so the swap itself is left to a script on the actor.
function FlintlockSwitchMode(pieMenuOwner, pieMenu, pieSlice)
	local path = "Valiance.rte/Devices/Weapons/Ranged/Shared/FlintlockSwitch.lua";
	if pieMenuOwner:HasScript(path) then
		pieMenuOwner:EnableScript(path);
	else
		pieMenuOwner:AddScript(path);
	end
end
