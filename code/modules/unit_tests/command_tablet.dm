/datum/unit_test/command_tablet_assignments/Run()
	var/datum/command_tablet_service/service = allocate(/datum/command_tablet_service)
	var/datum/record/crew/operator = allocate(/datum/record/crew)
	var/datum/record/crew/replacement = allocate(/datum/record/crew)
	var/datum/record/crew/adjutant = allocate(/datum/record/crew)
	var/datum/record/crew/captain = allocate(/datum/record/crew)
	service.captain_record = WEAKREF(captain)

	TEST_ASSERT(!service.set_assignment(operator, ACCOUNT_ENG, operator), "An unassigned crew member must not grant access.")
	TEST_ASSERT(service.set_assignment(captain, ACCOUNT_ENG, operator), "The captain must be able to appoint a manager.")
	TEST_ASSERT(service.can_spend(service.get_role(operator), ACCOUNT_ENG), "The appointment must grant the engineering budget even without a credential trim.")
	TEST_ASSERT(!service.can_spend(service.get_role(operator), ACCOUNT_MED), "An appointment must not grant a second department's budget.")
	TEST_ASSERT(service.set_assignment(captain, "adjunct", adjutant), "The captain must be able to appoint an adjutant.")
	TEST_ASSERT(!service.can_spend(service.get_role(adjutant), ACCOUNT_ENG), "Adjutants must remain read-only.")
	TEST_ASSERT(service.set_assignment(captain, ACCOUNT_ENG, replacement), "A vacant or occupied manager slot may be reassigned.")
	TEST_ASSERT_NULL(service.get_role(operator), "Replacing a manager must revoke the old permission.")
	TEST_ASSERT(service.can_spend(service.get_role(replacement), ACCOUNT_ENG), "The replacement must gain the budget.")
	TEST_ASSERT(service.set_assignment(captain, "adjunct", adjutant, revoke = TRUE), "The captain must be able to remove an adjutant.")
	TEST_ASSERT_NULL(service.get_role(adjutant), "A revoked adjutant must lose command access.")

/// A retry must not consume the next box of an order that still has an approved reserve.
/datum/unit_test/trade_hub/command_tablet_purchase_replay
	var/list/original_overmap
	var/datum/command_tablet_service/original_service
	var/datum/record/crew/operator_record
	var/datum/record/locked/operator_identity

/datum/unit_test/trade_hub/command_tablet_purchase_replay/Run()
	original_overmap = SSmapping.current_map.overmap
	SSmapping.current_map.overmap = list("station_id" = "command-tablet-test")
	original_service = GLOB.command_tablets
	var/datum/command_tablet_service/service = allocate(/datum/command_tablet_service)
	GLOB.command_tablets = service

	var/mob/living/carbon/human/consistent/operator = allocate(/mob/living/carbon/human/consistent)
	var/datum/mind/mind = allocate(/datum/mind)
	mind.current = operator
	operator.mind = mind
	var/datum/job/quartermaster/job = SSjob.get_job_type(/datum/job/quartermaster)
	mind.assigned_role = job
	var/datum/bank_account/personal = allocate(/datum/bank_account, operator.real_name, job)
	operator.account_id = personal.account_id
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced)
	card.registered_name = operator.real_name
	card.set_account(personal)
	operator.put_in_active_hand(card)
	GLOB.manifest.inject(operator, initial_join = TRUE)
	operator_record = service.find_member(mind)
	TEST_ASSERT_NOTNULL(operator_record, "The operator must have a real crew record.")
	operator_identity = locate(operator_record.lock_ref) in GLOB.manifest.locked
	service.assignments[REF(operator_record)] = ACCOUNT_CAR

	var/obj/machinery/computer/trade_hub/terminal = create_terminal(core)
	operator.forceMove(get_turf(terminal))
	var/pack_type = /datum/supply_pack/engineering/tools
	var/datum/supply_pack/pack = SSshuttle.trade_hub_supply_packs[pack_type]
	TEST_ASSERT_NOTNULL(pack, "The test pack must belong to the live catalogue.")
	var/price = core.purchase_price(pack.get_cost(), core.get_reputation(operator))
	core.stock[pack_type] = 2
	var/datum/bank_account/department/engineering = SSeconomy.get_dep_account(ACCOUNT_ENG)
	engineering.account_balance = price * 2
	var/datum/command_tablet_order/order = new
	order.id = service.new_id()
	service.orders[order.id] = order
	order.department_id = ACCOUNT_ENG
	order.count = 2
	order.pack_type = pack_type
	order.pack_name = pack.name
	order.hub_ref = WEAKREF(core)
	order.status = "approved"
	order.unit_price = price
	order.expires = world.time + (1 MINUTES)
	TEST_ASSERT(engineering.command_tablet_reserve(price * 2), "The two boxes must be covered by the same reserve.")
	order.reserved = price * 2

	var/confirmation = order.purchase_token()
	TEST_ASSERT(core.buy("[pack_type]", operator, list(), terminal, order_id = order.id, order_token = confirmation), "The authorized request must issue the first box.")
	var/obj/structure/closet/crate/shipment = locate() in get_turf(output_pad)
	TEST_ASSERT_NOTNULL(shipment, "The charge must produce a crate.")
	qdel(shipment)
	TEST_ASSERT(!core.buy("[pack_type]", operator, list(), terminal, order_id = order.id, order_token = confirmation), "A replay must not issue a second crate.")
	TEST_ASSERT_EQUAL(engineering.account_balance, price, "A replay must leave the remaining reserved funds untouched.")
	TEST_ASSERT_EQUAL(core.stock[pack_type], 1, "A replay must leave the remaining stock untouched.")
	TEST_ASSERT(core.buy("[pack_type]", operator, list(), terminal, order_id = order.id, order_token = order.purchase_token()), "A fresh confirmation must still buy the second box.")
	TEST_ASSERT_EQUAL(engineering.account_balance, 0, "Both successful issuances must be charged exactly once.")

/datum/unit_test/trade_hub/command_tablet_purchase_replay/Destroy()
	if(original_service)
		GLOB.command_tablets = original_service
		SSmapping.current_map.overmap = original_overmap
		original_service = null
	QDEL_NULL(operator_record)
	QDEL_NULL(operator_identity)
	return ..()

/datum/unit_test/trade_hub/command_tablet_catalog/Run()
	var/datum/command_tablet_service/service = allocate(/datum/command_tablet_service)
	var/datum/record/crew/member = allocate(/datum/record/crew)
	var/datum/command_tablet_order/order = allocate(/datum/command_tablet_order)
	order.department_id = ACCOUNT_ENG
	order.count = 1
	var/private_pack = /datum/supply_pack/engineering/tools
	var/public_pack = /datum/supply_pack/engineering/portapump
	var/depleted_pack = /datum/supply_pack/engineering/space_heater
	var/foreign_pack = /datum/supply_pack/engineering/portascrubber
	core.catalogue_initialized = TRUE
	core.stock = list()
	core.stock[private_pack] = 2
	core.stock[public_pack] = 1
	core.stock[depleted_pack] = 0
	core.private_packs = list(private_pack)
	core.nt_reputation = 50
	var/mob/living/carbon/human/consistent/operator = allocate(/mob/living/carbon/human/consistent)
	var/datum/mind/mind = allocate(/datum/mind)
	mind.current = operator
	operator.mind = mind
	mind.assigned_role = SSjob.get_job_type(/datum/job/quartermaster)

	var/list/catalog = service.catalog_data(core, operator)
	TEST_ASSERT_EQUAL(length(catalog), 1, "Only in-stock local offers visible to the operator belong in the catalogue.")
	TEST_ASSERT_EQUAL(catalog[1]["id"], "[public_pack]", "A department can request a public pack that requires personal ID access for cash purchases.")
	var/list/params = list("hub" = REF(core), "pack" = "[private_pack]", "unitPrice" = 1000, "minutes" = 10)
	TEST_ASSERT_NOTNULL(service.propose_order(order, member, params, operator), "A quote must be refused below the hub's reputation threshold.")
	params["pack"] = "[depleted_pack]"
	TEST_ASSERT_NOTNULL(service.propose_order(order, member, params, operator), "A quote must be refused once the hub runs out of stock.")
	params["pack"] = "[foreign_pack]"
	TEST_ASSERT_NOTNULL(service.propose_order(order, member, params, operator), "A quote must be refused for a pack absent from the hub.")
	TEST_ASSERT_EQUAL(order.status, "submitted", "Rejected offers must leave the request untouched.")

	core.nt_reputation = 80
	catalog = service.catalog_data(core, operator)
	TEST_ASSERT_EQUAL(length(catalog), 2, "Meeting the reputation threshold must reveal the private pack.")
	params["pack"] = "[private_pack]"
	TEST_ASSERT_NULL(service.propose_order(order, member, params, operator), "The newly unlocked offer must be eligible for a quote.")
	TEST_ASSERT_EQUAL(order.pack_type, private_pack, "The quote must use the chosen pack.")
