-----------------------------------------------------------------------------------------
-- Level Transition
-----------------------------------------------------------------------------------------

--[[---------------------------------------------------------
	Name: LaunchLevel( Map, Gamemode )
	Desc: The map is a table that has information for said map,
		the gamemode is the gamemode that the player is about to play on.
------------------------------------------------------------]]
function DuelGamemode:LaunchLevel(map, gamemode)

	if map.SceneName == nil then
		ExtensionMan.print_warn("Attempted to load into a nil scene");
		return;
	end

	ExtensionMan.print_notice("Exiting", "Scene: " .. SceneMan.Scene.PresetName);

	-- Clear previous gameplay
	self.gameplay = nil;

	SceneMan:LoadScene(map.SceneName, true, true);

	-- Reload the module
	self.gameplay = self:LoadModule("Core/Gameplay");
	self.gameplay:Initialize(self);

	local level = self:LoadModule(map.Script);
	self.gameplay:Create(map, level, gamemode);

	self.gameStarted = true;
end