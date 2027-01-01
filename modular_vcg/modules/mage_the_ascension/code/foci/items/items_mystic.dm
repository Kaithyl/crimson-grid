/datum/magick_focus/item/standard/mystic_tool/
	abstract_type = /datum/magick_focus/item/standard/mystic_tool/
	paradigms = PARADIGM_MYSTIC

/datum/magick_focus/item/standard/mystic_tool/wand
	name = "Wand"
	item_type = list(/obj/item/staff, /obj/item/gun/magic/staff)
	icon = 'icons/obj/weapons/guns/magic.dmi'
	icon_state = "staff"

	complexity = 10 //temp

/datum/magick_focus/item/standard/mystic_tool/wand/perform_message_proficient(mob/caster, obj/item/held_item, atom/target = null)
	var/target_text = target ? " at [target]" : ""
	caster.visible_message(
		span_notice("[caster] waves \the [held_item][target_text] in a practiced motion."),
		span_notice("You wave \the [held_item][target_text] in a practiced motion.")
	)

/datum/magick_focus/item/standard/mystic_tool/wand/perform_message(mob/caster, obj/item/held_item, atom/target = null)
	var/target_text = target ? " at [target]" : ""
	caster.visible_message(
		span_notice("[caster] waves \the [held_item][target_text]."),
		span_notice("You wave \the [held_item][target_text].")
	)

/datum/magick_focus/item/standard/mystic_tool/wand/perform_message_bad(mob/caster, obj/item/held_item, atom/target = null)
	var/target_text = target ? " at [target]" : ""
	caster.visible_message(
		span_notice("[caster] awkwardly waves \the [held_item][target_text]."),
		span_notice("You awkwardly wave \the [held_item][target_text].")
	)

/datum/magick_focus/item/standard/mystic_tool/spellbook
	name = "Inscribed Book"
	// TEMP - TODO: Should work for generic books too
	item_type = /obj/item/path_spellbook
	icon = 'modular_darkpack/modules/paths/icons/paths.dmi'
	icon_state = "spellbook_unfinished"

/datum/magick_focus/item/standard/mystic_tool/chalice
	name = "Chalice"
	// TODO: Add item_types and this works with gold cups as well
	item_type = /obj/item/reagent_containers/cup/glass/trophy/silver_cup
	icon = 'icons/obj/drinks/bottles.dmi'
	icon_state = "silver_cup"

// TODO - Split this with Athame with different names between wiccans, hermetics and dreamspeakers
/datum/magick_focus/item/standard/mystic_tool/dagger
	name = "Dagger"
	// TODO: Add multiple item_types
	item_type = /obj/item/occult_artifact/werewolf/klaive
	icon = 'modular_darkpack/modules/werewolf_the_apocalypse/icons/weapons/weapons.dmi'
	icon_state = "klaive"
