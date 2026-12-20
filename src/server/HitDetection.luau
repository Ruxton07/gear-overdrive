--!strict

local Players = game:GetService("Players")

local shared = game:GetService("ReplicatedStorage").Overdrive
local Config = require(shared.Config).combat
local Types = require(shared.Types)
local HitDetection = {}

function HitDetection.body(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then return nil, nil, nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 then
		return character, humanoid, root
	end
	return nil, nil, nil
end

function HitDetection.validDirection(direction: Vector3)
	if typeof(direction) ~= "Vector3" then return false end
	local magnitude = direction.Magnitude
	return magnitude >= 1 - Config.aimTolerance and magnitude <= 1 + Config.aimTolerance
end

local function shotParams(character: Model): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true
	return params
end

local function hitPlayer(hit: RaycastResult?): Player?
	if not hit then return nil end
	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	return if model then Players:GetPlayerFromCharacter(model) else nil
end

export type Trace = { origin: Vector3, impact: Vector3, target: Player?, hitDirection: Vector3? }

function HitDetection.weaponTraces(character: Model, root: BasePart, move: Types.Move, aim: Vector3,
	muzzles: { Vector3 }): { Trace }
	local aimOrigin = root.Position + Vector3.yAxis * Config.originHeight
	local params = shotParams(character)
	local ray = aim * move.range
	local centerHit = workspace:Raycast(aimOrigin, ray, params)
	local convergence = if centerHit then centerHit.Position else aimOrigin + ray
	local traces: { Trace } = {}
	for _, muzzle in muzzles do
		-- A barrel pushed through a wall cannot shoot from the far side of that wall.
		local obstruction = workspace:Raycast(aimOrigin, muzzle - aimOrigin, params)
		if obstruction then
			table.insert(traces, {
				origin = obstruction.Position, impact = obstruction.Position, target = hitPlayer(obstruction),
				hitDirection = (muzzle - aimOrigin).Unit,
			})
			continue
		end
		local towardAim = convergence - muzzle
		local direction = if towardAim:Dot(aim) > 0 then towardAim.Unit else aim
		local muzzleRay = direction * move.range
		local hit = workspace:Raycast(muzzle, muzzleRay, params)
		local impact = if hit then hit.Position else muzzle + muzzleRay
		table.insert(traces, {
			origin = muzzle, impact = impact, target = hitPlayer(hit), hitDirection = if hit then direction else nil,
		})
	end
	return traces
end

function HitDetection.resolve(player: Player, move: Types.Move, direction: Vector3,
	canTarget: (Player) -> boolean, damage: number, applyDamage: (Player, number) -> ()): (Vector3?, Vector3?)
	if not HitDetection.validDirection(direction) then return nil, nil end
	local character, _, root = HitDetection.body(player)
	if not character or not root then return nil, nil end
	local origin = root.Position + Vector3.new(0, Config.originHeight, 0)
	direction = direction.Unit

	local params = shotParams(character)
	local impact: Vector3
	if move.kind == "ray" then
		local hit = workspace:Raycast(origin, direction * move.range, params)
		impact = if hit then hit.Position else origin + direction * move.range
		local target = hitPlayer(hit)
		if target and canTarget(target) then applyDamage(target, damage) end
	elseif move.kind == "rail" then
		-- World geometry stops the beam. Fighters in its path can all take damage.
		local characters = {}
		for _, other in Players:GetPlayers() do
			if other.Character then table.insert(characters, other.Character) end
		end
		params.FilterDescendantsInstances = characters
		local wall = workspace:Raycast(origin, direction * move.range, params)
		impact = if wall then wall.Position else origin + direction * move.range
		local length = (impact - origin).Magnitude
		for _, target in Players:GetPlayers() do
			local _, _, targetRoot = HitDetection.body(target)
			if targetRoot and canTarget(target) then
				local delta = targetRoot.Position - origin
				local along = delta:Dot(direction)
				local edge = (delta - direction * along).Magnitude
				if along >= 0 and along <= length and edge <= (move.width or 0)
					and not workspace:Raycast(origin, delta, params) then
					applyDamage(target, damage)
				end
			end
		end
	else
		local flat = Vector3.new(direction.X, 0, direction.Z)
		local forward = if flat.Magnitude > Config.minPlanarAim then flat.Unit else root.CFrame.LookVector
		impact = if move.kind == "pulse" then origin else origin + forward * move.range
		for _, target in Players:GetPlayers() do
			local targetCharacter, _, targetRoot = HitDetection.body(target)
			if targetRoot and canTarget(target) then
				local delta = targetRoot.Position - origin
				local planar = Vector3.new(delta.X, 0, delta.Z)
				if delta.Magnitude <= move.range and (move.kind == "pulse" or planar.Magnitude < Config.minPlanarAim
					or planar.Unit:Dot(forward) >= Config.arcAlignment) then
					local hit = workspace:Raycast(origin, delta, params)
					if not hit or (targetCharacter and hit.Instance:IsDescendantOf(targetCharacter)) then
						applyDamage(target, damage)
					end
				end
			end
		end
	end
	return origin, impact
end

return HitDetection
