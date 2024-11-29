-----------------------------------------------------------------------------------------
-- Save / Load System
-----------------------------------------------------------------------------------------
local saveLoadSystem = {};

function saveLoadSystem:Initialize(activity)
	self.Activity = activity;
end

function saveLoadSystem:LoadDataFile(table_name, file, data)
	if table_name == nil then
		self:GetDataFile(file, data);
		return;
	end
	self[table_name] = self:GetDataFile(file, data);
end

--[[---------------------------------------------------------
	Name: GetDataFile( File, Data )
	Desc: Internally uses LuaMan and DeserializeTable() from filemanager module
		returns information from file or recreates it from game module
------------------------------------------------------------]]
function saveLoadSystem:GetDataFile(file, data)
	return self.Activity.FileManager:ReadOrWriteTable(self.Activity.ModuleName .. "/" .. "Saves/" .. file .. ".save", data);
end

function saveLoadSystem:ResetSettings()
	self.Settings = table.Copy(self.Activity.Game.Settings);
	ExtensionMan.print_notice("Resetting...", "Settings");
	self:SaveDataToFile(self.Settings, "Settings");
	self:LoadSettings();
end

function saveLoadSystem:SaveSettings()
	self.Settings = table.Copy(self.Cache.Settings);
	ExtensionMan.print_notice("Saving...", "Settings");
	self:SaveDataToFile(self.Settings, "Settings");
end

function saveLoadSystem:LoadSettings()
	self.Cache.Settings = table.Copy(self.Settings);
end

function saveLoadSystem:InitData()
	self.Cache = {};
	self.Cache.Settings = {};
end

function saveLoadSystem:SaveDataToFile(data, file)
	assert(type(data) == "table", "The data you have provided is not a actual table! No data saved...");

	local filepath = self.Activity.ModuleName .. "/" .. "Saves/" .. file .. ".save";
	self.Activity.FileManager:WriteTableToFile(filepath, data);
	ExtensionMan.print_done("Data saved to " .. file);
end

return saveLoadSystem;