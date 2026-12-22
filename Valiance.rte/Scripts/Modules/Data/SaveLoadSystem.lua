-----------------------------------------------------------------------------------------
-- Save / Load System
-----------------------------------------------------------------------------------------
local saveLoadSystem = {};

function saveLoadSystem:Initialize(activity)
	self.Activity = activity;
end

function saveLoadSystem:LoadDataFile(tab_name, file, tab, is_base64)
	if tab_name == nil then
		self:GetDataFile(file, tab, is_base64);
		return;
	end
	self[tab_name] = self:GetDataFile(file, tab, is_base64);
end

--[[---------------------------------------------------------
	Name: GetDataFile( File, Tab )
	Desc: Internally uses LuaMan and DeserializeTable() from filemanager module
		returns information from file or recreates it from game module
------------------------------------------------------------]]
function saveLoadSystem:GetDataFile(file, tab, is_base64)
	local path = self.Activity.ModuleName .. "/" .. "Saves/" .. file .. ".save";
	return self.Activity.fileManager:ReadOrWriteTable(path, tab, is_base64);
end

-- Same as GetDataFile, but a damaged file gives an empty table instead of an error
function saveLoadSystem:TryGetDataFile(file, tab)
	local readable, saved = pcall(self.GetDataFile, self, file, tab, false);
	return readable and type(saved) == "table" and saved or {};
end

--[[---------------------------------------------------------
	Name: LoadLoadouts() / SetLoadout( Player, Warrior, Primary, OffHand ) / SaveLoadouts()
	Desc: What each player last went to battle with, as IDs from ValianceMasterList. OffHand is nil without a shield.
------------------------------------------------------------]]
function saveLoadSystem:LoadLoadouts()
	self.Loadouts = self:TryGetDataFile("Loadouts", {});
end

function saveLoadSystem:SetLoadout(player, warrior, primary, offHand)
	self.Loadouts[player] = {Warrior = warrior, Primary = primary, OffHand = offHand};
end

function saveLoadSystem:SaveLoadouts()
	self:SaveDataToFile(self.Loadouts, "Loadouts", false);
end

function saveLoadSystem:ResetSettings()
	self.Settings = table.Copy(self.Activity.game.Settings);
	ExtensionMan.print_notice("Resetting...", "Settings");
	self:SaveDataToFile(self.Settings, "Settings", false);
	self.Cache.Settings = table.Copy(self.Settings);
end

function saveLoadSystem:SaveSettings()
	self.Settings = table.Copy(self.Cache.Settings);
	ExtensionMan.print_notice("Saving...", "Settings");
	self:SaveDataToFile(self.Settings, "Settings", false);
end

-- Starts from the settings in Game.lua, so that settings added later, or missing or damaged in the file, get their default
function saveLoadSystem:LoadSettings()
	self.Settings = table.Copy(self.Activity.game.Settings);
	local saved = self:TryGetDataFile("Settings", self.Settings);
	for name, default in pairs(self.Activity.game.Settings) do
		if type(saved[name]) == type(default) then
			self.Settings[name] = saved[name];
		end
	end
	self.Cache.Settings = table.Copy(self.Settings);
end

function saveLoadSystem:InitData()
	self.Cache = {};
	self.Cache.Settings = {};
end

function saveLoadSystem:SaveDataToFile(tab, file, is_base64)
	assert(type(tab) == "table", "The data you have provided is not a actual table! No data saved...");

	local path = self.Activity.ModuleName .. "/" .. "Saves/" .. file .. ".save";
	self.Activity.fileManager:WriteTableToFile(path, tab, is_base64);
	ExtensionMan.print_done("Data saved to " .. file);
end

return saveLoadSystem;