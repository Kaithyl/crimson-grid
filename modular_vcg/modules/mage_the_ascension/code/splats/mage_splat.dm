/datum/splat/mage
	abstract_type = /datum/splat/mage

	var/essence
	var/is_inverted = FALSE

	var/datum/subsplat/mage_faction/faction

	// Bitflags for the mage's complete paradigm
	var/paradigm

	// Resources
	var/quintessence = 0
	var/permanent_paradox = 0
	var/paradox = 0

	// All Mage actions and effects should be attatched to the owner's mind
	var/datum/mind/true_owner

	// Toggleable stance for staving off backlash
	var/datum/action/innate/delay_backlash/delay_backlash_action
	// Quint and WP expenditure for casting is in spell crafting instead of being a stance
	var/datum/action/innate/rote_builder/rote_builder_action

	var/list/datum/magick_rote/rotes
	// rote currently being cast
	var/datum/magick_rote/active_rote

	splat_priority = SPLAT_PRIO_MAGE

	//splat_traits = list(TRAIT_AWAKENED)

	// TODO: Allow embrace but lose mage splat. Add willpower option to die instead of getting embraced.
	incompatible_splats = list(/datum/splat/werewolf/shifter, /datum/splat/vampire/kindred)
	can_frenzy = FALSE

/datum/splat/mage/proc/set_active_rote(datum/magick_rote/rote)
	if (active_rote == rote)
		return
	var/datum/magick_rote/old_rote = active_rote
	active_rote = rote
	old_rote?.action?.refresh_state()
	rote?.action?.refresh_state()

// TODO: Add a standby mode where splat is attatched to body to allow possessing admin spawns to properly become a mage
/datum/splat/mage/on_gain()
	. = ..()
	if (owner.client)
		bind_splat_to_mind(owner)
	else
		RegisterSignal(owner, COMSIG_MOB_LOGIN, PROC_REF(bind_splat_to_mind))
		RegisterSignal(owner, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED, PROC_REF(bind_splat_to_mind))

	adjust_quintessence(owner.st_get_stat(STAT_AVATAR))

/datum/splat/mage/on_lose_or_destroy()
	UnregisterSignal(owner, list(COMSIG_MOB_LOGIN, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED))
	. = ..()
	QDEL_NULL(rote_builder_action)
	QDEL_NULL(delay_backlash_action)

/datum/splat/mage/proc/bind_splat_to_mind(datum/source)
	SIGNAL_HANDLER
	UnregisterSignal(owner, list(COMSIG_MOB_LOGIN, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED))

	true_owner = owner.mind

	if (!rotes)
		rotes = list()
		rotes.len = MAGICK_MAX_ROTES

	if (!rote_builder_action)
		rote_builder_action = new(true_owner)
	rote_builder_action.Grant(owner)

	if (!delay_backlash_action)
		delay_backlash_action = new(true_owner)
	delay_backlash_action.Grant(owner)

/datum/splat/mage/willworker
	name = "Mage"
	id = SPLAT_WILLWORKER
	//desc = ""

/datum/splat/mage/technocrat
	name = "Technocrat"
	id = SPLAT_TECHNOCRAT
	//desc = ""

/mob/living/carbon/human/splat/mage/willworker
	auto_splats = list(/datum/splat/mage/willworker)

/mob/living/carbon/human/splat/mage/technocrat
	auto_splats = list(/datum/splat/mage/technocrat)
