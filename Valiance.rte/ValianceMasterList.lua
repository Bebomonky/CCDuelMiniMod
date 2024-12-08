ValianceMasterList = {};

ValianceMasterList.Warriors = {};
ValianceMasterList.PrimaryWeapons = {};
ValianceMasterList.OffHandWeapons = {};
ValianceMasterList.Maps = {};

-------  WARRIORS  -------
local i = 1;
ValianceMasterList.Warriors[i] = {["DisplayName"] = "Crusader",
["IconPath"] = "Valiance.rte/Actors/Infantry/Crusader/HeadA.png",
["PresetName"] = "Crusader",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.Warriors[i] = {["DisplayName"] = "Knight",
["IconPath"] = "Valiance.rte/Actors/Infantry/Knight/HeadA.png",
["PresetName"] = "Knight",
["TechName"] = "Valiance.rte"};

-------  PRIMARY_WEAPON  -------
local i = 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Longsword",
["IconPath"] = "Valiance.rte/Devices/Weapons/Melee/Longsword/Longsword000.png",
["PresetName"] = "Longsword",
["TechName"] = "Valiance.rte"};

i = i + 1;
ValianceMasterList.PrimaryWeapons[i] = {["DisplayName"] = "Warhammer",
["IconPath"] = "Valiance.rte/Devices/Weapons/Melee/Warhammer/Warhammer000.png",
["PresetName"] = "Warhammer",
["TechName"] = "Valiance.rte"};

-------  OFFHAND_WEAPON  -------
local i = 1;
ValianceMasterList.OffHandWeapons[i] = {["DisplayName"] = "Wooden Kite Shield",
["IconPath"] = "Valiance.rte/Devices/Shields/WoodKite/WoodKite000.bmp",
["PresetName"] = "Wooden Kite Shield",
["TechName"] = "Valiance.rte"};
i = i + 1;

-------  MAPS  -------
local i = 1;
ValianceMasterList.Maps[i] = {["DisplayName"] = "Cave Combat",
								  ["SceneName"] = "Cave Combat",
								  ["Description"] = [[
This is the greatest Description of all time.
It's a very dangerous Hus.
Watch out]],
								  ["Enemies"] = {
									["Valiance.rte/Crusader"] = {
										{
											Pos = Vector(2026.09, 501.118),
											IsHFlipped = true,
											Primary = "Valiance.rte/Longsword",
											OffHand = "Valiance.rte/Wooden Kite Shield",
											Skill = 1.0,
											MaxHealth = 500
										},
										{
											Pos = Vector(2026.09, 501.118),
											IsHFlipped = true,
											Primary = "Valiance.rte/Longsword",
											OffHand = "Valiance.rte/Wooden Kite Shield",
											Skill = 1.0,
											MaxHealth = 500
										}
									}
								  },
								  ["Preview"] = "Valiance.rte/Scenes/Maps/CaveCombat/Preview.png",
								  ["Script"] = "CaveCombat/CaveCombat.lua"};
i = i + 1;