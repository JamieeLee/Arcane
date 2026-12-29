-- Shared low-frequency polling bus. Per-frame animation and native frame handlers
-- stay on their own drivers; data refreshes share this one heartbeat.
local C = Arcane
local P = {}
C.Poll = P
local jobs, ordered = {}, {}
local dispatching, dirty = false, false
local driver = CreateFrame("Frame", "ArcanePollDriver")
driver:Hide()

function P.Add(key, interval, callback, immediate)
	if type(key) ~= "string" or type(interval) ~= "number" or interval <= 0
		or type(callback) ~= "function" then return false end
	local job = jobs[key]
	if not job then
		job = { key = key }
		jobs[key] = job
		table.insert(ordered, job)
	end
	job.interval, job.callback, job.error = interval, callback, nil
	job.nextAt = immediate and 0 or GetTime() + interval
	driver:Show()
	return true
end

-- Events can request an early read; repeated requests coalesce into one tick.
function P.Kick(key)
	local job = jobs[key]
	if not job then return false end
	job.nextAt = 0
	return true
end

function P.Remove(key)
	local job = jobs[key]
	if not job then return false end
	jobs[key] = nil
	if dispatching then
		-- Do not shift indices under a running callback (including self-removal).
		dirty = true
	else
		for i = 1, table.getn(ordered) do
			if ordered[i] == job then table.remove(ordered, i); break end
		end
	end
	if not next(jobs) then driver:Hide() end
	return true
end

driver:SetScript("OnUpdate", function()
	local now = GetTime()
	dispatching = true
	-- The numeric loop captures its end before callbacks add new jobs.
	for i = 1, table.getn(ordered) do
		local job = ordered[i]
		-- Removed or replaced jobs are ignored until compaction below.
		if job and jobs[job.key] == job and now >= job.nextAt then
			-- Never replay missed intervals after an FPS hitch or a loading screen.
			job.nextAt = now + job.interval
			local ok, err = pcall(job.callback, now)
			if ok then
				job.error = nil
			elseif job.error ~= tostring(err) then
				job.error = tostring(err)
				if C.Print then C.Print("poll " .. job.key .. ": " .. job.error) end
			end
		end
	end
	dispatching = false
	if dirty then
		local last, n = table.getn(ordered), 0
		for i = 1, last do
			local job = ordered[i]
			if jobs[job.key] == job then
				n = n + 1
				ordered[n] = job
			end
		end
		-- Retire the tail through the table library to update Lua 5.0's
		-- remembered list size as well as its actual numeric entries.
		for i = last, n + 1, -1 do table.remove(ordered, i) end
		dirty = false
	end
end)
