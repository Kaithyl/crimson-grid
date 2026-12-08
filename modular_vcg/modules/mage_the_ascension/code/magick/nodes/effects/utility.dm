// Target turfs

/datum/rote_node/target_turfs
	name = "AOE Target (Turfs)"
	desc = "Get all turfs from a provided Pattern."
	tags = MAGICK_TAG_DATA

	var/in_target = "in_target"
	var/in_pattern = "in_pattern"
	var/in_dir = "in_dir"
	var/out_turfs = "out_turfs"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_target = MAGICK_PORT_TARGET,
		in_pattern = MAGICK_PORT_PATTERN(FALSE, null, FALSE),
		in_dir = MAGICK_PORT_DIRECTION(TRUE, TRUE),
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_turfs = alist("name" = "Turfs", "type" = MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_LIST),
	)

/datum/rote_node/target_turfs/activate(datum/magick_context/context)
	var/atom/target = context.get_value(in_target)
	var/list/pattern = context.get_value(in_pattern)

	if (!target || !islist(pattern) || !length(pattern))
		context.assign(out_turfs, list(), MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_LIST)
		context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)
		return

	var/turf/origin_turf = get_turf(target)
	if (!origin_turf)
		context.assign(out_turfs, list(), MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_LIST)
		context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)
		return

	var/direction = context.get_value(in_dir)
	var/list/rotated = rotate_pattern(pattern, direction)

	var/list/turfs = list()
	for (var/list/offset in rotated)
		var/turf/selected = locate(origin_turf.x + offset[1], origin_turf.y + offset[2], origin_turf.z)
		if (selected)
			turfs += new /datum/magick_value(selected)

	context.assign(out_turfs, turfs, MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_LIST)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// Target turfs (origin)

/datum/rote_node/target_turfs_origin
	name = "AOE Target (Turfs, Origin)"
	desc = "Get all origin turfs from a provided Pattern."
	tags = MAGICK_TAG_DATA

	var/in_target = "in_target"
	var/in_pattern = "in_pattern"
	var/out_turfs = "out_turfs"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_target = MAGICK_PORT_ORIGIN,
		in_pattern = MAGICK_PORT_PATTERN(FALSE, null, FALSE),
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_turfs = alist("name" = "Turfs (Origin)", "type" = MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_LIST),
	)

/datum/rote_node/target_turfs_origin/activate(datum/magick_context/context)
	var/atom/target = context.get_value(in_target)
	var/list/pattern = context.get_value(in_pattern)

	if (!target || !islist(pattern) || !length(pattern))
		context.assign(out_turfs, list(), MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_LIST)
		context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)
		return

	var/turf/origin_turf = get_turf(target)
	if (!origin_turf)
		context.assign(out_turfs, list(), MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_LIST)
		context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)
		return

	var/list/turfs = list()
	for (var/list/offset in pattern)
		var/turf/selected = locate(origin_turf.x + offset[1], origin_turf.y + offset[2], origin_turf.z)
		if (selected)
			turfs += new /datum/magick_value(selected, MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_SINGLE)

	context.assign(out_turfs, turfs, MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_LIST)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// Target mobs

/datum/rote_node/target_mobs
	name = "AOE Target (Mobs)"
	desc = "Get all mobs within a maximum radius of X tiles from the target."
	tags = MAGICK_TAG_DATA
	max_nodes = 1
	spheres = list(
		alist(
			SPHERE_CORRESPONDENCE = 2,
		),
	)

	var/in_radius = "in_radius"
	var/in_target = "in_target"
	var/out_targets = "out_targets"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_radius = MAGICK_PORT_NUMBER_CLAMP_("Radius", 1, MAGICK_LINE_OF_SIGHT_DISTANCE, 5, TRUE),
		in_target = MAGICK_PORT_TARGET,
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_targets = alist("name" = "Targets (Mob)", "type" = MAGICK_DATATYPE_MOB | MAGICK_DATATYPE_FLAG_LIST),
	)

/datum/rote_node/target_mobs/New()
	. = ..()
	desc = "Get all mobs within a maximum radius of [MAGICK_LINE_OF_SIGHT_DISTANCE] tiles from the target."

/datum/rote_node/target_mobs/activate(datum/magick_context/context)
	var/radius = context.get_value(in_radius)
	var/target = context.get_value(in_target)

	if (!target)
		context.assign(out_targets, list(), MAGICK_DATATYPE_MOB | MAGICK_DATATYPE_FLAG_LIST)
		context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)
		return

	var/list/targets = list()
	for (var/mob/living/living_mob in range(radius, target))
		targets += new /datum/magick_value(living_mob)

	context.assign(out_targets, targets, MAGICK_DATATYPE_MOB | MAGICK_DATATYPE_FLAG_LIST)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// Concatenate Strings

/datum/rote_node/concact_string
	name = "Merge (Text)"

	var/in_string = "in_string"
	var/out_string = "out_string"

	inputs = new()
	outputs = new(
		out_string = MAGICK_PORT_STRING("Text", null, FALSE),
	)
	extendable_ports = new()

/datum/rote_node/concact_string/New()
	. = ..()
	for(var/i = 0 to ROTE_NODE_MAX_LIST_SIZE)
		inputs[in_string+num2text(i)] = MAGICK_PORT_STRING("Text", null, TRUE)

	extendable_ports[in_string] = alist("min" = 1, "max" = ROTE_NODE_MAX_LIST_SIZE, "default" = 2)

/datum/rote_node/concact_string/activate(datum/magick_context/context)
	var/result = ""
	for (var/i = 0 to ROTE_NODE_MAX_LIST_SIZE)
		var/port_id = in_string + num2text(i)
		if (!(port_id in inputs))
			continue
		var/datum/magick_value/value = context.get(port_id)
		if (value != null)
			result += value.to_string()
	context.assign(out_string, result, MAGICK_DATATYPE_STRING | MAGICK_DATATYPE_FLAG_SINGLE)

// Equals

/datum/rote_node/equals
	name = "Equals"
	desc = "Check if two inputs are the same value."
	tags = MAGICK_TAG_DATA

	var/in_value_a = "in_value_a"
	var/in_value_b = "in_value_b"

	var/out_act_true = "out_act_true"
	var/out_act_false = "out_act_false"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_value_a = alist("name" = "Value", "type" = MAGICK_DATATYPE_ANY),
		in_value_b = alist("name" = "Value", "type" = MAGICK_DATATYPE_ANY),
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER, // This will always trigger regardless if function is true or false
		out_act_true = alist("name" = "True", "type" = MAGICK_DATATYPE_TRIGGER),
		out_act_false = alist("name" = "False", "type" = MAGICK_DATATYPE_TRIGGER),
	)

/datum/rote_node/equals/activate(datum/magick_context/context)
	var/value_a = context.get_value(in_value_a)
	var/value_b = context.get_value(in_value_b)

	// Only the matching branch should be signaled
	context.assign(value_a == value_b ? out_act_true : out_act_false, TRUE, MAGICK_DATATYPE_TRIGGER)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// Get Direction

/datum/rote_node/facing
	name = "Get Direction"
	desc = "Returns what direction input target is facing."
	tags = MAGICK_TAG_DATA

	var/in_target = "in_target"
	var/out_dir = "out_dir"
	inputs = new(
		in_target = MAGICK_PORT_TARGET,
	)
	outputs = new(
		out_dir = MAGICK_PORT_DIRECTION(FALSE, FALSE),
	)

/datum/rote_node/facing/activate(datum/magick_context/context)
	var/atom/target = context.get_value(in_target)
	var/direction = target ? target.dir : 0
	context.assign(out_dir, direction, MAGICK_DATATYPE_NUMBER | MAGICK_DATATYPE_FLAG_SINGLE)

// Count

/*/datum/rote_node/effect/count
	name = "Count"
	tags = MAGICK_TAG_DATA

	var/datum/magick_port/input/in_list = MAGICK_PORT_TARGETS
	var/datum/magick_port/output/out_num = MAGICK_PORT_NUMBER

/datum/rote_node/effect/count/activate(datum/magick_context/context)
	var/list/targets = in_list.get_value(context)
	out_num.assign(context, length(targets))*/

// Add

/*/datum/rote_node/effect/add
	name = "Add"
	tags = MAGICK_TAG_DATA

	var/datum/magick_port/input/in_a = MAGICK_PORT_NUMBER
	var/datum/magick_port/input/in_b = MAGICK_PORT_NUMBER
	var/datum/magick_port/output/out_sum = MAGICK_PORT_NUMBER

/datum/rote_node/effect/add/activate(datum/magick_context/context)
	var/a = context.get(in_a)
	var/b = context.get(in_b)
	context.assign(out_sum, a + b, MAGICK_DATATYPE_NUMBER | MAGICK_DATATYPE_FLAG_SINGLE)*/
