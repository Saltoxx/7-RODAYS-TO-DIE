--!strict
-- Who owns which skins, and whether a request for one is allowed. Knows nothing of players or saves: Main passes in what it holds.
-- Skins belong to the survivor's account, not to their bag, and outlive death and new worlds.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Registry = require(ReplicatedStorage:WaitForChild("Cosmetics"):WaitForChild("Registry"))

local Skins = {}

-- at: when it last changed, in milliseconds. gone: taken back; kept so that an older copy of the save cannot return it.
export type Owned = { at: number, from: string, gone: boolean? }
export type Collection = { owned: { [string]: Owned } }

local MOST = 1000 -- more than this in a save is not something the game wrote
local EVERY = 0.5 -- seconds between requests

function Skins.fresh(): Collection
	return { owned = {} }
end

-- What a save holds, or an empty collection for saves from before there were skins.
-- Ids the game does not know are kept: the skin may be back in the next version.
function Skins.clean(saved: any): Collection
	local out, n = Skins.fresh(), 0
	local owned = if type(saved) == "table" then saved.owned else nil
	for id, info in if type(owned) == "table" then owned else {} do
		if type(id) == "string" and #id <= 40 and type(info) == "table" and n < MOST then
			n += 1
			out.owned[id] = {
				at = if type(info.at) == "number" and info.at == info.at then info.at else 0,
				from = if type(info.from) == "string" then info.from:sub(1, 40) else "unknown",
				gone = if info.gone == true then true else nil,
			}
		end
	end
	return out
end

-- Two copies of one survivor's collection. For each skin the newer word counts.
function Skins.merge(a: Collection, b: Collection): Collection
	local out = Skins.fresh()
	for _, from in { a, b } do
		for id, info in from.owned do
			local have = out.owned[id]
			if not have or info.at > have.at then
				out.owned[id] = info
			end
		end
	end
	return out
end

function Skins.owns(collection: Collection, id: any): boolean
	if id == Registry.DEFAULT then
		return true
	end
	local info = if type(id) == "string" then collection.owned[id] else nil
	return info ~= nil and not info.gone
end

-- Ids only, for the client.
function Skins.list(collection: Collection): { string }
	local out = {}
	for id, info in collection.owned do
		if not info.gone then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- True if this gave them something new. from: what it was for, such as "admin" or "quest".
function Skins.unlock(collection: Collection, id: any, from: string, now: number): boolean
	if type(id) ~= "string" or not Registry.ALL[id] or Skins.owns(collection, id) then
		return false
	end
	local last = collection.owned[id]
	collection.owned[id] = { at = math.max(now, if last then last.at + 1 else 0), from = from }
	return true
end

function Skins.revoke(collection: Collection, id: any, now: number): boolean
	if id == Registry.DEFAULT or not Skins.owns(collection, id) then
		return false
	end
	local last = collection.owned[id]
	collection.owned[id] = { at = math.max(now, last.at + 1), from = last.from, gone = true }
	return true
end

-- May they put this skin on an item of this kind? If not, why. dev: may use the test skins.
function Skins.check(collection: Collection, id: any, item: any, dev: boolean): (boolean, string?)
	if not Registry.supports(item) then
		return false, "That can't have a skin"
	elseif id == Registry.DEFAULT then
		return true, nil
	end
	local skin = if type(id) == "string" then Registry.ALL[id] else nil
	if not skin or not skin.enabled or skin.dev and not dev then
		return false, "That skin is not available"
	elseif not Registry.fits(id, item) then
		return false, "That skin does not fit"
	elseif not Skins.owns(collection, id) then
		return false, "You don't own that skin"
	end
	return true, nil
end

-- Has it been long enough since `last`?
function Skins.rested(last: number, now: number): boolean
	return now - last >= EVERY
end

function Skins.mark(): string
	return (HttpService:GenerateGUID(false):gsub("-", ""):sub(1, 16))
end

-- Gives everything here that can have a skin a mark of its own, so a request means one thing and not whatever is in that place by now.
function Skins.stamp(stores: { { [any]: any } })
	local seen: { [string]: any } = {}
	for _, store in stores do
		for _, stack in store do
			if Registry.supports(stack.id) then
				if type(stack.uid) ~= "string" or seen[stack.uid] and seen[stack.uid] ~= stack then
					stack.uid = Skins.mark()
				end
				seen[stack.uid] = stack
			end
		end
	end
end

return Skins
