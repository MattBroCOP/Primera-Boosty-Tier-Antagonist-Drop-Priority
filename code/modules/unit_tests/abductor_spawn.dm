/// A ghost role must not inherit crew augmentations or remove them from saved preferences.
/datum/unit_test/abductor_spawn_preferences
	/// Client fixture whose preferences are also owned by this test.
	var/datum/client_interface/mock_client

/datum/unit_test/abductor_spawn_preferences/Destroy()
	if(mock_client)
		mock_client.prefs?.parent = null
		mock_client.prefs = null
		mock_client.mob = null
		mock_client = null
	return ..()

/datum/unit_test/abductor_spawn_preferences/Run()
	mock_client = allocate(/datum/client_interface)
	var/datum/preferences/preferences = allocate(/datum/preferences, mock_client)
	mock_client.prefs = preferences
	preferences.randomise = list()
	preferences.value_cache[/datum/preference/choiced/species] = /datum/species/human
	preferences.value_cache[/datum/preference/name/real_name] = "Augment Tester"
	var/list/augmentations = list(
		"robotic_tongue" = list(),
		"cybernetic_brain" = list(),
		"left_arm_prosthesis" = list("selected_manufacturer" = "General"),
	)
	preferences.value_cache[/datum/preference/body_modifications] = augmentations
	var/original_preferences = json_encode(augmentations)

	var/mob/living/carbon/human/abductor_body = allocate(/mob/living/carbon/human/consistent)
	abductor_body.mock_client = mock_client
	mock_client.mob = abductor_body
	var/datum/dynamic_ruleset/midround/from_ghosts/abductors/ruleset = allocate(/datum/dynamic_ruleset/midround/from_ghosts/abductors)
	TEST_ASSERT(ruleset.apply_prefs_to_body(abductor_body), "The abductor role did not apply character preferences.")
	TEST_ASSERT_EQUAL(abductor_body.real_name, "Augment Tester", "Filtering augmentations also discarded unrelated preferences.")
	TEST_ASSERT(!istype(abductor_body.get_organ_slot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/robot), "The abductor inherited the crew's robotic tongue.")
	TEST_ASSERT(!istype(abductor_body.get_organ_slot(ORGAN_SLOT_BRAIN), /obj/item/organ/brain/cybernetic), "The abductor inherited the crew's cybernetic brain.")
	TEST_ASSERT(!IS_ROBOTIC_LIMB(abductor_body.get_bodypart(BODY_ZONE_L_ARM)), "The abductor inherited the crew's prosthetic arm.")
	abductor_body.set_species(/datum/species/abductor)
	TEST_ASSERT(istype(abductor_body.get_organ_slot(ORGAN_SLOT_BRAIN), /obj/item/organ/brain/abductor), "The abductor did not receive a grey brain.")
	TEST_ASSERT(HAS_TRAIT(abductor_body, TRAIT_ABDUCTOR_KNOWLEDGE), "The abductor lost access to its own technology.")
	abductor_body.mock_client = null

	var/mob/living/carbon/human/crew_body = allocate(/mob/living/carbon/human/consistent)
	crew_body.mock_client = mock_client
	mock_client.mob = crew_body
	var/datum/dynamic_ruleset/midround/from_ghosts/ordinary_ruleset = allocate(/datum/dynamic_ruleset/midround/from_ghosts)
	ordinary_ruleset.apply_prefs_to_body(crew_body)
	TEST_ASSERT(istype(crew_body.get_organ_slot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/robot), "The default role path stopped applying the robotic tongue preference.")
	TEST_ASSERT(istype(crew_body.get_organ_slot(ORGAN_SLOT_BRAIN), /obj/item/organ/brain/cybernetic), "The default role path stopped applying the cybernetic brain preference.")
	TEST_ASSERT(IS_ROBOTIC_LIMB(crew_body.get_bodypart(BODY_ZONE_L_ARM)), "The default role path stopped applying the prosthetic arm preference.")
	TEST_ASSERT_EQUAL(json_encode(preferences.read_preference(/datum/preference/body_modifications)), original_preferences, "Spawning an abductor modified the saved augmentation choices.")
	crew_body.mock_client = null

/// Finalizing any abductor role must handle a replaced or missing tongue and finish the spawn.
/datum/unit_test/abductor_spawn_tongue/Run()
	var/datum/team/abductor_team/team = allocate(/datum/team/abductor_team)
	team.team_number = -1
	team.team_skincolor = COLOR_EMERALD
	for(var/role_path in list(/datum/antagonist/abductor/agent, /datum/antagonist/abductor/scientist, /datum/antagonist/abductor/scientist/onemanteam))
		var/datum/antagonist/abductor/role = allocate(role_path)
		role.team = team
		var/obj/effect/landmark/abductor/spawn_point = allocate(role.landmark_type)
		spawn_point.team_number = team.team_number
		for(var/tongue_path in list(/obj/item/organ/tongue/abductor, /obj/item/organ/tongue/robot, null))
			var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human/consistent)
			body.set_species(/datum/species/abductor)
			body.mind_initialize()
			var/datum/mind/original_mind = body.mind
			var/obj/item/organ/tongue/original_tongue = body.get_organ_slot(ORGAN_SLOT_TONGUE)
			if(isnull(tongue_path))
				original_tongue.Remove(body, special = TRUE)
				qdel(original_tongue)
			else
				original_tongue = new tongue_path()
				original_tongue.replace_into(body)
			role.owner = body.mind
			body.moveToNullspace()
			role.finalize_abductor()
			var/obj/item/organ/tongue/abductor/tongue = body.get_organ_slot(ORGAN_SLOT_TONGUE)
			TEST_ASSERT(istype(tongue), "[role_path] kept an incompatible tongue: [tongue_path].")
			TEST_ASSERT_EQUAL(tongue.mothership, team.name, "[role_path] did not attune the tongue to its team.")
			TEST_ASSERT_EQUAL(get_turf(body), get_turf(spawn_point), "[role_path] did not reach its spawn point after finalization.")
			TEST_ASSERT_NOTNULL(body.get_item_by_slot(ITEM_SLOT_ICLOTHING), "[role_path] did not receive its uniform.")
			TEST_ASSERT_EQUAL(body.mind, original_mind, "[role_path] changed the player's mind during organ replacement.")
			if(tongue_path == /obj/item/organ/tongue/abductor)
				TEST_ASSERT_EQUAL(tongue, original_tongue, "[role_path] unnecessarily replaced a valid abductor tongue.")

		if(role_path == /datum/antagonist/abductor/agent)
			var/mob/living/carbon/human/headless_body = allocate(/mob/living/carbon/human/consistent)
			var/obj/item/bodypart/head = headless_body.get_bodypart(BODY_ZONE_HEAD)
			head.drop_limb()
			headless_body.mind_initialize()
			role.owner = headless_body.mind
			headless_body.moveToNullspace()
			role.finalize_abductor()
			TEST_ASSERT_NULL(headless_body.get_organ_slot(ORGAN_SLOT_TONGUE), "Finalization implanted a tongue without a head to hold it.")
			TEST_ASSERT_EQUAL(get_turf(headless_body), get_turf(spawn_point), "A headless abductor did not reach the spawn point.")
		role.owner = null
		qdel(spawn_point)

/// Dress a scientist before assigning a team, then retrieve two different marks from the selected ship.
/datum/unit_test/abductor_ship_binding/Run()
	SSmapping.lazy_load_template(LAZY_TEMPLATE_KEY_ABDUCTOR_SHIPS)
	var/list/ships = get_abductor_ships()
	TEST_ASSERT(length(ships) >= 2, "Expected at least two mapped abductor ships.")
	var/obj/machinery/abductor/console/other_ship = ships[1]
	var/obj/machinery/abductor/console/ship = ships[2]
	var/area/ship_area = get_area(ship)
	var/list/identified_ships = list()
	for(var/turf/open/floor_tile in ship_area.get_turfs_by_zlevel(ship.z))
		var/obj/machinery/abductor/console/local_ship = get_local_abductor_console(floor_tile)
		TEST_ASSERT_NOTNULL(local_ship, "Failed to identify ship at [AREACOORD(floor_tile)].")
		identified_ships |= local_ship
		for(var/direction in GLOB.cardinals)
			var/turf/open/neighbor = get_step(floor_tile, direction)
			if(istype(neighbor) && neighbor.loc == ship_area)
				TEST_ASSERT_EQUAL(get_local_abductor_console(neighbor), local_ship, "Adjacent floor tiles belong to different ships.")
	TEST_ASSERT_EQUAL(length(identified_ships), length(ships), "Some mapped ships were not identified.")

	var/mob/living/carbon/human/scientist = allocate(/mob/living/carbon/human/consistent)
	scientist.mind_initialize()
	scientist.forceMove(get_turf(other_ship.pad))
	scientist.equipOutfit(/datum/outfit/abductor/scientist)
	var/bind_command = "Привязать к текущему кораблю"
	var/datum/antagonist/abductor/scientist/role = allocate(/datum/antagonist/abductor/scientist)
	TEST_ASSERT(!(bind_command in role.get_admin_commands()), "An unassigned role offered ship binding.")
	var/obj/item/abductor/gizmo/tool = other_ship.gizmo
	TEST_ASSERT_NOTNULL(tool, "The outfit did not use the ship where it was issued.")
	var/obj/item/implant/abductor/recall = locate() in scientist.implants
	TEST_ASSERT_EQUAL(recall?.home, other_ship.pad, "The implant selected a different ship before role assignment.")

	var/datum/team/abductor_team/team = allocate(/datum/team/abductor_team, null, ship.team_number)
	scientist.mind.add_antag_datum(role, team)
	TEST_ASSERT_EQUAL(get_local_abductor_console(scientist), ship, "The scientist spawned on the wrong ship.")
	TEST_ASSERT_NULL(other_ship.gizmo, "The previous console still owns the science tool.")
	TEST_ASSERT_EQUAL(ship.gizmo, tool, "Re-equipping the scientist lost the original science tool.")
	TEST_ASSERT_EQUAL(ship.camera?.console, ship, "The camera controls another ship.")
	// Ending camera view clears current_user before the next machinery tick.
	TEST_ASSERT_EQUAL(ship.camera.process(), PROCESS_KILL, "The empty observation console kept processing.")
	TEST_ASSERT_EQUAL(recall.home, ship.pad, "The original recall implant still points to the first ship.")
	var/datum/team/abductor_team/automatic = allocate(/datum/team/abductor_team)
	TEST_ASSERT_EQUAL(automatic.team_number, other_ship.team_number, "An event did not use the first free ship.")
	TEST_ASSERT(!role.bind_to_ship(other_ship), "A remote ship accepted the scientist.")
	tool.forceMove(get_turf(scientist))
	scientist.put_in_hands(tool)
	scientist.forceMove(get_turf(other_ship.pad))
	TEST_ASSERT_EQUAL(get_abductor_console_for(scientist), ship, "Visiting another ship changed the assigned base.")
	TEST_ASSERT(bind_command in role.get_admin_commands(), "The admin command was missing on the ship.")
	TEST_ASSERT(role.bind_to_ship(other_ship), "Could not reassign the scientist after a forced teleport.")
	TEST_ASSERT_EQUAL(role.team, automatic, "The scientist did not join the local team.")
	TEST_ASSERT(!(scientist.mind in team.members) && (scientist.mind in automatic.members), "Incorrect team membership after transfer.")
	TEST_ASSERT(!(team.objectives[1] in role.objectives) && (automatic.objectives[1] in role.objectives), "Incorrect objectives after transfer.")
	var/obj/item/organ/tongue/abductor/tongue = scientist.get_organ_slot(ORGAN_SLOT_TONGUE)
	TEST_ASSERT_EQUAL(tongue.mothership, automatic.name, "The scientist still speaks to the old crew.")
	TEST_ASSERT_NULL(ship.gizmo, "The former ship retained the handheld tool.")
	TEST_ASSERT_EQUAL(other_ship.gizmo, tool, "The new ship did not receive the handheld tool.")
	scientist.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT(!(bind_command in role.get_admin_commands()), "The admin command appeared off the ship.")
	TEST_ASSERT(!role.bind_to_ship(other_ship), "A stale command still worked off the ship.")
	recall.activate()
	TEST_ASSERT_EQUAL(get_turf(scientist), get_turf(other_ship.pad), "Recall used the old pad after reassignment.")

	var/mob/living/carbon/human/agent = allocate(/mob/living/carbon/human/consistent)
	agent.mind_initialize()
	var/datum/antagonist/abductor/agent/agent_role = agent.mind.add_antag_datum(/datum/antagonist/abductor/agent, team)
	var/mob/living/carbon/human/captive = allocate(/mob/living/carbon/human/consistent)
	other_ship.camera.GrantActions(scientist)
	var/datum/action/innate/teleport_out/retrieve = locate() in scientist.actions
	TEST_ASSERT_NOTNULL(retrieve, "The observation console did not grant Retrieve.")
	tool.attack_self(scientist)
	ADD_TRAIT(agent, TRAIT_ABDUCTOR_QUICK_SCAN, type)
	ADD_TRAIT(captive, TRAIT_ABDUCTOR_QUICK_SCAN, type)
	agent.forceMove(run_loc_floor_bottom_left)
	tool.ranged_interact_with_atom(agent, scientist, list())
	TEST_ASSERT_NULL(tool.marked_target_weakref, "Marked another ship's agent.")
	// A valid mark can outlive a team assignment.
	tool.marked_target_weakref = WEAKREF(agent)
	var/list/panel = other_ship.ui_data(scientist)
	TEST_ASSERT(!panel["gizmo"], "The console offered a foreign mark.")
	other_ship.TeleporterRetrieve(scientist)
	TEST_ASSERT_EQUAL(get_turf(agent), run_loc_floor_bottom_left, "The ship console retrieved another team's agent.")
	retrieve.Trigger(scientist)
	TEST_ASSERT_EQUAL(get_turf(agent), run_loc_floor_bottom_left, "Retrieved a foreign agent using a stale mark.")
	tool.marked_target_weakref = null
	scientist.forceMove(run_loc_floor_bottom_left)
	agent.forceMove(get_turf(other_ship.pad))
	captive.forceMove(get_turf(other_ship.pad))
	other_ship.pad.doPadToLoc(run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(get_turf(agent), get_turf(other_ship.pad), "Delayed launch moved another ship's agent.")
	TEST_ASSERT_EQUAL(get_turf(captive), run_loc_floor_bottom_left, "Another ship's agent prevented transport of a captive.")
	var/turf/old_destination = other_ship.pad.teleport_target
	other_ship.pad.teleport_target = run_loc_floor_bottom_left
	other_ship.TeleporterSend(scientist)
	other_ship.pad.teleport_target = old_destination
	TEST_ASSERT_EQUAL(get_turf(agent), get_turf(other_ship.pad), "Console sent another ship's agent.")

	TEST_ASSERT(bind_command in agent_role.get_admin_commands(), "The admin command was missing for the agent.")
	TEST_ASSERT(agent_role.bind_to_ship(other_ship), "Could not reassign the agent.")
	TEST_ASSERT_NULL(ship.vest, "The previous ship retained the vest.")
	TEST_ASSERT_NOTNULL(other_ship.vest, "The agent's vest was not linked.")
	TEST_ASSERT_EQUAL(other_ship.vest, agent.get_item_by_slot(ITEM_SLOT_OCLOTHING), "The console controls the wrong vest.")
	for(var/mob/living/target as anything in list(agent, captive))
		target.forceMove(run_loc_floor_bottom_left)
		tool.ranged_interact_with_atom(target, scientist, list())
		ship.TeleporterRetrieve(scientist)
		TEST_ASSERT_EQUAL(get_turf(target), run_loc_floor_bottom_left, "An unrelated ship retrieved the mark.")
		panel = other_ship.ui_data(scientist)
		TEST_ASSERT(panel["gizmo"], "The console hid an eligible mark.")
		other_ship.TeleporterRetrieve(scientist)
		TEST_ASSERT_EQUAL(get_turf(target), get_turf(other_ship.pad), "The console failed to retrieve [target].")
		target.forceMove(run_loc_floor_bottom_left)
		retrieve.Trigger(scientist)
		TEST_ASSERT_EQUAL(get_turf(target), get_turf(other_ship.pad), "The camera failed to retrieve [target] to the assigned pad.")

	var/obj/item/abductor/gizmo/replacement = allocate(/obj/item/abductor/gizmo)
	other_ship.AddGizmo(replacement)
	qdel(tool)
	TEST_ASSERT_EQUAL(other_ship.gizmo, replacement, "Deleting an old tool unlinked its replacement.")
	scientist.mind.remove_antag_datum(/datum/antagonist/abductor)
	agent.mind.remove_antag_datum(/datum/antagonist/abductor)

/// Switching from the alien hemostat to a gland must restore normal clothing checks for agents.
/datum/unit_test/abductor_gland_insertion/Run()
	SSmapping.lazy_load_template(LAZY_TEMPLATE_KEY_ABDUCTOR_SHIPS)
	var/datum/team/abductor_team/team = allocate(/datum/team/abductor_team)
	var/mob/living/carbon/human/agent = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/scientist = allocate(/mob/living/carbon/human/consistent)
	agent.mind_initialize()
	scientist.mind_initialize()
	agent.mind.add_antag_datum(/datum/antagonist/abductor/agent, team)
	scientist.mind.add_antag_datum(/datum/antagonist/abductor/scientist, team)
	agent.forceMove(run_loc_floor_bottom_left)
	scientist.forceMove(run_loc_floor_bottom_left)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	patient.undershirt = /datum/sprite_accessory/clothing/undershirt/sports_bra::name
	patient.update_body()
	TEST_ASSERT_NOTNULL(patient.w_undershirt, "Missing physical undershirt.")
	TEST_ASSERT(patient.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING), "Could not equip uniform.")
	TEST_ASSERT(patient.equip_to_slot_if_possible(allocate(/obj/item/clothing/suit/armor/vest), ITEM_SLOT_OCLOTHING), "Could not equip armor.")
	patient.set_body_position(LYING_DOWN)
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	chest.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_VESSELS_CLAMPED)
	var/obj/item/organ/heart/heart = patient.get_organ_slot(ORGAN_SLOT_HEART)
	heart.Remove(patient, special = TRUE)
	heart.forceMove(get_turf(patient))
	var/obj/item/organ/heart/gland/replacement = allocate(/obj/item/organ/heart/gland/heal)
	scientist.put_in_hands(replacement)
	var/list/options = scientist.get_available_operations(patient, replacement, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(length(options), 1, "Scientist lost experimental surgery through clothing.")
	var/list/selection = options[options[1]]
	var/datum/surgery_operation/operation = selection[1]
	TEST_ASSERT_EQUAL(operation.type, /datum/surgery_operation/limb/organ_manipulation/internal/abductor, "Expected experimental organ manipulation.")
	chest.add_surgical_state(SURGERY_BONE_SAWED|SURGERY_ORGANS_CUT)
	var/obj/item/hemostat/alien/clamp = allocate(/obj/item/hemostat/alien)
	TEST_ASSERT(length(agent.get_available_operations(patient, clamp, BODY_ZONE_CHEST)), "Clothing blocked the alien hemostat.")
	for(var/gland_path in subtypesof(/obj/item/organ/heart/gland))
		var/obj/item/organ/heart/gland/sample = allocate(gland_path)
		TEST_ASSERT(!length(agent.get_available_operations(patient, sample, BODY_ZONE_CHEST)), "Agent bypassed clothing with [gland_path].")
		TEST_ASSERT(length(scientist.get_available_operations(patient, sample, BODY_ZONE_CHEST)), "Clothing blocked the scientist using [gland_path].")
	var/list/operation_args = selection[3]
	operation_args[OPERATION_TARGET_ZONE] = BODY_ZONE_CHEST
	UNLINT(operation.success(chest, scientist, replacement, operation_args))
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_HEART), replacement, "Scientist did not install the gland.")
	agent.mind.remove_antag_datum(/datum/antagonist/abductor)
	scientist.mind.remove_antag_datum(/datum/antagonist/abductor)
