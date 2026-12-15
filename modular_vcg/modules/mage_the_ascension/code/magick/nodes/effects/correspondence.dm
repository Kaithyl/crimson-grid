/*
 * 	TODO: Increase successes required depending on distance or sympathetic connection
 *  TODO: Make secret cordon (ghost blocking) block correspondence effects like accidental teleportation or scrying
 */

// Ranged effect

/datum/rote_node/effect/ranged_effect
	name = "Ranged Effect"
	desc = "Convert a target into an origin for an effect."
	tags = MAGICK_TAG_UTILITY
	complexity = 2
	min_success_cost = 1
	spheres = list(
		alist(
			SPHERE_CORRESPONDENCE = 2,
		),
	)

	var/in_target = "in_target"
	var/out_origin = "out_origin"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_target = MAGICK_PORT_TARGET,
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_origin = alist("name" = "Origin", "type" = MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_SINGLE),
	)

/datum/rote_node/effect/ranged_effect/activate(datum/magick_context/context)
	var/datum/magick_value/target = context.get(in_target)
	if (!target)
		return
	target.type_flags |= MAGICK_DATATYPE_FLAG_ORIGIN
	context.assign(out_origin, target)
	context.consume_successes(min_success_cost)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// Teleport (Self)

/datum/rote_node/effect/teleport_self
	name = "Teleport (Self)"
	desc = "Teleport the caster to the target's location."
	tags = MAGICK_TAG_UTILITY
	complexity = 2
	min_success_cost = 1
	spheres = list(
		alist(
			SPHERE_CORRESPONDENCE = 3,
		),
	)

	var/in_target = "in_target"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_target = MAGICK_PORT_TARGET,
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
	)

/datum/rote_node/effect/teleport_self/activate(datum/magick_context/context)
	var/target = context.get_value(in_target)
	if (!target)
		return

	var/mob/caster = context.caster
	caster.forceMove(get_turf(target))
	context.consume_successes(min_success_cost)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)
