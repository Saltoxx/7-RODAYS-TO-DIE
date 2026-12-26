--!strict
-- The only code that touches data stores. One server at a time owns a key: it takes a lease when it loads, renews it with
-- every write, and once another server holds the lease its writes are refused. A key that did not load cannot be written.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Save = {}

local SCHEMA = 1
local LEASE = 120 -- seconds a crashed server keeps its keys
Save.EVERY = 40 -- seconds between saves; three chances before the lease runs out
Save.mocked = false
Save.closing = false -- the server is shutting down

type Record = { schema: number, token: string?, ends: number?, job: string?, data: any } -- job: the server that has it
local tokens: { [string]: string } = {} -- keys this server owns
local store: any = nil

-- Stands in for the real store in Studio when API access is off. Text in ServerStorage, so a test can read it or put it there.
local function mock(): any
	local folder = ServerStorage:FindFirstChild("MockSaves") or Instance.new("Folder")
	folder.Name = "MockSaves"
	folder.Parent = ServerStorage
	return {
		UpdateAsync = function(_, key: string, change: (any) -> any)
			local at = folder:FindFirstChild(key) :: StringValue?
			local failing = ServerStorage:GetAttribute("TestFail") -- "User", "World" or "." for both, in a test
			local fails = failing ~= nil and key:find(failing) ~= nil
			if fails and not ServerStorage:GetAttribute("TestFailLate") then
				error("test outage")
			end
			local new = change(if at then HttpService:JSONDecode(at.Value) else nil)
			if new ~= nil then
				local value = at or Instance.new("StringValue")
				value.Name, value.Value = key, HttpService:JSONEncode(new)
				value.Parent = folder
			end
			if fails then -- written, but the answer got lost
				error("test outage after writing")
			end
			return new
		end,
	}
end

local function open(): any
	if store then
		return store
	end
	if RunService:IsStudio() then -- never the live saves
		local ok, real = pcall(function()
			-- A test sets this attribute before Play and clears it after, so it cannot touch the world the owner plays in Studio
			assert(ServerStorage:GetAttribute("TestSaves") ~= "mock", "test store")
			local s = DataStoreService:GetDataStore(if ServerStorage:GetAttribute("TestSaves") then "TestSaves" else "StudioSaves")
			s:GetAsync("probe")
			return s
		end)
		Save.mocked = not ok
		store = if ok then real else mock()
	else
		store = DataStoreService:GetDataStore("Saves")
	end
	return store
end

-- Tries an update up to `times`, waiting longer each time. `change` must not yield.
local function update(key: string, times: number, change: (Record?) -> Record?): boolean
	for try = 1, times do
		local ok, err = pcall(function()
			local user = tonumber(key:match("_(%d+)$")) -- none for the made-up players of a Studio test server
			open():UpdateAsync(key, function(old: any)
				local new = change(old)
				if new == nil then
					return nil
				end
				return new, if user then { user } else nil
			end)
		end)
		if ok then
			return true
		end
		warn(`Save: {key} try {try} failed: {err}`)
		if try < times then
			task.wait(2 ^ (try - 1) + math.random())
		end
	end
	return false
end

-- "ready" and what was saved (nil if nothing was), "locked" and that server's JobId while another server has it, "failed" if it could not be read.
function Save.load(key: string): (string, any)
	local token = HttpService:GenerateGUID(false)
	for try = 1, 5 do
		local status, data = "failed", nil
		local reached = update(key, 3, function(old)
			local now = os.time()
			if old and old.schema > SCHEMA then
				status = "failed" -- written by a newer version of the game: leave it alone
				return nil
			end
			if old and old.token and old.token ~= token and (old.ends or 0) > now then
				status, data = "locked", old.job
				return nil
			end
			status, data = "ready", old and old.data
			return { schema = SCHEMA, token = token, ends = now + LEASE, job = game.JobId, data = data }
		end)
		if not reached then
			return "failed", nil
		elseif status == "ready" then
			tokens[key] = token
			return status, data
		elseif status == "failed" or try == 5 then
			return status, data
		end
		task.wait(3) -- the server they just left may still be saving
	end
	return "locked", nil
end

-- Writes `data`, or only renews the lease when it is nil. `release` hands the key back. False if it was not written.
function Save.write(key: string, data: any, release: boolean?): boolean
	local token = tokens[key]
	if not token then
		return false
	end
	local kept = false
	local reached = update(key, 4, function(old)
		kept = old ~= nil and old.token == token
		if not old or not kept then
			return nil
		end
		return {
			schema = SCHEMA,
			token = if release then nil else token,
			ends = if release then nil else os.time() + LEASE,
			job = if release then nil else game.JobId,
			data = if data == nil then old.data else data,
		}
	end)
	if release and reached and kept and tokens[key] == token then
		tokens[key] = nil
	end
	if reached and not kept and tokens[key] == token then
		tokens[key] = nil -- another server has it now
		warn(`Save: lost {key} to another server`)
	end
	return reached and kept
end

function Save.owns(key: string): boolean
	return tokens[key] ~= nil
end

return Save
