--!nonstrict
-- EXAMPLE: joins the grade to an excavator's step script. Put this first, then the whole of cherry_grade.luau, then the step()
-- at the end of this file. The names and numbers here are made up: use your own machine's bodies, rams, joints and pins.
local clamp = math.clamp
local base, house, stick, hitch, coupler = machine.body("under"), machine.body("house"), machine.body("stick"), machine.body("hitch"), machine.body("coupler")
local swing_r, boom_r, stick_r, bucket_r = machine.ram("swing_ram"), machine.ram("boom_ram"), machine.ram("stick_ram"), machine.ram("curl_ram")
local hold = machine.grade("hold")      -- the [[grade_hold]] in the item file, with edge = "pinned"
local tool_v = machine.value("tool")    -- a [[value]]: which bucket of TOOLS is on, 0 when it is not known

-- the pins, in metres as they stand in the item file: x to the left, y up, z ahead
local FOOT, KNEE = { x = 0, y = 2.17, z = 0.30 }, { x = 0, y = 4.95, z = 6.07 }
local NOSE, COUP = { x = 0, y = 1.95, z = 7.20 }, { x = 0, y = 2.03, z = 7.31 }

-- the buckets, up and ahead of the coupler: half the width, the cutting edge, and the corners that can hang lower than it.
-- A bucket that is not listed still works: its edge is learnt as it moves
local TOOLS = {
	{ id = "my_bucket", half = 0.85, lip = { -0.925, 2.073 }, low = { { 0.900, 1.325 }, { 0.487, 1.658 }, { -0.179, 1.867 } } },
}

-- a body's position() is the item file's zero carried along with it, so a pin is found from its place in the file
local function pin(b, p)
	return b:position() - b:right() * p.x + b:up() * p.y + b:forward() * p.z
end
local function oiled(_) return 1 end    -- how many times its own rate a ram runs at: your machine's hydraulic speed

local CGA = { who = "MY DIGGER", tools = TOOLS, toolv = tool_v, any = 1, base = base, house = house, stick = stick, coupler = coupler,
	tilt = nil :: any,      -- a tilt hitch: { pin = its axis, busy = is it being levelled, turn = degrees a second }
	va = nil :: any,        -- a two-piece boom: { joint = "va", pin = where its pin is }
	rate = { boom = boom_r:rate(), stick = stick_r:rate(), bucket = bucket_r:rate(), swing = swing_r:rate() } }
do
	local RAMS = { boom = boom_r, stick = stick_r, bucket = bucket_r }
	function CGA.hinge() return pin(coupler, COUP) end
	function CGA.foot() return pin(house, FOOT) end
	function CGA.knee() return pin(stick, KNEE) end
	function CGA.nose() return pin(hitch, NOSE) end
	function CGA.lever(n) local v = machine.lever(n); return if math.abs(v) < 0.04 then 0 else v end
	function CGA.gain(n) return oiled(n) end
	function CGA.give(n, share) RAMS[n]:ask(clamp(share, -1, 1), oiled(n)) end
	function CGA.push(n, w, g) RAMS[n]:ask(clamp(w / (RAMS[n]:rate() * g), -1, 1), g) end
	function CGA.slew(share) swing_r:ask(machine.lever("swing") * share, oiled("swing")) end
end

-- >>> the whole of cherry_grade.luau goes here <<<

-- the boom ram's row in the item file asks this [[value]], not the lever: the game's hold lets go as soon as that row is worked
local boom_v = machine.value("boom_hand")
function step(dt)
	boom_v:set(if hold:engaged() and not CG.dead then 0 else machine.lever("boom"))
	if machine.pressed("lock") then CG.bucket_off() end      -- the coupler was worked: another bucket may be on
	CG.keys(dt)
	CG.run(dt)
end
