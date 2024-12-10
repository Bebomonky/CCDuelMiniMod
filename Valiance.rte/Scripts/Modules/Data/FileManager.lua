local fileManager = {}

function fileManager:Initialize(saveLoadHandler)
	self.saveLoadHandler = saveLoadHandler;
end

function fileManager:ReadOrWriteTable(path, tab, is_base64)
	if not LuaMan:FileExists(path) then
		self:WriteTableToFile("Mods/" .. path, tab, is_base64);
		return tab;
	end

	ExtensionMan.print_notice("[FILEMANAGER] Reading", "File: " .. path:match("[^/]+$"));
	tab = self:ReadFileAsTable("Mods/" .. path, is_base64);
	return tab;
end

function fileManager:ReadFile(path)
	if not LuaMan:FileExists(path) then
		ExtensionMan.print_notice("[FILEMANAGER] '", path .. "' File doesn't exist.");
		return;
	end
	local fileID = LuaMan:FileOpen(path, "r");
	local strTab = {};
	local i = 1;
	while not LuaMan:FileEOF(fileID) do
		strTab[i] = LuaMan:FileReadLine(fileID);
		i = i + 1;
	end
	LuaMan:FileClose(fileID);
	return table.concat(strTab);
end

function fileManager:WriteToFile(path, str)
	ExtensionMan.print_notice("[FILEMANAGER] Writing", "File: " .. path);
	local fileID = LuaMan:FileOpen(path, "w");
	LuaMan:FileWriteLine(fileID, str);
	LuaMan:FileClose(fileID);
end

function fileManager:ReadFileAsTable(file, is_base64)
	local fileStr = self:ReadFile(file);
	if fileStr == "" then
		fileStr = "{}";
	end

	--? If this leads to a loadstring line, double check if the file is encoded or is a table string
	if is_base64 then
		return self.saveLoadHandler:DeserializeTable(self:Decode(fileStr)); 
	end
	return self.saveLoadHandler:DeserializeTable(fileStr);
end

function fileManager:WriteTableToFile(path, tab, is_base64)
	local tabStr = self.saveLoadHandler:SerializeTable(tab);
	if is_base64 then
		self:WriteToFile(path, self:Encode(tabStr));
		return;
	end
	self:WriteToFile(path, tabStr);
end

--[[---------------------------------------------------------
	Name: Encode( str )
	Desc: Works in conjunction with SerializeTable.
		Must be used after SerializeTable
		Returns encoded string
------------------------------------------------------------]]
function fileManager:Encode(str)
	local actor = CreateActor("Base.rte/Null Actor");
	actor:SetEncodedStringValue("_", str);
	local encoded = actor:GetStringValue("_");
	DeleteEntity(actor);
	return encoded;
end

--[[---------------------------------------------------------
	Name: Decode( str )
	Desc: Works in conjunction with DeserializeTable.
		Must be used after DeserializeTable
		Returns decoded string
------------------------------------------------------------]]
function fileManager:Decode(str)
	local actor = CreateActor("Base.rte/Null Actor");
	actor:SetStringValue("_", str);
	local decoded = actor:GetEncodedStringValue("_");
	DeleteEntity(actor);
	return decoded;
end

return fileManager;