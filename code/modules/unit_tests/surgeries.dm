/datum/unit_test/amputation/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/circular_saw/saw = allocate(/obj/item/circular_saw)

	TEST_ASSERT_EQUAL(patient.get_missing_limbs().len, 0, "Patient is somehow missing limbs before surgery")

	var/datum/surgery_operation/limb/amputate/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]

	UNLINT(surgery.success(patient.get_bodypart(BODY_ZONE_R_ARM), user, saw, list()))

	TEST_ASSERT_EQUAL(patient.get_missing_limbs().len, 1, "Patient did not lose any limbs")
	TEST_ASSERT_EQUAL(patient.get_missing_limbs()[1], BODY_ZONE_R_ARM, "Patient is missing a limb that isn't the one we operated on")

/datum/unit_test/brain_surgery/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	patient.gain_trauma_type(BRAIN_TRAUMA_MILD, TRAUMA_RESILIENCE_SURGERY)
	patient.set_organ_loss(ORGAN_SLOT_BRAIN, 20)

	TEST_ASSERT(patient.has_trauma_type(), "Patient does not have any traumas, despite being given one")

	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)

	var/datum/surgery_operation/organ/repair/brain/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(surgery.success(patient.get_organ_slot(ORGAN_SLOT_BRAIN), user, hemostat, list()))

	TEST_ASSERT(!patient.has_trauma_type(), "Patient kept their brain trauma after brain surgery")
	TEST_ASSERT(patient.get_organ_loss(ORGAN_SLOT_BRAIN) < 20, "Patient did not heal their brain damage after brain surgery")

/datum/unit_test/head_transplant/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)

	var/mob/living/carbon/human/alice = allocate(/mob/living/carbon/human/consistent)
	alice.fully_replace_character_name(null, "Alice")
	alice.set_haircolor(COLOR_LIGHT_PINK, update = FALSE)
	alice.set_hairstyle("Very Long Hair", update = FALSE)
	alice.set_facial_haircolor(COLOR_LIGHT_PINK, update = FALSE)
	alice.set_facial_hairstyle("Shaved", update = TRUE)

	var/mob/living/carbon/human/bob = allocate(/mob/living/carbon/human/consistent)
	bob.fully_replace_character_name(null, "Bob")
	bob.set_haircolor(COLOR_LIGHT_BROWN, update = FALSE)
	bob.set_hairstyle("Short Hair", update = FALSE)
	bob.set_facial_haircolor(COLOR_LIGHT_BROWN, update = FALSE)
	bob.set_facial_hairstyle("Beard (Full)", update = TRUE)

	var/obj/item/bodypart/head/alices_head = alice.get_bodypart(BODY_ZONE_HEAD)
	alices_head.drop_limb()

	var/obj/item/bodypart/head/bobs_head = bob.get_bodypart(BODY_ZONE_HEAD)
	bobs_head.drop_limb()

	TEST_ASSERT_EQUAL(alice.get_bodypart(BODY_ZONE_HEAD), null, "Alice still has a head after dismemberment")
	TEST_ASSERT_EQUAL(alice.get_visible_name(), "Неизвестный", "Alice's head was dismembered, but they are not Неизвестный") // BANDASTATION EDIT - Unknown are no more, we are Неизвестный

	TEST_ASSERT_EQUAL(bobs_head.real_name, "Bob", "Bob's head does not remember that it is from Bob")

	// Put Bob's head onto Alice's body
	var/datum/surgery_operation/limb/prosthetic_replacement/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	user.put_in_active_hand(bobs_head)
	UNLINT(surgery.success(alice.get_bodypart(BODY_ZONE_HEAD, TRUE), user, bobs_head, list()))

	TEST_ASSERT(!isnull(alice.get_bodypart(BODY_ZONE_HEAD)), "Alice has no head after prosthetic replacement")
	TEST_ASSERT_EQUAL(alice.get_visible_name(), "Bob", "Bob's head was transplanted onto Alice's body, but their name is not Bob")
	TEST_ASSERT_EQUAL(alice.hairstyle, "Short Hair", "Bob's head was transplanted onto Alice's body, but their hairstyle is not Short Hair")
	TEST_ASSERT_EQUAL(alice.hair_color, COLOR_LIGHT_BROWN, "Bob's head was transplanted onto Alice's body, but their hair color is not COLOR_LIGHT_BROWN")
	TEST_ASSERT_EQUAL(alice.facial_hairstyle, "Beard (Full)", "Bob's head was transplanted onto Alice's body, but their facial hairstyle is not Beard (Full)")
	TEST_ASSERT_EQUAL(alice.facial_hair_color, COLOR_LIGHT_BROWN, "Bob's head was transplanted onto Alice's body, but their facial hair color is not COLOR_LIGHT_BROWN")

/datum/unit_test/multiple_surgeries/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent/slow)
	ADD_TRAIT(user, TRAIT_HIPPOCRATIC_OATH, TRAIT_SOURCE_UNIT_TESTS)

	var/mob/living/carbon/human/patient_zero = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/patient_one = allocate(/mob/living/carbon/human/consistent)

	patient_zero.set_body_position(LYING_DOWN)
	patient_one.set_body_position(LYING_DOWN)

	ADD_TRAIT(patient_zero, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(patient_one, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	var/obj/item/bodypart/chest/patient_zero_chest = patient_zero.get_bodypart(BODY_ZONE_CHEST)
	var/obj/item/bodypart/chest/patient_one_chest = patient_one.get_bodypart(BODY_ZONE_CHEST)

	ADD_TRAIT(patient_zero_chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(patient_one_chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	user.put_in_active_hand(scalpel)

	ASYNC
		user.perform_surgery(patient_zero, scalpel)

	TEST_ASSERT(DOING_INTERACTION(user, patient_zero), "User is not performing surgery on patient zero as expected")

	ASYNC
		user.perform_surgery(patient_one, scalpel)

	TEST_ASSERT(DOING_INTERACTION(user, patient_one), "User is not able to perform surgery on two patients at once despite having the Hippocratic Oath trait")

// Ensures that the tend wounds surgery can be started
/datum/unit_test/start_tend_wounds

/datum/unit_test/start_tend_wounds/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)

	patient.set_body_position(LYING_DOWN)

	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	var/obj/item/bodypart/chest/patient_chest = patient.get_bodypart(BODY_ZONE_CHEST)
	ADD_TRAIT(patient_chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	var/datum/surgery_operation/basic/tend_wounds/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	TEST_ASSERT(!surgery.check_availability(patient, patient, user, hemostat, BODY_ZONE_CHEST), "Tend wounds surgery was available on an undamaged, unoperated patient")

	patient.take_overall_damage(10, 10)
	TEST_ASSERT(!surgery.check_availability(patient, patient, user, hemostat, BODY_ZONE_CHEST), "Tend wounds surgery was available on a damaged but unoperated patient")

	patient_chest.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_VESSELS_CLAMPED)
	TEST_ASSERT(surgery.check_availability(patient, patient, user, hemostat, BODY_ZONE_CHEST), "Tend wounds surgery was not available on a damaged, operated patient")

/datum/unit_test/tend_wounds/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	patient.take_overall_damage(100, 100)

	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)

	// Test that tending wounds actually lowers damage
	var/datum/surgery_operation/basic/tend_wounds/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(surgery.success(patient, user, hemostat, list("[OPERATION_BRUTE_HEAL]" = 10, "[OPERATION_BRUTE_MULTIPLIER]" = 0.1)))
	TEST_ASSERT(patient.get_brute_loss() < 100, "Tending brute wounds didn't lower brute damage ([patient.get_brute_loss()])")

	// Damage only the chest so treating a random damaged body part always heals the same injury.
	var/mob/living/carbon/human/naked_patient = allocate(/mob/living/carbon/human/consistent)
	naked_patient.get_bodypart(BODY_ZONE_CHEST).receive_damage(30, wound_bonus = CANT_WOUND)

	var/mob/living/carbon/human/clothed_patient = allocate(/mob/living/carbon/human/consistent)
	clothed_patient.equipOutfit(/datum/outfit/job/doctor, TRUE)
	clothed_patient.get_bodypart(BODY_ZONE_CHEST).receive_damage(30, wound_bonus = CANT_WOUND)

	UNLINT(surgery.success(naked_patient, user, hemostat, list("[OPERATION_BRUTE_HEAL]" = 10, "[OPERATION_BRUTE_MULTIPLIER]" = 0.1)))
	UNLINT(surgery.success(clothed_patient, user, hemostat, list("[OPERATION_BRUTE_HEAL]" = 10, "[OPERATION_BRUTE_MULTIPLIER]" = 0.1)))

	TEST_ASSERT(naked_patient.get_brute_loss() < clothed_patient.get_brute_loss(), "Naked patient did not heal more from wounds tending than a clothed patient")

	// A clothed patient gets the same treatment with an alien hemostat as an uncovered one.
	var/obj/item/hemostat/alien/alien_hemostat = allocate(/obj/item/hemostat/alien)
	var/mob/living/carbon/human/alien_tool_patient = allocate(/mob/living/carbon/human/consistent)
	alien_tool_patient.equipOutfit(/datum/outfit/job/doctor, TRUE)
	alien_tool_patient.get_bodypart(BODY_ZONE_CHEST).receive_damage(30, wound_bonus = CANT_WOUND)
	UNLINT(surgery.success(alien_tool_patient, user, alien_hemostat, list("[OPERATION_BRUTE_HEAL]" = 10, "[OPERATION_BRUTE_MULTIPLIER]" = 0.1)))
	TEST_ASSERT_EQUAL(alien_tool_patient.get_brute_loss(), naked_patient.get_brute_loss(), "An alien hemostat received the clothing penalty.")

/// Tests items-as-prosthetic-limbs can apply
/datum/unit_test/prosthetic_item

/datum/unit_test/prosthetic_item/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/claymore/sword = allocate(/obj/item/claymore)

	patient.make_item_prosthetic(sword)

	TEST_ASSERT(HAS_TRAIT_FROM(sword, TRAIT_NODROP, HAND_REPLACEMENT_TRAIT), "Prosthetic item attachment failed! Item does not have the nodrop trait")

/// Specifically checks the chainsaw nullrod
/datum/unit_test/prosthetic_item/nullrod

/datum/unit_test/prosthetic_item/nullrod/Run()
	var/mob/living/carbon/human/picker = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/nullrod/chainsaw/nullrod = allocate(/obj/item/nullrod/chainsaw)

	nullrod.on_selected(null, null, picker)

	TEST_ASSERT(HAS_TRAIT_FROM(nullrod, TRAIT_NODROP, HAND_REPLACEMENT_TRAIT), "Chainsaw nullrod item attachment failed! Item does not have the nodrop trait")

/// Checks all operations have a name and description
/datum/unit_test/verify_surgery_setup

/datum/unit_test/verify_surgery_setup/Run()
	for(var/datum/surgery_operation/operation as anything in GLOB.operations.get_instances_from(subtypesof(/datum/surgery_operation), filter_replaced = FALSE))
		if (isnull(operation.name))
			TEST_FAIL("Surgery operation [operation.type] has no name set")
		if (isnull(operation.desc))
			TEST_FAIL("Surgery operation [operation.type] has no description set")

/// Checks replaced surgeries are filtered out correctly
/datum/unit_test/verify_surgery_replacements

/datum/unit_test/verify_surgery_replacements/Run()
	for(var/datum/surgery_operation/operation as anything in GLOB.operations.get_instances_from(subtypesof(/datum/surgery_operation), filter_replaced = TRUE))
		if(!operation.replaced_by || operation.replaced_by.type == operation.type)
			continue
		TEST_FAIL("Surgery operation [operation.type] is marked as replaced by [operation.replaced_by.type], \
			but the operation was not correctly filtered by get_instances.")

/// Tests that make incision shows up when expected
/datum/unit_test/incision_check

/datum/unit_test/incision_check/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	var/list/operations

	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)

	surgeon.put_in_active_hand(scalpel)
	operations = surgeon.get_available_operations(patient, scalpel, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(length(operations), 0, "Surgery operations were available on a standing patient")

	patient.set_body_position(LYING_DOWN)
	operations = surgeon.get_available_operations(patient, scalpel, BODY_ZONE_CHEST)
	if(length(operations) > 1)
		TEST_FAIL("More operations than expected were available on the patient")
		return

	if(length(operations) == 1)
		var/list/found_operation_data = operations[operations[1]]
		var/datum/surgery_operation/operation = found_operation_data[1]
		var/atom/movable/operating_on = found_operation_data[2]
		TEST_ASSERT_EQUAL(operation.type, /datum/surgery_operation/limb/incise_skin, "The available surgery operation was not \"make incision\"")
		TEST_ASSERT_EQUAL(operating_on, patient.get_bodypart(BODY_ZONE_CHEST), "The available surgery operation was not on the chest bodypart")
		return

	TEST_ASSERT_EQUAL(patient.body_position, LYING_DOWN, "Patient is not lying down as expected")

	var/datum/surgery_operation/incise_operation = GLOB.operations.operations_by_typepath[/datum/surgery_operation/limb/incise_skin]
	var/atom/movable/operate_on = incise_operation.get_operation_target(patient, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(operate_on, patient.get_bodypart(BODY_ZONE_CHEST), "Incise skin operation did not return the chest bodypart as a valid operation target")

	if(incise_operation.check_availability(patient, operate_on, surgeon, scalpel, BODY_ZONE_CHEST))
		TEST_FAIL("Make incision operation was not found among available operations despite being available")
	else
		TEST_FAIL("Make incision operation was not available when it should have been")

/// An ordinary surgeon can use alien tools through clothing without exposing the zone to other tools.
/datum/unit_test/alien_surgical_tools/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/scalpel/alien/scalpel = allocate(/obj/item/scalpel/alien)
	var/obj/item/scalpel/ordinary = allocate(/obj/item/scalpel)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	patient.underwear = /datum/sprite_accessory/clothing/underwear/male_briefs::name
	patient.socks = /datum/sprite_accessory/clothing/socks/black_knee::name
	patient.update_body()
	TEST_ASSERT_NOTNULL(patient.w_underwear, "Missing physical underwear.")
	TEST_ASSERT_NOTNULL(patient.w_socks, "Missing physical socks.")
	ADD_TRAIT(patient, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(chest, TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	ADD_TRAIT(patient.get_bodypart(BODY_ZONE_L_LEG), TRAIT_READY_TO_OPERATE, TRAIT_SOURCE_UNIT_TESTS)
	patient.set_body_position(LYING_DOWN)
	for(var/zone in list(BODY_ZONE_PRECISE_GROIN, BODY_ZONE_L_LEG, BODY_ZONE_CHEST))
		if(zone == BODY_ZONE_CHEST)
			patient.undershirt = /datum/sprite_accessory/clothing/undershirt/sports_bra::name
			patient.update_body()
			TEST_ASSERT_NOTNULL(patient.w_undershirt, "Missing physical undershirt.")
		TEST_ASSERT(!patient.is_location_accessible(zone), "Underclothing did not cover [zone].")
		TEST_ASSERT(length(surgeon.get_available_operations(patient, scalpel, zone)), "Alien scalpel blocked by underclothing on [zone].")
		TEST_ASSERT(!length(surgeon.get_available_operations(patient, ordinary, zone)), "Ordinary scalpel bypassed underclothing on [zone].")

	TEST_ASSERT(patient.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING), "Could not equip uniform.")
	TEST_ASSERT(patient.equip_to_slot_if_possible(allocate(/obj/item/clothing/suit/armor/vest), ITEM_SLOT_OCLOTHING), "Could not equip armor.")
	var/datum/surgery_operation/incision = GLOB.operations.operations_by_typepath[/datum/surgery_operation/limb/incise_skin]
	patient.set_body_position(STANDING_UP)
	TEST_ASSERT(!incision.check_availability(patient, chest, surgeon, scalpel, BODY_ZONE_CHEST), "Alien scalpel bypassed positioning.")
	patient.set_body_position(LYING_DOWN)
	TEST_ASSERT(incision.check_availability(patient, chest, surgeon, scalpel, BODY_ZONE_CHEST), "Armor blocked the alien scalpel.")
	chest.add_surgical_state(SURGERY_SKIN_CUT)
	TEST_ASSERT(!incision.check_availability(patient, chest, surgeon, scalpel, BODY_ZONE_CHEST), "Alien scalpel bypassed surgical state.")
	var/list/steps = list(
		/datum/surgery_operation/limb/retract_skin = /obj/item/retractor/alien,
		/datum/surgery_operation/limb/clamp_bleeders = /obj/item/hemostat/alien,
		/datum/surgery_operation/limb/saw_bones = /obj/item/circular_saw/alien,
		/datum/surgery_operation/limb/drill_bones = /obj/item/surgicaldrill/alien,
		/datum/surgery_operation/limb/close_skin = /obj/item/cautery/alien,
	)
	for(var/step in steps)
		var/datum/surgery_operation/operation = GLOB.operations.operations_by_typepath[step]
		var/obj/item/tool_path = steps[step]
		var/obj/item/alien_tool = allocate(tool_path)
		var/obj/item/ordinary_tool = allocate(tool_path::parent_type)
		TEST_ASSERT(operation.check_availability(patient, chest, surgeon, alien_tool, BODY_ZONE_CHEST), "[tool_path] blocked by clothing.")
		TEST_ASSERT(!operation.check_availability(patient, chest, surgeon, ordinary_tool, BODY_ZONE_CHEST), "[ordinary_tool.type] bypassed clothing.")
		if(step == /datum/surgery_operation/limb/retract_skin)
			chest.remove_surgical_state(SURGERY_SKIN_CUT)
			chest.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_VESSELS_UNCLAMPED)

/// Checks is_location_accessible works as intended
/datum/unit_test/location_accessibility

/datum/unit_test/location_accessibility/Run()
	var/mob/living/carbon/human/test_mob = allocate(/mob/living/carbon/human/consistent)

	test_mob.equipOutfit(/datum/outfit/job/assistant/consistent)
	TEST_ASSERT(!test_mob.is_location_accessible(BODY_ZONE_CHEST), "Chest should be inaccessible when wearing a jumpsuit")

	var/obj/item/clothing/under/jumpsuit = test_mob.get_item_by_slot(ITEM_SLOT_ICLOTHING)
	jumpsuit.adjust_to_alt()
	TEST_ASSERT(test_mob.is_location_accessible(BODY_ZONE_CHEST), "Chest should be accessible after rolling jumpsuit down")
	jumpsuit.adjust_to_alt()

	jumpsuit.flags_cover |= ALLOW_SURGERY_THROUGH
	TEST_ASSERT(test_mob.is_location_accessible(BODY_ZONE_CHEST), "Chest should be accessible if it has the ALLOW_SURGERY_THROUGH flag")

/// Tests surgeries which just modify basic surgical states
/datum/unit_test/state_surgeries

/datum/unit_test/state_surgeries/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/scalpel/scalpel = allocate(/obj/item/scalpel)
	var/obj/item/retractor/retractor = allocate(/obj/item/retractor)
	var/obj/item/circular_saw/saw = allocate(/obj/item/circular_saw)
	var/obj/item/hemostat/hemostat = allocate(/obj/item/hemostat)
	var/obj/item/cautery/cautery = allocate(/obj/item/cautery)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)

	var/datum/surgery_operation/limb/incise_skin/isurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(isurgery.success(chest, surgeon, scalpel, list()))

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "Making an incision did not apply the skin cut surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Making an incision did not apply the vessels unclamped surgical state")

	var/datum/surgery_operation/limb/retract_skin/rsurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(rsurgery.success(chest, surgeon, retractor, list()))

	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "Retracting skin did not remove the skin cut surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Retracting skin did not apply the skin open surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Retracting skin removed the vessels unclamped surgical state unexpectedly")

	var/datum/surgery_operation/limb/clamp_bleeders/csurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(csurgery.success(chest, surgeon, hemostat, list()))

	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Clamping bleeders did not remove the vessels unclamped surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_CLAMPED), "Clamping bleeders did not apply the vessels clamped surgical state")

	var/datum/surgery_operation/limb/saw_bones/ssurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(ssurgery.success(chest, surgeon, saw, list()))

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_BONE_SAWED), "Sawing bones did not apply the bone sawed surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_CLAMPED), "Sawing bones removed the vessels clamped surgical state unexpectedly")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Sawing bones removed the skin open surgical state unexpectedly")

	var/datum/surgery_operation/limb/incise_organs/osurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(osurgery.success(chest, surgeon, scalpel, list()))

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_ORGANS_CUT), "Incising organs did not apply the organs incision surgical state")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_BONE_SAWED), "Incising organs removed the bone sawed surgical state unexpectedly")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_CLAMPED), "Incising organs removed the vessels clamped surgical state unexpectedly")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Incising organs removed the skin open surgical state unexpectedly")

	var/datum/surgery_operation/limb/close_skin/msurgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	UNLINT(msurgery.success(chest, surgeon, cautery, list()))

	TEST_ASSERT(!LIMB_HAS_ANY_SURGERY_STATE(chest, ALL), "Closing surgery did not remove all surgical states applied during surgery")

/// Checks wounds apply surgical state and remove surgical state when healed
/datum/unit_test/wound_state

/datum/unit_test/wound_state/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)

	var/datum/wound/slash/flesh/severe/wound = new()
	wound.surgery_states = SURGERY_SKIN_CUT | SURGERY_VESSELS_UNCLAMPED
	wound.apply_wound(chest)

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT|SURGERY_VESSELS_UNCLAMPED), "Wound did not apply correct surgery states to limb")

	qdel(wound)

	TEST_ASSERT(!LIMB_HAS_ANY_SURGERY_STATE(chest, SURGERY_SKIN_CUT|SURGERY_VESSELS_UNCLAMPED), "Wound did not remove surgery states from limb upon healing")

/// Checks surgical states applied by surgery while wounded don't get removed when the wound heals
/datum/unit_test/wound_state_with_surgery

/datum/unit_test/wound_state_with_surgery/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)

	var/datum/wound/slash/flesh/severe/wound = new()
	wound.surgery_states = SURGERY_SKIN_CUT | SURGERY_VESSELS_UNCLAMPED | SURGERY_BONE_DRILLED
	wound.apply_wound(chest)

	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT|SURGERY_VESSELS_UNCLAMPED|SURGERY_BONE_DRILLED), "Wound did not apply correct surgery states to limb")

	var/datum/surgery_operation/limb/retract_skin/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/retractor/retractor = allocate(/obj/item/retractor)

	UNLINT(surgery.success(chest, surgeon, retractor, list()))

	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "Surgical state for skin cut was not removed after surgery opened the cut")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Surgical state for skin open was not applied after surgery opened the cut")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Surgical state for unclamped vessels was incorrectly removed by surgery that only opened the skin")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_BONE_DRILLED), "Surgical state for bone drilled was incorrectly removed by surgery that only opened the skin")

	qdel(wound)

	TEST_ASSERT(!LIMB_HAS_ANY_SURGERY_STATE(chest, SURGERY_SKIN_CUT), "Surgical state for skin cut was somehow re-applied upon wound healing")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_SKIN_OPEN), "Surgical state for skin open was incorrectly removed upon wound healing")
	TEST_ASSERT(LIMB_HAS_SURGERY_STATE(chest, SURGERY_VESSELS_UNCLAMPED), "Surgical state for unclamped vessels was incorrectly removed upon wound healing")
	TEST_ASSERT(!LIMB_HAS_SURGERY_STATE(chest, SURGERY_BONE_DRILLED), "Surgical state for bone drilled was not correctly removed upon wound healing")

/// Makes sure surgery returns the correct implement
/datum/unit_test/surgery_implement

/datum/unit_test/surgery_implement/Run()
	var/datum/surgery_operation/limb/incise_skin/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]

	// Tests scalpel which matches via tool behavior type
	var/obj/item/scalpel/scalpel = EASY_ALLOCATE()
	var/scalpel_quality = UNLINT(surgery.get_tool_quality(scalpel))
	TEST_ASSERT_EQUAL(scalpel_quality, surgery.implements[TOOL_SCALPEL], "Incise skin surgery did not return the correct tool quality for a scalpel, which is the expected tool")

	// Tests retractor which doesn't match via tool behavior type or item type
	var/obj/item/retractor/retractor = EASY_ALLOCATE()
	var/retractor_quality = UNLINT(surgery.get_tool_quality(retractor))
	TEST_ASSERT_EQUAL(retractor_quality, 0, "Incise skin surgery returned a non-zero tool quality for a retractor, which is not a valid implement for this surgery")

	// Tests knife which matches via item type
	var/obj/item/knife/knife = EASY_ALLOCATE()
	var/knife_quality = UNLINT(surgery.get_tool_quality(knife))
	TEST_ASSERT_EQUAL(knife_quality, surgery.implements[/obj/item/knife], "Incise skin surgery did not return the correct tool quality for a knife, which is a bespoke scalpel substitute")

	// Tests claymore which matches via tool check
	var/obj/item/claymore/claymore = EASY_ALLOCATE()
	var/claymore_quality = UNLINT(surgery.get_tool_quality(claymore))
	TEST_ASSERT_EQUAL(claymore_quality, surgery.implements[/obj/item], "Incise skin surgery did not return the correct tool quality for a claymore, which is a generic scalpel substitute")

	// Tests a random item (pillow) which fails via tool check
	var/obj/item/pillow/pillow = EASY_ALLOCATE()
	var/pillow_quality = UNLINT(surgery.get_tool_quality(pillow))
	TEST_ASSERT_EQUAL(pillow_quality, 0, "Incise skin surgery returned a non-zero tool quality for a pillow, which is not a valid generic scalpel substitute")

/// Manual surgical steps must calculate failure normally and retain the patient's pain penalty.
/datum/unit_test/surgery_manual_failure_chance/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/hemostat/tool = allocate(/obj/item/hemostat)
	var/datum/surgery_operation/limb/remove_dental_implant/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	var/list/operation_args = list(OPERATION_SPEED = 1)
	var/manual_chance = surgery.get_modified_failure_chance(surgery.time, patient, surgeon, IMPLEMENT_HAND, operation_args)
	TEST_ASSERT_NOTNULL(manual_chance, "A manual surgical step aborted its failure calculation.")
	TEST_ASSERT(manual_chance >= 40, "An awake organic patient's manual surgery ignored pain.")
	var/tool_chance = surgery.get_modified_failure_chance(surgery.time, patient, surgeon, tool, operation_args)
	TEST_ASSERT_EQUAL(tool_chance - manual_chance, 5, "Manual surgery inherited a physical instrument's failure penalty.")
	ADD_TRAIT(patient, TRAIT_ANALGESIA, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT_EQUAL(manual_chance - surgery.get_modified_failure_chance(surgery.time, patient, surgeon, IMPLEMENT_HAND, operation_args), 40, "Anesthesia did not remove the manual surgery's pain penalty.")

/// Successful organ manipulation must move the organ, rather than only displaying a success message.
/datum/unit_test/organ_manipulation_transfer/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/surgeon = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/chest/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	chest.add_surgical_state(SURGERY_SKIN_OPEN|SURGERY_ORGANS_CUT|SURGERY_BONE_SAWED)
	var/obj/item/organ/liver/liver = patient.get_organ_slot(ORGAN_SLOT_LIVER)
	var/obj/item/hemostat/tool = allocate(/obj/item/hemostat)
	var/datum/surgery_operation/limb/organ_manipulation/internal/surgery = GLOB.operations.operations_by_typepath[__IMPLIED_TYPE__]
	var/list/remove_options = surgery.get_radial_options(chest, tool, BODY_ZONE_CHEST)
	var/list/remove_args
	for(var/option in remove_options)
		var/list/option_args = remove_options[option]
		if(option_args["removed_organ"] == liver)
			remove_args = option_args
			break
	TEST_ASSERT_NOTNULL(remove_args, "The liver has no removal option in its prepared chest.")
	UNLINT(surgery.success(chest, surgeon, tool, remove_args))
	TEST_ASSERT_NULL(liver.owner, "A successful removal left the liver in its patient.")
	allocated += liver
	TEST_ASSERT_NULL(patient.get_organ_slot(ORGAN_SLOT_LIVER), "The removed liver still occupies its organ slot.")
	TEST_ASSERT_EQUAL(liver.loc, patient.drop_location(), "The removed liver did not reach the floor.")
	surgeon.put_in_active_hand(liver)
	var/list/insert_options = surgery.get_radial_options(chest, liver, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(length(insert_options), 1, "The removed liver has no unique insertion option.")
	var/list/insert_args = insert_options[insert_options[1]]
	insert_args[OPERATION_TARGET_ZONE] = BODY_ZONE_CHEST
	UNLINT(surgery.success(chest, surgeon, liver, insert_args))
	TEST_ASSERT_EQUAL(liver.owner, patient, "A successful insertion did not restore the liver's owner.")
	TEST_ASSERT_EQUAL(patient.get_organ_slot(ORGAN_SLOT_LIVER), liver, "The reinserted liver did not occupy its organ slot.")
