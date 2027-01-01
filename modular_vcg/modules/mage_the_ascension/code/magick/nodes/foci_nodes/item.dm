/datum/rote_node/focus/item
	abstract_type = /datum/rote_node/focus/item
	focus_type = /datum/magick_focus/item

	name = "Focus: Item"

	var/in_focus = "in_focus"
	var/in_target = "in_target"

	inputs = alist(
		in_act = MAGICK_PORT_TRIGGER,
		in_focus = MAGICK_PORT_STRING_REQUIRED("Focus Type", null, TRUE),
		in_target = alist("name" = "Target", "type" = MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_SINGLE, "optional" = TRUE),
	)
	outputs = alist(
		out_act = MAGICK_PORT_TRIGGER,
	)

/datum/rote_node/focus/item/New()
	. = ..()
	// modify in_focus drop down menu with names of all valid foci
	var/alist/whitelist = alist()
	for (var/focus_path in GLOB.magick_foci)
		var/datum/magick_focus/focus = GLOB.magick_foci[focus_path]
		if (!istype(focus, focus_type))
			continue
		whitelist[focus.name] = "[focus_path]"
	inputs[in_focus]["whitelist"] = whitelist

/datum/rote_node/focus/item/get_focus(datum/magick_context/context)
	var/focus_path = context.get_value(in_focus)
	if (!focus_path)
		return null
	return GLOB.magick_foci[text2path(focus_path)]

/datum/rote_node/focus/item/proc/get_held_item(mob/caster, datum/magick_focus/item/item_focus)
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

	var/datum/magick_focus/item/item_focus = get_focus(context)
	var/obj/item/held_item = get_held_item(caster, item_focus)
	if (!held_item)
		return

	var/atom/target = context.get_value(in_target)

	var/penalty = MAGE_PARADIGM_PENALTY(item_focus.paradigms, context.mage_splat?.paradigm || NONE)
	if (penalty < MAGICK_DIFF_NONPERSONAL_PARADIGM_INSTRUMENT)
		item_focus.perform_message_proficient(caster, held_item, target)
	else if (penalty >= MAGICK_DIFF_NONPERSONAL_INSTRUMENT)
		item_focus.perform_message_bad(caster, held_item, target)
	else
		item_focus.perform_message(caster, held_item, target)

/datum/rote_node/focus/item/on_interrupted(datum/magick_context/context, elapsed, total)
	if (total <= 0 || elapsed < total * 0.3)
		return

	var/mob/caster = context.caster
	if (!caster)
		return

	var/datum/magick_focus/item/item_focus = get_focus(context)
	var/obj/item/held_item = get_held_item(caster, item_focus)
	if (!held_item)
		return

	item_focus.interrupt_message(caster, held_item)

/datum/rote_node/focus/item/standard
	focus_type = /datum/magick_focus/item/standard

	name = "Focus: Item (Standard)"
