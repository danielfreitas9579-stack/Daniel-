-- Relevo do mundo: altura, água e material de cada ponto, e gravação no formato do Terrain.
local relief = {}
relief.TEMPLE = 24 -- altura do platô do templo
relief.RIVER_LEVEL = -3
relief.LAKE = { x = -92, z = -452, r = 27, level = 3 }

local function smooth(a, b, v)
	local t = math.clamp((v - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
relief.smooth = smooth

local function hash(x, z)
	local n = bit32.bxor((x * 374761393) % 4294967296, (z * 668265263) % 4294967296)
	n = (bit32.bxor(n, bit32.rshift(n, 13)) * 1274126) % 4294967296
	return (bit32.bxor(n, bit32.rshift(n, 16)) % 65536) / 65535
end
local function noise(x, z)
	local ix, iz = math.floor(x), math.floor(z)
	local fx, fz = x - ix, z - iz
	fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
	local a = hash(ix, iz) + (hash(ix + 1, iz) - hash(ix, iz)) * fx
	local b = hash(ix, iz + 1) + (hash(ix + 1, iz + 1) - hash(ix, iz + 1)) * fx
	return (a + (b - a) * fz) * 2 - 1
end
local function fbm(x, z)
	return noise(x, z) * 0.6 + noise(x * 2.1 + 9, z * 2.1) * 0.28 + noise(x * 4.3, z * 4.3 + 5) * 0.12
end
relief.noise = noise

relief.path = { { 0, 100 }, { 0, 30 }, { 0, -190 }, { -10, -240 }, { 8, -300 }, { -14, -380 }, { 8, -470 }, { 0, -560 }, { 0, -720 } }
local trail = { { 6, -500 }, { 50, -530 }, { 84, -556 } }
local function distanceTo(points, x, z)
	local best = math.huge
	for i = 1, #points - 1 do
		local ax, az, bx, bz = points[i][1], points[i][2], points[i + 1][1], points[i + 1][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2))
	end
	return best
end
function relief.pathDistance(x, z)
	return math.min(distanceTo(relief.path, x, z), distanceTo(trail, x, z) + 2)
end

function relief.riverZ(x)
	return -150 + 9 * math.sin(x / 34)
end

local function pathHeight(z)
	return 6 * smooth(200, 420, -z) + (relief.TEMPLE - 6) * smooth(565, 655, -z)
end

function relief.height(x, z)
	local ax, n = math.abs(x), fbm(x / 46, z / 46)
	local out = smooth(100, 140, -z) -- vila plana
	local h = pathHeight(z) + out * n * 9 * (1 - smooth(600, 650, -z))
	-- caminho plano
	h += (pathHeight(z) - h) * (1 - smooth(8, 26, relief.pathDistance(x, z)))
	-- clareira do Ryo
	local dc = math.sqrt((x - 84) ^ 2 + (z + 556) ^ 2)
	h += (6 - h) * (1 - smooth(26, 42, dc))
	-- lago
	local L = relief.LAKE
	local dl = math.sqrt((x - L.x) ^ 2 + ((z - L.z) * 0.85) ^ 2) + noise(x / 12, z / 12) * 3
	h += (L.level + 1.5 - h) * (1 - smooth(L.r + 4, L.r + 22, dl))
	h -= 13 * (1 - smooth(L.r - 13, L.r + 1, dl))
	-- montanhas em volta
	local ridge = 62 + 42 * (noise(x / 60 + 3, z / 60) + 0.5) + 16 * noise(x / 17, z / 17)
	local edge = math.max(smooth(98, 188, ax + n * 10), smooth(112, 190, z + n * 8), smooth(838, 920, -z + n * 8))
	if z < -640 then
		edge = math.max(edge, smooth(84, 150, ax + n * 14))
	end
	-- rio e desfiladeiro
	local dr = math.abs(z - relief.riverZ(x))
	local gorge = if x > -146 and x < 190 then 1 - smooth(17, 34, dr) else 0
	h += edge * ridge * (1 - gorge)
	if x > -146 and x < 190 then
		h += (-11.5 - h) * (1 - smooth(5, 21, dr))
	end
	return h
end

function relief.water(x, z)
	local L = relief.LAKE
	if (x - L.x) ^ 2 + (z - L.z) ^ 2 < (L.r + 12) ^ 2 then
		return L.level
	end
	if x > -150 and x < 196 and math.abs(z - relief.riverZ(x)) < 32 then
		return relief.RIVER_LEVEL
	end
	return -math.huge
end

function relief.material(x, z, h)
	local sx, sz = relief.height(x + 3, z) - relief.height(x - 3, z), relief.height(x, z + 3) - relief.height(x, z - 3)
	local slope = math.sqrt(sx * sx + sz * sz) / 6
	local n = noise(x / 9, z / 9)
	if h > 84 + n * 9 and slope < 1.9 then
		return "Snow"
	end
	if slope > 1.05 + n * 0.2 then
		return if z < -640 then "Basalt" elseif slope > 1.8 then "Rock" else "Slate"
	end
	local water = relief.water(x, z)
	if h < water + 1.6 then
		return if h < water - 4 then "Mud" else "Sand"
	end
	local plaza = math.sqrt(x * x + (z - 14) ^ 2)
	if plaza < 33 + n * 1.5 then
		return "Cobblestone"
	end
	local d = relief.pathDistance(x, z) + n * 1.6
	if z < -640 then
		return if d < 13 then "Cobblestone" elseif n > 0.35 then "Rock" else "Slate"
	end
	if d < 7.5 and z < 110 then
		return if z > -118 then "Pavement" else "Ground"
	end
	if z < -322 then
		return if noise(x / 22, z / 22) > 0.25 then "Mud" elseif n > -0.1 then "LeafyGrass" else "Grass"
	end
	return if noise(x / 26 + 7, z / 26) > 0.42 then "LeafyGrass" else "Grass"
end

local SLOT = { Air = 0, Water = 1, Grass = 2, Slate = 3, Concrete = 4, Brick = 5, Sand = 6, WoodPlanks = 7, Rock = 8, Glacier = 9, Snow = 10, Sandstone = 11, Mud = 12, Basalt = 13, Ground = 14, CrackedLava = 15, Asphalt = 16, Cobblestone = 17, Ice = 18, LeafyGrass = 19, Salt = 20, Limestone = 21, Pavement = 22 }

-- Terrain.SmoothGrid: cabeçalho 1, 5; blocos de 32³ voxels com posição relativa ao anterior
-- (3 inteiros big-endian com bytes intercalados); voxels em sequências, X mais rápido, depois Z, depois Y.
function relief.encode()
	local out = { "\1\5" }
	local last = { 0, 0, 0 }
	local columns = {}
	local X0, X1, Z0, Z1 = -58, 57, -245, 58
	for vx = X0, X1 do
		columns[vx] = {}
		for vz = Z0, Z1 do
			local x, z = vx * 4 + 2, vz * 4 + 2
			local h = relief.height(x, z)
			columns[vx][vz] = { h, SLOT[relief.material(x, z, h)], relief.water(x, z) }
		end
	end
	for cx = -2, 1 do
		for cy = -1, 1 do
			for cz = -8, 1 do
				local cells, any = {}, false
				for y = 0, 31 do
					local base = (cy * 32 + y) * 4
					for z = 0, 31 do
						for x = 0, 31 do
							local row = columns[cx * 32 + x]
							local c = row and row[cz * 32 + z]
							local v = 0
							if c and base >= -28 then
								local fill = (c[1] - base) / 4
								if fill > 0.02 then
									v = c[2] * 256 + math.clamp(math.floor(fill * 256) - 1, 0, 255)
								elseif base < c[3] then
									v = 256 + 255
								end
							end
							any = any or v ~= 0
							table.insert(cells, v)
						end
					end
				end
				if any then
					local pos, delta = { cx, cy, cz }, {}
					for i = 1, 3 do
						delta[i] = (pos[i] - last[i]) % 4294967296
					end
					last = pos
					for shift = 24, 0, -8 do
						for i = 1, 3 do
							table.insert(out, string.char(bit32.band(bit32.rshift(delta[i], shift), 255)))
						end
					end
					local i = 1
					while i <= #cells do
						local v, run = cells[i], 1
						while run < 256 and cells[i + run] == v do
							run += 1
						end
						local slot, occ = v // 256, v % 256
						local partial = slot > 0 and occ < 255
						table.insert(out, string.char(slot + (partial and 64 or 0) + (run > 1 and 128 or 0)))
						if partial then
							table.insert(out, string.char(occ))
						end
						if run > 1 then
							table.insert(out, string.char(run - 1))
						end
						i += run
					end
				end
			end
		end
	end
	return table.concat(out)
end

return relief
