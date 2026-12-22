/datum/antagonist/abductor
	name = "\improper Abductor"
	roundend_category = "Абдукторы"
	antagpanel_category = ANTAG_GROUP_ABDUCTORS
	pref_flag = ROLE_ABDUCTOR
	antag_hud_name = "abductor"
	show_in_antagpanel = FALSE //should only show subtypes
	show_to_ghosts = TRUE
	suicide_cry = "FOR THE MOTHERSHIP!!" // They can't even talk but y'know
	stinger_sound = 'sound/music/antag/ayylien.ogg'
	var/datum/team/abductor_team/team
	var/sub_role
	var/outfit
	var/landmark_type
	var/greet_text
	/// Type path for the associated job datum.
	var/role_job = /datum/job/abductor_agent

/datum/antagonist/abductor/get_preview_icon()
	var/mob/living/carbon/human/dummy/consistent/scientist = new
	var/mob/living/carbon/human/dummy/consistent/agent = new

	scientist.set_species(/datum/species/abductor)
	agent.set_species(/datum/species/abductor)

	var/datum/universal_icon/scientist_icon = render_preview_outfit(/datum/outfit/abductor/scientist, scientist)
	scientist_icon.shift(WEST, 8)

	var/datum/universal_icon/agent_icon = render_preview_outfit(/datum/outfit/abductor/agent, agent)
	agent_icon.shift(EAST, 8)

	var/datum/universal_icon/final_icon = scientist_icon
	final_icon.blend_icon(agent_icon, ICON_OVERLAY)

	qdel(scientist)
	qdel(agent)

	return finish_preview_icon(final_icon)

/datum/antagonist/abductor/agent
	name = "\improper Abductor Agent"
	sub_role = "Agent"
	outfit = /datum/outfit/abductor/agent
	landmark_type = /obj/effect/landmark/abductor/agent
	greet_text = "Use your stealth technology and equipment to incapacitate humans for your scientist to retrieve."
	show_in_antagpanel = TRUE

/datum/antagonist/abductor/scientist
	name = "\improper Abductor Scientist"
	sub_role = "Scientist"
	outfit = /datum/outfit/abductor/scientist
	landmark_type = /obj/effect/landmark/abductor/scientist
	greet_text = "Use your experimental console and surgical equipment to monitor your agent and experiment upon abducted humans."
	show_in_antagpanel = TRUE
	role_job = /datum/job/abductor_scientist

/datum/antagonist/abductor/scientist/onemanteam
	name = "\improper Abductor Solo"
	outfit = /datum/outfit/abductor/scientist/onemanteam
	role_job = /datum/job/abductor_solo

/datum/antagonist/abductor/create_team(datum/team/abductor_team/new_team)
	if(!new_team)
		return
	if(!istype(new_team))
		stack_trace("Wrong team type passed to [type] initialization.")
	team = new_team

/datum/antagonist/abductor/get_team()
	return team

/datum/antagonist/abductor/on_gain()
	owner.set_assigned_role(SSjob.get_job_type(role_job))
	objectives += team.objectives
	finalize_abductor()
	// We don't want abductors to be converted by other antagonists
	owner.add_traits(list(TRAIT_ABDUCTOR_TRAINING, TRAIT_ABDUCTOR_HUD, TRAIT_UNCONVERTABLE), ABDUCTOR_ANTAGONIST)
	return ..()

/datum/antagonist/abductor/on_removal()
	owner.remove_traits(list(TRAIT_ABDUCTOR_TRAINING, TRAIT_ABDUCTOR_HUD, TRAIT_UNCONVERTABLE), ABDUCTOR_ANTAGONIST)
	return ..()

/datum/antagonist/abductor/greet()
	. = ..()
	to_chat(owner.current, span_notice("With the help of your teammate, kidnap and experiment on station crew members!"))
	to_chat(owner.current, span_notice("[greet_text]"))
	owner.announce_objectives()

/// Set up abductor anatomy, team communication, equipment, and the ship spawn point.
/datum/antagonist/abductor/proc/finalize_abductor()
	// Outfit hooks need the ship machinery before they link the vest, science tool and recall implant.
	SSmapping.lazy_load_template(LAZY_TEMPLATE_KEY_ABDUCTOR_SHIPS)
	if(QDELETED(src) || !ishuman(owner?.current))
		return
	var/mob/living/carbon/human/new_abductor = owner.current
	new_abductor.set_species(/datum/species/abductor)
	if(new_abductor.get_bodypart(BODY_ZONE_HEAD))
		var/obj/item/organ/tongue/abductor/abductor_tongue = new_abductor.get_organ_slot(ORGAN_SLOT_TONGUE)
		if(!istype(abductor_tongue))
			abductor_tongue = new()
			abductor_tongue.replace_into(new_abductor)
		abductor_tongue.mothership = "[team.name]"

	new_abductor.real_name = "[team.name] [sub_role]"
	new_abductor.equipOutfit(outfit)

	// If we have a team skincolor, apply it here. Applied by admins or 2% chance of natural occurance
	if(!isnull(team.team_skincolor))
		for(var/obj/item/bodypart/part as anything in new_abductor.get_bodyparts())
			part.add_color_override(team.team_skincolor, LIMB_COLOR_AYYLMAO)

		new_abductor.update_body_parts(update_limb_data = TRUE)

	//Teleport to ship
	for(var/obj/effect/landmark/abductor/LM in GLOB.landmarks_list)
		if(istype(LM, landmark_type) && LM.team_number == team.team_number)
			new_abductor.forceMove(LM.loc)
			break

/datum/antagonist/abductor/scientist/on_gain()
	owner.add_traits(list(TRAIT_ABDUCTOR_SCIENTIST_TRAINING), ABDUCTOR_ANTAGONIST)
	return ..()

/datum/antagonist/abductor/scientist/on_removal()
	owner.remove_traits(list(TRAIT_ABDUCTOR_SCIENTIST_TRAINING), ABDUCTOR_ANTAGONIST)
	return ..()

/datum/antagonist/abductor/scientist/apply_innate_effects(mob/living/mob_override)
	var/mob/living/glorp = mob_override || owner.current
	RegisterSignal(glorp, COMSIG_LIVING_OPERATING_ON, PROC_REF(add_surgery))

/datum/antagonist/abductor/scientist/remove_innate_effects(mob/living/mob_override)
	var/mob/living/glorp = mob_override || owner.current
	UnregisterSignal(glorp, COMSIG_LIVING_OPERATING_ON)

/datum/antagonist/abductor/scientist/proc/add_surgery(datum/source, atom/movable/operating_on, list/possible_operations)
	SIGNAL_HANDLER

	var/static/list/ayy_operations
	if(!length(ayy_operations))
		ayy_operations = list()
		ayy_operations += /datum/surgery_operation/basic/tend_wounds/combo/upgraded/master
		ayy_operations += /datum/surgery_operation/basic/viral_bonding
		ayy_operations += /datum/surgery_operation/limb/add_plastic // unlocks advanced plastic surgery
		ayy_operations += /datum/surgery_operation/limb/bionecrosis
		ayy_operations += /datum/surgery_operation/limb/clamp_bleeders/abductor
		ayy_operations += /datum/surgery_operation/limb/close_skin/abductor
		ayy_operations += /datum/surgery_operation/limb/incise_organs/abductor
		ayy_operations += /datum/surgery_operation/limb/incise_skin/abductor
		ayy_operations += /datum/surgery_operation/limb/organ_manipulation/external/abductor
		ayy_operations += /datum/surgery_operation/limb/organ_manipulation/internal/abductor
		ayy_operations += /datum/surgery_operation/limb/retract_skin/abductor
		ayy_operations += /datum/surgery_operation/limb/unclamp_bleeders/abductor
		ayy_operations += /datum/surgery_operation/organ/fix_wings // i guess
		ayy_operations += typesof(/datum/surgery_operation/limb/bioware)
		ayy_operations += typesof(/datum/surgery_operation/organ/brainwash)
		ayy_operations += typesof(/datum/surgery_operation/organ/lobotomy)
		ayy_operations += typesof(/datum/surgery_operation/organ/pacify)

	possible_operations |= ayy_operations

/datum/antagonist/abductor/admin_add(datum/mind/new_owner, mob/admin)
	SSmapping.lazy_load_template(LAZY_TEMPLATE_KEY_ABDUCTOR_SHIPS)
	var/mob/living/carbon/human/recipient = new_owner?.current
	if(!istype(recipient) || !check_rights_for(admin?.client, R_ADMIN))
		return
	var/obj/machinery/abductor/console/local_ship = get_local_abductor_console(recipient)
	var/list/ships = list()
	var/list/teams = list()
	var/default_choice
	for(var/obj/machinery/abductor/console/ship as anything in get_abductor_ships())
		var/datum/team/abductor_team/crew = get_abductor_team(ship.team_number)
		var/label = "Корабль №[ship.team_number] — [crew ? crew.name : "новая команда"]"
		if(ship == local_ship)
			label += " (здесь персонаж)"
			default_choice = label
		ships[label] = ship
		teams[label] = crew

	if(!length(ships))
		to_chat(admin, span_warning("Не найдено кораблей абдукторов с рабочей площадкой."))
		return
	var/choice = tgui_input_list(admin, "Выберите корабль и команду для [recipient]", "Абдукторы", ships, default_choice)
	if(!choice)
		return
	var/obj/machinery/abductor/console/selected_ship = ships[choice]
	var/datum/team/abductor_team/selected_team = teams[choice]
	var/skin_color
	if(!selected_team && tgui_alert(admin, "Use a Custom Skin Color?", "Alien Spraypainter", list("Yes", "No")) == "Yes")
		var/color_choice = tgui_input_list(admin, "Select Which Color?", "Alien Spraypainter", GLOB.color_list_ethereal + "Custom Color")
		if(color_choice == "Custom Color")
			skin_color = tgui_color_picker(admin, "Pick new color", "Alien Spraypainter", COLOR_WHITE)
		else if(color_choice)
			skin_color = GLOB.color_list_ethereal[color_choice]

	// Another admin or a midround event may have claimed this ship while the prompts were open.
	if(!check_rights_for(admin?.client, R_ADMIN) || QDELETED(recipient) || new_owner?.current != recipient)
		return
	if(!(selected_ship in get_abductor_ships()) || get_abductor_team(selected_ship.team_number) != selected_team)
		to_chat(admin, span_warning("Состав команд изменился. Выберите корабль заново."))
		return
	if(new_owner.has_antag_datum(/datum/antagonist/abductor))
		to_chat(admin, span_warning("У персонажа уже есть роль абдуктора. Используйте привязку к текущему кораблю."))
		return
	var/creating_team = !selected_team
	if(creating_team)
		selected_team = new(null, selected_ship.team_number)
		if(skin_color)
			selected_team.team_skincolor = skin_color
	if(!new_owner.add_antag_datum(src, selected_team))
		if(creating_team)
			qdel(selected_team)
		return
	log_admin("[key_name(admin)] made [key_name(new_owner)] [name] on [choice]!")
	message_admins("[key_name_admin(admin)] made [key_name_admin(new_owner)] [name] on [choice]!")

/datum/antagonist/abductor/antag_panel_data()
	. = ..()
	. += "База — корабль №[team.team_number] ([team.name])"

/datum/antagonist/abductor/get_admin_commands()
	. = ..()
	.["Equip"] = CALLBACK(src, PROC_REF(admin_equip))
	if(get_bindable_ship())
		.["Привязать к текущему кораблю"] = CALLBACK(src, PROC_REF(admin_bind_ship))

/// The admin panel may still be open after the player moved or lost their role.
/datum/antagonist/abductor/proc/get_bindable_ship()
	if(!ishuman(owner?.current) || !(src in owner.antag_datums))
		return
	return get_local_abductor_console(owner.current)

/// A teleport by itself can be temporary. Only change the player's team on explicit admin request.
/datum/antagonist/abductor/proc/admin_bind_ship(mob/admin)
	var/mob/living/carbon/human/recipient = owner?.current
	if(!istype(recipient) || !check_rights_for(admin?.client, R_ADMIN))
		return
	var/obj/machinery/abductor/console/ship = get_bindable_ship()
	if(!ship)
		to_chat(admin, span_warning("Не удалось однозначно определить корабль абдуктора."))
		return
	var/datum/team/abductor_team/previous = team
	var/datum/team/abductor_team/destination = get_abductor_team(ship.team_number)
	var/prompt = "Привязать [recipient] к кораблю №[ship.team_number] ([destination ? destination.name : "новая команда"])? Это обновит привязку снаряжения на корабле."
	if(tgui_alert(admin, prompt, "Абдукторы", list("Привязать", "Отмена")) != "Привязать")
		return
	if(QDELETED(src) || !check_rights_for(admin?.client, R_ADMIN) || QDELETED(recipient) || owner?.current != recipient)
		return
	if(team != previous || QDELETED(ship) || get_abductor_team(ship.team_number) != destination || !bind_to_ship(ship))
		to_chat(admin, span_warning("Корабль или команда изменились. Проверьте положение персонажа и повторите привязку."))
		return
	log_admin("[key_name(admin)] bound [key_name(owner)] to abductor ship [team.team_number] ([team.name]).")
	message_admins("[key_name_admin(admin)] bound [key_name_admin(owner)] to abductor ship [team.team_number] ([team.name]).")

/// Transfer the existing role without respawning the player, duplicating gear or resetting implant cooldowns.
/datum/antagonist/abductor/proc/bind_to_ship(obj/machinery/abductor/console/ship)
	if(!ship || get_bindable_ship() != ship)
		return FALSE
	var/mob/living/carbon/human/recipient = owner.current
	if(team.team_number != ship.team_number)
		var/datum/team/abductor_team/destination = get_abductor_team(ship.team_number)
		if(!destination)
			destination = new(null, ship.team_number)
		if(recipient.real_name == "[team.name] [sub_role]")
			recipient.real_name = "[destination.name] [sub_role]"
			recipient.update_appearance(UPDATE_NAME)
		objectives -= team.objectives
		team.remove_member(owner)
		team = destination
		team.add_member(owner)
		objectives |= team.objectives

	var/obj/item/organ/tongue/abductor/tongue = recipient.get_organ_slot(ORGAN_SLOT_TONGUE)
	if(istype(tongue))
		tongue.mothership = team.name
	ship.link_equipment(recipient, outfit)
	var/obj/item/implant/abductor/recall = locate() in recipient.implants
	recall?.link_pad()
	return TRUE

/datum/antagonist/abductor/proc/admin_equip(mob/admin)
	if(!ishuman(owner.current))
		to_chat(admin, span_warning("This only works on humans!"))
		return
	var/mob/living/carbon/human/new_abductor = owner.current
	var/gear = tgui_alert(admin,"Agent or Scientist Gear", "Gear", list("Agent", "Scientist"))
	if(gear)
		if(gear == "Agent")
			new_abductor.equipOutfit(/datum/outfit/abductor/agent)
		else
			new_abductor.equipOutfit(/datum/outfit/abductor/scientist)

/datum/team/abductor_team
	member_name = "\improper Abductor"
	var/team_number
	///List of all brainwashed victims' minds
	var/list/datum/mind/abductees = list()
	/// If we will recolor these aliens, this value gets changed. Has a really small chance to occur naturally, but admins can change this to anything they want.
	var/team_skincolor = null

/// Only mapped ships have numbered consoles and linked pads. Decorative consoles have neither.
/proc/get_abductor_ships()
	var/list/ships = list()
	for(var/obj/machinery/abductor/console/ship as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/abductor/console))
		if(ship.team_number && ship.pad?.team_number == ship.team_number)
			ships += ship
	return ships

/proc/get_abductor_team(ship_number)
	for(var/datum/team/abductor_team/crew in GLOB.antagonist_teams)
		if(crew.team_number == ship_number)
			return crew

/// A ship claimed out of order by an admin must not be assigned again by a midround event.
/proc/get_free_abductor_ship()
	for(var/obj/machinery/abductor/console/ship as anything in get_abductor_ships())
		if(!get_abductor_team(ship.team_number))
			return ship

/datum/team/abductor_team/New(starting_members, ship_number)
	..()
	team_number = ship_number
	if(!team_number)
		var/obj/machinery/abductor/console/ship = get_free_abductor_ship()
		team_number = ship?.team_number
	var/list/available_names = list()
	for(var/letter in GLOB.greek_letters)
		available_names += "Mothership [letter]"
	for(var/datum/team/abductor_team/crew in GLOB.antagonist_teams)
		available_names -= crew.name
	name = length(available_names) ? pick(available_names) : "Mothership [team_number]"
	add_objective(new /datum/objective/experiment)
	// Some aliens can be green as a treat
	if(prob(check_holidays(APRIL_FOOLS) ? 50 : 2) && isnull(team_skincolor))
		team_skincolor = COLOR_EMERALD

/datum/team/abductor_team/roundend_report()
	var/list/result = list()

	var/won = TRUE
	for(var/datum/objective/O in objectives)
		if(!O.check_completion())
			won = FALSE
	if(won)
		result += "<span class='greentext big'>[name] team fulfilled its mission!</span>"
	else
		result += "<span class='redtext big'>[name] team failed its mission.</span>"

	result += span_header("The abductors of [name] were:")
	for(var/datum/mind/abductor_mind in members)
		result += printplayer(abductor_mind)
	result += printobjectives(objectives)

	return "<div class='panel redborder'>[result.Join("<br>")]</div>"

// LANDMARKS
/obj/effect/landmark/abductor
	var/team_number = 1

/obj/effect/landmark/abductor/agent
	icon_state = "abductor_agent"
/obj/effect/landmark/abductor/scientist
	icon_state = "abductor"

// OBJECTIVES
/datum/objective/experiment
	target_amount = 6

/datum/objective/experiment/New()
	explanation_text = "Experiment on [target_amount] humans."

/datum/objective/experiment/check_completion()
	for(var/obj/machinery/abductor/experiment/E as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/abductor/experiment))
		if(!istype(team, /datum/team/abductor_team))
			return FALSE
		var/datum/team/abductor_team/T = team
		if(E.team_number == T.team_number)
			return E.points >= target_amount
	return FALSE
