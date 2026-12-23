local roblox = require("@lune/roblox")
local util = {}

-- new("Part", { Size = ... }, { filhos })
function util.new(class, props, children)
	local inst = roblox.Instance.new(class)
	for k, v in props or {} do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function util.rgb(r, g, b)
	return roblox.Color3.fromRGB(r, g, b)
end

function util.part(parent, name, size, cf, color, material, extra)
	local E = roblox.Enum
	local p = util.new(extra and extra.Class or "Part", {
		Name = name, Size = size, CFrame = cf, Color = color, Anchored = true,
		Material = material or E.Material.SmoothPlastic,
		TopSurface = E.SurfaceType.Smooth, BottomSurface = E.SurfaceType.Smooth,
	})
	for k, v in extra or {} do
		if k ~= "Class" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

return util
