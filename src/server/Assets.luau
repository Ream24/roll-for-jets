--!strict
-- Loads a model asset for the plane builder and the enemies.
-- InsertService:LoadAsset only works for the account that owns the asset (Ream), so in a
-- collaborator's Studio playtest it fails and planes fall back to blocks. The place keeps a copy
-- of each model in ServerStorage.ModelCache, named by asset id, which every collaborator can
-- read. A cached copy wins; LoadAsset is the fallback, e.g. right after new ids are pasted into
-- Config/Models and before the cache is refreshed (see assets/models/README.md).
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")

local Assets = {}

Assets.CACHE_NAME = "ModelCache"

-- A fresh copy the caller may change or destroy, or nil and the reason.
function Assets.load(assetId: number): (Instance?, string?)
	local cache = ServerStorage:FindFirstChild(Assets.CACHE_NAME)
	local cached = cache and cache:FindFirstChild(tostring(assetId))
	if cached then
		return cached:Clone(), nil
	end
	local ok, result = pcall(InsertService.LoadAsset, InsertService, assetId)
	if not ok then
		return nil, tostring(result)
	end
	return result, nil
end

return Assets
