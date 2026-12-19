--!strict
-- Who can use the admin panel in the live game. The place owner is always an admin, and in
-- Studio playtests everyone is (only people who can edit the place can start one).
-- Add more people by Roblox UserId (find it in the profile URL: roblox.com/users/<UserId>/profile).
-- Named admins (the owner and this list) wear a hammer tag over their head, in Studio too.

return {
	UserIds = {
		1631328302, -- AndreiArdeiH00t, collaborator (2026-12-19)
	} :: { number },
	TagText = "🔨 Admin",
	TagColor = Color3.fromRGB(255, 170, 40),
}
