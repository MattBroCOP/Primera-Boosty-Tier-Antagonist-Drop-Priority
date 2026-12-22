/obj/machinery/abductor/pad
	name = "Alien Telepad"
	desc = "Use this to transport to and from the humans' habitat."
	icon = 'icons/obj/antags/abductor.dmi'
	icon_state = "alien-pad-idle"
	var/turf/teleport_target
	var/obj/machinery/abductor/console/console

/obj/machinery/abductor/pad/Destroy()
	if(console)
		console.pad = null
		console = null
	return ..()

/// Check the current assignment at transfer time, including after a delayed launch or a team change.
/obj/machinery/abductor/pad/proc/can_transport(mob/living/target)
	if(!isliving(target) || QDELETED(target))
		return FALSE
	var/datum/antagonist/abductor/role = target.mind?.has_antag_datum(/datum/antagonist/abductor)
	return !role || (team_number && role.team?.team_number == team_number)

/obj/machinery/abductor/pad/proc/Send()
	if(teleport_target == null)
		teleport_target = GLOB.teleportlocs[pick(GLOB.teleportlocs)]
	flick("alien-pad", src)
	for(var/mob/living/target in loc)
		if(!can_transport(target))
			continue
		target.forceMove(teleport_target)
		new /obj/effect/temp_visual/dir_setting/ninja(get_turf(target), target.dir)
		to_chat(target, span_warning("The instability of the warp leaves you disoriented!"))
		target.Stun(60)

/obj/machinery/abductor/pad/proc/Retrieve(mob/living/target)
	if(!can_transport(target) || target.buckled)
		return
	flick("alien-pad", src)
	new /obj/effect/temp_visual/dir_setting/ninja(get_turf(target), target.dir)
	target.forceMove(get_turf(src))

/obj/machinery/abductor/pad/proc/doMobToLoc(place, mob/living/target)
	if(!can_transport(target))
		return
	flick("alien-pad", src)
	target.forceMove(place)
	new /obj/effect/temp_visual/dir_setting/ninja(get_turf(target), target.dir)

/obj/machinery/abductor/pad/proc/MobToLoc(place,mob/living/target)
	new /obj/effect/temp_visual/teleport_abductor(place)
	addtimer(CALLBACK(src, PROC_REF(doMobToLoc), place, target), 8 SECONDS)

/obj/machinery/abductor/pad/proc/doPadToLoc(place)
	flick("alien-pad", src)
	for(var/mob/living/target in get_turf(src))
		if(!can_transport(target))
			continue
		target.forceMove(place)
		new /obj/effect/temp_visual/dir_setting/ninja(get_turf(target), target.dir)

/obj/machinery/abductor/pad/proc/PadToLoc(place)
	new /obj/effect/temp_visual/teleport_abductor(place)
	addtimer(CALLBACK(src, PROC_REF(doPadToLoc), place), 8 SECONDS)

/obj/effect/temp_visual/teleport_abductor
	name = "Huh"
	icon = 'icons/obj/antags/abductor.dmi'
	icon_state = "teleport"
	duration = 8 SECONDS

/obj/effect/temp_visual/teleport_abductor/Initialize(mapload)
	. = ..()
	do_sparks(10, FALSE, loc)

/obj/effect/temp_visual/teleport_golem
	name = "bluespace silhouette"
	icon = 'icons/obj/antags/abductor.dmi'
	icon_state = "teleport"
	duration = 6 SECONDS
