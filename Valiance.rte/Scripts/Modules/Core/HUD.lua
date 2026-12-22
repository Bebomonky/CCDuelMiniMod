local HUD = {};

function HUD:Initialize(activity)
	self.Activity = activity;

	self.CharWidth = {
		["White"] = {
			[" "] = 8, ["!"] = 8, ["#"] = 16, ["&"] = 14, ["'"] = 8, ["("] = 10,
			[")"] = 10, [","] = 8, ["."] = 8, ["1"] = 10, [":"] = 8, [";"] = 8,
			["@"] = 20, ["I"] = 8, ["M"] = 16, ["W"] = 16, ["["] = 10, ["]"] = 10,
			["`"] = 8, ["i"] = 8, ["j"] = 10, ["l"] = 8, ["m"] = 16, ["w"] = 16,
			["|"] = 8
		}
	};
end

--[[---------------------------------------------------------
	Name: DrawText( Screen, Pos, Text, Color )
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
function HUD:DrawText(screen, pos, txt, col)
	col = col or "White";
	local x = 0;
	local y = 0;
	-- T is for text that has letters together
	for i = 1, #txt do
		-- C is for character from text
		local c = txt:sub(i, i);

		if (c == '\n') then
			y = y + 15;
			x = -12;
		end
		if (c == '\t') then
			x = x + 4 * 12;
		end
		-- W is to know how long it is at all
		local w = self.CharWidth[col] and self.CharWidth[col][c] or 12;
		-- "All" the way Down here in the Drawn Primitive Man

		-- P is for position because I hate myself
		local p =  Vector(x + math.floor(w / 2), y + 12);

		-- F is for failed to find image file with following path and name
		local f = self.Activity.ModuleName .. "/Effects/Font/Big/" .. col .. "/" .. string.byte(c) .. ".png";

		PrimitiveMan:DrawBitmapPrimitive(screen, Vector(math.floor(pos.X), math.floor(pos.Y)) + p, f, 0);
		x = x + w;
	end
end

function HUD:CalculateTextHeight(txt, maxWidth, col, width, height)
	if (#txt == 0) then
		return 0;
	end

	col = col or "White";
	local w = 0;
	local lastSpacePos = 0;
	local h = (height or 20);

	for i = 1, #txt do
		local c = txt:sub(i, i);

		if (c == '\n') then
			w = 0;
			h = h + (height or 20);
		end
		if (c == ' ') then
			lastSpacePos = i;
		end

		w = w + (self.CharWidth[col] and self.CharWidth[col][c] or (width or 12));
		if (maxWidth > 0 and w > maxWidth) then
			if (lastSpacePos > 0) then
				i = lastSpacePos;
				lastSpacePos = 0;
				w = 0;
				h = h + (height or 20);
			end
		end
	end

	return h;
end

function HUD:CalculateTextWidth(txt, col, width)
	col = col or "White";
	local w = 0;
	local widestLine = 0;

	for i = 1, #txt do
		local c = txt:sub(i, i);

		if (c == '\n') then
			if (w > widestLine) then
				widestLine = w;
			end
			w = 0;
		end

		w = w + (self.CharWidth[col] and self.CharWidth[col][c] or (width or 12));
	end
	if (w > widestLine) then
		widestLine = w;
	end
	
	return widestLine;
end

function HUD:DrawAlignedText(screen, x, y, txt, col, maxWidth)
	local textLine = txt;
	local lineStartPos = 0;
	local lineEndPos = 0;
	local lineWidth = 0;
	local yLine = y;
	yLine = yLine - (self:CalculateTextHeight(txt, maxWidth, col) / 2);

	while lineStartPos <= #txt do
		lineEndPos = string.find(txt, '\n', lineStartPos) or (#txt + 1);
		textLine = string.sub(txt, lineStartPos, lineEndPos - 1);
		lineWidth = self:CalculateTextWidth(textLine);
		lineStartPos = lineEndPos + 1;
		if (yLine + 12) >= 0 then
			self:DrawText(screen, Vector(x - lineWidth / 2, yLine), textLine, col);
		end
	end
end

return HUD;