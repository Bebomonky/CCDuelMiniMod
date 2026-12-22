-- Put on an actor by FlintlockPie.lua. Swaps the held flintlock for its other form, then turns itself off.
local otherForm = {
	["Charleville"] = "Charleville Club",
	["Charleville Club"] = "Charleville",
	["Sawn-off Charleville"] = "Sawn-off Charleville Club",
	["Sawn-off Charleville Club"] = "Sawn-off Charleville",
};

function Update(self)
	self:DisableScript("Valiance.rte/Devices/Weapons/Ranged/Shared/FlintlockSwitch.lua");
	
	local old = self.EquippedItem;
	local newName = old and otherForm[old.PresetName];
	if not newName or old.ModuleName ~= "Valiance.rte" then
		return;
	end
	old = ToHDFirearm(old);
	local new = CreateHDFirearm(newName, "Valiance.rte");
	
	-- Keep track of whether it's loaded, and how far along loading was
	if string.find(newName, "Club") then
		if not old.Magazine or old.Magazine.RoundCount < 1 then
			new:SetNumberValue("Valiance_Unloaded", 1);
			new:SetNumberValue("Valiance_LoadStep", old:GetNumberValue("Valiance_LoadStep"));
		end
	elseif old:NumberValueExists("Valiance_Unloaded") then
		new:SetNumberValue("Valiance_Unloaded", 1);
		new:SetNumberValue("Valiance_LoadStep", old:GetNumberValue("Valiance_LoadStep"));
	end
	
	old:RemoveFromParent();
	self:AddInventoryItem(new);
	self:EquipNamedDevice("Valiance.rte", newName, true);
end
