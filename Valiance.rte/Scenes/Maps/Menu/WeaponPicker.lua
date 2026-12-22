-- The grid of all weapons that opens from the Weapon button.
-- Every row is one type from ValianceMasterList.WeaponTypes. The marked weapon is put in the warrior's hand right away.
local picker = {};

local CELL_WIDTH = 41;
local PITCH_X, GAP_Y = 52, 9;
-- Inner height of the cells. Melee weapons are long, and lie diagonally in their cell
local ROW_HEIGHT = 32;
local LOW_ROW_HEIGHTS = {Ranged = 25, Thrown = 19};
local LABEL_WIDTH, INFO_WIDTH = 46, 106;
local TOP, BOTTOM, MARGIN = 20, 14, 3;

local COLORS = {
	Panel = 93, Edge = 21, Dark = 245, Pip = 122, EmptyPip = 247
};

-- FrameMan:SplitStringToFitWidth breaks lines in the middle of words
local function wrapWords(line, width, isSmall)
	local result, current = "", "";
	for word in line:gmatch("%S+") do
		local longer = current == "" and word or current .. " " .. word;
		if current ~= "" and FrameMan:CalculateTextWidth(longer, isSmall) > width then
			result = result .. current .. "\n";
			current = word;
		else
			current = longer;
		end
	end
	return result .. current;
end

function picker:Initialize(menu)
	self.Menu = menu;
	self.State = {}; -- Per player, only while it's open

	self.Rows = {};
	self.Columns = 0;
	self.Height = TOP + BOTTOM;
	for _, name in ipairs(ValianceMasterList.WeaponTypes) do
		local row = {Name = name, Items = {}, Y = self.Height - BOTTOM, Height = LOW_ROW_HEIGHTS[name] or ROW_HEIGHT};
		for i, weapon in ipairs(ValianceMasterList.PrimaryWeapons) do
			if weapon.Type == name then
				table.insert(row.Items, i);
			end
		end
		if #row.Items > 0 then
			table.insert(self.Rows, row);
			self.Height = self.Height + row.Height + GAP_Y;
			self.Columns = math.max(self.Columns, #row.Items);
		end
	end

	self.Width = MARGIN * 2 + LABEL_WIDTH + self.Columns * PITCH_X + INFO_WIDTH;
end

function picker:IsOpen(player)
	return self.State[player] ~= nil;
end

function picker:Open(player)
	local selected = self.Menu.SelectedPrimaryWeapons[player];
	local state = {Row = 1, Column = 1, Original = selected};
	for r, row in ipairs(self.Rows) do
		for c, index in ipairs(row.Items) do
			if index == selected + 1 then
				state.Row, state.Column = r, c;
			end
		end
	end
	self.State[player] = state;
	self.Menu:PlaySound("Open");
end

function picker:Close(player, cancel)
	if cancel then
		self:Select(player, self.State[player].Original);
	end
	self.State[player] = nil;
	self.Menu:PlaySound("Close");
end

function picker:Select(player, index)
	if self.Menu.SelectedPrimaryWeapons[player] ~= index then
		self.Menu.SelectedPrimaryWeapons[player] = index;
		self.Menu:ReplacePrimary(player);
	end
end

function picker:Press(player, name)
	local state = self.State[player];
	if name == "Continue" then
		self:Close(player);
		return;
	elseif name == "Cancel" then
		self:Close(player, true);
		return;
	elseif name == "Left" or name == "Right" then
		local count = #self.Rows[state.Row].Items;
		state.Column = (math.min(state.Column, count) - 1 + (name == "Right" and 1 or -1)) % count + 1;
	else
		-- Column is remembered when passing a shorter row
		state.Row = (state.Row - 1 + (name == "Down" and 1 or -1)) % #self.Rows + 1;
	end

	local items = self.Rows[state.Row].Items;
	self:Select(player, items[math.min(state.Column, #items)] - 1);
	self.Menu:PlaySound("Scroll");
end

function picker:DrawInfo(screen, pos, weapon)
	local width = INFO_WIDTH - 7;
	local y = 0;
	local text = function(line, isSmall, gap)
		PrimitiveMan:DrawTextPrimitive(screen, pos + Vector(0, y), line, isSmall, 0);
		y = y + FrameMan:CalculateTextHeight(line, 0, isSmall) + (gap or 2);
	end
	local wrapped = function(line, gap)
		text(wrapWords(line, width, true), true, gap);
	end

	text(wrapWords(weapon.DisplayName, width, false), false, 6);

	if weapon.MetRequirements == false then
		wrapped("Keep playing to unlock!");
		return;
	end

	for _, stat in ipairs({{"Damage", weapon.Damage}, {"Speed", weapon.Speed}, {weapon.Ranged and "Range" or "Reach", weapon.Reach}}) do
		PrimitiveMan:DrawTextPrimitive(screen, pos + Vector(0, y), stat[1], true, 0);
		for i = 1, 5 do
			local corner = pos + Vector(38 + i * 10, y + 2);
			PrimitiveMan:DrawBoxFillPrimitive(screen, corner, corner + Vector(7, 5), i <= (stat[2] or 0) and COLORS.Pip or COLORS.EmptyPip);
		end
		y = y + 11;
	end
	y = y + 4;

	wrapped(self.Menu:IsOneHanded(weapon) and "One-handed" or "Two-handed", 5);
	local sidearm = weapon.Sidearm and "a " .. weapon.Sidearm:gsub(".+/", "");
	if weapon.Count then
		wrapped("You get " .. weapon.Count .. (sidearm and ", and " .. sidearm or ""), 5);
	elseif sidearm then
		wrapped("Comes with " .. sidearm, 5);
	end
	if weapon.Note then
		wrapped(weapon.Note);
	end
end

function picker:Draw(screen, player, center)
	local menu = self.Menu;
	local state = self.State[player];
	local corner = Vector(math.floor(center.X - self.Width / 2), math.floor(center.Y - self.Height / 2));
	local size = Vector(self.Width, self.Height);

	PrimitiveMan:DrawBoxFillPrimitive(screen, corner - Vector(2, 2), corner + size + Vector(2, 2), COLORS.Dark);
	PrimitiveMan:DrawBoxPrimitive(screen, corner - Vector(1, 1), corner + size + Vector(1, 1), COLORS.Edge);
	PrimitiveMan:DrawBoxFillPrimitive(screen, corner, corner + size, COLORS.Panel);

	PrimitiveMan:DrawTextPrimitive(screen, corner + Vector(MARGIN, 3), "Choose your weapon", false, 0);
	PrimitiveMan:DrawTextPrimitive(screen, corner + Vector(MARGIN, self.Height - 12), "Move: choose     Fire: done", true, 0);

	local weapons = menu.PrimaryWeapons[player];
	for r, row in ipairs(self.Rows) do
		local rowPos = corner + Vector(MARGIN, row.Y);
		PrimitiveMan:DrawTextPrimitive(screen, rowPos + Vector(0, math.floor(row.Height / 2) - 2), row.Name, true, 0);

		for c, index in ipairs(row.Items) do
			local weapon = weapons[index];
			local posA = rowPos + Vector(LABEL_WIDTH + (c - 1) * PITCH_X, 3);
			local selected = r == state.Row and c == math.min(state.Column, #row.Items);
			local design = weapon.MetRequirements == false and 3 or 1;
			menu:MenuDrawBox(player, posA, posA + Vector(CELL_WIDTH, row.Height), selected, design);
			if weapon.IconPath then
				PrimitiveMan:DrawBitmapPrimitive(screen, posA + Vector(math.floor(CELL_WIDTH / 2), math.floor(row.Height / 2)), weapon.IconPath, 0);
			end
		end
	end

	local infoPos = corner + Vector(self.Width - INFO_WIDTH + 4, 5);
	PrimitiveMan:DrawLinePrimitive(screen, infoPos + Vector(-6, 0), infoPos + Vector(-6, self.Height - 10), COLORS.Edge);
	self:DrawInfo(screen, infoPos, weapons[menu.SelectedPrimaryWeapons[player] + 1]);
end

return picker;
