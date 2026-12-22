ValianceMasterList = {};

ValianceMasterList.Warriors = {};
ValianceMasterList.PrimaryWeapons = {};
ValianceMasterList.OffHandWeapons = {};
ValianceMasterList.Maps = {};

-------  WARRIORS  -------
local i = 1;
ValianceMasterList.Warriors[i] = {["DisplayName"] = "Crusader",
["ID"] = "crusader",
["IconPath"] = "Valiance.rte/Actors/Infantry/Crusader/HeadA.png",
["PresetName"] = "Crusader",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.Warriors[i] = {["DisplayName"] = "Knight",
["ID"] = "knight",
["IconPath"] = "Valiance.rte/Actors/Infantry/Knight/KnightIcon.png",
["PresetName"] = "Knight",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.Warriors[i] = {["DisplayName"] = "Archer",
["ID"] = "archer",
["IconPath"] = "Valiance.rte/Actors/Infantry/Archer/HeadA.png",
["PresetName"] = "Archer",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.Warriors[i] = {["DisplayName"] = "Musketeer",
["ID"] = "musketeer",
["IconPath"] = "Valiance.rte/Actors/Infantry/Musketeer/MusketeerIcon.png",
["PresetName"] = "Musketeer",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.Warriors[i] = {["DisplayName"] = "Peasant",
["ID"] = "peasant",
["IconPath"] = "Valiance.rte/Actors/Infantry/Peasant/HeadA.png",
["PresetName"] = "Peasant",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.Warriors[i] = {["DisplayName"] = "Commander",
["ID"] = "commander",
["IconPath"] = "Valiance.rte/Actors/Infantry/Commander/HeadA.png",
["PresetName"] = "Commander",
["TechName"] = "Valiance.rte"};

-------  PRIMARY_WEAPON  -------
-- Rows of the weapon picker, from top to bottom. A weapon shows up in the row that matches its Type.
ValianceMasterList.WeaponTypes = {"Swords", "Heavy", "Polearms", "Peasant", "Ranged", "Thrown"};

-- Damage, Speed and Reach go from 1 to 5 and are only shown to the player:
-- Damage is the best hit, Speed is how soon a hit lands (or the next shot comes), Reach is how far it gets.
-- Long weapons have a diagonal copy of their sprite as the icon, so that they fit the boxes of the menu.
local i = 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Longsword",
["ID"] = "longsword",
["Type"] = "Swords", ["Damage"] = 3, ["Speed"] = 4, ["Reach"] = 3,
["Note"] = "Good at everything.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Longsword.png",
["PresetName"] = "Longsword",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Warhammer",
["ID"] = "warhammer",
["Type"] = "Heavy", ["Damage"] = 3, ["Speed"] = 3, ["Reach"] = 1,
["Note"] = "Best at overhead swings.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Warhammer.png",
["PresetName"] = "Warhammer",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Shortsword",
["ID"] = "shortsword",
["Type"] = "Swords", ["Damage"] = 1, ["Speed"] = 5, ["Reach"] = 1,
["Note"] = "Very quick, but you have to get close.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Shortsword.png",
["PresetName"] = "Shortsword",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Axe",
["ID"] = "axe",
["Type"] = "Heavy", ["Damage"] = 3, ["Speed"] = 4, ["Reach"] = 2,
["Note"] = "Its overhead bites hardest.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Axe.png",
["PresetName"] = "Axe",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Greatsword",
["ID"] = "greatsword",
["Type"] = "Swords", ["Damage"] = 4, ["Speed"] = 2, ["Reach"] = 4,
["Note"] = "Big sweeping swings.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Greatsword.png",
["PresetName"] = "Greatsword",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Halberd",
["ID"] = "halberd",
["Type"] = "Polearms", ["Damage"] = 4, ["Speed"] = 2, ["Reach"] = 5,
["Note"] = "Keep them at a distance. Weak up close.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Halberd.png",
["PresetName"] = "Halberd",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Maul",
["ID"] = "maul",
["Type"] = "Heavy", ["Damage"] = 5, ["Speed"] = 1, ["Reach"] = 2,
["Note"] = "One good hit is nearly enough.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Maul.png",
["PresetName"] = "Maul",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Peasant Club",
["ID"] = "peasant_club",
["Type"] = "Peasant", ["Damage"] = 4, ["Speed"] = 1, ["Reach"] = 2,
["Note"] = "Heavy and very slow.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/PeasantClub.png",
["PresetName"] = "Peasant Club",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Peasant Fork",
["ID"] = "peasant_fork",
["Type"] = "Peasant", ["Damage"] = 2, ["Speed"] = 4, ["Reach"] = 4,
["Note"] = "Stab with it.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/PeasantFork.png",
["PresetName"] = "Peasant Fork",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Peasant Pan",
["ID"] = "peasant_pan",
["Type"] = "Peasant", ["Damage"] = 1, ["Speed"] = 3, ["Reach"] = 2,
["Note"] = "It goes bonk.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/PeasantPan.png",
["PresetName"] = "Peasant Pan",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Peasant Shovel",
["ID"] = "peasant_shovel",
["Type"] = "Peasant", ["Damage"] = 2, ["Speed"] = 4, ["Reach"] = 4,
["Note"] = "Long and quick.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/PeasantShovel.png",
["PresetName"] = "Peasant Shovel",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Greataxe",
["ID"] = "greataxe",
["Type"] = "Heavy", ["Damage"] = 4, ["Speed"] = 2, ["Reach"] = 3,
["Note"] = "Slow, and can hook people.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Greataxe.png",
["PresetName"] = "Greataxe",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Flail",
["ID"] = "flail",
["Type"] = "Heavy", ["Damage"] = 3, ["Speed"] = 3, ["Reach"] = 4,
["Note"] = "A long chain and a hard overhead.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Flail.png",
["PresetName"] = "Flail",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Lance",
["ID"] = "lance",
["Type"] = "Polearms", ["Damage"] = 1, ["Speed"] = 3, ["Reach"] = 5,
["Note"] = "Weak when standing. Sprint to charge!",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Lance.png",
["PresetName"] = "Lance",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Recurve Bow",
["ID"] = "recurvebow",
["Type"] = "Ranged", ["Damage"] = 2, ["Speed"] = 4, ["Reach"] = 4, ["Ranged"] = true,
["Note"] = "Quick to draw.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/RecurveBow.png",
["PresetName"] = "Recurve Bow",
["TechName"] = "Valiance.rte",
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Longbow",
["ID"] = "longbow",
["Type"] = "Ranged", ["Damage"] = 3, ["Speed"] = 3, ["Reach"] = 5, ["Ranged"] = true,
["Note"] = "Slow to draw, hits hard.",
["IconPath"] = "Valiance.rte/UI/WeaponPicker/Longbow.png",
["PresetName"] = "Longbow",
["TechName"] = "Valiance.rte",
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Crossbow",
["ID"] = "crossbow",
["Type"] = "Ranged", ["Damage"] = 3, ["Speed"] = 2, ["Reach"] = 5, ["Ranged"] = true,
["Note"] = "Flies straight. Slow to reload.",
["IconPath"] = "Valiance.rte/Devices/Weapons/Ranged/Crossbow/Crossbow004.png",
["PresetName"] = "Crossbow",
["TechName"] = "Valiance.rte",
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Arbalest",
["ID"] = "arbalest",
["Type"] = "Ranged", ["Damage"] = 4, ["Speed"] = 1, ["Reach"] = 5, ["Ranged"] = true,
["Note"] = "Goes right through people. Very slow to reload.",
["IconPath"] = "Valiance.rte/Devices/Weapons/Ranged/Arbalest/Arbalest004.png",
["PresetName"] = "Arbalest",
["TechName"] = "Valiance.rte",
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Sawn-off Charleville",
["ID"] = "sawnoffcharleville",
["Type"] = "Ranged", ["Damage"] = 2, ["Speed"] = 1, ["Reach"] = 2, ["Ranged"] = true,
["Note"] = "Only a Musketeer or Commander can reload it. Has a melee mode.",
["Sidearm"] = "Valiance.rte/Shortsword",
["IconPath"] = "Valiance.rte/Devices/Weapons/Ranged/FlintlockPistol/FlintlockPistol.png",
["PresetName"] = "Sawn-off Charleville",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Charleville",
["ID"] = "charleville",
["Type"] = "Ranged", ["Damage"] = 4, ["Speed"] = 1, ["Reach"] = 3, ["Ranged"] = true,
["Note"] = "Only a Musketeer or Commander can reload it. Has a melee mode.",
["Sidearm"] = "Valiance.rte/Shortsword",
["IconPath"] = "Valiance.rte/Devices/Weapons/Ranged/Flintlock/Flintlock.png",
["PresetName"] = "Charleville",
["TechName"] = "Valiance.rte"};

-- Thrown weapons get used up, so you start with Count of them and a sidearm
i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Throwing Knife",
["ID"] = "throwingknife",
["Type"] = "Thrown", ["Damage"] = 1, ["Speed"] = 5, ["Reach"] = 3, ["Ranged"] = true,
["Note"] = "Quick to throw.",
["IconPath"] = "Valiance.rte/Devices/Weapons/Thrown/ThrowingKnife/ThrowingKnife.png",
["PresetName"] = "Throwing Knife",
["TechName"] = "Valiance.rte",
["ClassName"] = "ThrownDevice",
["Count"] = 6,
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Throwing Axe",
["ID"] = "throwingaxe",
["Type"] = "Thrown", ["Damage"] = 3, ["Speed"] = 4, ["Reach"] = 3, ["Ranged"] = true,
["Note"] = "Can take off heads.",
["IconPath"] = "Valiance.rte/Devices/Weapons/Thrown/ThrowingAxe/ThrowingAxe.png",
["PresetName"] = "Throwing Axe",
["TechName"] = "Valiance.rte",
["ClassName"] = "ThrownDevice",
["Count"] = 3,
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Javelin",
["ID"] = "javelin",
["Type"] = "Thrown", ["Damage"] = 3, ["Speed"] = 2, ["Reach"] = 4, ["Ranged"] = true,
["Note"] = "Hold longer to throw harder.",
["IconPath"] = "Valiance.rte/Devices/Weapons/Thrown/Javelin/Javelin000.png",
["PresetName"] = "Javelin",
["TechName"] = "Valiance.rte",
["ClassName"] = "ThrownDevice",
["Count"] = 3,
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Firepot",
["ID"] = "firepot",
["Type"] = "Thrown", ["Damage"] = 3, ["Speed"] = 3, ["Reach"] = 2, ["Ranged"] = true,
["Note"] = "Burns everyone near it, you too.",
["IconPath"] = "Valiance.rte/Devices/Weapons/Thrown/Firepot/Firepot.png",
["PresetName"] = "Firepot",
["TechName"] = "Valiance.rte",
["ClassName"] = "TDExplosive",
["Count"] = 2,
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Blackpowder Bomb",
["ID"] = "blackpowderbomb",
["Type"] = "Thrown", ["Damage"] = 5, ["Speed"] = 2, ["Reach"] = 2, ["Ranged"] = true,
["Note"] = "Goes off after 4-8 seconds.",
["IconPath"] = "Valiance.rte/Devices/Weapons/Thrown/Blackpowder/Blackpowder.png",
["PresetName"] = "Blackpowder Bomb",
["TechName"] = "Valiance.rte",
["ClassName"] = "TDExplosive",
["Count"] = 2,
["Sidearm"] = "Valiance.rte/Shortsword"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Holy Hand Grenade",
["ID"] = "holyhandgrenade",
["Type"] = "Thrown", ["Damage"] = 5, ["Speed"] = 1, ["Reach"] = 2, ["Ranged"] = true,
["Note"] = "Goes off after 7.5 seconds. Run.",
["IconPath"] = "Valiance.rte/Devices/Weapons/Thrown/Holy/Holy000.png",
["PresetName"] = "Holy Hand Grenade",
["TechName"] = "Valiance.rte",
["ClassName"] = "TDExplosive",
["Count"] = 1,
["Sidearm"] = "Valiance.rte/Shortsword"};

-- Makes one weapon from the list above, by its module and preset name. Not every weapon is a HDFirearm.
function ValianceMasterList.CreatePrimary(fullName)
	for _, weapon in ipairs(ValianceMasterList.PrimaryWeapons) do
		if weapon.TechName .. "/" .. weapon.PresetName == fullName then
			if weapon.ClassName == "ThrownDevice" then
				return CreateThrownDevice(fullName), weapon;
			elseif weapon.ClassName == "TDExplosive" then
				return CreateTDExplosive(fullName), weapon;
			end
			return CreateHDFirearm(fullName), weapon;
		end
	end
	return CreateHDFirearm(fullName);
end

-- Puts a weapon in an actor's hands. In a match, thrown weapons come with a few spares, and weapons that can't be used up close with a sidearm.
-- prepare is called with every device before it's handed over.
function ValianceMasterList.GivePrimary(actor, fullName, withSpares, prepare)
	local device, weapon = ValianceMasterList.CreatePrimary(fullName);
	local thrown = IsThrownDevice(device);
	local devices = {device};
	if weapon and withSpares then
		for i = 2, weapon.Count or 1 do
			table.insert(devices, (ValianceMasterList.CreatePrimary(fullName)));
		end
		if weapon.Sidearm then
			table.insert(devices, (ValianceMasterList.CreatePrimary(weapon.Sidearm)));
		end
	end
	for _, item in ipairs(devices) do
		if prepare then
			prepare(item);
		end
		actor:AddInventoryItem(item);
	end
	if thrown then
		actor:EquipThrowable(true);
	else
		actor:EquipFirearm(true);
	end
end

-------  OFFHAND_WEAPON  -------
local i = 1;
ValianceMasterList.OffHandWeapons[i] = {["DisplayName"] = "Wooden Kite Shield",
["ID"] = "wooden_kite_shield",
["IconPath"] = "Valiance.rte/Devices/Shields/WoodKite/WoodKite000.bmp",
["PresetName"] = "Wooden Kite Shield",
["TechName"] = "Valiance.rte"};
i = i + 1;

ValianceMasterList.OffHandWeapons[i] = {["DisplayName"] = "Parrying Buckler",
["ID"] = "parrying_buckler",
["IconPath"] = "Valiance.rte/Devices/Shields/ParryingShield/ParryingShield000.png",
["PresetName"] = "Parrying Buckler",
["TechName"] = "Valiance.rte"};
i = i + 1;

ValianceMasterList.OffHandWeapons[i] = {["DisplayName"] = "Medium Shield",
["ID"] = "medium_shield",
["IconPath"] = "Valiance.rte/Devices/Shields/MediumShield/MediumShieldIcon.png",
["PresetName"] = "Medium Shield",
["TechName"] = "Valiance.rte"};
i = i + 1;

ValianceMasterList.OffHandWeapons[i] = {["DisplayName"] = "Tower Shield",
["ID"] = "tower_shield",
["IconPath"] = "Valiance.rte/Devices/Shields/LargeShield/LargeShield000.png",
["PresetName"] = "Tower Shield",
["TechName"] = "Valiance.rte"};
i = i + 1;

-------  MAPS  -------
local i = 1;
ValianceMasterList.Maps[i] = {["DisplayName"] = "Cave Combat",
								  ["ID"] = "cave_combat",
								  ["SceneName"] = "Cave Combat",
								  ["Description"] = [[
A humble, snowy cave abode.
Its owners come at you one by one,
and they did not invite you.]],
								  ["Enemies"] = {
									["Valiance.rte/Crusader"] = {
										{
											Pos = Vector(2026.09, 501.118),
											IsHFlipped = true,
											Primary = "Valiance.rte/Longsword",
											OffHand = "Valiance.rte/Wooden Kite Shield",
											Skill = 0.75,
											MaxHealth = 100
										},
										{
											Pos = Vector(2026.09, 501.118),
											IsHFlipped = true,
											Primary = "Valiance.rte/Longsword",
											OffHand = "Valiance.rte/Wooden Kite Shield",
											Skill = 0.75,
											MaxHealth = 100
										}
									}
								  },
								  ["Preview"] = "Valiance.rte/Scenes/Maps/CaveCombat/Preview.png",
								  ["Script"] = "CaveCombat/CaveCombat.lua"};
i = i + 1;