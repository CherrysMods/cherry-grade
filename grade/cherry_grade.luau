-- CHERRY GRADE, by Cherry: the grade and its menu. The game's Hold grade button switches it on and off. It reads the bucket's own
-- cutting edge and will not let it, or the bucket's heel, under the design: the grade sticks, a level or a slope, less the depth set.
-- The levers are left exactly as they are until the edge would go under. Then the boom is lifted to suit, and only what the boom
-- cannot make up is taken off the stick
local CG = { on = false, src = 0, depth = 0, fall = 10, cross = 0, sides = 50, wide = 1.2, auto = true, pull = true, keep = true, open = false, row = 1, d = nil :: number?, locked = false, over = false, dead = false, asked = {} :: { [string]: boolean } }
do
	local V, dot, cross, abs, clamp, max, min, rad = vector.create, vector.dot, vector.cross, math.abs, math.clamp, math.max, math.min, math.rad
	local SOFT = 0.2        -- seconds the last of the way to the line takes
	local FULL = 2.4                    -- the boom may be given this many times its own rate to stay out of the design
	local J = CGA.joints or { boom = "boom", stick = "stick", curl = "curl", swing = "swing", tilt = "tilt" }
	local W = (CGA :: any).va      -- a boom in two pieces: the second one's pin and joint
	local function ease(x, to, dt, s) return x + (to - x) * (1 - math.exp(-dt / s)) end

	-- the cutting edge. The game's own hold knows where the pinned bucket's edge is, and how far off its line. As the bucket turns
	-- that says where the edge sits on the coupler, whatever bucket it is: [line, its two falls, edge up, edge ahead], a filter
	local K = { x = {} :: { number }, p = {} :: { { number } }, ox = 0, oz = 0, n = 0, turned = 0, last = nil :: any, tool = -1, fixed = false }
	local function tool_lip(i)
		local t = CGA.tools[if i > 0 then i else CGA.any]
		return t.lip[1], t.lip[2]
	end
	local function k_line()      -- another line under it: what is known of the bucket stays
		for i = 1, 3 do
			for j = 1, 5 do K.p[i][j] = 0; K.p[j][i] = 0 end
			K.p[i][i] = if i == 1 then 25 else 0.02
		end
		K.x[1], K.x[2], K.x[3] = 0, 0, 0
		K.n = 0
	end
	local function k_new(i)
		for a = 1, 5 do K.p[a] = { 0, 0, 0, 0, 0 } end
		local u, f = tool_lip(i)
		K.x = { 0, 0, 0, u, f }
		k_line()
		K.p[4][4], K.p[5][5] = (if i > 0 then 0.0004 else 0.16), (if i > 0 then 0.0004 else 0.16)
		K.tool, K.turned, K.last, K.fixed = i, 0, nil, i > 0
	end
	local function lip() return K.x[4], K.x[5] end
	local function shape()      -- the bucket's half width, and the corners that can hang under its edge
		if K.tool > 0 then
			local t = CGA.tools[K.tool]
			return t.half, t.low
		end
		return 0.75, {}
	end
	local function k_read(h, u, f, e)
		if K.n == 0 then K.ox, K.oz = h.x, h.z end
		local w = h + u * K.x[4] + f * K.x[5]
		local c = { 1, w.x - K.ox, w.z - K.oz, -u.y, -f.y }
		local y, ph, s = h.y + e, {}, 0.0001
		if K.n == 0 then K.x[1] = y + u.y * K.x[4] + f.y * K.x[5] end
		for i = 1, 5 do
			y -= c[i] * K.x[i]
			local a = 0
			for j = 1, 5 do a += K.p[i][j] * c[j] end
			ph[i] = a
		end
		for i = 1, 5 do s += c[i] * ph[i] end
		if K.n > 3 and abs(y) > 0.06 + 3 * math.sqrt(s) then
			K.odd = (K.odd or 0) + 1
			if K.odd > 3 then
				k_line(); K.odd = 0; K.wrong = (K.wrong or 0) + 1; K.right = 0
				if K.wrong > 2 and K.fixed then      -- it keeps not fitting: another bucket hangs there than was thought
					CGA.toolv:set(0); k_new(0); K.wrong = 0
					print("cherry grade: another bucket, its edge is looked for")
				end
			end
			return
		end
		K.odd = 0
		K.right = (K.right or 0) + 1
		if K.right > 90 then K.wrong = 0 end
		for i = 1, 5 do K.x[i] += ph[i] / s * y end
		for i = 1, 5 do
			for j = 1, 5 do K.p[i][j] -= ph[i] * ph[j] / s end
		end
		-- the lie of the line may change as the machine goes along, the bucket does not
		K.p[1][1] += 0.000002; K.p[2][2] += 0.0000005; K.p[3][3] += 0.0000005
		K.n += 1
	end
	local function k_step(h, u, f, e)
		local i = clamp(math.floor(CGA.toolv:get() + 0.5), 0, #CGA.tools)
		if K.tool < 0 or (i > 0 and i ~= K.tool) then k_new(i) end
		local l = K.last
		if l then
			local quick = abs(h.y - l.hy) + abs(u.y - l.uy) + abs(f.y - l.fy)
			local moved = vector.magnitude(h - l.h) + abs(u.y - l.u) + abs(f.y - l.f)
			l.hy, l.uy, l.fy = h.y, u.y, f.y
			if quick > 0.008 or moved < 0.02 then return end
			K.turned += abs(u.y - l.u) + abs(f.y - l.f)
		end
		K.last = { h = h, u = u.y, f = f.y, hy = h.y, uy = u.y, fy = f.y }
		k_read(h, u, f, e)
		if K.tool > 0 then
			local t = CGA.tools[K.tool].lip
			if abs(t[1] - K.x[4]) + abs(t[2] - K.x[5]) > 0.12 then CGA.toolv:set(0); k_new(0); return end      -- it was taken for another bucket
		end
		if K.fixed or K.p[4][4] + K.p[5][5] > 0.0006 then return end
		-- where the edge is, is sure now: is it one of the known ones?
		local best, least = 0, 0.07
		for n, t in CGA.tools do
			local off = math.sqrt((t.lip[1] - K.x[4]) ^ 2 + (t.lip[2] - K.x[5]) ^ 2)
			if off < least then best, least = n, off end
		end
		K.fixed = true
		if best > 0 then K.tool = best; CGA.toolv:set(best) end
		print(string.format("cherry grade: cutting edge found at %.3f up %.3f ahead, bucket %d", K.x[4], K.x[5], best))
	end

	-- the player's own design: a point, and the way it falls
	local P = { at = nil :: any, way = 0 }
	local function falls()
		if CG.src ~= 2 then return 0, 0 end
		local s, c = math.sin(P.way), math.cos(P.way)
		local out, side = CG.fall / 100, CG.cross / 100
		return out * s - side * c, out * c + side * s
	end
	local function bench()
		local w = CGA.house:forward()
		-- kept as the coupler stood, so that it is still the cutting edge's place once the bucket is better known
		P.at = { h = CGA.hinge(), u = CGA.coupler:up(), f = CGA.coupler:forward() }
		P.way = math.atan2(w.x, w.z)
		if CG.src < 3 then CG.depth = 0 elseif CG.depth < 0.005 then CG.depth = 0.5 end
	end
	-- a drain: the shape under a place. Its bottom lies the depth under where it was aimed, its sides come up to there, and past
	-- them the line is the top of the bank. Gives how far over it the place is, which way is up from it, and its side's slope
	local function drain(q, p, side: number?)
		local sn, cs = math.sin(P.way), math.cos(P.way)
		local x, z = q.x - p.x, q.z - p.z
		local along, across = x * sn + z * cs, z * sn - x * cs
		local f, m, w = CG.fall / 100, CG.sides / 100, if CG.src == 4 then CG.wide / 2 else 0
		local y, sx, far = -CG.depth, 0, abs(across) - w
		if CG.depth > 0 and far * m >= CG.depth then y = 0
		elseif far > 0 then
			sx = if across > 0 then m else -m
			y += far * m
		end
		if side and CG.src == 3 and sx ~= 0 and abs(across) < 0.2 then sx = side end      -- over the middle of a V the tilt does not go to and fro
		return q.y - (p.y + y + f * along), V(sx * cs - f * sn, 1, -f * cs - sx * sn), sx
	end

	-- what it says: a line at the top of the screen, for those without the overlay
	local said, next_s = nil :: string?, 0
	local function say(s) said = s end

	local S = { lb = 0, v = nil :: any, body = 0, slow = 1, swing = 1, goes = 1, stood = nil :: any, asked = 0, sent = 0, valve = 0, curl = 0, curls = 0, va = 0, vas = 0, lift = 1, up = 0, push = 0, bias = 0.006, angle = nil :: number?, tv = 0, was = false, asked_d = false, sign = 1, corr = 0, ry = 0, off = nil :: number?, told = 0 }

	local function level(dt, r, half, over)      -- lays the bucket along the design by its tilt
		local T = CGA.tilt
		if not T or not CG.auto or abs(CGA.lever("tilt")) > 0.05 or T.busy() then S.tv = 0; return end
		local lifts = dot(cross(T.pin(), r), over)
		local off = dot(r, over)
		if CG.src == 0 and hold:cross_error() ~= 0 then
			-- the sticks' own cross fall, as the game tells it
			local told = hold:cross_error() / (2 * half)
			off = S.sign * told
		end
		off = max(abs(off) - 0.002, 0) * math.sign(off)
		local to = if abs(lifts) < 0.3 then 0 else clamp(-5 * math.deg(off) / lifts, -28, 28)
		S.tv = ease(S.tv, to, dt, 0.08)
		if abs(S.tv) < 0.04 then S.tv = 0 end
		T.turn(S.tv)
	end

	local function rest()
		S.v = nil; S.body = 0; S.slow = 1; S.swing = 1; S.goes = 1; S.asked = 0; S.sent = 0; S.valve = 0; S.curl = 0; S.curls = 0; S.va = 0; S.vas = 0; S.lift = 1; S.up = 0; S.push = 0; S.angle = nil; S.tv = 0
		CG.locked = false; CG.over = false
	end

	function CG.work(dt)
		local on = hold:engaged()
		CG.asked.boom, CG.asked.stick, CG.asked.bucket, CG.asked.swing, CG.asked.va = false, false, false, false, false      -- which rams it asks this step
		local h, u, f, r = CGA.hinge(), CGA.coupler:up(), CGA.coupler:forward(), CGA.coupler:right()
		if K.tool < 0 then k_new(clamp(math.floor(CGA.toolv:get() + 0.5), 0, #CGA.tools)) end
		if on ~= S.was then
			S.was = on
			K.last = nil
			k_line()
			if on then
				if CG.src == 0 and CG.depth ~= 0 and not S.asked_d and abs(hold:error()) < 0.01 then CG.depth = 0 end      -- a new height taken from the bucket: on grade, not at the last depth
				if CG.src > 0 and not P.at then bench() end
				say("Grade ON: " .. CG.words())
			else say("Grade off") end
			S.asked_d = false
			rest()
		end
		CG.on = on
		if not on then CG.d = nil; return end
		local e = hold:error()
		k_step(h, u, f, e)
		if CG.src > 0 and not P.at then bench() end
		local half, low = shape()
		local a, b = lip()
		local edge = h + u * a + f * b
		local gx, gz, d
		if CG.src == 0 then
			gx, gz = 0, 0
			if K.n > 12 then gx, gz = clamp(K.x[2], -1.5, 1.5), clamp(K.x[3], -1.5, 1.5) end
			if abs(gx) + abs(gz) < 0.004 then gx, gz = 0, 0 end
			d = CG.depth - e
		elseif CG.src < 3 then
			gx, gz = falls()
			local p = P.at.h + P.at.u * a + P.at.f * b
			d = edge.y - (p.y - CG.depth + gx * (edge.x - p.x) + gz * (edge.z - p.z))
		end
		local over, lays = nil :: any, nil :: any
		local P3, D3, O3 = {}, {}, {}      -- a drain is minded at the edge's two corners and its middle, each over its own piece of it
		if CG.src > 2 then
			local p = P.at.h + P.at.u * a + P.at.f * b
			local m = 1
			for k = 1, 3 do
				P3[k] = edge + r * (half * (k - 2))
				D3[k], O3[k] = drain(P3[k], p)
				if D3[k] < D3[m] then m = k end
			end
			d, over = D3[m], O3[m]
			S.near = m
			local _, lie, side = drain(edge, p, S.side)
			lays, S.side = lie, if side ~= 0 then side else nil
			S.aim = p
		else
			over = V(-gx, 1, -gz)
			lays = over
		end
		CG.gx, CG.gz = gx or 0, gz or 0
		local lean = dot(r, over)
		if CG.src == 0 then
			local off = hold:cross_error()
			if off ~= 0 then
				-- which way round the game counts it is seen as the bucket leans one way or the other
				if S.off then
					local by = r.y - S.ry
					if abs(by) > 0.0005 and abs(by) < 0.05 then S.corr = clamp(S.corr * 0.995 + by * (off - S.off) * 1000, -5, 5) end
					if S.corr * S.sign < -0.02 then S.sign = -S.sign end
				end
				S.off, S.ry = off, r.y
				lean = S.sign * off / (2 * half)
			else S.off = nil end
		end
		lean = clamp(lean, -0.9, 0.9) * half
		if CG.src > 2 then lean = 0; CG.left, CG.right = D3[1], D3[3] else CG.left, CG.right = d - lean, d + lean end
		CG.mid = d

		-- the steel that can go under, and what each of the arm's joints does to it: metres a second for a degree a second
		local foot, knee, nose = CGA.foot(), CGA.knee(), CGA.nose()
		local hr, sr = CGA.house:right(), CGA.stick:right()
		local vb, vs, vc = machine.joint_speed(J.boom), machine.joint_speed(J.stick), machine.joint_speed(J.curl)
		local lb, ls, lc = CGA.lever("boom"), CGA.lever("stick"), CGA.lever("bucket")
		local vv, lv, by_va = 0, 0, nil :: any
		if W then vv, lv, by_va = machine.joint_speed(W.joint), CGA.lever("va"), W.pin() end
		local n, D, B, C, Q, E = 0, {}, {}, {}, {}, {}
		local X = {}      -- what the slew does to it over and above what it does to the nearest place
		local function steel(p, off, over)
			n += 1
			D[n] = off
			X[n] = 0
			B[n] = rad(dot(cross(hr, p - foot), over))
			C[n] = -rad(dot(cross(sr, p - knee), over))
			Q[n] = -rad(dot(cross(sr, p - nose), over))
			E[n] = if W then rad(dot(cross(hr, p - by_va), over)) else 0
		end
		if CG.src > 2 then
			for k = 1, 3 do steel(P3[k], D3[k], O3[k]) end
			local out = r * (half * (S.near - 2))
			for _, c in low do
				local p = h + u * c[1] + f * c[2] + out
				local off, way = drain(p, S.aim)
				steel(p, off, way)
				O3[n] = way; P3[n] = p
			end
		else
			steel(edge, d - abs(lean), over)
			for _, c in low do
				local p = h + u * c[1] + f * c[2]
				steel(p, d + dot(p - edge, over) - abs(lean), over)
			end
		end
		local near, k0 = D[1], 1
		for k = 2, n do if D[k] < near then near, k0 = D[k], k end end
		CG.d = near

		-- how the machine itself carries the edge, slewing or travelling
		local m1 = if CG.src > 2 then S.near else 1
		local joints = B[m1] * vb + C[m1] * vs + Q[m1] * vc + E[m1] * vv
		if S.v then
			local goes = dot(edge - S.v, over) / max(dt, 0.001) - joints
			local rides = clamp(max(abs(machine.joint_speed(J.swing)) / 4, abs(machine.forward_speed()) / 0.2), 0, 1)
			S.body = ease(S.body, if abs(goes) > 6 then 0 else clamp(goes, -2, 2) * rides, dt, 0.03)
		end
		S.v = edge
		-- and how it will in a moment, the slew being quicker than the boom on a bank
		local turn_j, turn = machine.joint_speed(J.swing), CGA.house:spin().y
		if abs(turn_j) > 3 and abs(turn) > 0.02 then S.way = if turn * turn_j > 0 then 1 else -1 end
		local sinks = S.body
		if S.way then
			local to = rad(CGA.lever("swing") * CGA.rate.swing * CGA.gain("swing")) * S.way * S.swing
			if to * turn < 0 or abs(to) > abs(turn) then
				to = turn + (to - turn) * 0.5
				sinks = min(sinks, dot(cross(V(0, to, 0), edge - CGA.house:position()), over))
			end
		end

		if CG.src > 2 then
			local round = CGA.house:spin()
			for k = 1, n do X[k] = dot(cross(round, P3[k] - CGA.house:position()), O3[k] - over) end
		end

		level(dt, r, half, lays)

		-- under the line by a hair, time after time: it is kept that much higher, never more than 4 centimetres
		local works = abs(lb) > 0.05 or abs(lv) > 0.05 or abs(ls) > 0.05 or abs(lc) > 0.05 or abs(CGA.lever("swing")) > 0.05 or abs(S.body) > 0.02
		if near < 0 and near > -0.15 and works then S.bias = min(S.bias - near * 8 * dt, 0.04) else S.bias = max(0.005, S.bias - 0.005 * dt) end

		if lb > 0.1 or near > 0.5 then CG.locked = false
		elseif near < S.bias + 0.03 and not CG.locked then CG.locked = true end
		local digging = machine.cut_force() > 2000 and near < 0.3
		local GB, GS, GC = CGA.gain("boom"), CGA.gain("stick"), CGA.gain("bucket")
		local RB, RS, RC = CGA.rate.boom, CGA.rate.stick, CGA.rate.bucket
		local most = RB * max(FULL, GB)
		local _, top = machine.joint_range(J.boom)
		local up_most = min(most, max(top - machine.joint(J.boom) - 0.3, 0) / 0.25)      -- at the top of its ram the boom lifts no more
		local wb, ws, wc = lb * RB * GB, ls * RS * GS, lc * RC * GC
		-- on the line the stick and the bucket are eased into the ends of their rams: at the stop the boom would be left going
		local stop_s, stop_c, stop_v = 1, 1, 1
		local GV, RV = 1, 1
		if W then GV, RV = CGA.gain("va"), CGA.rate.va end
		local wv = lv * RV * GV
		if near < 0.5 then
			local function room_to(joint, w)
				local lo, hi = machine.joint_range(joint)
				local at = machine.joint(joint)
				local can = max((if w > 0 then hi - at else at - lo) - 0.3, 0) / 0.2
				return if abs(w) > can then can / abs(w) else 1
			end
			stop_s, stop_c = room_to(J.stick, ws), room_to(J.curl, wc)
			ws *= stop_s; wc *= stop_c
			if W then stop_v = room_to(W.joint, wv); wv *= stop_v end
		end
		-- how much of what the stick is asked it does, less in heavy ground
		local opens = RS * max(GS, 1) * 4 * dt      -- its valve opens and shuts over a quarter second
		S.valve = S.valve + clamp(S.sent - S.valve, -opens, opens)
		opens = RC * max(GC, 1) * 4 * dt
		S.curl = S.curl + clamp(S.curls - S.curl, -opens, opens)
		opens = RV * max(GV, 1) * 4 * dt
		S.va = S.va + clamp(S.vas - S.va, -opens, opens)
		S.asked = ease(S.asked, S.valve, dt, 0.06)
		S.goes = ease(S.goes, if abs(S.asked) > 3 then clamp(vs / S.asked, 0.1, 1.05) else 1, dt, if digging or abs(vs) < 0.7 * abs(S.asked) then 0.08 else 0.3)
		-- and how much of its lift the boom does
		S.lift = ease(S.lift, if S.up > 1.5 then clamp(vb / S.up, 0.05, 1) else 1, dt, if S.up > 1.5 and vb < 0.8 * S.up then 0.08 else 0.8)

		-- the bucket keeps its angle on the line while the hand is off it
		local angle = machine.joint(J.stick) + machine.joint(J.curl) - machine.joint(J.boom) - (if W then machine.joint(W.joint) else 0)
		local pulls = CG.pull and CG.locked and (abs(ls) > 0.05 or abs(lv) > 0.05 or abs(lc) > 0.05 or abs(S.body) > 0.01)
		local turns = CG.keep and CG.pull and CG.locked and abs(lc) < 0.05 and (abs(ls) > 0.05 or abs(lv) > 0.05)
		if not turns then S.angle = nil elseif not S.angle then S.angle = angle end
		local back = 0
		if turns and S.angle then
			back = clamp(4 * (S.angle - angle), -20, 20)
			local lo, hi = machine.joint_range(J.curl)
			local at = machine.joint(J.curl)
			if (at < lo + 0.7 and back < 0) or (at > hi - 0.7 and back > 0) then turns = false end
		end

		-- with the bucket kept turned, the boom and the stick carry it about without turning it
		local LEAD = 0.13 + 0.05 * clamp(max(GS, GC) - 1, 0, 1)      -- seconds the rams run on after their valves close
		local soon, by_b, by_s, by_c, by_v = {}, {}, {}, {}, {}
		for k = 1, n do
			soon[k] = D[k] - S.bias + LEAD * (B[k] * vb + C[k] * vs + Q[k] * vc + E[k] * vv + S.body + X[k])
			by_b[k] = max(if turns then B[k] + Q[k] else B[k], 0.02)
			by_s[k] = if turns then C[k] - Q[k] else C[k]
			by_c[k] = Q[k]
			by_v[k] = if not W then 0 elseif turns then E[k] + Q[k] else E[k]
		end
		local wk = if turns then back else wc
		local function feeds(w, valve)      -- what a joint will be doing once the boom answers
			return if w * valve < 0 then valve + (w - valve) * 0.5 else valve * 0.6 + w * 0.4
		end
		local function floor(s)      -- the fastest it may still come down
			if s > 0 then return -min(s / SOFT, math.sqrt(4 * s)) end
			return if works then min(-s / SOFT, 0.7) else 0
		end
		-- the stick and the bucket run as the hand has them as long as the boom can keep the edge up
		local slow = 1
		for k = 1, n do
			local down = by_s[k] * ws * max(S.goes, 0.3) + by_c[k] * wk + by_v[k] * wv
			if down < 0 and soon[k] < 0.5 then
				local can = 0.85 * up_most * by_b[k] * S.lift + min(sinks + X[k], 0) - floor(max(soon[k], 0))
				if -down > can then slow = min(slow, max(can, 0) / -down) end
				if soon[k] < -0.015 then slow = min(slow, clamp(1 + (soon[k] + 0.015) / 0.06, if up_most < 2 then 0 else 0.1, 1)) end      -- it is under: the lift comes first
			end
		end
		if pulls and near < 0.3 then      -- and no quicker off the line than the boom can follow it down
			local off = by_s[k0] * ws * S.goes + by_v[k0] * wv
			local can = 0.85 * most * by_b[k0] + 0.05
			if off > can then slow = min(slow, can / off) end
		end
		S.slow = ease(S.slow, slow, dt, if slow < S.slow then 0.03 else 0.2)
		local eased = S.slow < 0.985
		local ws2 = ws * (if eased then S.slow else 1)
		if eased and not turns then wk *= S.slow end
		if eased then wv *= S.slow end
		local fv = if W then feeds(wv, S.va) else 0

		local fc = if turns then wk else feeds(wk, S.curl)
		local held, fs = false, feeds(ws2, S.valve) * S.goes
		if pulls and lb > -2 and lb <= 0.1 then      -- the boom follows the line up and down by itself
			wb = (clamp(-soon[k0] / 0.25, -0.6, 0.7) - S.body - by_s[k0] * fs - by_c[k0] * fc - by_v[k0] * fv) / by_b[k0]
			held = true
		end
		CG.over = false
		for k = 1, n do
			-- what the stick and the bucket still do counts as well as what they will: a lever thrown over takes a moment
			local v = min(by_s[k] * fs, if turns then by_s[k] * vs else C[k] * vs) + min(by_c[k] * fc, if turns then by_c[k] * fc else Q[k] * vc) + min(by_v[k] * fv, by_v[k] * vv) + sinks + X[k]
			local least = floor(soon[k])
			if v + by_b[k] * wb < least then
				wb = (least - v) / by_b[k]
				held = true; CG.over = true
			end
		end
		-- levers at rest: nothing moves by itself
		if not works and wb > 0 then wb = 0; held = false end
		-- in ground too hard for it the boom is not to lift the tracks: once the machine rocks back on its bucket it pushes no more
		local up = CGA.base:up()
		S.stood = if S.stood and abs(machine.forward_speed()) < 0.1 then S.stood + (up - S.stood) * min(1, dt / (if digging then 15 else 0.6)) else up
		local rock = dot(S.stood - up, CGA.house:forward()) * 57.3
		if wb < 0 and rock > 0.25 then wb *= clamp(1 - (rock - 0.25) / 0.6, 0, 1); held = true end
		if near < -0.03 and wb < 0 then wb = 0; held = true end      -- under the line the boom never goes down
		wb = clamp(wb, -most, most)
		-- in the ground it takes more oil to come up than in the air
		S.up = ease(S.up, if held then wb else 0, dt, 0.12)
		S.push = if held and digging and works then clamp(S.push + ((S.up - vb) * 9 - clamp(near - S.bias, -0.05, 0.05) * 200) * dt, 0, 1.3 * RB) else ease(S.push, 0, dt, 0.08)
		if held then CGA.push("boom", wb + S.push, max(FULL, GB)) else CGA.give("boom", lb) end
		if eased or stop_s < 0.985 then CG.asked.stick = true; CGA.give("stick", ls * stop_s * S.slow) end
		if W and (eased or stop_v < 0.985) then CG.asked.va = true; CGA.give("va", lv * stop_v * S.slow) end
		S.vas = wv
		S.sent, S.curls = ws2, if turns then vc else wk
		if turns then CG.asked.bucket = true; CGA.push("bucket", (if held then wb else vb) + fv - fs + back, max(FULL, GC))
		elseif eased or stop_c < 0.985 then CG.asked.bucket = true; CGA.give("bucket", lc * stop_c * S.slow) end
		-- slewing into a bank quicker than the boom can climb it
		local room = 0.8 * most * by_b[k0]
		local share = if CG.locked and sinks < -room then room / -sinks else 1
		if CG.locked and near < -0.03 and S.body < -0.02 then share = min(share, clamp(1 + (near + 0.03) / 0.07, 0.15, 1)) end
		S.swing = ease(S.swing, share, dt, if share < S.swing then 0.04 else 0.3)
		if S.swing < 0.98 then CG.asked.swing = true; CGA.slew(S.swing) end
		S.told -= dt
		if S.told <= 0 and works and near < 1 then
			S.told = 3
			print(string.format("cherry grade: %s %.3f off, lowest %d, bias %.3f, stick %.2f of its speed, boom lifts %.2f, edge %.2f %.2f tool %d, falls %.3f %.3f", if CG.locked then "on the line" else "free", near, k0, S.bias, S.slow, S.lift, a, b, K.tool, CG.gx, CG.gz))
		end
	end

	-- the menu
	local SRC = { [0] = "GRADE STICKS", "LEVEL", "SLOPE", "V DRAIN", "DRAIN" }
	-- name, fall, cross fall, and for a drain: which one, its sides and its bottom
	local KINDS = { { "Fall 1%", 1, 0 }, { "Fall 2%", 2, 0 }, { "Road crossfall 3%", 0, 3 }, { "Ramp 1:10", 10, 0 }, { "Ramp 1:8", 12.5, 0 }, { "Ramp 1:6", 16.7, 0 }, { "Batter 1:4", 25, 0 }, { "Batter 1:3", 33.3, 0 }, { "Batter 1:2", 50, 0 }, { "Batter 1:1.5", 66.7, 0 }, { "Batter 1:1", 100, 0 },
		{ "V drain 1:4", 1, 0, 3, 25 }, { "V drain 1:3", 1, 0, 3, 33.3 }, { "V drain 1:2", 1, 0, 3, 50 }, { "V drain 1:1", 1, 0, 3, 100 }, { "Flat drain 1:2", 1, 0, 4, 50 }, { "Flat drain 1:1", 1, 0, 4, 100 } }
	local SIDES = { 16.7, 25, 33.3, 50, 66.7, 100, 200, 400 }
	local function kind()
		for i, k in KINDS do
			if if CG.src > 2 then k[4] == CG.src and abs(CG.sides - k[5]) < 0.04 else not k[4] and abs(abs(CG.fall) - k[2]) < 0.04 and abs(abs(CG.cross) - k[3]) < 0.04 then return i end
		end
		return 0
	end
	local function design(n)      -- a drain starts out half a metre deep, falling away 1 per cent
		local was = CG.src
		CG.src = n
		if n > 2 and was < 3 then
			CG.fall = -1
			if CG.depth < 0.005 then CG.depth = 0.5 end
		elseif n < 3 and was > 2 then CG.depth = 0 end
		if n > 0 and not P.at then bench() end
	end
	local function deep()
		return if abs(CG.depth) < 0.005 then "on grade" elseif CG.src > 2 and CG.depth > 0 then string.format("%.2f m deep", CG.depth) elseif CG.depth > 0 then string.format("%.2f m deeper", CG.depth) else string.format("%.2f m higher", -CG.depth)
	end
	local function slope(x, up, down)
		if abs(x) < 0.05 then return "level" end
		return string.format("%.1f%% %s (1:%.1f)", abs(x), if x > 0 then up else down, 100 / abs(x))
	end
	function CG.words()
		return SRC[CG.src] .. (if CG.src > 2 then string.format(" sides 1:%.1f, ", 100 / CG.sides) .. slope(CG.fall, "up", "down") elseif CG.src == 2 then " " .. slope(CG.fall, "up", "down") else "") .. ", " .. deep()
	end
	local function onoff(b) return if b then "ON" else "OFF" end
	local function sloped() if CG.src < 2 then design(2) end end
	local function to(x, most) return clamp(math.round(x * 10) / 10, -most, most) end
	local ROWS = {
		{ "Design", function() return SRC[CG.src] end, function(w) design((CG.src + w) % 5) end },
		{ "Depth", deep, function(w, fast) CG.depth = clamp(math.round((CG.depth + w * (if fast then 0.05 else 0.01)) * 100) / 100, -9, 9); if not CG.on then S.asked_d = true end end, true },
		{ "Set level / aim here", function() return if P.at then "SET" else "press" end, function() if CG.src == 0 then CG.src = 1 end; bench() end },
		{ "Slope type", function() local i = kind(); return if i > 0 then KINDS[i][1] else "Custom" end, function(w)
			local i = kind()
			i = if i == 0 then (if w > 0 then 1 else #KINDS) else (i - 1 + w) % #KINDS + 1
			local k = KINDS[i]
			design(k[4] or 2)
			if k[4] then CG.sides = k[5] else CG.fall = (if CG.fall < 0 then -1 else 1) * k[2]; CG.cross = k[3] end
		end },
		{ "Slope ahead", function() return slope(CG.fall, "up", "down") end, function(w, fast) CG.fall = to(CG.fall + w * (if fast then 1 else 0.1), 150); sloped() end, true },
		{ "Slope across", function() return if CG.src > 2 then "-" else slope(CG.cross, "up to the right", "up to the left") end, function(w, fast) if CG.src < 3 then CG.cross = to(CG.cross + w * (if fast then 1 else 0.1), 100); sloped() end end, true },
		{ "Up or down", function() return if CG.fall < 0 then "falls away" else "climbs away" end, function() CG.fall = -CG.fall; sloped() end },
		{ "Drain sides", function() return if CG.src > 2 then string.format("1:%.1f (%.0f%%)", 100 / CG.sides, CG.sides) else "-" end, function(w)
			if CG.src < 3 then design(3) end
			local n = 1
			for i, x in SIDES do if abs(x - CG.sides) < abs(SIDES[n] - CG.sides) then n = i end end
			CG.sides = SIDES[clamp(n + w, 1, #SIDES)]
		end },
		{ "Drain bottom", function() return if CG.src == 4 then string.format("%.1f m wide", CG.wide) elseif CG.src == 3 then "V, no flat" else "-" end, function(w)
			if CG.src ~= 4 then design(4) else CG.wide = clamp(math.round(CG.wide * 10 + w) / 10, 0.3, 8) end
		end, true },
		{ "Auto boom", function() return onoff(CG.pull) end, function() CG.pull = not CG.pull end },
		{ "Keep bucket angle", function() return onoff(CG.keep) end, function() CG.keep = not CG.keep end },
	}
	if CGA.tilt then table.insert(ROWS, { "Auto tilt", function() return onoff(CG.auto) end, function() CG.auto = not CG.auto end }) end
	local key = { row = 0, step = 0, wait = 0, n = 0 }
	local function sends(name, dt)      -- -1, 0 or 1 each time it is pressed, and over again while it is held
		local l = machine.lever(name)
		local way = if l > 0.5 then 1 elseif l < -0.5 then -1 else 0
		if way ~= key[name] then
			key[name] = way; key.wait = 0.4; key.n = 0
			return way
		end
		if way == 0 then return 0 end
		key.wait -= dt
		if key.wait > 0 then return 0 end
		key.wait = 0.09; key.n += 1
		return way
	end
	key.gc_row, key.gc_step = 0, 0
	local tell_s, quiet, turn, told_key, last_r = 0, true, 0, "", false
	local lines = {} :: { [string]: { s: string, at: number } }      -- what was last told, by its name

	-- the picture: where the edge is beside the design, and the lie of the ground there, along it and across it. One place of the
	-- ground is read a step
	local EYE = { n = 0, got = {} :: { number }, S = nil :: string?, X = nil :: string?, dead = false, line = nil :: string? }
	local function cm(x) return math.round(clamp(x, -99, 99) * 100) end
	local function look()
		EYE.line = nil
		if CG.src == 0 and not CG.d then EYE.S, EYE.X, EYE.n = nil, nil, 0; return end
		if K.tool < 0 then return end
		local a, b = lip()
		local h, u, f, r = CGA.hinge(), CGA.coupler:up(), CGA.coupler:forward(), CGA.coupler:right()
		local edge, half = h + u * a + f * b, (shape())
		local p, way, fall, cross_, y0 = edge, P.way, CG.fall / 100, CG.cross / 100, 0
		if CG.src == 0 then
			local w = CGA.house:forward()
			way = math.atan2(w.x, w.z)
			fall, cross_ = CG.gx * math.sin(way) + CG.gz * math.cos(way), CG.gz * math.sin(way) - CG.gx * math.cos(way)
			y0 = edge.y - CG.mid
		else
			p = P.at.h + P.at.u * a + P.at.f * b
			y0 = p.y - CG.depth
		end
		local sn, cs = math.sin(way), math.cos(way)
		local function at(q) return (q.x - p.x) * sn + (q.z - p.z) * cs, (q.z - p.z) * sn - (q.x - p.x) * cs, q.y - y0 end
		local al, ac, eh = at(edge)
		local hl, _, hh = at(h)
		local _, lx, ly = at(edge - r * half)
		local _, rx, ry = at(edge + r * half)
		EYE.line = string.format("CGV|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d", CG.src, math.round(fall * 1000), if CG.src > 2 then 0 else math.round(cross_ * 1000), math.round(CG.sides * 10), if CG.src == 4 then cm(CG.wide) else 0,
			cm(CG.depth), cm(al), cm(eh), cm(hl), cm(hh), cm(lx), cm(ly), cm(rx), cm(ry))
		if EYE.dead then return end
		-- the ground: 15 places along the design by the edge, then 15 across it
		if EYE.n == 0 then
			EYE.al, EYE.ac = math.round(al * 2) / 2, ac
			EYE.mid = if CG.src > 2 and abs(ac) < 4 then 0 else math.round(ac * 2) / 2
			EYE.p, EYE.way, EYE.src = p, way, CG.src
			EYE.wide = if CG.src > 2 then clamp(math.ceil(((if CG.src == 4 then CG.wide / 2 else 0) + max(CG.depth, 0) * 100 / CG.sides + 1) / 7 * 10) / 10, 0.5, 1.5) else 0.5
		end
		if EYE.src ~= CG.src then EYE.n = 0; table.clear(EYE.got); return end
		local i = EYE.n % 15
		local side = EYE.n < 15
		local q_al, q_ac = if side then EYE.al + (i - 7) * 0.75 else al, if side then EYE.ac else EYE.mid + (i - 7) * EYE.wide
		if not side then q_al = EYE.al end
		sn, cs = math.sin(EYE.way), math.cos(EYE.way)
		local q = V(EYE.p.x + q_al * sn - q_ac * cs, edge.y + 2, EYE.p.z + q_al * cs + q_ac * sn)
		local B = CGA.base
		local d = q - B:position()
		local ok, over = pcall(B.height, B, V(-dot(d, B:right()), dot(d, B:up()), dot(d, B:forward())))
		if not ok then EYE.dead = true; EYE.S, EYE.X = nil, nil; print("cherry grade: no ground in the picture: " .. string.sub(tostring(over), 1, 120)); return end
		EYE.got[i + 1] = cm((if type(over) == "number" and over == over and abs(over) < 90 then q.y - over else y0 - 99) - y0)
		EYE.n += 1
		if EYE.n % 15 == 0 then
			local first, step_ = if side then EYE.al - 5.25 else EYE.mid - 7 * EYE.wide, if side then 75 else math.round(EYE.wide * 100)
			local s = string.format("CGG|%s|%d|%d|%s", if side then "S" else "X", cm(first), step_, table.concat(EYE.got, ","))
			if side then EYE.S = s else EYE.X = s end
			table.clear(EYE.got)
			EYE.n = EYE.n % 30
		end
	end
	function CG.keys(dt)
		if machine.pressed("gc_menu") then
			CG.open = not CG.open
			say(if CG.open then "Grade menu: " .. ROWS[CG.row][1] .. ": " .. ROWS[CG.row][2]() else "Grade menu closed")
		end
		local up, go = sends("gc_row", dt), sends("gc_step", dt)
		if CG.open and up ~= 0 then
			CG.row = (CG.row - 1 - up) % #ROWS + 1
			say(ROWS[CG.row][1] .. ": " .. ROWS[CG.row][2]())
		end
		if go ~= 0 then
			local r = if CG.open then ROWS[CG.row] else ROWS[2]      -- with the menu shut the same button sets the depth
			if key.n == 0 or r[4] then
				r[3](go, key.n > 8)
				say(r[1] .. ": " .. r[2]())
			end
		end
		local t = machine.time()
		if said and t >= next_s then machine.toast(said); said = nil; next_s = t + 1.05 end
		-- what the overlay draws, written in the game's log while there is something to show. The log takes 200 bytes a line and ten
		-- lines a second: the state is one line, the menu's rows are a few more, and one line goes at a time
		local shows = machine.occupied() and (CG.open or CG.on)
		if shows then look() end
		tell_s -= dt
		if tell_s > 0 then return end
		tell_s = 0.12
		if not shows then
			if not quiet then quiet = true; table.clear(lines); told_key = ""; print("CGM|0") end
			return
		end
		quiet = false
		local all = { M = string.format("CGM|1|%s|%d|%d|%d|%d|%d|%s|%s|%.1f|%s", CGA.who, if CG.open then 1 else 0, CG.row, if CG.on then 1 else 0, if CG.locked then 1 else 0, if CG.over then 1 else 0,
			if CG.d then string.format("%.0f", clamp(CG.left, -9.9, 9.9) * 1000 // 5 * 5) else "-", if CG.d then string.format("%.0f", clamp(CG.right, -9.9, 9.9) * 1000 // 5 * 5) else "-",
			if CGA.tilt then math.round(machine.joint(J.tilt)) else 0, CG.words()), V = EYE.line or "CGV|-", S = EYE.S, X = EYE.X } :: { [string]: string? }
		local ring = { "V", "M", "V", "S", "V", "X" }
		local function tell(name)
			lines[name] = { s = all[name] :: string, at = t }
			last_r = string.sub(name, 1, 1) == "R"
			print(all[name])
		end
		local fresh = nil :: string?
		if CG.open then
			for k = 1, #ROWS, 3 do
				local s, name = string.format("CGR|%d|%d", k, #ROWS), "R" .. k
				for n = k, min(k + 2, #ROWS) do s ..= "|" .. ROWS[n][1] .. "=" .. ROWS[n][2]() end
				all[name] = s
				table.insert(ring, name)
				if (not fresh or (CG.row >= k and CG.row < k + 3)) and (not lines[name] or lines[name].s ~= s) then fresh = name end
			end
		end
		-- a click is answered first, then the rest goes round
		local state = string.format("%d %d %s %s", if CG.open then 1 else 0, CG.row, tostring(CG.on), CG.words())
		if state ~= told_key and not (last_r == false and fresh and lines.M and lines.M.at > t - 0.2) then told_key = state; tell("M"); return end
		if fresh and not last_r then tell(fresh); return end
		for _ = 1, #ring do
			turn = turn % #ring + 1
			local name = ring[turn]
			local was, now = lines[name], all[name]
			if now and (not was or was.s ~= now or t - was.at > (if name == "M" then 1 else 2)) then tell(name); return end
		end
	end
	function CG.run(dt)      -- should it ever fail, the levers go on without it
		if CG.dead then return end
		local ok, why = pcall(CG.work, dt)
		if ok then return end
		CG.dead = true; CG.on = false; CG.d = nil
		print("cherry grade: stopped: " .. tostring(why))
		machine.toast("Grade stopped, your levers still work")
		hold:let_go()
	end
	function CG.pause() rest(); CG.d = nil; S.was = false end
	function CG.bucket_off() CGA.toolv:set(0); K.tool = -1 end      -- the coupler was worked: whatever hangs there is read anew
end
