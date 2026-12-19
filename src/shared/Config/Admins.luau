--!strict
-- Who can use the admin panel in the live game. The place owner is always an admin, and in
-- Studio playtests everyone is (only people who can edit the place can start one).
-- Add more people by Roblox UserId (find it in the profile URL: roblox.com/users/<UserId>/profile).

return {
	UserIds = {} :: { number },
}
