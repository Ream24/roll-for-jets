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
		{ Id = "March", Name = "War Drums", Mood = "military drums", Asset = 9040111018, Level = 1.1 },
		{ Id = "Synth", Name = "Sunset Flight", Mood = "80s synth", Asset = 99998027671539, Level = 0.68 },
		{ Id = "Piano", Name = "Calm Skies", Mood = "soft piano", Asset = 102696255971003, Level = 6 },
	} :: { Track },
	ById = {} :: { [string]: Track },
}

for _, t in Music.Tracks do
	Music.ById[t.Id] = t
end

return Music
