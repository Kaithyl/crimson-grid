/datum/rote_node/cast
	name = "Cast"
	desc = "This is required for actually casting an effect.\nCast time: Spontaneous\nSuccess cap: Unlimited"
	tags = MAGICK_TAG_RITUAL
	max_nodes = 1

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER
	)

/datum/rote_node/cast/activate(datum/magick_context/context)
	context.ritual_category = RITUAL_BRIEF_RITE
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

/datum/rote_node/unweave
	name = "Unweave"
	desc = "Use this to prematurely terminate the execution of your rote."
	tags = MAGICK_TAG_UTILITY

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER
	)

/datum/rote_node/unweave(datum/magick_context/context)
	context.status = ROTE_KILLED
