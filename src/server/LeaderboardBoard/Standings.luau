--!strict
-- A page boundary can split a tie. Carry only the previous score, rank and
-- number of valid pilots, even when the last local pilot is many pages down.
export type Row = { UserId: number, Meters: number, Rank: number, Name: string? }
export type Cursor = { Count: number, Last: number?, Rank: number }
export type Entry = { key: string, value: number }

local Standings = {}

function Standings.cursor(): Cursor
	return { Count = 0, Last = nil, Rank = 0 }
end

function Standings.read(cursor: Cursor, entries: { Entry }, maxMeters: number, studio: boolean): { Row }
	local rows: { Row } = {}
	for _, entry in entries do
		local id = tonumber(entry.key)
		local score = entry.value
		if not id or id % 1 ~= 0 or (id <= 0 and not studio) or tostring(id) ~= entry.key then
			continue
		end
		if type(score) ~= "number" or score % 1 ~= 0 or score < 1 or score > maxMeters then
			continue
		end
		cursor.Count += 1
		if cursor.Last ~= score then
			cursor.Rank = cursor.Count
			cursor.Last = score
		end
		table.insert(rows, { UserId = id, Meters = score, Rank = cursor.Rank })
	end
	return rows
end

return Standings
