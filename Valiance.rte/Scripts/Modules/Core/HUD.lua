local HUD = {};

function HUD:Initialize(activity)
	self.Activity = activity;

	self.CharWidth = {
		["white"] = {
			[" "] = 8, ["!"] = 8, ["#"] = 16, ["&"] = 14, ["'"] = 8, ["("] = 10,
			[")"] = 10, [","] = 8, ["."] = 8, ["1"] = 10, [":"] = 8, [";"] = 8,
			["@"] = 20, ["I"] = 8, ["M"] = 16, ["W"] = 16, ["["] = 10, ["]"] = 10,
			["`"] = 8, ["i"] = 8, ["j"] = 10, ["l"] = 8, ["m"] = 16, ["w"] = 16,
			["|"] = 8
		}
	};
end

--[[---------------------------------------------------------
	Name: DrawText( Screen, Pos, Text, Color, ... )
	Desc: Draw text like you normally do but it's custom

	local example = [[
	!"#$%&'()*+,-./0
	123456789:;<=>?@
	ABCDEFGHIJKLMNOP
	QRSTUVWXYZ[\]^_`
	abcdefghijklmnop
	qrstuvwxyz{|}~
	]]
------------------------------------------------------------]]
function HUD:DrawText(screen, pos, t, col, ...)
	col = col or "White";
	local str = {...};
	local x = 0;
	local y = 0;
	-- T is for text that has letters together
	for i = 1, #t do
		-- C is for character from text
		local c = t:sub(i, i);

		if (c == '\n') then
			y = y + 15;
			x = -12;
		end
		if (c == '\t') then
			x = x + 4 * 12;
		end
		-- W is to know how long it is at all
		local w = self.CharWidth[col] and self.CharWidth[c] or (str[1] or 12);
		-- "All" the way Down here in the Drawn Primitive Man

		-- P is for position because I hate myself
		local p =  Vector(x + w / 2, y + 12);

		-- F is for failed to find image file with following path and name
		local f = self.Activity.ModuleName .. "/Effects/Font/Big/" .. col .. "/" .. string.byte(c) .. ".png";

		PrimitiveMan:DrawBitmapPrimitive(screen, pos + p, f, 0);
		x = x + w;
	end
end

return HUD;