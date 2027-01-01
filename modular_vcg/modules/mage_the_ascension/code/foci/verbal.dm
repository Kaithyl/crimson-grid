/datum/magick_focus/verbal
	abstract_type = /datum/magick_focus/verbal

	// Placeholders until I can find a good mouth sprite
	icon = 'icons/obj/medical/organs/organs.dmi'
	icon_state = "tongue"
	//icon = 'icons/mob/effects/talk.dmi'
	//icon_state = "default0"

	complexity = 3
	cast_time = 1 SECONDS
	timed_action_flags = IGNORE_USER_LOC_CHANGE | IGNORE_HELD_ITEM

	var/required_language

/datum/magick_focus/verbal/can_use(mob/user, list/props)
	if(required_language && !user.has_language(required_language, SPOKEN_LANGUAGE))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_MUTE) || HAS_TRAIT(user, TRAIT_SILENCED))
		return FALSE
	return TRUE

/datum/magick_focus/verbal/verbal_short
	name = "Verbal Action (Short)"
	paradigms = PARADIGM_ALL
	desc = "A short sentence or phrase."

/datum/magick_focus/verbal/verbal_long
	name = "Verbal Action (Long)"
	paradigms = PARADIGM_ALL
	desc = "A lengthy invocation requiring 50 characters or more."
	var/min_length = 50
	complexity = 5

/datum/magick_focus/verbal/verbal_long/can_use(mob/user, list/props)
	if (length(props) > 0 && lentext(props[1]) > min_length)
		return ..()
	return FALSE
