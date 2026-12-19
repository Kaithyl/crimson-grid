/// If the umbra is ever changed to not use umbral portals, the entire stepping sideways code needs to be reworked

// TODO: Add correspondence versions of both effects that allow targeting others
// TODO: Add the stormwarden merit

// for modularization, we avoid touching transfer_point.dm and instead manual search + cache
// when the function is first called
GLOBAL_LIST_EMPTY(umbral_transfer_points)
/proc/get_umbral_transfer_points()
	if (!length(GLOB.umbral_transfer_points))
		for (var/obj/transfer_point_vamp/umbral/point in world)
			GLOB.umbral_transfer_points += point
	return GLOB.umbral_transfer_points

// in M20 the protection effect is vague and was folded into the ritual for stepping sideways
// requiring atleast 10 minutes per gauntlet rating. this effect takes creative liberties
// considering that a mage should be able to ward themselves independently
/datum/rote_node/effect/storm_ward
	name = "Storm Ward (Self)"
	desc = "Protects your Avatar from being flayed by the Avatar Storm."
	tags = MAGICK_TAG_BUFF
	complexity = 5 // TODO: increase to 10
	min_success_cost = 1
	spheres = list(
		alist(
			SPHERE_SPIRIT = 3,
		),
	)

	// TODO: A duration provider node will be added. this will temporarily last for the scene
	inputs = new(
		in_act = MAGICK_PORT_TRIGGER
	)

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER
	)

// TODO: save the status effect returned by func, so that if magick is dispelled, it
// can clear that status effect. also change unique to multiple in the future
/datum/rote_node/effect/storm_ward/activate(datum/magick_context/context)
	var/mob/living/caster = context.caster
	if (caster)
		caster.apply_status_effect(/datum/status_effect/storm_ward)
	context.consume_successes(min_success_cost)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// TODO: possibly add linked_alert
// TODO: make rote_status_effect datum that holds the rote datum for handling detect magick caster
// or countermagick and move status effects into their own file
/datum/status_effect/storm_ward
	id = "storm_ward"
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = null
	duration = 1 SCENES
	show_duration = TRUE
	// should not have any mechanical effect besides being referenced by pierce_gauntlet
	tick_interval = STATUS_EFFECT_NO_TICK

// in M20 pg. 521, stepping sideways with your clothing no longer requires matter
// and instead increases diff +1, (+2 if bulky clothing)
// for simplicity, this goes with older rules that if you don't provide matter
// your clothes will fall off

/datum/rote_node/effect/pierce_gauntlet
	name = "Pierce Gauntlet (Self)"
	desc = "Step sideways into the Umbra. Atleast Matter 1 is required to bring your possessions. Without proper protection, your awakened Avatar will be rended by the Avatar Storm."
	tags = MAGICK_TAG_UTILITY
	min_success_cost = 1
	complexity = 3
	spheres = list(
		alist(
			SPHERE_SPIRIT = 3,
		),
		alist(
			SPHERE_SPIRIT = 3,
			SPHERE_MATTER = 1,
		),
	)

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER
	)

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER
	)

// TODO: Consume successes and check if enough successes match gauntlet rating
/datum/rote_node/effect/pierce_gauntlet/activate(datum/magick_context/context)
	var/mob/living/caster = context.caster
	if (!caster)
		return

	var/turf/origin = get_turf(caster)
	if (!origin)
		return

	var/in_umbra = SSmapping.level_trait(origin.z, ZTRAIT_BASETURF) == /turf/open/umbra
	var/obj/transfer_point_vamp/nearest = find_nearest_transfer_point(origin, !in_umbra)
	if (!nearest || !nearest.exit)
		to_chat(caster, span_warning("You cannot find a way through the Gauntlet here."))
		return

	var/obj/transfer_point_vamp/destination = nearest.exit
	var/moved_dir = get_dir(caster, nearest)
	var/turf/destination_turf = get_open_turf_in_dir(destination, moved_dir) || get_turf(destination)
	if (!destination_turf)
		return

	var/alist/rote_spheres = context.rote?.spheres
	if (!(rote_spheres?[SPHERE_MATTER] >= 1))
		caster.drop_everything(del_on_drop = FALSE, force = TRUE, del_if_nodrop = TRUE)

	for (var/atom/movable/moving as anything in caster.get_teleport_move_affected())
		moving.forceMove(destination_turf)

	playsound(nearest, 'modular_darkpack/modules/deprecated/sounds/portal_enter.ogg', 75, FALSE)
	playsound(destination, 'modular_darkpack/modules/deprecated/sounds/portal_enter.ogg', 75, FALSE)

	// TODO: implement stormwarden merit
	if (!caster.has_status_effect(/datum/status_effect/storm_ward))
		apply_avatar_storm(caster)

	context.consume_successes(min_success_cost)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

/datum/rote_node/effect/pierce_gauntlet/proc/find_nearest_transfer_point(turf/origin, want_exit)
	var/obj/transfer_point_vamp/nearest
	var/nearest_dist = INFINITY
	for (var/obj/transfer_point_vamp/point as anything in get_umbral_transfer_points())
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

// temporary, a copy of ash storm weather effect but as a hallucination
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
	// tile hallucination to fit the screen
	var/icon/tile = icon('icons/effects/weather_effects.dmi', "ash_storm")
	var/icon/tiled = icon(tile)
	for(var/x = 1 to FULLSCREEN_OVERLAY_RESOLUTION_X - 1)
		for(var/y = 1 to FULLSCREEN_OVERLAY_RESOLUTION_Y - 1)
			tiled.Blend(tile, ICON_OVERLAY, x * ICON_SIZE_X + 1, y * ICON_SIZE_Y + 1)
	icon = tiled

/datum/storyteller_roll/avatar_storm
	//bumper_text = "avatar storm"
	numerical = TRUE
	roll_output_type = ROLL_PRIVATE
	applicable_stats = list(STAT_ARETE)
	difficulty = 6

/datum/storyteller_roll/avatar_storm/calculate_used_dice(mob/living/roller, bonus = 0)
	. = ..()
	var/datum/splat/mage/mage_splat = get_mage_splat(roller)
	if (mage_splat)
		. += mage_splat.permanent_paradox
