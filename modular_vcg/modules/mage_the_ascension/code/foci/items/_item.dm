/datum/magick_focus/item/
	abstract_type = /datum/magick_focus/item/

	timed_action_flags = IGNORE_USER_LOC_CHANGE

	var/item_type

	// Items that can be used as substitute at +1 diff
	var/list/substitute_types

/datum/magick_focus/item/standard
	abstract_type = /datum/magick_focus/item/standard
	complexity = 5
	cast_time = 1 TURNS

// /datum/magick_focus/item/get_action_flags(mob/user)
	// TODO: implement add IGNORE_HELD_ITEM, but only if caster has Ambidextrous merit

/datum/magick_focus/item/can_use(mob/user)
	for (var/obj/item/I in user.get_active_handset_items())
		if (istype(I, item_type))
			return TRUE
	return FALSE

/datum/magick_focus/item/proc/perform_message_proficient(mob/caster, obj/item/held_item, atom/target = null)
	var/target_text = target ? " on [target]" : ""
	caster.visible_message(
		span_notice("[caster] uses \the [held_item][target_text] in a practiced motion."),
		span_notice("You use \the [held_item][target_text] in a practiced motion.")
	)

/datum/magick_focus/item/proc/perform_message(mob/caster, obj/item/held_item, atom/target = null)
	var/target_text = target ? " on [target]" : ""
	caster.visible_message(
		span_notice("[caster] uses \the [held_item][target_text]."),
		span_notice("You use \the [held_item][target_text].")
	)

/datum/magick_focus/item/proc/perform_message_bad(mob/caster, obj/item/held_item, atom/target = null)
	var/target_text = target ? " on [target]" : ""
	caster.visible_message(
		span_notice("[caster] awkwardly uses \the [held_item][target_text]."),
		span_notice("You awkwardly use \the [held_item][target_text].")
	)

/datum/magick_focus/item/proc/interrupt_message(mob/caster, obj/item/held_item, atom/target = null)
	var/target_text = target ? " toward [target]" : ""
	caster.visible_message(
		span_warning("[caster]'s motion with \the [held_item][target_text] falters."),
		span_warning("Your motion with \the [held_item][target_text] falters.")
	)
