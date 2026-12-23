--!strict
-- Who can use the admin panel in the live game. The place owner is always an admin, and in
-- Studio playtests everyone is (only people who can edit the place can start one).
-- Add more people by Roblox UserId (find it in the profile URL: roblox.com/users/<UserId>/profile).
-- Named admins (the owner and this list) wear a hammer tag over their head, in Studio too.

return {
	UserIds = {
		11979860321, -- Ream2419, owner (game moved to a group on 2026-12-19)
		1631328302, -- AndreiArdeiH00t, collaborator (2026-12-19)
	} :: { number },
	TagText = "🔨 Admin",
	TagColor = Color3.fromRGB(255, 170, 40),

	-- Everyone's normal walking speed (Ream), and the ones an admin can pick in the panel (task 55).
	-- Roblox's own default is 16.
	NormalWalkSpeed = 40,
	WalkSpeeds = { 16, 32, 40, 50, 80, 120 } :: { number },
	-- What one press of a "give" button adds.
	Give = { Coins = 100000, Gems = 1000, Sapphires = 10 } :: { [string]: number },
}
