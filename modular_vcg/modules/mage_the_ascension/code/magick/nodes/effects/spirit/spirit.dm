// technically should require a roll, but for the sake of QoL its passive
/datum/rote_node/effect/sense_gauntlet
	name = "Sense Gauntlet"
	desc = "Guage the thickness of the Gauntlet."
	tags = MAGICK_TAG_DATA
	complexity = 1
	// Success scaling would be, at 1 = weak, normal, strong, 2 = exact rating
	//min_success_cost = 1
	spheres = list(
		alist(
			SPHERE_SPIRIT = 1,
		),
	)

	var/in_origin = "in_origin"
	var/out_gaunt = "out_gauntlet"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_origin = MAGICK_PORT_ORIGIN,
	)

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_gaunt = MAGICK_PORT_NUMBER_("Gauntlet", null, FALSE)
	)

/datum/rote_node/effect/sense_gauntlet/activate(datum/magick_context/context)
	var/atom/origin = context.get_value(in_origin)
	if (!origin)
		return

	context.assign(out_gaunt, origin.get_gauntlet_rating(), MAGICK_DATATYPE_NUMBER | MAGICK_DATATYPE_FLAG_SINGLE)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// in M20 the protection effect is vague and was folded into the ritual for stepping sideways
// requiring atleast 10 minutes per gauntlet rating. this effect takes creative liberties
// considering that a mage should be able to ward themselves independently
/datum/rote_node/effect/storm_ward
	name = "Storm Ward (Self)"
	desc = "Protects your Avatar from being flayed by the Avatar Storm."
	tags = MAGICK_TAG_BUFF
	complexity = 5 // TODO: increase to 10
	min_success_cost = 1
	spheres = list(
		alist(
			SPHERE_SPIRIT = 3,
		),
	)

	// TODO: A duration provider node will be added. for now, this will temporarily last for the scene
	inputs = new(
		in_act = MAGICK_PORT_TRIGGER
	)

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER
	)

// TODO: save the status effect returned by func, so that if magick is dispelled, it
// can clear that status effect. also change unique to multiple in the future
/datum/rote_node/effect/storm_ward/activate(datum/magick_context/context)
	var/mob/living/caster = context.caster
	if (caster)
		caster.apply_status_effect(/datum/status_effect/storm_ward)
	context.consume_successes(min_success_cost)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// TODO: possibly add linked_alert
// TODO: make rote_status_effect datum that holds the rote datum for handling detect magick caster
// or countermagick and move status effects into their own file
/datum/status_effect/storm_ward
	id = "storm_ward"
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = null
	duration = 1 SCENES
	show_duration = TRUE
	// should not have any mechanical effect besides being referenced by pierce_gauntlet
	tick_interval = STATUS_EFFECT_NO_TICK
