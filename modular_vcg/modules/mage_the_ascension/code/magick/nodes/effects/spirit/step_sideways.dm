/// If Umbra is changed to not use umbral portals, this will break

// TODO: Add correspondence versions of both effects that allow targeting others
// TODO: Add the stormwarden merit

// for modularization, we avoid touching transfer_point.dm and instead manual search + cache
// when the function is first called
GLOBAL_LIST_EMPTY(umbra_transfer_points)
/proc/get_umbra_transfer_points()
	if (!length(GLOB.umbra_transfer_points))
		for (var/obj/transfer_point_vamp/umbral/point in world)
			GLOB.umbra_transfer_points += point
	return GLOB.umbra_transfer_points

// in M20 pg. 521, stepping sideways with your clothing no longer requires matter
// and instead increases diff +1, (+2 if bulky clothing)
// for simplicity, this uses the older rules

/datum/rote_node/effect/pierce_gauntlet
	name = "Pierce Gauntlet"
	desc = "Step sideways into the Umbra with others. Matter 2 is required to bring non-living possessions. Without proper protection, those with awakened Avatars will be rended by the Avatar Storm."
	tags = MAGICK_TAG_UTILITY
	min_success_cost = 1
	complexity = 5
	spheres = list(
		alist(
			SPHERE_SPIRIT = 3,
			SPHERE_LIFE = 3,
		),
		alist(
			SPHERE_SPIRIT = 3,
			SPHERE_LIFE = 3,
			SPHERE_MATTER = 2,
		),
	)

	var/in_targets = "in_targets"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_targets = alist("name" = "Target(s) (Atom, Origin)", "type" = MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_SINGLE_OR_LIST | MAGICK_DATATYPE_FLAG_ORIGIN),
	)

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER
	)

/datum/rote_node/effect/pierce_gauntlet/activate(datum/magick_context/context)
	var/mob/living/caster = context.caster
	if (!caster)
		return

	var/datum/magick_value/target_value = context.get(in_targets)
	if (!target_value)
		return

	var/alist/rote_spheres = context.rote?.spheres
	var/has_matter = rote_spheres?[SPHERE_MATTER] >= 2

	var/list/targets = target_value.get_types(/atom/movable)

	// if a single target in the list has the stormwarden merit, it protects everyone
	var/storm_immune = FALSE
	for (var/atom/movable/target as anything in targets)
		if (isliving(target) && HAS_TRAIT(target, TRAIT_STORMWARDEN))
			storm_immune = TRUE
			break

	for (var/atom/movable/target as anything in targets)
		// Non-carbon and vampires cannot cross without Matter 2, unless they are the caster
		if (!has_matter && target != caster && (!iscarbon(target) || get_vampire_splat(target)))
			continue
		if (!context.consume_successes(min_success_cost, target.get_gauntlet_rating(), TRUE))
			continue
		step_sideways(context, target, storm_immune)

	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

/datum/rote_node/effect/pierce_gauntlet_self
	parent_type = /datum/rote_node/effect/pierce_gauntlet
	name = "Pierce Gauntlet (Self)"
	desc = "Step sideways into the Umbra. Matter 2 is required to bring your possessions. Without proper protection, your awakened Avatar will be rended by the Avatar Storm."
	tags = MAGICK_TAG_UTILITY
	min_success_cost = 1
	complexity = 3
	spheres = list(
		alist(
			SPHERE_SPIRIT = 3,
		),
		alist(
			SPHERE_SPIRIT = 3,
			SPHERE_MATTER = 2,
		),
	)

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER
	)

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER
	)

/datum/rote_node/effect/pierce_gauntlet_self/activate(datum/magick_context/context)
	var/mob/living/caster = context.caster
	if (!caster)
		return

	var/alist/rote_spheres = context.rote?.spheres
	var/has_matter = rote_spheres?[SPHERE_MATTER] >= 2

	if (!context.consume_successes(min_success_cost, caster.get_gauntlet_rating(), TRUE))
		return

	if (!step_sideways(caster, context))
		return
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

/datum/rote_node/effect/pierce_gauntlet/proc/step_sideways(datum/magick_context/context, atom/movable/target, storm_immune = FALSE)
	var/turf/origin = get_turf(target)
	if (!origin)
		return FALSE

	var/is_umbra = SSmapping.level_trait(origin.z, ZTRAIT_BASETURF) == /turf/open/umbra
	var/obj/transfer_point_vamp/nearest = find_nearest_transfer_point(origin, !is_umbra)
	if (!nearest || !nearest.exit)
		if (isliving(target))
			to_chat(target, span_warning("You cannot find a way through the Gauntlet here."))
		return FALSE

	var/obj/transfer_point_vamp/destination = nearest.exit
	var/moved_dir = get_dir(target, nearest)
	var/turf/destination_turf = get_open_turf_in_dir(destination, moved_dir) || get_turf(destination)
	if (!destination_turf)
		return FALSE

	if (isliving(target))
		var/mob/living/mob = target
		if (rote_spheres?[SPHERE_MATTER] >= 2)
			// fera keep their inv unless they have the undedicated flaw
			if (!get_shifter_splat(mob) || mob.has_quirk(/datum/quirk/darkpack/undedicated))
				mob.drop_everything(del_on_drop = FALSE, force = TRUE, del_if_nodrop = TRUE)

		if (!storm_immune)
			if (!(target.has_status_effect(/datum/status_effect/storm_ward) || HAS_TRAIT(target, TRAIT_QUANTUM_VOYAGER) || HAS_TRAIT(target, TRAIT_STORMWARDEN)))
				apply_avatar_storm(living_target)

	target.forceMove(destination_turf)

	playsound(nearest, 'modular_darkpack/modules/deprecated/sounds/portal_enter.ogg', 75, FALSE)
	playsound(destination, 'modular_darkpack/modules/deprecated/sounds/portal_enter.ogg', 75, FALSE)

	return TRUE

// TODO: handle in rust-g
/datum/rote_node/effect/pierce_gauntlet/proc/find_nearest_transfer_point(turf/origin, want_exit)
	var/obj/transfer_point_vamp/nearest
	var/nearest_dist = INFINITY
	for (var/obj/transfer_point_vamp/point as anything in get_umbra_transfer_points())
		if (!point.exit)
			continue
		// want_exit: base-map exits; otherwise the visible umbral portals
		if (want_exit != istype(point, /obj/transfer_point_vamp/umbral/exit))
			continue
		var/dist = get_dist(origin, point) + abs(origin.z - point.z) * MAGICK_Z_LEVEL_PENALTY
		if (dist < nearest_dist)
			nearest_dist = dist
			nearest = point
	return nearest

/datum/rote_node/effect/pierce_gauntlet/proc/apply_avatar_storm(mob/living/player)
	to_chat(player, span_userdanger("A chorus of screams and shattering glass reverberate through you as you are flayed by the storm!"))

	player.apply_status_effect(/datum/status_effect/avatar_storm_hallucination)

	var/datum/storyteller_roll/avatar_storm/roll = new()
	var/successes = roll.st_roll(player, player)
	if (successes > 0)
		player.adjust_agg_loss(successes TTRPG_DAMAGE)

/datum/storyteller_roll/avatar_storm
	bumper_text = "avatar storm"
	numerical = TRUE
	roll_output_type = ROLL_FLAG_ROLLER
	applicable_stats = list(STAT_ARETE)
	difficulty = 6

/datum/storyteller_roll/avatar_storm/using_dice(mob/living/roller, bonus = 0)
	. = ..()
	var/datum/splat/mage/mage_splat = get_mage_splat(roller)
	if (mage_splat)
		. += mage_splat.permanent_paradox

// copy of the ash storm weather effect
/datum/status_effect/avatar_storm_hallucination
	id = "avatar_storm_hallucination"
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = null
	duration = 3 SECONDS
	tick_interval = STATUS_EFFECT_NO_TICK
	var/list/obj/effect/abstract/particle_holder/storm_particles
	var/datum/looping_sound/active_outside_ashstorm/storm_sound

/datum/status_effect/avatar_storm_hallucination/on_apply()
	if(!owner.client)
		return FALSE

	owner.overlay_fullscreen(id, /atom/movable/screen/fullscreen/avatar_storm)

	storm_particles = list(
		new /obj/effect/abstract/particle_holder(owner, /particles/weather/ash_storm, PARTICLE_ATTACH_MOB),
		new /obj/effect/abstract/particle_holder(owner, /particles/weather/ash_storm/embers, PARTICLE_ATTACH_MOB),
	)

	for(var/obj/effect/abstract/particle_holder/holder as anything in storm_particles)
		var/particles/weather/particle_effect = holder.particles
		particle_effect.animate_severity(0.8, -1)

	storm_sound = new(owner, start_immediately = TRUE, _direct = TRUE, _skip_starting_sounds = TRUE)

	return TRUE

/datum/status_effect/avatar_storm_hallucination/on_remove()
	owner.clear_fullscreen(id)
	QDEL_LIST(storm_particles)
	storm_particles = null
	if(storm_sound)
		QDEL_NULL(storm_sound)

/atom/movable/screen/fullscreen/avatar_storm
	icon = 'icons/effects/weather_effects.dmi'
	icon_state = "ash_storm"
	screen_loc = "WEST,SOUTH to EAST,NORTH"
	layer = FULLSCREEN_LAYER
	plane = FULLSCREEN_PLANE
	alpha = 100
	needs_offsetting = FALSE

/atom/movable/screen/fullscreen/avatar_storm/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	// tile hallucination to fit player screen
	var/icon/tile = icon('icons/effects/weather_effects.dmi', "ash_storm")
	var/icon/tiled = icon(tile)
	for(var/x = 1 to FULLSCREEN_OVERLAY_RESOLUTION_X - 1)
		for(var/y = 1 to FULLSCREEN_OVERLAY_RESOLUTION_Y - 1)
			tiled.Blend(tile, ICON_OVERLAY, x * ICON_SIZE_X + 1, y * ICON_SIZE_Y + 1)
	icon = tiled
