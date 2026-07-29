var/global/list/chimpstation_gluttons = list()

/datum/glutton
	var/datum/mind/owner

	var/mass = 100
	var/stage = 100
	var/slowdown_percentage = 0

	var/crew_devoured = 0
	var/airlocks_destroyed = 0
	var/head_id_devoured = 0

	var/is_absorbing = 0
	var/is_sitting = 0
	var/list/absorbed_victims = list()
	var/list/absorptions = list()

/datum/glutton/New(var/datum/mind/M)
	..()
	owner = M
	chimpstation_gluttons |= src

/datum/mind
	var/datum/glutton/glutton

/datum/glutton_absorption
	var/datum/glutton/glutton
	var/mob/living/carbon/human/victim
	var/damage_taken = 0
	var/expires_at = 0
	var/active = 1

/datum/glutton_absorption/New(var/datum/glutton/G, var/mob/living/carbon/human/V)
	..()
	glutton = G
	victim = V
	expires_at = world.time + 1800

	spawn(1800)
		if(src && active)
			finish_digestion()
		if(src)
			qdel(src)

/datum/glutton_absorption/proc/add_damage(var/amount)
	if(!active || amount <= 0)
		return

	damage_taken += amount

	if(damage_taken >= 200)
		release_victim()

/datum/glutton_absorption/proc/get_release_turf(var/mob/living/carbon/human/H)
	if(!H)
		return null

	for(var/direction in cardinal)
		var/turf/T = get_step(H, direction)
		if(T && !is_blocked_turf(T))
			return T

	return get_turf(H)

/datum/glutton_absorption/proc/release_victim()
	if(!active)
		return

	active = 0

	var/datum/glutton/G = glutton
	var/mob/living/carbon/human/V = victim
	var/mob/living/carbon/human/H

	if(G)
		G.absorptions -= src
		G.absorbed_victims -= V

		if(G.owner && istype(G.owner.current, /mob/living/carbon/human))
			H = G.owner.current

	if(V)
		var/turf/release_turf = get_release_turf(H)
		if(!release_turf)
			release_turf = get_turf(V)

		if(release_turf)
			V.forceMove(release_turf)
			new /obj/effect/decal/cleanable/vomit(release_turf)

		V.Weaken(5)
		V << "<span class='notice'><b>You are violently expelled from [H], alive and covered in bile!</b></span>"

		if(H)
			H.visible_message("<span class='danger'><b>[H]'s body convulses and ejects [V] in a flood of bile!</b></span>")
			H << "<span class='warning'>You have taken enough punishment to lose [V].</span>"

	victim = null
	glutton = null

/datum/glutton_absorption/proc/finish_digestion()
	if(!active)
		return

	active = 0

	var/datum/glutton/G = glutton
	var/mob/living/carbon/human/V = victim

	if(G)
		G.absorptions -= src
		G.absorbed_victims -= V

	if(V)
		V << "<span class='danger'><b>The crushing darkness closes in. You have been completely digested.</b></span>"

		if(V.stat != DEAD)
			V.death(0)

		if(G)
			G.crew_devoured++
			G.mass += 60
			G.update_stage()

			if(G.owner && istype(G.owner.current, /mob/living/carbon/human))
				var/mob/living/carbon/human/H = G.owner.current
				H << "<span class='notice'>You completely digest [V], gaining 60 Mass.</span>"

	victim = null
	glutton = null

/datum/glutton/proc/record_damage(var/amount)
	if(amount <= 0 || !absorptions.len)
		return

	var/list/current_absorptions = absorptions.Copy()

	for(var/datum/glutton_absorption/A in current_absorptions)
		if(A && A.active)
			A.add_damage(amount)

/datum/glutton/proc/update_stage()
	var/old_stage = stage

	if(mass >= 900)
		stage = 900
	else if(mass >= 600)
		stage = 600
	else if(mass >= 400)
		stage = 400
	else if(mass >= 250)
		stage = 250
	else if(mass >= 150)
		stage = 150
	else
		stage = 100

	if(stage >= 150 && old_stage < 150)
		apply_stage_150()

	if(stage >= 250 && old_stage < 250)
		apply_stage_250()

	if(stage >= 400 && old_stage < 400)
		apply_stage_400()

	if(stage >= 600 && old_stage < 600)
		apply_stage_600()

	if(stage >= 900 && old_stage < 900)
		apply_stage_900()

/datum/glutton/proc/apply_stage_150()
	slowdown_percentage = 0.05

	if(!owner || !istype(owner.current, /mob/living/carbon/human))
		return

	var/mob/living/carbon/human/H = owner.current
	H.setMaxHealth(H.maxHealth + 30)
	H.updatehealth()

	H.size_multiplier = 1.10
	H.regenerate_icons()

	H.visible_message("<span class='warning'><b>[H]'s body swells outward with a sickening creak.</b></span>")
	H << "<span class='danger'><b>Your parasite stretches you into something larger. You feel tougher, heavier, and slower.</b></span>"

/datum/glutton/proc/apply_stage_250()
	slowdown_percentage = 0.15

	if(!owner || !istype(owner.current, /mob/living/carbon/human))
		return

	var/mob/living/carbon/human/H = owner.current

	// The 150 threshold already raised max health from 100 to 130.
	// Add another 50 here, producing 180 total.
	H.setMaxHealth(H.maxHealth + 50)
	H.updatehealth()

	// Prevent ordinary walking collisions from pushing the Glutton aside.
	H.status_flags &= ~CANPUSH

	// Unlock Absorb at this threshold.
	H.verbs |= /mob/living/carbon/human/proc/glutton_absorb

	H.visible_message("<span class='warning'><b>[H]'s swollen frame settles with impossible weight.</b></span>")
	H << "<span class='danger'><b>You have become immovable. Your enormous weight anchors you in place, while lesser bodies can be hurled aside.</b></span>"
	H << "<span class='notice'><b>You have gained Absorb.</b> You can swallow a stunned living human whole.</span>"

/datum/glutton/proc/apply_stage_400()
	slowdown_percentage = 0.30

	if(!owner || !istype(owner.current, /mob/living/carbon/human))
		return

	var/mob/living/carbon/human/H = owner.current

	// Total bonus at this stage is +200: 180 becomes 300.
	H.setMaxHealth(H.maxHealth + 120)
	H.updatehealth()

	H.verbs |= /mob/living/carbon/human/proc/glutton_squeeze
	H.verbs |= /mob/living/carbon/human/proc/glutton_sit
	H.size_multiplier = 1
	H.transform = null
	H.enable_glutton_body()

	H.visible_message("<span class='warning'><b>[H]'s body balloons into a grotesque, doorway-filling mass!</b></span>")
	H << "<span class='danger'><b>You no longer fit through airlocks or aboard evacuation craft.</b></span>"
	H << "<span class='notice'><b>You have gained Squeeze and Sit.</b></span>"

/datum/glutton/proc/apply_stage_600()
	slowdown_percentage = 0.40

	if(!owner || !istype(owner.current, /mob/living/carbon/human))
		return

	var/mob/living/carbon/human/H = owner.current

	// Total bonus at this stage is +400: 300 becomes 500.
	H.setMaxHealth(H.maxHealth + 200)
	H.updatehealth()

	H.visible_message("<span class='warning'><b>[H]'s bulk settles with the weight of industrial machinery.</b></span>")
	H << "<span class='danger'><b>Nothing aboard this station has the leverage to disarm or slip you. Stuns now last half as long.</b></span>"

/datum/glutton/proc/apply_stage_900()
	slowdown_percentage = 0.50

	if(!owner || !istype(owner.current, /mob/living/carbon/human))
		return

	var/mob/living/carbon/human/H = owner.current

	// Total bonus at this stage is +800: 500 becomes 900.
	H.setMaxHealth(H.maxHealth + 400)
	H.updatehealth()

	H.verbs |= /mob/living/carbon/human/proc/glutton_wall_breach

	H.visible_message("<span class='danger'><font size='3'><b>[H] has grown beyond anything the station was built to contain!</b></font></span>")
	H << "<span class='danger'><b>You have reached 900 Mass. The map is now a suggestion.</b></span>"
	H << "<span class='notice'><b>You have gained Wall Breach.</b></span>"

/datum/glutton/proc/get_next_threshold()
	if(mass < 150)
		return 150
	if(mass < 250)
		return 250
	if(mass < 400)
		return 400
	if(mass < 600)
		return 600
	if(mass < 900)
		return 900
	return 0

/datum/glutton/proc/objectives_complete()
	if(mass < 900)
		return 0
	if(crew_devoured < 5)
		return 0
	if(airlocks_destroyed < 12)
		return 0
	if(!head_id_devoured)
		return 0
	if(!owner || !istype(owner.current, /mob/living/carbon/human))
		return 0

	var/mob/living/carbon/human/H = owner.current
	if(H.stat == DEAD)
		return 0
	if(!(H.z in config.station_levels))
		return 0

	var/area/A = get_area(H)
	if(istype(A, /area/shuttle/escape) || istype(A, /area/shuttle/escape_pod1) || istype(A, /area/shuttle/escape_pod2) || istype(A, /area/shuttle/escape_pod3) || istype(A, /area/shuttle/escape_pod5))
		return 0

	return 1

/mob/living/carbon/human/verb/become_glutton_test()
	set name = "Become Glutton (Test)"
	set category = "Debug"

	if(!client || !client.holder)
		src << "<span class='warning'>This test is restricted to administrators.</span>"
		return

	if(!mind)
		src << "<span class='warning'>You do not have a mind datum.</span>"
		return

	if(mind.glutton)
		src << "<span class='warning'>You are already a Glutton.</span>"
		return

	mind.glutton = new /datum/glutton(mind)
	mind.special_role = "Glutton"

	verbs |= /mob/living/carbon/human/proc/glutton_status
	verbs |= /mob/living/carbon/human/proc/glutton_devour

	src << "<span class='danger'><b>Something inside you awakens, impossibly hungry.</b></span>"
	src << "<span class='notice'>Your Mass begins at 100.</span>"

/mob/living/carbon/human/verb/add_glutton_mass_test()
	set name = "Add Glutton Mass (Test)"
	set category = "Debug"

	if(!client || !client.holder)
		src << "<span class='warning'>This test is restricted to administrators.</span>"
		return

	if(!mind || !mind.glutton)
		src << "<span class='warning'>Become a Glutton before adding test Mass.</span>"
		return

	var/amount = input(src, "How much Mass should be added?", "Glutton Mass Test", 50) as num

	if(amount <= 0)
		src << "<span class='warning'>The amount must be greater than zero.</span>"
		return

	amount = round(amount)

	var/datum/glutton/G = mind.glutton
	G.mass += amount
	G.update_stage()

	src << "<span class='notice'>Added [amount] Mass. Total Mass: [G.mass].</span>"

/mob/living/carbon/human/verb/complete_glutton_objectives_test()
	set name = "Complete Glutton Objectives (Test)"
	set category = "Debug"

	if(!client || !client.holder)
		src << "<span class='warning'>This test is restricted to administrators.</span>"
		return

	if(!mind || !mind.glutton)
		src << "<span class='warning'>Become a Glutton before completing test objectives.</span>"
		return

	var/datum/glutton/G = mind.glutton
	G.mass = max(G.mass, 900)
	G.crew_devoured = 5
	G.airlocks_destroyed = 12
	G.head_id_devoured = 1
	G.update_stage()

	src << "<span class='notice'>All numerical Glutton objectives are now complete for round-end testing.</span>"

/mob/living/carbon/human/proc/glutton_status()
	set name = "Glutton Status"
	set category = "Glutton"

	if(!mind || !mind.glutton)
		src << "<span class='warning'>You are not a Glutton.</span>"
		return

	var/datum/glutton/G = mind.glutton
	G.update_stage()

	var/next_threshold = G.get_next_threshold()

	src << "<hr>"
	src << "<b>GLUTTON STATUS</b>"
	src << "<b>Mass:</b> [G.mass]"
	src << "<b>Current stage:</b> [G.stage]"
	src << "<b>Maximum health:</b> [maxHealth]"
	src << "<b>Movement penalty:</b> [round(G.slowdown_percentage * 100)]%"
	src << "<b>Victims currently absorbed:</b> [G.absorbed_victims.len]"
	src << "<b>Sitting:</b> [G.is_sitting ? "Yes - 60% damage reduction active" : "No"]"

	for(var/datum/glutton_absorption/A in G.absorptions)
		if(A && A.active && A.victim)
			var/seconds_remaining = max(0, round((A.expires_at - world.time) / 10))
			src << "<b>[A.victim]:</b> [round(A.damage_taken)] / 200 damage; [seconds_remaining] seconds remaining"

	if(next_threshold)
		src << "<b>Next threshold:</b> [next_threshold] ([next_threshold - G.mass] Mass remaining)"
	else
		src << "<b>Next threshold:</b> Maximum stage reached"

	src << "<br><b>OBJECTIVES</b>"
	src << "<b>Reach 900 Mass:</b> [G.mass >= 900 ? "Complete" : "Incomplete"]"
	src << "<b>Devour five crew:</b> [G.crew_devoured] / 5"
	src << "<b>Destroy twelve airlocks:</b> [G.airlocks_destroyed] / 12"
	src << "<b>Devour a Head ID:</b> [G.head_id_devoured ? "Complete" : "Incomplete"]"
	src << "<b>Survive on the station:</b> Checked at round end"
	src << "<hr>"

/mob/living/carbon/human/proc/glutton_devour(var/atom/movable/A as mob|obj in oview(1))
	set name = "Devour"
	set category = "Glutton"

	if(!mind || !mind.glutton)
		src << "<span class='warning'>You are not a Glutton.</span>"
		return

	if(!A || !Adjacent(A))
		src << "<span class='warning'>You must be next to your meal.</span>"
		return

	var/datum/glutton/G = mind.glutton

	if(istype(A, /mob/living/carbon/human))
		var/mob/living/carbon/human/T = A

		if(T == src)
			src << "<span class='warning'>Even you cannot eat yourself.</span>"
			return

		if(istype(T, /mob/living/carbon/human/monkey))
			if(T.stat == CONSCIOUS && !(T.stunned || T.weakened || T.paralysis))
				src << "<span class='warning'>The monkey must be unconscious, stunned, or dead.</span>"
				return
			devour_glutton_body(T, 25, 0)
			return

		if(T.stat == DEAD)
			devour_glutton_body(T, 60, 1)
			return

		if(G.stage < 250)
			src << "<span class='warning'>You need at least 250 Mass to absorb a living human.</span>"
			return

		glutton_absorb(T)
		return

	if(!istype(A, /obj/item))
		src << "<span class='warning'>You cannot devour that.</span>"
		return

	var/obj/item/I = A

	if(!isturf(I.loc))
		src << "<span class='warning'>The item must be lying loose on the floor.</span>"
		return

	if(I.anchored)
		src << "<span class='warning'>You cannot devour something anchored to the station.</span>"
		return

	var/item_name = I.name
	var/item_location = I.loc
	var/mass_gain = max(1, round(I.w_class * 2))
	var/is_head_id = 0

	if(istype(I, /obj/item/weapon/card/id))
		var/obj/item/weapon/card/id/ID = I
		if((ID.rank in command_positions) || (ID.assignment in command_positions))
			is_head_id = 1

	visible_message("<span class='warning'><b>[src] begins forcing \the [I] into their mouth!</b></span>")
	src << "<span class='warning'>You begin devouring \the [I]. Hold still...</span>"

	if(!do_after(src, 30, 5, 0, I))
		src << "<span class='warning'>Your feeding is interrupted.</span>"
		return

	if(!I || I.loc != item_location || !Adjacent(I))
		src << "<span class='warning'>Your meal is no longer within reach.</span>"
		return

	qdel(I)

	G.mass += mass_gain
	if(is_head_id)
		G.head_id_devoured = 1
	G.update_stage()

	visible_message("<span class='danger'><b>[src] swallows [item_name] whole.</b></span>")
	src << "<span class='notice'>You gain [mass_gain] Mass. Total Mass: [G.mass].</span>"
	if(is_head_id)
		src << "<span class='danger'><b>You have devoured a Head of Staff's ID card.</b></span>"

/mob/living/carbon/human/proc/devour_glutton_body(var/mob/living/carbon/human/T, var/mass_gain, var/count_as_crew)
	if(!T || !Adjacent(T) || !mind || !mind.glutton)
		return

	var/datum/glutton/G = mind.glutton
	var/body_name = T.name
	var/body_location = T.loc

	visible_message("<span class='warning'><b>[src] begins forcing [T] into their distended mouth!</b></span>")
	src << "<span class='warning'>You begin devouring [T]. Hold still...</span>"

	if(!do_after(src, 30, 5, 0, T))
		src << "<span class='warning'>Your feeding is interrupted.</span>"
		return

	if(!T || T.loc != body_location || !Adjacent(T))
		src << "<span class='warning'>Your meal is no longer within reach.</span>"
		return

	if(count_as_crew && T.stat != DEAD)
		src << "<span class='warning'>That crewman is no longer dead.</span>"
		return

	qdel(T)

	G.mass += mass_gain
	if(count_as_crew)
		G.crew_devoured++
	G.update_stage()

	visible_message("<span class='danger'><b>[src] swallows [body_name] whole.</b></span>")
	src << "<span class='notice'>You gain [mass_gain] Mass. Total Mass: [G.mass].</span>"

/mob/living/carbon/human/proc/glutton_absorb(var/mob/living/carbon/human/T as mob in oview(1))
	set name = "Absorb"
	set category = "Glutton"

	if(!mind || !mind.glutton)
		src << "<span class='warning'>You are not a Glutton.</span>"
		return

	var/datum/glutton/G = mind.glutton

	if(G.stage < 250)
		src << "<span class='warning'>You need at least 250 Mass to absorb a living human.</span>"
		return

	if(G.is_absorbing)
		src << "<span class='warning'>You are already absorbing someone.</span>"
		return

	if(!T || T == src || !Adjacent(T))
		src << "<span class='warning'>You must be next to another human to absorb them.</span>"
		return

	if(T.stat == DEAD)
		src << "<span class='warning'>Absorb requires a living victim.</span>"
		return

	if(!(T.stunned || T.weakened || T.paralysis))
		src << "<span class='warning'>Your victim must be stunned before you can absorb them.</span>"
		return

	G.is_absorbing = 1

	visible_message("<span class='warning'><b>[src] begins forcing [T] into their distended mouth!</b></span>")
	src << "<span class='warning'>You begin absorbing [T]. Hold still...</span>"
	T << "<span class='danger'><b>[src] begins swallowing you whole!</b></span>"

	if(!do_mob(src, T, 60, 6, 0))
		G.is_absorbing = 0
		src << "<span class='warning'>Your absorption is interrupted.</span>"
		return

	if(!T || !Adjacent(T) || T.stat == DEAD)
		G.is_absorbing = 0
		src << "<span class='warning'>Your victim is no longer available to absorb.</span>"
		return

	if(!(T.stunned || T.weakened || T.paralysis))
		G.is_absorbing = 0
		src << "<span class='warning'>Your victim recovers and escapes your grasp.</span>"
		return

	if(T.buckled)
		T.buckled.unbuckle_mob()

	T.stop_pulling()
	if(pulling == T)
		stop_pulling()

	var/datum/glutton_absorption/A = new /datum/glutton_absorption(G, T)
	G.absorptions += A
	G.absorbed_victims |= T
	T.forceMove(src)
	G.is_absorbing = 0

	visible_message("<span class='danger'><b>[src] swallows [T] whole. Their body disappears inside [src]'s impossible bulk!</b></span>")
	src << "<span class='notice'>You have absorbed [T].</span>"
	T << "<span class='danger'><b>You are trapped alive inside [src].</b></span>"

/mob/living/carbon/human/proc/glutton_squeeze(var/obj/machinery/door/airlock/A as obj in oview(1))
	set name = "Squeeze"
	set category = "Glutton"

	if(!mind || !mind.glutton)
		src << "<span class='warning'>You are not a Glutton.</span>"
		return

	var/datum/glutton/G = mind.glutton
	if(G.stage < 400)
		src << "<span class='warning'>You need at least 400 Mass to force yourself through an airlock.</span>"
		return

	if(!A || !Adjacent(A))
		src << "<span class='warning'>You must be beside an airlock.</span>"
		return

	var/door_name = A.name
	var/door_location = A.loc

	visible_message("<span class='danger'><b>[src] begins forcing their enormous body through \the [A]!</b></span>")
	src << "<span class='warning'>You begin squeezing through \the [A]. Hold still...</span>"

	if(!do_after(src, 80, 5, 0, A))
		src << "<span class='warning'>Your attempt to squeeze through is interrupted.</span>"
		return

	if(!A || A.loc != door_location || !Adjacent(A))
		src << "<span class='warning'>The airlock is no longer within reach.</span>"
		return

	visible_message("<span class='danger'><b>[src] bursts through [door_name], tearing it permanently from its frame!</b></span>")
	playsound(A.loc, 'sound/effects/meteorimpact.ogg', 75, 1)
	qdel(A)

	G.airlocks_destroyed++
	src << "<span class='notice'>Airlocks destroyed: [G.airlocks_destroyed] / 12.</span>"

/mob/living/carbon/human/proc/glutton_sit()
	set name = "Sit"
	set category = "Glutton"

	if(!mind || !mind.glutton)
		src << "<span class='warning'>You are not a Glutton.</span>"
		return

	var/datum/glutton/G = mind.glutton
	if(G.stage < 400)
		src << "<span class='warning'>You need at least 400 Mass to Sit.</span>"
		return

	if(G.is_sitting)
		src << "<span class='warning'>You are already sitting.</span>"
		return

	if(stat == DEAD)
		return

	G.is_sitting = 1
	var/old_anchored = anchored
	anchored = 1
	update_canmove()

	visible_message("<span class='warning'><b>[src] drops their impossible bulk into place, completely blocking the way!</b></span>")
	src << "<span class='notice'><b>You are immobile for 20 seconds and take 60% less damage.</b></span>"

	spawn()
		chimpstation_show_progressbar(src, 200, src)

	spawn(200)
		if(src && mind && mind.glutton == G)
			G.is_sitting = 0
			anchored = old_anchored
			update_canmove()
			visible_message("<span class='warning'><b>[src] heaves themselves upright again.</b></span>")
			src << "<span class='notice'>You are no longer sitting.</span>"

/mob/living/carbon/human/proc/glutton_wall_breach(var/turf/simulated/wall/W in oview(1))
	set name = "Wall Breach"
	set category = "Glutton"

	if(!mind || !mind.glutton)
		src << "<span class='warning'>You are not a Glutton.</span>"
		return

	var/datum/glutton/G = mind.glutton
	if(G.stage < 900)
		src << "<span class='warning'>You need at least 900 Mass to breach walls.</span>"
		return

	if(!W || !Adjacent(W))
		src << "<span class='warning'>You must be beside a wall.</span>"
		return

	if(istype(W, /turf/simulated/wall/r_wall) || W.reinf_material)
		src << "<span class='warning'>Even your bulk cannot breach a reinforced wall.</span>"
		return

	var/wall_location = W

	visible_message("<span class='danger'><b>[src] presses their mountainous body against \the [W]. The structure begins to buckle!</b></span>")
	src << "<span class='warning'>You begin breaching the wall. Hold still...</span>"

	if(!do_after(src, 120, 5, 0, W))
		src << "<span class='warning'>Your wall breach is interrupted.</span>"
		return

	if(!W || W != wall_location || !Adjacent(W))
		src << "<span class='warning'>The wall is no longer within reach.</span>"
		return

	visible_message("<span class='danger'><b>[src] crashes through \the [W], reducing it to rubble!</b></span>")
	playsound(W, 'sound/effects/meteorimpact.ogg', 100, 1)
	W.dismantle_wall(1, 0, 1)

/mob/living/carbon/human/Move(var/NewLoc, var/direct)
	if(mind)
		var/datum/glutton/G = mind.vars["glutton"]
		if(G && G.vars["stage"] >= 400)
			var/area/A = get_area(NewLoc)
			if(istype(A, /area/shuttle/escape) || istype(A, /area/shuttle/escape_pod1) || istype(A, /area/shuttle/escape_pod2) || istype(A, /area/shuttle/escape_pod3) || istype(A, /area/shuttle/escape_pod5))
				src << "<span class='warning'>You cannot fit aboard the evacuation shuttle or escape pods.</span>"
				return 0

	return ..()

/mob/living/carbon/human
	var/tmp/glutton_sprite_test_active = 0

/mob/living/carbon/human/proc/build_glutton_test_icon()
	var/icon/glutton_icon = new /icon(
		'icons/mob/glutton_body.dmi',
		"glutton_400"
	)

	var/obj/item/organ/external/head/head_organ = get_organ("head")

	if(!head_organ || head_organ.is_stump())
		return glutton_icon

	// Build the character's existing head, eyes and lips.
	var/icon/head_icon = new(head_organ.get_icon())

	// Add the character's facial hair.
	if(f_style)
		var/datum/sprite_accessory/facial_hair_style = facial_hair_styles_list[f_style]

		if(facial_hair_style && (species.name in facial_hair_style.species_allowed))
			var/icon/facial_icon = new/icon(
				facial_hair_style.icon,
				"[facial_hair_style.icon_state]_s"
			)

			if(facial_hair_style.do_colouration)
				facial_icon.Blend(
					rgb(r_facial, g_facial, b_facial),
					ICON_ADD
				)

			head_icon.Blend(facial_icon, ICON_OVERLAY)

	// Add the character's hair.
	if(h_style)
		var/datum/sprite_accessory/hair_style = hair_styles_list[h_style]

		if(hair_style && (species.name in hair_style.species_allowed))
			var/icon/hair_icon = new/icon(
				hair_style.icon,
				"[hair_style.icon_state]_s"
			)

			if(hair_style.do_colouration)
				hair_icon.Blend(
					rgb(r_hair, g_hair, b_hair),
					ICON_ADD
				)

			head_icon.Blend(hair_icon, ICON_OVERLAY)

	// Position the 32x32 human head inside the 64x64 Glutton body.
	glutton_icon.Blend(head_icon, ICON_OVERLAY, 17, 27)

	return glutton_icon

/mob/living/carbon/human/proc/enable_glutton_body()
	glutton_sprite_test_active = 1
	icon_update = 0
	overlays.Cut()
	size_multiplier = 1
	transform = null

	icon = build_glutton_test_icon()
	pixel_x = -16
	pixel_y = 0

/mob/living/carbon/human/verb/toggle_glutton_sprite_test()
	set name = "Toggle Glutton Sprite Test"
	set category = "Debug"

	if(!client || !client.holder)
		src << "<span class='warning'>This test is restricted to administrators.</span>"
		return

	if(glutton_sprite_test_active)
		if(mind)
			var/datum/glutton/G = mind.vars["glutton"]
			if(G && G.vars["stage"] >= 400)
				src << "<span class='warning'>Your 400-Mass Glutton body can no longer be disabled.</span>"
				return

		glutton_sprite_test_active = 0
		icon_update = 1
		pixel_x = 0
		pixel_y = 0
		regenerate_icons()
		src << "<span class='notice'>Glutton sprite test disabled.</span>"
		return

	enable_glutton_body()

	src << "<span class='notice'>Glutton sprite test enabled.</span>"

/hook/roundend/proc/report_glutton_results()
	for(var/datum/glutton/G in chimpstation_gluttons)
		if(!G || !G.owner)
			continue

		var/datum/mind/M = G.owner

		var/mob/living/carbon/human/H
		if(istype(M.current, /mob/living/carbon/human))
			H = M.current

		world << "<hr>"
		world << "<font size='3'><b>GLUTTON ROUND RESULTS - [M.name]</b></font>"
		world << "<b>Mass 900:</b> [G.mass >= 900 ? "SUCCESS" : "FAILED"] ([G.mass] Mass)"
		world << "<b>Five crew devoured:</b> [G.crew_devoured >= 5 ? "SUCCESS" : "FAILED"] ([G.crew_devoured] / 5)"
		world << "<b>Twelve airlocks destroyed:</b> [G.airlocks_destroyed >= 12 ? "SUCCESS" : "FAILED"] ([G.airlocks_destroyed] / 12)"
		world << "<b>Head ID devoured:</b> [G.head_id_devoured ? "SUCCESS" : "FAILED"]"

		var/alive_on_station = 0
		if(H && H.stat != DEAD && (H.z in config.station_levels))
			var/area/A = get_area(H)
			if(!istype(A, /area/shuttle/escape) && !istype(A, /area/shuttle/escape_pod1) && !istype(A, /area/shuttle/escape_pod2) && !istype(A, /area/shuttle/escape_pod3) && !istype(A, /area/shuttle/escape_pod5))
				alive_on_station = 1

		world << "<b>Alive on the station:</b> [alive_on_station ? "SUCCESS" : "FAILED"]"

		if(G.objectives_complete())
			world << "<span class='danger'><font size='4'><b>THE GLUTTON WINS.</b></font></span>"
		else
			world << "<span class='notice'><font size='3'><b>The Glutton has failed.</b></font></span>"
		world << "<hr>"

	return 1
