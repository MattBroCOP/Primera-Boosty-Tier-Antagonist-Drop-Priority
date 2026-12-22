/datum/outfit/abductor
	name = "Abductor Basic"
	uniform = /obj/item/clothing/under/abductor
	shoes = /obj/item/clothing/shoes/combat
	back = /obj/item/storage/backpack
	// AI EDIT START - Support independent left and right ear slots
	ear_right = /obj/item/radio/headset/abductor // BANDASTATION EDIT - Dual ear slots
	// AI EDIT END

/// Link existing equipment as well as a newly issued outfit. The tool may already be in hand.
/obj/machinery/abductor/console/proc/link_equipment(mob/living/carbon/human/user, gear_type)
	var/obj/item/clothing/suit/armor/abductor/vest/suit = user.get_item_by_slot(ITEM_SLOT_OCLOTHING)
	if(istype(suit))
		AddVest(suit)
		ADD_TRAIT(suit, TRAIT_NODROP, ABDUCTOR_VEST_TRAIT)

	if(ispath(gear_type, /datum/outfit/abductor/scientist))
		var/obj/item/abductor/gizmo/tool = locate() in user.get_all_gear()
		if(tool)
			AddGizmo(tool)

/datum/outfit/abductor/post_equip(mob/living/carbon/human/user, visuals_only = FALSE)
	. = ..()
	if(visuals_only)
		return

	if(!isnull(user.mind))
		var/obj/machinery/abductor/console/console = get_abductor_console_for(user)
		console?.link_equipment(user, type)

	var/obj/item/melee/baton/abductor/batong = locate() in user
	if(!isnull(batong))
		var/datum/action/cooldown/spell/summonitem/abductor/ayy_summon = new(user.mind || user)
		ayy_summon.mark_item(batong)
		ayy_summon.Grant(user)

/datum/outfit/abductor/agent
	name = "Abductor Agent"
	head = /obj/item/clothing/head/helmet/abductor
	suit = /obj/item/clothing/suit/armor/abductor/vest
	suit_store = /obj/item/melee/baton/abductor
	belt = /obj/item/storage/belt/military/abductor/full

	backpack_contents = list(
		/obj/item/gun/energy/alien = 1,
		/obj/item/abductor/silencer = 1
		)

/datum/outfit/abductor/agent/cardboard
	name = "Abductor Agent"
	head = /obj/item/clothing/head/helmet/abductor
	suit = /obj/item/clothing/suit/armor/abductor/vest
	l_hand = /obj/item/melee/baton/abductor
	belt = /obj/item/storage/belt/military/abductor/full

/datum/outfit/abductor/scientist
	name = "Abductor Scientist"

	backpack_contents = list(
		/obj/item/abductor/gizmo = 1
		)

/// Assigning the role after issuing the outfit must keep the original tool and its mark.
/datum/outfit/abductor/scientist/equip_storage_contents(mob/living/carbon/human/user, list/contents, destination, slot, datum/storage/box_storage, mob/living/carbon/human/dummy/outfit_check/check)
	if(slot == ITEM_SLOT_BACK && (locate(/obj/item/abductor/gizmo) in user.get_all_gear()))
		contents = contents - /obj/item/abductor/gizmo
	return ..()

/datum/outfit/abductor/scientist/post_equip(mob/living/carbon/human/user, visuals_only = FALSE)
	. = ..()
	if(!visuals_only && !isnull(user.mind))
		var/obj/item/implant/abductor/beamplant = locate() in user.implants
		if(beamplant)
			beamplant.link_pad()
		else
			beamplant = new(user)
			beamplant.implant(user)

/datum/outfit/abductor/scientist/onemanteam
	name = "Abductor Scientist (w/ agent gear)"
	head = /obj/item/clothing/head/helmet/abductor
	suit = /obj/item/clothing/suit/armor/abductor/vest
	suit_store = /obj/item/melee/baton/abductor
	belt = /obj/item/storage/belt/military/abductor/full

	backpack_contents = list(
	/obj/item/abductor/gizmo = 1,
	/obj/item/gun/energy/alien = 1,
	/obj/item/abductor/silencer = 1
	)
