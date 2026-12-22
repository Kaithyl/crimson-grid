/datum/rote_node/focus/item
	abstract_type = /datum/rote_node/focus/item

	inputs = alist(
		in_act = MAGICK_PORT_TRIGGER,
	)
	outputs = alist(
		out_act = MAGICK_PORT_TRIGGER,
	)

/datum/rote_node/focus/item/proc/get_held_item(mob/caster)
	var/datum/magick_focus/item/item_focus = focus
	if (!item_focus)
		return null
	for (var/obj/item/held_item in caster.get_active_handset_items())
		if (istype(held_item, item_focus.item_type))
			return held_item
	return null

/datum/rote_node/focus/item/perform(datum/magick_context/context)
	var/mob/caster = context.caster
	if (!caster)
		return

	var/obj/item/held_item = get_held_item(caster)
	if (!held_item)
		return

	caster.visible_message(
		span_notice("[caster] waves \the [held_item] in a practiced motion."),
		span_notice("You wave \the [held_item] in a practiced motion.")
	)

/datum/rote_node/focus/item/on_interrupted(datum/magick_context/context, elapsed, total)
	if (total <= 0 || elapsed < total * 0.3)
		return

	var/mob/caster = context.caster
	if (!caster)
		return

	var/obj/item/held_item = get_held_item(caster)
	if (!held_item)
		return

	caster.visible_message(
		span_warning("[caster]'s motion with \the [held_item] falters."),
		span_warning("Your motion with \the [held_item] falters.")
	)

/datum/rote_node/focus/item/wand
	focus_type = /datum/magick_focus/item/mystic_tool/wand
