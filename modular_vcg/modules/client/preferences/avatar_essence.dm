/datum/preference/choiced/avatar_essence
	savefile_identifier = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_SECONDARY_FEATURES
	priority = PREFERENCE_PRIORITY_WORLD_OF_DARKNESS

	savefile_key = "avatar_essence"
	main_feature_name = "Essence"

	must_be_accessible = TRUE

	//must_have_relevant_trait = TRUE
	//relevant_inherent_trait =

/datum/preference/choiced/avatar_essence/init_possible_values()
	return list(
		"Questing", "Dynamic", "Static", "Entropic"
	)

/datum/preference/choiced/avatar_essence/apply_to_human(mob/living/carbon/human/target, value)
	var/datum/splat/mage/mage_splat = get_mage_splat(target)
	if (mage_splat)
		mage_splat.essence = value

/datum/preference/choiced/avatar_essence/is_accessible(datum/preferences/preferences)
	. = ..()
	var/datum/splat/splat_path = preferences.read_preference(/datum/preference/choiced/splats)
	if(ispath(splat_path) && (splat_path::id in SPLAT_MAGES))
		return TRUE
	return FALSE
