/datum/quirk/darkpack/quantum_voyager
	name = "Quantum Voyager"
	ttrpg_sources = list(/datum/source_book/mta20 = 643)
	desc = "For some reason, the Avatar Storm that rages across the Gauntlet has no effect upon you. \
		When you reach across the Gauntlet, you never suffer any injury from the storm."
	value = -3
	mob_trait = TRAIT_QUANTUM_VOYAGER
	quirk_flags = QUIRK_HIDE_FROM_SCAN
	icon = FA_ICON_USER_ASTRONAUT
	allowed_splats = SPLAT_MAGES
	//gain_text = span_notice("...")
	//lose_text = span_notice("...")

/// Sorry technocrats, but stormwarden gets the "ward" version of the merit to split the 3 and 5 point cost

/datum/quirk/darkpack/stormwarden
	name = "Stormwarden"
	ttrpg_sources = list(/datum/source_book/mta3 = 295, /datum/source_book/mta20 = 643)
	desc = "Despite the fury of the Avatar Storm, some people remain immune. You can expand that protection \
		when crossing the Gauntlet to anyone that you desire to protect."
	value = -5
	mob_trait = TRAIT_STORMWARDEN
	quirk_flags = QUIRK_HIDE_FROM_SCAN
	icon = FA_ICON_USER_SHIELD
	allowed_splats = SPLAT_MAGES
	//gain_text = span_notice("...")
	//lose_text = span_notice("...")
