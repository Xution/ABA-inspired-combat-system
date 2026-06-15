local CombatService = {}
CombatService.StunTimer = {}
CombatService.AirComboType = {}
CombatService.LastPunch = {}
CombatService.ComboCount = {}
CombatService.newDamage = nil

local TweenService = game:GetService("TweenService")
local tweenInfo = TweenInfo.new(.35, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
local replicatedStorage = game:GetService("ReplicatedStorage")
local remoteEventsFolder = replicatedStorage:WaitForChild("RemoteEvents")
local airComboEvent : RemoteEvent = remoteEventsFolder:WaitForChild("AttackTypeEvent")
local comboCount = 0
local lastPunch = os.time()


-- Applies all of combatservices methods through finding the parts of an enemy character

function CombatService:ApplyHitBox(params: TypesModule.HitBoxParameters, extraStunParams: TypesModule.ExtraStunParameters)
	local HitBoxModule = _G.CreateHitBox
	local TypesModule = _G.TypesModule
	
	local newHitBox = HitBoxModule:new(params, extraStunParams)
	local findHits = newHitBox:FindHits()
	local plr = game.Players:GetPlayerFromCharacter(params.Character)
	local debounce = false
	CombatService.ComboCount[plr] = CombatService.ComboCount[plr] or 0
	CombatService.LastPunch[plr] = CombatService.LastPunch[plr] or 0
	
	
	if findHits then
		for _, enemyParts in findHits do
			if os.time()- CombatService.LastPunch[plr] >= 5.35 then
				CombatService.ComboCount[plr] = 0
				
			end
			CombatService.LastPunch[plr] = os.time()
			CombatService.ComboCount[plr] += 1
			
			local lastPunch = CombatService.LastPunch[plr]
			local comboCount = CombatService.ComboCount[plr]
			
			local knockBack_data_table = {
				Character = params.Character, 
				enemy = enemyParts,  
				enemyVelocity = params.enemyKnockBack,
				enemyUpVector = params.enemyUpVector,
				plrVelocity = params.playerKnockBack,
				playerCount = params.Count, 
				ragdollDuration = params.ragdollDuration,
				maxCount = params.maxCount, 
				knockBackMultiplier = params.knockbackMultiplier,
			}
			
			local air_combo_data_table = {
				Character = params.Character, 
				enemy = enemyParts, 
				playerCount = params.Count, 
				space = params.Space, 
				smokeParticles = params.smokeParticles, 
				maxCount = params.maxCount, 
				airKnockMultiplier = params.airKnockMultiplier,
				damageGUI = params.damageIndicatorGUI,
				maxDebris = params.maxDebris,
				extraStunTable = extraStunParams,
				debrisCollisionName = params.debrisCollisionName,
				attackTypeEvent = params.attackTypeEvent,
				attackType = CombatService.AirComboType[plr],
				
			}
		
			local combat_GUI_Table = {
				damage = params.Damage,
				comboCount = comboCount, 
				comboGUIDuration = params.comboGUIDuration,
				plr = plr, 
				enemy = enemyParts,
				lastPunch = lastPunch,
				comboFolder = params.comboFolderTable.comboIndicator, 
				comboNumbers = params.comboFolderTable.comboNumbers,
				damageGUI = params.damageIndicatorGUI,
				collisionGroupName = params.debrisCollisionName,
				

			}
			
			local Hover_Table = {
				Character = params.Character, 
				enemy = enemyParts, 
				playerCount = params.Count, 
				space = params.Space, 
				maxCount = params.maxCount, 
				cooldown = params.hoverDuration, 
				enemyCooldown = params.enemyHoverDuration
			}
			
			local Ascend_Table = {
				Character = params.Character, 
				enemy = enemyParts, 
				count = params.Count, 
				space = params.Space, 
				maxCount = params.maxCount,
				extraStunTable = extraStunParams,
				attackType = CombatService.AirComboType[plr]
			}
			
			
			airComboEvent.OnServerEvent:Connect(function(plr, attackType)
				CombatService.AirComboType[plr] = attackType
				print(CombatService.AirComboType[plr])
			end)
			CombatService:Ascend(Ascend_Table)
		
			CombatService:Hover(params.Character, enemyParts, params.Count, params.Space, params.maxCount, params.hoverDuration, params.enemyHoverDuration)
			CombatService:AirCombos(air_combo_data_table)
			CombatService:KnockBack(knockBack_data_table)
			CombatService:GuardBreak(enemyParts,params.Character,params.guardBreakDuration, params.Count,params.maxCount)
			CombatService:PlayStun(enemyParts, params.Character, params.stunTable, params.Count, params.maxCount, params.space, extraStunParams)
			CombatService:ApplyDamage(enemyParts, params.Character,params.Damage, params.damageIndicatorGUI, params.Count, params.maxCount, params.debrisCollisionName)
			CombatService:Stun(enemyParts, params.duration, params.Character)
			CombatService:HitEffect(enemyParts, params.hitVFX, params.Count, params.maxCount)
			CombatService:DamageComboIndicator(combat_GUI_Table)
			
			
		end
	end
	
	
end


-- returns total models mass by adding all of the parts of the model mass

local function returnMass(model: Model)
	local mass = 10

	for i, v in pairs(model:GetDescendants()) do
		if not v:IsA("BasePart") then continue end
		mass += v.AssemblyMass 
	end

	return mass
end

-- sets rootParts network owener to a player 
local function returnOwnerShip(model: Model)
	local humanoid = model:FindFirstChild("Humanoid")
	local rootPart = model:FindFirstChild("HumanoidRootPart")
	local player = game.Players:GetPlayerFromCharacter(model)
	if player and humanoid then
		
		humanoid.StateChanged:Connect(function(oldState, newState)
			if newState == Enum.HumanoidStateType.Running then 
				task.delay(0.3, function()
					rootPart:SetNetworkOwner(player)

				end)
				

			end
		end)
	end 
end

-- Plays stun animations
function CombatService:PlayStun(enemy: Model, character: Model, stunTable: {}, count: number, maxCount: number, space: boolean, extraStunTable: {})
	local humanoid = enemy:FindFirstChild("Humanoid")
	local animator = humanoid:FindFirstChild("Animator")
	local allStuns = stunTable:GetChildren()
	local dropKick = animator:LoadAnimation(extraStunTable.dropKick)
	local upFling = animator:LoadAnimation(extraStunTable.upFling)
	local slamDown = animator:LoadAnimation(extraStunTable.slamDown)
	local slamDown2 = animator:LoadAnimation(extraStunTable.slamDown2)
	local db = false
	
	if enemy:GetAttribute("IsBlocking") then return end
	
	if stunTable and extraStunTable  then
		for i, stuns in pairs(allStuns) do
			if stuns and count < maxCount and not db then
				db = true
				
				local randomStun = math.random(1, maxCount - 1)
				local stunAnimation = animator:LoadAnimation(allStuns[randomStun])
				stunAnimation.Priority = Enum.AnimationPriority.Action4
				stunAnimation:Play()
				stunAnimation.Ended:Once(function()
					db = false
				end)
				
			elseif stuns and count == maxCount and character:GetAttribute("Landed") and not db then
				db = true
				local knockBack = animator:LoadAnimation(allStuns[maxCount])
				knockBack:Play()
				
				knockBack.Ended:Once(function()
					db = false
				end)
			end
		end
		
		
	end

end
-- Applies damage to the enemy depending on their state
function CombatService:ApplyDamage(enemy: Model, character: Model, damage: number, damageGUI: Part, count:number, maxCount: number, collisionGroupName: string)
	local humanoid = enemy:FindFirstChild("Humanoid")
	local enemyRootPart = enemy:FindFirstChild("HumanoidRootPart")
	local plr = game.Players:GetPlayerFromCharacter(character)
	local enemyPlr = game.Players:GetPlayerFromCharacter(enemy)

	local rootPart = character:FindFirstChild("HumanoidRootPart")

	local direction = (rootPart.Position - enemyRootPart.Position).Unit
	local dot = enemyRootPart.CFrame.LookVector:Dot(direction)
	
	local findEnemyRoots = humanoid and enemyRootPart
	
	local newDamage
	
	if findEnemyRoots and not enemy:GetAttribute("IsBlocking") or humanoid and enemyRootPart and enemy:GetAttribute("IsBlocking") and not character:GetAttribute("GuardBreakMove") and dot < 0 then
		humanoid:TakeDamage(damage)
		CombatService.newDamage = damage
	elseif findEnemyRoots and enemy:GetAttribute("IsBlocking") and not enemy:GetAttribute("GuardBreak") and dot > 0 and not character:GetAttribute("GuardBreakMove") then
		humanoid:TakeDamage(damage/damage)
		CombatService.newDamage = damage/damage
	elseif findEnemyRoots and character:GetAttribute("GuardBreakMove") and enemy:GetAttribute("IsBlocking") and dot > 0 then
		humanoid:TakeDamage(damage/4)
		CombatService.newDamage = damage/4
	end
	
	CombatService:DamageIndicator(damageGUI, enemy, character, CombatService.newDamage, collisionGroupName)
end
-- displays combo gui when enemy is hit
function CombatService:DamageComboIndicator(combatGUITable)
	local comboEvent = remoteEventsFolder:FindFirstChild("ComboIndicator")
	

	local CombatGUIModule = _G.CombatGUI.new(combatGUITable)

	CombatGUIModule:ComboIndicator()
	
end
-- displays damage gui when enemy is hit
function CombatService:DamageIndicator(damageGUI: Part, enemy: Model, character: Model, damage: number, collisionGroupName: string)
	local tweenService = game:GetService("TweenService")
	local tweenInfo = TweenInfo.new(3.3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)
	local damageGUI: Part = damageGUI:Clone()
	local enemyHead: Part = enemy:FindFirstChild("Head")
	local enemyRootPart: Part = enemy:FindFirstChild("HumanoidRootPart")
	local rootPart: Part = character:FindFirstChild("HumanoidRootPart")

	damageGUI.CanCollide = false
	damageGUI.Anchored = true
	damageGUI.BillboardGui.Enabled = true
	damageGUI.BillboardGui.TextLabel.Text = -damage
	
	damageGUI.Parent = enemy
	damageGUI.CFrame = enemyHead.CFrame * CFrame.new(0,1.5,0)
	
	damageGUI.CollisionGroup = collisionGroupName

	local damageTween = tweenService:Create(damageGUI, tweenInfo, {CFrame = damageGUI.CFrame * CFrame.new(-4,6,0)})
	damageTween:Play()

	damageTween.Completed:Connect(function()
		damageGUI:Destroy()
	end)

end
-- plays hit vfx effect
function CombatService:HitEffect(enemy: Model, hitEffects: Part, playerCount: number, maxCount: number)
	local hitVFX = hitEffects:Clone()
	local enemyRootPart = enemy:FindFirstChild("HumanoidRootPart")
	
	
	if playerCount == maxCount then return end
	
	hitVFX.Parent = enemyRootPart.Parent
	hitVFX.CFrame = enemyRootPart.CFrame * CFrame.new(math.random(-2,2),math.random(-2,2),0)
	hitVFX.CollisionGroup = "DebrisParts"
	
	for i, v in pairs(hitVFX:GetDescendants()) do
		if not v:IsA("ParticleEmitter") then continue end
		task.delay(0.1, function()
			v:Emit(v:GetAttribute("EmitCount"))
		end)
	end
	
	game.Debris:AddItem(hitVFX, 1.2)
end
-- stuns target when hit and when they're not blocking facefront
function CombatService:Stun(target: Model, duration: number, character: Model) 
	local enemyRootPart = target:FindFirstChild("HumanoidRootPart")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	
	local direction = (rootPart.Position - enemyRootPart.Position).Unit
	local dot = enemyRootPart.CFrame.LookVector:Dot(direction)
	
	if CombatService.StunTimer[target] then -- if the player is already hit, it will cancel the previous timer
		task.cancel(CombatService.StunTimer[target]) -- resets the timer if the player is hit again
	end

	if dot > 0 and target:GetAttribute("IsBlocking") then return end
		
	
	CombatService.StunTimer[target] = true
	target:SetAttribute("Stunned", CombatService.StunTimer[target])
	
	if target:GetAttribute("IsBlocking") and target:GetAttribute("Stunned") then
		target:SetAttribute("IsBlocking", false)
	end
	
	CombatService.StunTimer[target] = task.delay(duration, function() -- set up a timer to turn the player unstunned after the 0.9 seconds
		CombatService.StunTimer[target] = nil
		target:SetAttribute("Stunned", false)
	end)
end
-- puts knock back
function CombatService:KnockBack(knockBackTable)
	local character: Model = knockBackTable.Character
	local enemy: Model = knockBackTable.enemy
	local enemyVelocity: number = knockBackTable.enemyVelocity
	local enemyUpVector: number = knockBackTable.enemyUpVector
	local plrVelocity: number = knockBackTable.plrVelocity
	local playerCount: number = knockBackTable.playerCount
	local maxCount: number = knockBackTable.maxCount
	local knockBackMultiplier: number = knockBackTable.knockBackMultiplier
	
	local plr = game.Players:GetPlayerFromCharacter(character)
	local enemyPlr = game.Players:GetPlayerFromCharacter(enemy)
	
	local humanoid = character:FindFirstChild("Humanoid")
	local enemyHumanoid = enemy:FindFirstChild("Humanoid")
	
	local enemyRootPart = enemy:FindFirstChild("HumanoidRootPart")
	local plrRootPart = character:FindFirstChild("HumanoidRootPart")
	
	if enemy:GetAttribute("IsBlocking") or character:GetAttribute("GuardBreakMove") or character:GetAttribute("DownAir") then return end 
	
	if character:GetAttribute("InAir") or enemy:GetAttribute("InAir") then
		enemyVelocity = enemyVelocity/2
		plrVelocity = plrVelocity/2
		
	end
	if playerCount == maxCount then
		enemyVelocity *= knockBackMultiplier
		plrVelocity = 0
	end
	
	local direction = enemyRootPart.Position - plrRootPart.Position
	direction = Vector3.new(direction.X, 0, direction.Z)

	if direction.Magnitude == 0 then
		direction = plrRootPart.CFrame.LookVector
	else
		direction = direction.Unit
	end
	
	plrRootPart.AssemblyLinearVelocity = direction * plrVelocity
	enemyRootPart.AssemblyLinearVelocity = (direction * enemyVelocity) + Vector3.new(0, enemyUpVector, 0) 
		
	task.delay(0.2, function()
		enemyRootPart.AssemblyLinearVelocity = Vector3.zero
	end)
end
 
-- guard break's enemy if character hit count equals max hit's
function CombatService:GuardBreak(enemy: Model, character: Model, guardBreakTime: number, count:number, maxCount: number)
	if count == maxCount then
		character:SetAttribute("GuardBreakMove", true)
		if enemy:GetAttribute("IsBlocking") then
			enemy:SetAttribute("GuardBreak", true)
		end
		
		
		task.delay(guardBreakTime, function()
			enemy:SetAttribute("GuardBreak", false)
			character:SetAttribute("GuardBreakMove", false)
		end)
	end
end

-- hover for when the hits the enemy so that both enemy and player hover
function CombatService:Hover(character: Model, enemy: Model, space: boolean, playerCount: number, maxCount: number, cooldown: number, enemyCooldown: number)
	--print(HoverTable)
	--local character: Model = HoverTable.Character
	--local enemy: Model = HoverTable.enemy
	--local space: boolean = HoverTable.space
	--local playerCount: number = HoverTable.playerCount
	--local maxCount: number = HoverTable.maxCount
	--local cooldown: number = HoverTable.hoverDuration
	--local enemyCooldown: number = HoverTable.enemyHoverDuration
	
	-- HoverTable doesnt work as of right now will work when V2 is out
	
	if space and enemy and character:GetAttribute("InAir") or character:GetAttribute("InAir") then
		local rootPart = character:FindFirstChild("HumanoidRootPart")
		local enemyRootPart = enemy:FindFirstChild("HumanoidRootPart")
		local plr = game.Players:GetPlayerFromCharacter(character)
		local enemyPlr = game.Players:GetPlayerFromCharacter(enemy)
		
		local mass = returnMass(character)
		local enemyMass = returnMass(enemy)
		
		local playerForce = (mass * workspace.Gravity )
		local enemyForce = (enemyMass * workspace.Gravity)
		
		local attachment = Instance.new("Attachment", rootPart)
		local enemyAttachment = Instance.new("Attachment", enemyRootPart)
		
		local linearVelocity1 = Instance.new("LinearVelocity", rootPart)
		linearVelocity1.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
		linearVelocity1.LineDirection = Vector3.new(0,1,0)
		linearVelocity1.Attachment0 = attachment
		linearVelocity1.MaxForce = playerForce 
		linearVelocity1.LineVelocity = 1
		linearVelocity1.ForceLimitsEnabled = false
		linearVelocity1.Name = "Hover1"
		
		local linearVelocity2 = Instance.new("LinearVelocity", enemyRootPart)
		linearVelocity2.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
		linearVelocity2.LineDirection = Vector3.new(0,1,0)
		linearVelocity2.Attachment0 = enemyAttachment
		linearVelocity2.MaxForce = enemyForce
		linearVelocity2.LineVelocity = 1
		linearVelocity2.ForceLimitsEnabled = false
		
		
		task.delay(cooldown, function()
			linearVelocity1:Destroy()
			attachment:Destroy()
		end)
		
		task.delay(enemyCooldown, function()
			linearVelocity2:Destroy()
			enemyAttachment:Destroy()
		end)
		
	end
end
-- ascends character and enemy in the air when character performs upair
function CombatService:Ascend(AscendTable)
	local character = AscendTable.Character
	local enemy = AscendTable.enemy
	local playerCount = AscendTable.count
	local space = AscendTable.space
	local maxCount = AscendTable.maxCount
	local attackType = AscendTable.attackType

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	local enemyRootPart = enemy:FindFirstChild("HumanoidRootPart")
	
	local enemyHead = enemy:FindFirstChild("Head")
	local enemyHumanoid = enemy:FindFirstChild("Humanoid")
	
	local descendVertical = -28
	local descendVerticalEnemy = -29
	
	local landedYAxis = -3
	
	
	local plr = game.Players:GetPlayerFromCharacter(character)
	local enemyPlr = game.Players:GetPlayerFromCharacter(enemy)

	local CastParams = RaycastParams.new()
	CastParams.FilterType = Enum.RaycastFilterType.Exclude
	CastParams.FilterDescendantsInstances = {character, enemy}
	
	local onHeadParams = RaycastParams.new()
	onHeadParams.FilterType = Enum.RaycastFilterType.Exclude
	onHeadParams.FilterDescendantsInstances = {enemy}
	
	local function onHead()

		local heightDifference = rootPart.Position.Y - enemyRootPart.Position.Y

		if heightDifference > 3 then
			return true
		end

		return false
	end

	local function verticalTween(rootPart, rootPartCFrame ,value, model, yAxis, zAxis, rayCastYAxis)
		local humanoid = model:FindFirstChild("Humanoid")
		local modelTween = TweenService:Create(rootPart, tweenInfo, {CFrame = rootPartCFrame * CFrame.new(0, yAxis, zAxis)})
		modelTween:Play()
		
		task.spawn(function()	
			
			while true do
				task.wait()
				local landedRaycast = workspace:Raycast(enemyRootPart.Position, Vector3.new(0,rayCastYAxis,0), CastParams)
				if landedRaycast then
					returnOwnerShip(model)
					if model:GetAttribute("UpAir") then
						model:SetAttribute("UpAir", false)
					end
					if yAxis < 0 then
						modelTween:Cancel()
						model:SetAttribute("Descension", false)
						break
					end
				end
			end


		end)

		return modelTween, yAxis
	end
	
	

	local humanoid = character:FindFirstChild("Humanoid")
	-- different attack types and how they perform upwards/downward velocity on an enemy
	if attackType == "upAir" and not enemy:GetAttribute("IsBlocking") then
		local onHeadBoolean = onHead()
		local enemyAscend
		local characterAscend
		
		enemyRootPart:SetNetworkOwner(nil)
		rootPart:SetNetworkOwner(nil)
		
		
		if onHeadBoolean then
			enemyAscend = verticalTween(enemyRootPart, enemyRootPart.CFrame , true, enemy,30, 0, landedYAxis)
			characterAscend = verticalTween(rootPart, enemyRootPart.CFrame,true, character,30, 0, landedYAxis)
		elseif not onHeadBoolean then
			enemyAscend = verticalTween(enemyRootPart, enemyRootPart.CFrame ,true, enemy, 30, 0, landedYAxis)
			characterAscend = verticalTween(rootPart, rootPart.CFrame,true, character, 30, 0, landedYAxis)
		end
		
		character:SetAttribute("UpAir", true)
		character:SetAttribute("Ascension", true)
		character:SetAttribute("InAir", true)
		enemy:SetAttribute("InAir", true)
		
		
		
		task.delay(0.3, function()-- if you want to increase velocity you have to decrease the wait time so that the player cant block in an upair.
			enemyAscend:Cancel()
			characterAscend:Cancel()
			
			
			character:SetAttribute("Ascension", false) 
			attackType = "none"
		end)
	elseif attackType == "downAir" and not enemy:GetAttribute("IsBlocking") then
		local enemyDescend
		landedYAxis = -5
		if playerCount == maxCount -1 then
			descendVerticalEnemy = -30
			descendVertical = -30
			if not character:GetAttribute("DownAir") then
				landedYAxis = -3
			end
		end
		if enemy:GetAttribute("InAir") then
			enemyDescend = verticalTween(enemyRootPart, enemyRootPart.CFrame, false, enemy, descendVerticalEnemy, 0, landedYAxis)
		end
		
		local characterDescend = verticalTween(rootPart, rootPart.CFrame,false, character, descendVertical, 0, landedYAxis)
		
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)

		character:SetAttribute("Descension", true)
		character:SetAttribute("DownAir", true)
	
		if character:GetAttribute("DownAir") then
			character:SetAttribute("UpAir", false)
		end
		
		characterDescend.Completed:Once(function()
			character:SetAttribute("Descension", false)
			attackType = "none"
		end)
		
		

	end
end
-- handles different air combos that a player may perform
function CombatService:AirCombos(airCombosTable)
	local character: Model = airCombosTable.Character
	local enemy: Model = airCombosTable.enemy
	local playerCount: number = airCombosTable.playerCount
	local maxCount: number = airCombosTable.maxCount
	local airKnockMultiplier: number = airCombosTable.airKnockMultiplier
	local smokeParticles: Part = airCombosTable.smokeParticles
	local maxDebris: number = airCombosTable.maxDebris
	local hitVFX: Part = airCombosTable.hitVFX
	local damageGUI: Part = airCombosTable.damageGUI
	local space: boolean = airCombosTable.space
	local extraStunTable = airCombosTable.extraStunTable
	local debrisCollisionName: string = airCombosTable.debrisCollisionName
	local attackTypeEvent = airCombosTable.attackTypeEvent
	local attackType: string = airCombosTable.attackType
	
	local plr: Player = game.Players:GetPlayerFromCharacter(character)
	local rootPart: Part = character:FindFirstChild("HumanoidRootPart")
	local enemyRootPart: Part = enemy:FindFirstChild("HumanoidRootPart")
	
	local enemyPlr = game.Players:GetPlayerFromCharacter(enemy)
	local enemyHumanoid = enemy:WaitForChild("Humanoid")
	local animator = enemyHumanoid:FindFirstChild("Animator")
	
	local debrisModule = _G.DebrisModule.new(enemy, smokeParticles, maxDebris, debrisCollisionName)
	
	local downSlamCondition = playerCount == maxCount and character:GetAttribute("InAir") and not space 
	
	local linearVelocity = Instance.new("LinearVelocity")
	linearVelocity.Attachment0 = enemyRootPart.RootAttachment
	linearVelocity.MaxForce = math.huge
	linearVelocity.ForceLimitsEnabled = false
	
	local dropKickStun = animator:LoadAnimation(extraStunTable.dropKick)
	local upFlingStun = animator:LoadAnimation(extraStunTable.upFling)
	local slamDownStun = animator:LoadAnimation(extraStunTable.slamDown)
	local slamDownStun2 = animator:LoadAnimation(extraStunTable.slamDown2)
	
	local airComboDirection = (enemyRootPart.Position - rootPart.Position).Unit
	
	
	if playerCount == maxCount then
		if attackType == "downSlam"  then
			print("DOWNSLAM")
			character:SetAttribute("DownSlam", true)

			slamDownStun:Play()

			local direction = (rootPart.Position - enemyRootPart.Position).Unit
			local dot = enemyRootPart.CFrame.LookVector:Dot(direction)

			if dot < 0 then
				enemyRootPart.CFrame = CFrame.new(enemyRootPart.Position, Vector3.new(rootPart.Position.X, enemyRootPart.Position.Y, rootPart.Position.Z))
			end


			linearVelocity.Parent = enemyRootPart
			linearVelocity.VectorVelocity = (enemyRootPart.CFrame.YVector * -airKnockMultiplier) + (rootPart.CFrame.LookVector * 25)

			local CastParams = RaycastParams.new()
			CastParams.FilterType = Enum.RaycastFilterType.Exclude
			CastParams.FilterDescendantsInstances = {character, enemy,hitVFX}

			task.spawn(function()
				while enemy.Parent do
					task.wait()
					local landedRaycast = workspace:Raycast(enemyRootPart.Position, Vector3.new(0,-5,0), CastParams)
					if landedRaycast then
						slamDownStun:Stop()
						slamDownStun2:Play()
						linearVelocity:Destroy()
						enemy:SetAttribute("InAir", false) -- remove this later

						enemyRootPart:SetNetworkOwner(enemyPlr)

						
						CombatService:ApplyDamage(enemy, character, 1, damageGUI, comboCount, maxCount, debrisCollisionName)
						debrisModule:FlingParts()
						break
					end
				end
			end)
			attackType = "none"
		elseif attackType == "upFling" then
			print("UPAIR")
			upFlingStun:Play()
	
			linearVelocity.Parent = enemyRootPart
			linearVelocity.VectorVelocity = (enemyRootPart.CFrame.UpVector) * airKnockMultiplier
			attackType = "none"
		elseif attackType == "dropKick" then
			print("BACKSPACE")
			local dropKickDirection = Vector3.new(airComboDirection.X, 0, airComboDirection.Z).Unit
			dropKickStun:Play()
			linearVelocity.Parent = enemyRootPart
			linearVelocity.VectorVelocity = dropKickDirection * airKnockMultiplier
			attackType = "none"
		end
	end
	
	game.Debris:AddItem(linearVelocity, 0.55)
end
-- handles blocking module functions.
function CombatService:Block(blockTable)
	
	local blocking = _G.BlockingModule.new(blockTable)
	blocking:Defense()
	blocking:ApplyVFX()
	
end

return CombatService
