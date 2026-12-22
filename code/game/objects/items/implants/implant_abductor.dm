/obj/item/implant/abductor
	name = "recall implant"
	desc = "Returns you to the mothership."
	icon = 'icons/obj/antags/abductor.dmi'
	icon_state = "implant"
	var/obj/machinery/abductor/pad/home
	var/cooldown = 60 SECONDS
	var/on_cooldown

/obj/item/implant/abductor/on_activate() // BANDASTATION EDIT - Functional implant hook behind rejection gate
	. = ..()
	if(on_cooldown)
		to_chat(imp_in, span_warning("You must wait [timeleft(on_cooldown)*0.1] seconds to use [src] again!"))
		return

	if(!link_pad())
		imp_in.balloon_alert(imp_in, "no teleport pads detected!")
		return

	home.Retrieve(imp_in)
	on_cooldown = addtimer(VARSET_CALLBACK(src, on_cooldown, null), cooldown , TIMER_STOPPABLE)

/obj/item/implant/abductor/on_implant(mob/living/target, mob/user, silent = FALSE, force = FALSE) // BANDASTATION EDIT - Functional implant hook behind rejection gate
	if(!..())
		return FALSE

	home = null
	link_pad()
	return TRUE

/// Recheck the implant on use because an admin can issue it before assigning the team.
/obj/item/implant/abductor/proc/link_pad()
	if(!imp_in)
		return FALSE
	var/obj/machinery/abductor/console/console = get_abductor_console_for(imp_in)
	if(console || imp_in.mind?.has_antag_datum(/datum/antagonist/abductor))
		home = console?.pad
	return !QDELETED(home)
