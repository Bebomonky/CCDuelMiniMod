--[[---------------------------------------------------------
	Name: LoadModule( Path )
	Desc: returns loaded file.
------------------------------------------------------------]]
function DuelGamemode:LoadModule(path)
	local file
	local MN = self.ModuleName;
	if string.EndsWith( path, ".lua" ) then
		file = assert(loadfile("Mods/" .. MN .. "/Scenes/Maps/" .. path));
	else
		file = assert(loadfile("Mods/" .. MN .. "/Scripts/Modules/" .. path .. ".lua"));
	end

	return file();
end

--[[---------------------------------------------------------
	Name: LoadCoreModules()
	Desc: Core Modules (Always just be loaded first)
		Even if they aren't in the "Core" folder they are stll important!
------------------------------------------------------------]]
function DuelGamemode:LoadCoreModules(isNewGame)
	self.saveLoadHandler = require("Activities/Utility/SaveLoadHandler");

	self.fileManager = self:LoadModule("Data/FileManager");
	self.fileManager:Initialize(self.saveLoadHandler);

	--Data managment
	self.game = self:LoadModule("Data/Game");
	self.game:Initialize(self);

	self.saveLoadSystem = self:LoadModule("Data/SaveLoadSystem");
	self.saveLoadSystem:Initialize(self);

	--? This isn't actual game data, this is cache data, it's safe to load this first
	self.saveLoadSystem:InitData();

	self.HUDHandler = require("Activities/Utility/HUDHandler");
	self.HUDHandler:Initialize(self, isNewGame);

	self.HUD = self:LoadModule("Core/HUD");
	self.HUD:Initialize(self);
end

--[[---------------------------------------------------------
	Name: MenuModule()
	Desc: Module for the Menu ONLY
------------------------------------------------------------]]
function DuelGamemode:MenuModule()
	self.menu = self:LoadModule("Menu/Menu.lua");
	self.menu:Initialize(self);
end

--[[---------------------------------------------------------
	Name: GameModules()
	Desc: Modules for the game ONLY
------------------------------------------------------------]]
function DuelGamemode:GameModules()
	self.gameplay = self:LoadModule("Core/Gameplay");
	self.gameplay:Initialize(self);
end