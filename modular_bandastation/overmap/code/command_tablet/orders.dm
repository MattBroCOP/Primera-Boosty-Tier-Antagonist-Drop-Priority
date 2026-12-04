/// An approved order authorizes one pack at a particular hub up to the agreed unit ceiling.
/datum/command_tablet_order
	var/id
	var/title
	var/count
	var/purchased = 0
	var/delivered = 0
	var/received = 0
	var/department_id
	var/destination
	var/recipient_ref
	var/recipient_name
	var/reason
	var/status = "submitted"
	var/datum/weakref/hub_ref
	var/pack_type
	var/pack_name
	var/unit_price
	var/expires
	var/reserved = 0
	var/expiry_timer
	var/offer_revision = 0
	var/list/history = list()

/datum/command_tablet_order/Destroy()
	if(expiry_timer)
		deltimer(expiry_timer)
	release_reservation()
	return ..()

/datum/command_tablet_order/proc/release_reservation()
	var/datum/bank_account/department/account = SSeconomy.get_dep_account(department_id)
	if(reserved)
		account?.command_tablet_release(reserved)
		reserved = 0

/datum/command_tablet_order/proc/expire()
	expiry_timer = null
	if(status in list("proposed", "approved"))
		release_reservation()
		status = "submitted"
		append_event("Срок предложения истёк", null, "Резерв освобождён.")

/datum/command_tablet_order/proc/append_event(event, actor, detail)
	history += list(list(
		"time" = round_timestamp("hh:mm"),
		"type" = event,
		"reason" = detail,
		"actor" = actor,
		"reference" = id,
		"account" = department_id,
	))

/datum/command_tablet_service/proc/create_order(datum/record/crew/member, role, list/params)
	var/department = params["department"] || (role == COMMAND_TABLET_CAPTAIN ? ACCOUNT_COM : role)
	var/title = command_tablet_text(params["title"], 120)
	var/count = command_tablet_number(params["count"])
	var/destination = command_tablet_text(params["destination"], 120)
	if(!istext(department) || !can_spend(role, department))
		return "Выберите управляемый бюджет."
	if(!count || count > 100 || !length(title) || !length(destination))
		return "Укажите товар, место выдачи и количество от 1 до 100."
	var/datum/command_tablet_order/order = new
	order.id = new_id()
	order.title = title
	order.department_id = department
	order.count = count
	order.destination = destination
	var/datum/record/crew/recipient = crew_member(params["recipient"])
	if(recipient && allows_employee(role, recipient))
		order.recipient_ref = REF(recipient)
		order.recipient_name = recipient.name
	order.reason = command_tablet_text(params["reason"], 400)
	orders[order.id] = order
	order.append_event("Заявка отправлена", member.name, order.reason)
	notify_role(ACCOUNT_CAR, "Новая заявка снабжения: [title], [count] шт.")
	return null

/datum/command_tablet_service/proc/act_order(action, datum/record/crew/member, role, list/params, mob/user)
	var/order_id = params["id"]
	if(!istext(order_id))
		return "Заявка недоступна."
	var/datum/command_tablet_order/order = orders[order_id]
	if(!order)
		return "Заявка недоступна."
	var/manages_budget = can_spend(role, order.department_id)
	var/is_cargo = role == ACCOUNT_CAR
	var/comment = command_tablet_text(params["comment"], 400)
	var/datum/bank_account/department/account = SSeconomy.get_dep_account(order.department_id)
	switch(action)
		if("propose_order")
			if(!is_cargo || !(order.status in list("submitted", "proposed", "approved")) || order.purchased >= order.count)
				return "Согласование недоступно."
			return propose_order(order, member, params, user)
		if("approve_order")
			if(!manages_budget || order.status != "proposed" || order.expires <= world.time || !order.hub_ref?.resolve())
				return "Предложение уже недоступно."
			var/amount = order.unit_price * (order.count - order.purchased)
			if(!account?.command_tablet_reserve(amount))
				return "Недостаточно свободных средств для резерва."
			order.reserved = amount
			order.status = "approved"
			order.append_event("Лимит согласован", member.name, "[amount] кр. [comment]")
			notify_role(ACCOUNT_CAR, "Заявка №[order.id] согласована. Лимит [amount] кр.")
		if("cancel_order")
			if((!manages_budget && !is_cargo) || !(order.status in list("submitted", "proposed", "approved")) || order.purchased >= order.count)
				return "Отмена недоступна."
			order.release_reservation()
			order.status = "canceled"
			order.append_event("Остаток отменён", member.name, comment)
		if("return_order")
			if(!manages_budget || order.status != "proposed")
				return "Предложение недоступно для пересмотра."
			order.status = "submitted"
			order.append_event("Запрошен пересмотр", member.name, comment)
			notify_role(ACCOUNT_CAR, "Заявка №[order.id] возвращена на согласование. [comment]")
		if("dispatch_order")
			var/count = command_tablet_number(params["count"])
			if(!is_cargo || !count || count > order.purchased - order.delivered)
				return "Укажите количество закупленного груза."
			order.delivered += count
			if(order.delivered == order.count)
				order.status = "ready"
			order.append_event("Доставлен груз", member.name, "[count] шт. · [order.destination]")
			notify_role(department_role(order.department_id), "Груз заявки №[order.id] готов к выдаче: [count] шт. · [order.destination].")
			var/datum/record/crew/recipient = crew_member(order.recipient_ref)
			if(recipient)
				notify_member(recipient, "Заберите груз заявки №[order.id]: [count] шт. · [order.destination].")
		if("receive_order")
			var/count = command_tablet_number(params["count"])
			if(role == COMMAND_TABLET_ADJUTANT || (!manages_budget && REF(member) != order.recipient_ref) || !count || count > order.delivered - order.received)
				return "Укажите количество доставленного груза."
			order.received += count
			if(order.received == order.count)
				order.status = "received"
			order.append_event("Груз получен", member.name, "[count] шт. [comment]")
		else
			return "Неизвестное действие."
	return null

/datum/command_tablet_service/proc/propose_order(datum/command_tablet_order/order, datum/record/crew/member, list/params, mob/user)
	var/hub_id = params["hub"]
	var/pack_id = params["pack"]
	var/unit_price = command_tablet_number(params["unitPrice"])
	var/minutes = command_tablet_number(params["minutes"])
	if(!istext(hub_id) || !istext(pack_id) || !unit_price || !minutes || minutes > 60)
		return "Укажите узел, товар, цену и срок до 60 минут."
	var/obj/machinery/trade_hub_core/hub = find_trade_hub(hub_id)
	if(!hub?.ensure_catalog())
		return "Этот узел недоступен."
	var/pack_type = text2path(pack_id) || pack_id
	var/datum/supply_pack/pack = SSshuttle.trade_hub_supply_packs[pack_type]
	if(!hub.has_available_pack(pack_type, pack, hub.get_reputation(user)))
		return "Этот товар сейчас недоступен в выбранном узле."
	order.release_reservation()
	if(order.expiry_timer)
		deltimer(order.expiry_timer)
	order.status = "proposed"
	order.offer_revision++
	order.pack_type = pack_type
	order.pack_name = pack.name
	order.hub_ref = WEAKREF(hub)
	order.unit_price = unit_price
	order.expires = world.time + (minutes MINUTES)
	order.expiry_timer = addtimer(CALLBACK(order, TYPE_PROC_REF(/datum/command_tablet_order, expire)), minutes MINUTES, TIMER_STOPPABLE)
	order.append_event("Выставлено предложение", member.name, "[pack.name] · [hub.name] · до [unit_price] кр. за ящик")
	notify_role(department_role(order.department_id), "Для заявки №[order.id] выставлено предложение.")
	return null

/datum/command_tablet_service/proc/department_role(department_id)
	if(department_id == ACCOUNT_COM)
		return COMMAND_TABLET_CAPTAIN
	if(department_id == ACCOUNT_CIV)
		return ACCOUNT_SRV
	return department_id

/proc/command_tablet_get_purchase(mob/user, obj/machinery/trade_hub_core/core, pack_type, order_id, token) as /datum/command_tablet_order
	if(!istext(order_id) || !istext(token) || !GLOB.command_tablets.user_is_cargo(user))
		return null
	var/datum/command_tablet_order/order = GLOB.command_tablets.orders[order_id]
	if(order?.status == "approved" && order.hub_ref?.resolve() == core && order.pack_type == pack_type && order.purchase_token() == token)
		return order
	return null

/proc/command_tablet_purchase_data(mob/user, obj/machinery/trade_hub_core/core)
	var/list/available_orders = list()
	if(!GLOB.command_tablets.user_is_cargo(user))
		return available_orders
	for(var/order_id in GLOB.command_tablets.orders)
		var/datum/command_tablet_order/order = GLOB.command_tablets.orders[order_id]
		if(order.status == "approved" && order.expires > world.time && order.hub_ref?.resolve() == core && order.count > order.purchased)
			available_orders += list(list(
				"id" = order.id,
				"title" = order.title,
				"pack" = "[order.pack_type]",
				"token" = order.purchase_token(),
				"remaining" = order.count - order.purchased,
				"department" = SSeconomy.department_accounts[order.department_id],
			))
	return available_orders

/datum/command_tablet_service/proc/user_is_cargo(mob/living/carbon/human/user)
	return authenticated_role(user) == ACCOUNT_CAR

/datum/command_tablet_order/proc/purchase_token()
	return "[offer_revision]:[purchased]"

/datum/command_tablet_order/proc/validate_purchase(mob/user, obj/machinery/trade_hub_core/core, requested_pack_type, price, token)
	if(!GLOB.command_tablets.user_is_cargo(user) || status != "approved" || hub_ref?.resolve() != core || pack_type != requested_pack_type)
		return "Нет действующего согласования для этой покупки."
	if(token != purchase_token())
		return "Заявка обновилась после предыдущей покупки или согласования."
	if(world.time >= expires || purchased >= count)
		return "Срок или количество по заявке исчерпаны."
	if(price <= 0 || price > unit_price || reserved < unit_price)
		return "Цена выше согласованной или резерв исчерпан."
	return null

/datum/command_tablet_order/proc/commit_purchase(mob/user, obj/machinery/trade_hub_core/core, requested_pack_type, price, atom/movable/shipment, token)
	if(QDELETED(shipment) || validate_purchase(user, core, requested_pack_type, price, token))
		return FALSE
	var/datum/bank_account/department/account = SSeconomy.get_dep_account(department_id)
	if(!account?.command_tablet_charge_reserved(price, "Закупка по заявке №[id]: [pack_name]"))
		return FALSE
	var/list/charge = account.command_tablet_history[length(account.command_tablet_history)]
	charge["reference"] = id
	charge["actor"] = user.real_name
	charge["to"] = core.name
	if(unit_price > price)
		account.command_tablet_release(unit_price - price)
	reserved -= unit_price
	purchased++
	if(purchased == count)
		status = "purchased"
		deltimer(expiry_timer)
		expiry_timer = null
	shipment.name = "[shipment.name] (заявка №[id])"
	append_event("Закуплен ящик", user.real_name, "[pack_name] · [price] кр. · [core.name]")
	return TRUE
