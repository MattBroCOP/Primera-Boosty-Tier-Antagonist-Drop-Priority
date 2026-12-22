/// Use a real pair of linked decks so a raw z offset cannot satisfy these tests.
/datum/unit_test/spacevine_vertical
	abstract_type = /datum/unit_test/spacevine_vertical
	var/datum/turf_reservation/decks
	var/datum/spacevine_controller/cluster
	var/turf/lower
	var/turf/upper

/datum/unit_test/spacevine_vertical/New()
	..()
	decks = SSmapping.request_turf_block_reservation(5, 5, z_size = 2, turf_type_override = /turf/open/floor/plating)
	lower = get_step(decks.bottom_left_turfs[decks.z_size], NORTHEAST)
	upper = get_step_multiz(lower, UP)

/datum/unit_test/spacevine_vertical/Destroy()
	if(!QDELETED(cluster))
		cluster.DeleteVines()
	qdel(decks)
	return ..()

/datum/unit_test/spacevine_vertical/ladder/Run()
	TEST_ASSERT_NOTNULL(upper, "Missing upper deck.")
	var/obj/structure/ladder/bottom = allocate(/obj/structure/ladder, lower)
	var/obj/structure/ladder/top = allocate(/obj/structure/ladder, upper)
	TEST_ASSERT_EQUAL(bottom.up, top, "The ladders did not link.")
	cluster = new(lower, list(/datum/spacevine_mutation/light), 0)
	var/obj/structure/spacevine/root = locate() in lower
	TEST_ASSERT(UP in root.get_spread_directions(), "A linked ladder did not offer ascent.")
	root.spread(UP)
	var/obj/structure/spacevine/child = locate() in upper
	TEST_ASSERT_NOTNULL(child, "The vine did not climb the ladder.")
	TEST_ASSERT_EQUAL(child.master, cluster, "Ladder spread created a separate cluster.")
	TEST_ASSERT(locate(/datum/spacevine_mutation/light) in child.mutations, "Ladder spread lost the parent mutation.")
	root.spread(UP)
	TEST_ASSERT_EQUAL(length(cluster.vines), 2, "A second vine grew on an occupied ladder.")
	qdel(root)
	TEST_ASSERT(DOWN in child.get_spread_directions(), "The upper ladder did not offer descent.")
	child.spread(DOWN)
	root = locate() in lower
	TEST_ASSERT_NOTNULL(root, "The vine did not descend the ladder.")
	qdel(child)
	top.disconnect()
	TEST_ASSERT(!(UP in root.get_spread_directions()), "Disconnected ladder still offered ascent.")
	root.spread(UP)
	TEST_ASSERT_EQUAL(length(cluster.vines), 1, "The vine crossed a disconnected ladder.")
	root.spread(EAST)
	TEST_ASSERT(locate(/obj/structure/spacevine) in get_step(lower, EAST), "Horizontal spread stopped working.")

/datum/unit_test/spacevine_vertical/stairs/Run()
	TEST_ASSERT_NOTNULL(upper, "Missing upper deck.")
	var/obj/structure/stairs/stairs = allocate(/obj/structure/stairs/east, lower)
	var/turf/landing = get_step(upper, stairs.dir)
	var/obj/item/crowbar/behind = allocate(/obj/item/crowbar, get_step(lower, stairs.dir))
	TEST_ASSERT(!lower.Enter(behind), "The last step allowed entry from behind on the same deck.")
	cluster = new(lower, list(), 0)
	var/obj/structure/spacevine/root = locate() in lower
	root.spread(stairs.dir | UP)
	TEST_ASSERT(!(locate(/obj/structure/spacevine) in landing), "The vine climbed through a solid ceiling.")
	upper = upper.ChangeTurf(/turf/open/openspace)
	root.spread(stairs.dir)
	var/obj/structure/spacevine/flat_growth = locate() in get_step(lower, stairs.dir)
	TEST_ASSERT_NOTNULL(flat_growth, "An upward exit replaced the ordinary horizontal path.")
	qdel(flat_growth)
	root.spread(stairs.dir | UP)
	var/obj/structure/spacevine/child = locate() in landing
	TEST_ASSERT_NOTNULL(child, "The vine missed the upper stair landing.")
	TEST_ASSERT(!(locate(/obj/structure/spacevine) in upper), "The vine grew in midair.")
	qdel(root)
	child.spread(REVERSE_DIR(stairs.dir))
	root = locate() in lower
	TEST_ASSERT_NOTNULL(root, "The vine did not descend the stairs.")
	qdel(root)
	var/descent = REVERSE_DIR(stairs.dir)
	stairs.setDir(turn(stairs.dir, 90))
	child.spread(descent)
	TEST_ASSERT_EQUAL(length(cluster.vines), 1, "The vine descended from the wrong side of the landing.")
	qdel(stairs)
	child.spread(descent)
	TEST_ASSERT_EQUAL(length(cluster.vines), 1, "The vine descended through an ordinary hole.")
