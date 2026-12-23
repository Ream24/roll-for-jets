--!strict
-- Background music (task 78). An admin picks the track in the admin panel (Music tab) and everyone
-- in that server hears it. Tracks are from the Creator Store (APM Music and DistroKid, free to use
-- in any experience). Level evens out how loud each recording is (measured in the game).
export type Track = { Id: string, Name: string, Mood: string, Asset: number, Level: number }

local Music = {
	Default = "Battle", -- what a new server starts with; "Off" for silence
	Volume = 0.22, -- under the weapons and engines
	Fade = 1.5, -- seconds, when the track changes
	Tracks = {
		{ Id = "Battle", Name = "Epic Battle", Mood = "orchestra and choir", Asset = 93280557270748, Level = 1.2 },
		{ Id = "Metal", Name = "Metal Assault", Mood = "orchestral metal", Asset = 72887189458782, Level = 0.88 },
		-- For grinding and relaxing: even, unhurried tracks that stay in the background.
		{ Id = "Summer", Name = "Summer Air", Mood = "chill house", Asset = 73182362541595, Level = 0.78 },
		{ Id = "Afternoon", Name = "Busy Afternoon", Mood = "laid-back", Asset = 128720323434628, Level = 0.95 },
		{ Id = "Breeze", Name = "Gentle Breeze", Mood = "soft and calm", Asset = 116661985890903, Level = 1.4 },
	} :: { Track },
	ById = {} :: { [string]: Track },
}

for _, t in Music.Tracks do
	Music.ById[t.Id] = t
end

return Music
