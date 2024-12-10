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

function saveLoadSystem:ResetSettings()
	self.Settings = table.Copy(self.Activity.Game.Settings);
	ExtensionMan.print_notice("Resetting...", "Settings");
	self:SaveDataToFile(self.Settings, "Settings", false);
	self:LoadSettings();
end

function saveLoadSystem:SaveSettings()
	self.Settings = table.Copy(self.Cache.Settings);
	ExtensionMan.print_notice("Saving...", "Settings");
	self:SaveDataToFile(self.Settings, "Settings", false);
end

function saveLoadSystem:LoadSettings()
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