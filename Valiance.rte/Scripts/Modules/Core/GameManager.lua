require("Mods.Extensions.ExtensionMan");
require("ValianceMasterList");

--Core stuff is always first
dofile("Mods/Valiance.rte/Scripts/Modules/Core/ModuleManagement.lua");
dofile("Mods/Valiance.rte/Scripts/Modules/Core/GameManager_Functions.lua");
dofile("Mods/Valiance.rte/Scripts/Modules/Core/LevelTransfer.lua");


function DuelGamemode:OnGlobalMessage(message, object)
	self:HandleMessage(message, object);
end

function DuelGamemode:OnMessage(message, object)
	self:HandleMessage(message, object);
end

function DuelGamemode:StartActivity(isNewGame)
	self.DEBUG = true;
	self:EnableSaving(false);

	self.ValianceAntiBugZone = SceneMan.Scene:GetArea("ValianceAntiBugZone");

	self.isNewGame = isNewGame;

	self.menuScene = "Valiance Menu";

	self.gameStarted = false; -- We need this 100% make sure if we have started the game

	self:LoadCoreModules(self.isNewGame);

	self.saveLoadSystem:LoadDataFile("SaveFile", "SaveFile", self.game.SaveFile, false);
	self.saveLoadSystem:LoadSettings();
	self.saveLoadSystem:LoadLoadouts();

	if self.isNewGame then
		if not self:IsMenu() then
			SceneMan:LoadScene(self.menuScene, true, true);
		end
		self:MenuModule();
		self:HideHud(true); self.shouldShowHud = false;
		return;
	end

	ExtensionMan.print_notice("loading", "Game");
	self:OnLoad();
end

function DuelGamemode:UpdateActivity()

	if self:IsMenu() then
		self.menu:Update();
		return;
	end

	if not self.gameStarted then
		return;
	end

	self.HUDHandler:UpdateHUDHandler();
	
	self.gameplay:Update();

	if self.DEBUG then
		self:Debugging();
	end
end

function DuelGamemode:PauseActivity()

end

function DuelGamemode:PauseActivity(pause)
	self.pause = pause;

	if self.gameplay and self.gameplay.Data.MatchEnded then
		self:HideHud(false);
		return;
	end

	if self.shouldShowHud then return; end --Gameplay
	self:HideHud(not pause);
end

function DuelGamemode:EndActivity()

end

function DuelGamemode:OnSave()
end

function DuelGamemode:OnLoad()
	self:GameModules();


	self:LaunchLevel(self.maps["CaveCombat"], "sandbox");
end