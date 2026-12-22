-- Flourishes, and what's done with a melee weapon during a warcry. For show only, except that a greataxe is swung for real.
-- Blocking and attacking both cut them short. The movements are from the original Mordhau mod.
-- Moves/Gestures.lua decides when they're done.
-- Needs to be listed between the weapon's MordhauStats.lua and MordhauSystem.lua in the .ini.
local ExtraPhaseSets = require("Devices/Weapons/Shared/ExtraPhaseSets");

local FLOURISH, FLOURISH_AGAIN = "Flourish PhaseSet", "Flourish Again PhaseSet";
local WARCRY, SHIELD_WARCRY_NAME = "Warcry PhaseSet", "Shield Warcry PhaseSet";

-- See ExtraPhaseSets.lua for what the steps mean. Sounds are the weapon's own ones.
local SHORT_WARCRY = {
	{time = 150, angle = 45, offset = {0, -15}},
	{time = 150, angle = 45, offset = {0, -15}},
	{time = 75, angle = 45, offset = {0, -5}},
	{time = 150, angle = 45, offset = {0, -15}},
	{time = 400, angle = 45, offset = {0, -15}},
	{time = 300},
};
local SHIELD_WARCRY = {
	{time = 250, frame = 6, angle = -90, offset = {-6, -5}},
	{time = 150, angle = -70, sound = "Whoosh Slash"},
	{time = 250, frame = 6, angle = -90, offset = {-6, -5}},
	{time = 100, frame = 4, angle = -70, offset = {-2, -2}, sound = "Whoosh Slash"},
	{time = 300},
};
local PEASANT_WARCRY = {
	{time = 250, angle = 45, offset = {0, -15}},
	{time = 700, angle = 45, offset = {0, -15}},
	{time = 300},
};
local PEASANT_FLOURISH = {
	{time = 300, angle = -45, offset = {6, -5}, sound = "Whoosh Stab"},
	{time = 200, angle = -90, offset = {6, 5}, sound = "Whoosh Slash"},
	{time = 100, angle = -95, offset = {6, 6}},
	{time = 200, angle = -45, offset = {6, -5}, sound = "Whoosh Stab"},
	{time = 100, angle = -40, offset = {6, -6}},
	{time = 250},
};
local CLUB_FLOURISH = {
	{time = 200, angle = -80, offset = {-6, -5}, sound = "Flourish"},
	{time = 150, angle = -70, offset = {-6, -5}},
	{time = 150, angle = -80, offset = {7, -2}},
	{time = 200},
};
local CLUB_WARCRY = {
	{time = 200, angle = -130, offset = {-3, 7}},
	{time = 200, angle = -130, offset = {-3, 7}},
	{time = 200, angle = -70, offset = {0, -15}},
	{time = 700, angle = -73, offset = {0, -15}},
	{time = 300},
};

-- again: repeated for as long as the key is held. shieldWarcry: used instead of the other one with a shield in the other hand.
local GESTURES = {
	["Axe"] = {
		flourish = {
			{time = 150, frame = 2, angle = -75, offset = {-6, -5}, sound = "Flourish"},
			{time = 100, frame = 4, angle = -75, offset = {-6, -5}},
			{time = 150, frame = 4, angle = 75, offset = {7, -2}},
			{time = 150},
		},
		warcry = SHORT_WARCRY,
		shieldWarcry = SHIELD_WARCRY,
	},
	["Flail"] = {
		flourish = {
			{time = 200, angle = -45, sound = "Chain Movement"},
			{time = 150, frame = 6, angle = 90, offset = {-6, -5}, sound = "Flourish"},
			{time = 120, angle = 45, offset = {-6, -5}},
			{time = 150, frame = 2, angle = -20, offset = {7, -2}},
			{time = 100},
		},
		again = {
			{time = 150, frame = 6, angle = 90, offset = {-6, -5}},
			{time = 120, angle = 45, offset = {-6, -5}, sound = "Flourish Continue"},
			{time = 100, frame = 2, angle = -20, offset = {7, -2}},
			{time = 100},
		},
		warcry = {
			{time = 200, angle = -45, sound = "Chain Movement"},
			{time = 150, frame = 6, angle = 90, offset = {-3, -15}, sound = "Flourish"},
			{time = 120, angle = 45, offset = {-3, -15}},
			{time = 150, frame = 2, angle = -20, offset = {7, -12}},
			{time = 150, frame = 6, angle = 90, offset = {-3, -15}, sound = "Flourish"},
			{time = 120, angle = 45, offset = {-3, -15}, sound = "Flourish Continue"},
			{time = 100, frame = 2, angle = -20, offset = {7, -12}},
			{time = 100},
		},
		shieldWarcry = {
			{time = 250, frame = 6, angle = -90, offset = {-6, -5}, sound = "Chain Movement"},
			{time = 150, angle = -70},
			{time = 250, frame = 6, angle = -90, offset = {-6, -5}, sound = "Chain Movement"},
			{time = 100, frame = 4, angle = -70, offset = {-2, -2}},
			{time = 300},
		},
	},
	["Greataxe"] = {
		flourish = {
			{time = 330, frame = 5, angle = 0, offset = {-4, -15}, sound = "Flourish"},
			{time = 300, frame = 5, angle = -45, offset = {-6, -5}},
			{time = 300, frame = 3, angle = -90, offset = {7, -2}},
			{time = 300},
		},
		warcry = {
			{time = 250, frame = 2, angle = 45, offset = {-3, -2}},
			{time = 250, frame = 2, angle = 45, offset = {-6, -5}},
			{time = 160, frame = 6, angle = -50, offset = {7, -2}, sound = "Whoosh Slash"},
			{time = 50, frame = 6, angle = -90, offset = {7, -2}},
			{time = 160, angle = -100, offset = {15, -4}, swing = "Slash PhaseSet"},
			{time = 600, angle = -90, offset = {5, -5}},
			{time = 250, angle = -75, offset = {9, -2}},
			{time = 250, angle = 25, offset = {4, 0}},
			{time = 200, frame = 5, angle = 25, offset = {0, -15}, sound = "Whoosh Slash"},
			{time = 500, frame = 5, angle = 25, offset = {0, -15}},
			{time = 330, frame = 6, angle = 25, offset = {-4, -15}},
			{time = 700, frame = 2, angle = 90, offset = {-4, -15}},
			{time = 50, frame = 2, angle = 20, offset = {3, -10}, sound = "Whoosh Slash"},
			{time = 140, angle = -190, offset = {15, 15}, swing = "Overhead PhaseSet"},
			{time = 300, angle = -125, offset = {10, 15}},
			{time = 900, frame = 6, angle = -10, offset = {3, -5}},
			{time = 600},
		},
	},
	["Greatsword"] = {
		flourish = {
			{time = 300, frame = 5, angle = -60, offset = {-6, -5}, sound = "Flourish"},
			{time = 300, frame = 3, angle = 70, offset = {-6, -5}},
			{time = 300, frame = 6, angle = 70, offset = {7, -2}},
			{time = 300},
		},
		warcry = {
			{time = 300, frame = 5, angle = -60, offset = {-6, -5}, sound = "Flourish"},
			{time = 300, frame = 3, angle = 70, offset = {-6, -5}},
			{time = 300, frame = 6, angle = 70, offset = {7, -2}},
			{time = 300, angle = -25, offset = {7, -2}},
			{time = 250, frame = 5, angle = -75, offset = {9, -2}},
			{time = 250, frame = 5, angle = 25, offset = {4, 0}},
			{time = 200, angle = 0, offset = {0, -15}, sound = "Whoosh Stab"},
			{time = 500, angle = 0, offset = {0, -15}},
			{time = 300},
		},
	},
	["Halberd"] = {
		flourish = {
			{time = 300, frame = 6, angle = 0, offset = {-6, -5}, sound = "Flourish"},
			{time = 100, frame = 6, angle = -30, offset = {-6, -5}},
			{time = 250, frame = 3, angle = -30, offset = {0, -2}},
			{time = 300},
		},
		warcry = {
			{time = 450, angle = -15, offset = {-2, 3}},
			{time = 250, angle = -15, offset = {6, -15}, sound = "Whoosh Stab"},
			{time = 500, angle = -15, offset = {6, -15}},
			{time = 300, angle = -60, offset = {6, -5}},
			{time = 450, angle = -60, offset = {6, -5}},
			{time = 300},
		},
	},
	["Longsword"] = {
		flourish = {
			{time = 150, frame = 4, angle = 180, offset = {-6, -5}, sound = "Flourish"},
			{time = 150, angle = 360, offset = {-6, -5}},
			{time = 150, frame = 4, angle = 180, offset = {7, -2}},
			{time = 150},
		},
		warcry = {
			{time = 250, angle = -45, offset = {6, -15}},
			{time = 500, angle = -45, offset = {6, -15}},
			{time = 200, angle = 15, offset = {0, -5}},
			{time = 150, angle = 45, offset = {0, -15}},
			{time = 150, angle = 45, offset = {0, -15}},
			{time = 75, angle = 45, offset = {0, -5}},
			{time = 150, angle = 45, offset = {0, -15}},
			{time = 400, angle = 45, offset = {0, -15}},
			{time = 300},
		},
	},
	["Maul"] = {
		flourish = {
			{time = 250, angle = -15, offset = {0, -10}, sound = "Flourish"},
			{time = 200, angle = -15, offset = {0, -10}},
			{time = 200, frame = 3, angle = -40, offset = {3, -5}},
			{time = 250, frame = 4, angle = -45, offset = {3, 0}},
			{time = 300, frame = 4, angle = 45, offset = {-4, 3}},
			{time = 300},
		},
		warcry = {
			{time = 350, angle = 15, offset = {0, -15}, sound = "Whoosh Stab"},
			{time = 700, angle = 15, offset = {0, -15}},
			{time = 300},
		},
	},
	["Shortsword"] = {
		flourish = {
			{time = 75, frame = 4, angle = 180, offset = {-6, -5}, sound = "Flourish"},
			{time = 75, frame = 4, angle = 200, offset = {-6, -5}},
			{time = 75, frame = 4, angle = 0, offset = {7, -2}},
			{time = 75},
		},
		warcry = SHORT_WARCRY,
		shieldWarcry = SHIELD_WARCRY,
	},
	["Warhammer"] = {
		flourish = {
			{time = 100, frame = 6, angle = 90, offset = {-6, -5}, sound = "Flourish"},
			{time = 100, angle = 45, offset = {-6, -5}},
			{time = 100},
		},
		warcry = {
			{time = 250, angle = 45, offset = {0, -15}},
			{time = 150, angle = 60, offset = {0, -5}},
			{time = 150, angle = 45, offset = {0, -15}},
			{time = 700, angle = 45, offset = {0, -15}},
			{time = 300},
		},
		shieldWarcry = SHIELD_WARCRY,
	},
	["Peasant Club"] = {
		flourish = PEASANT_FLOURISH,
		warcry = PEASANT_WARCRY,
	},
	["Peasant Fork"] = {
		flourish = PEASANT_FLOURISH,
		warcry = PEASANT_WARCRY,
	},
	["Peasant Pan"] = {
		flourish = PEASANT_FLOURISH,
		warcry = PEASANT_WARCRY,
		shieldWarcry = SHIELD_WARCRY,
	},
	["Peasant Shovel"] = {
		flourish = PEASANT_FLOURISH,
		warcry = PEASANT_WARCRY,
	},
	["Charleville Club"] = {
		flourish = CLUB_FLOURISH,
		warcry = CLUB_WARCRY,
	},
	["Sawn-off Charleville Club"] = {
		flourish = CLUB_FLOURISH,
		warcry = CLUB_WARCRY,
	},
};

-- Weapons whose sounds are named after something else
local SOUND_NAMES = {["Charleville Club"] = "Flintlock", ["Sawn-off Charleville Club"] = "Flintlock"};

local function add(self, name, steps)
	local soundName = SOUND_NAMES[self.PresetName] or string.gsub(self.PresetName, " ", "");
	local isAttack = false;
	local finished = {};
	for i, step in ipairs(steps) do
		finished[i] = {
			time = step.time, angle = step.angle, offset = step.offset, frame = step.frame, swing = step.swing,
			sound = step.sound and CreateSoundContainer(step.sound .. " Valiance " .. soundName, "Valiance.rte"),
			cancellable = true, interruptible = not step.swing,
		};
		isAttack = isAttack or step.swing ~= nil;
		if steps[i + 1] and steps[i + 1].swing then
			-- Whoever was hit by the last swing can be hit by the next one too
			finished[i].onEnd = function (self)
				self.HitMOTable = {};
				self.PhaseSetWasBlocked = false;
				self.PhaseSetWasInterruptedByTerrain = false;
			end
		end
	end
	if name == FLOURISH or name == FLOURISH_AGAIN then
		finished[#finished].onEnd = function (self)
			if self:NumberValueExists("Valiance_FlourishHeld") and self.PhaseSetIndexForName[FLOURISH_AGAIN] then
				ExtraPhaseSets.Start(self, FLOURISH_AGAIN);
			end
		end
	end
	local phaseSet = ExtraPhaseSets.Add(self, name, finished);
	if phaseSet then
		phaseSet.isGesture = true;
		phaseSet.isWarcry = name == WARCRY or name == SHIELD_WARCRY_NAME;
		-- So that enemies don't try to block it
		phaseSet.isAttackingPhaseSet = isAttack;
		phaseSet.HFlipSwitchLimit = -1;
	end
	return phaseSet ~= nil;
end

function Create(self)
	local gestures = GESTURES[self.PresetName];
	if gestures and add(self, FLOURISH, gestures.flourish) then
		self.HasGestures = true;
		add(self, WARCRY, gestures.warcry);
		if gestures.again then
			add(self, FLOURISH_AGAIN, gestures.again);
		end
		if gestures.shieldWarcry then
			self.HasShieldWarcry = add(self, SHIELD_WARCRY_NAME, gestures.shieldWarcry);
		end
	end
end

local function hasShield(self)
	local root = self:GetRootParent();
	if not IsAHuman(root) then
		return false;
	end
	local other = ToAHuman(root).EquippedBGItem;
	return other ~= nil and other:IsInGroup("Shields");
end

function ThreadedUpdate(self)
	local warcry, flourish = self:NumberValueExists("Valiance_WarcryInput"), self:NumberValueExists("Valiance_FlourishInput");
	if not warcry and not flourish then
		return;
	end
	self:RemoveNumberValue("Valiance_WarcryInput");
	self:RemoveNumberValue("Valiance_FlourishInput");
	if not self.HasGestures or not self.Parent or not MovableMan:ValidMO(self.Parent) then
		return;
	end
	
	local current = ExtraPhaseSets.GetCurrent(self);
	if warcry then
		if not (current and current.isWarcry) then
			ExtraPhaseSets.Start(self, self.HasShieldWarcry and hasShield(self) and SHIELD_WARCRY_NAME or WARCRY);
		end
	elseif not (current and current.isGesture) then
		ExtraPhaseSets.Start(self, FLOURISH);
	end
end
