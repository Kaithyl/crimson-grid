/*
 *	For general forces rotes:
 *	Magical damage translates to 2 levels of health/damage per success
 *	Damaging forces spells add 1 success die to final damage total
 */

// Fireball

/datum/rote_node/effect/fireball
	name = "Fireball"
	tags = MAGICK_TAG_DAMAGE
	min_success_cost = 2
	complexity = 2
	can_add_success = TRUE
	spheres = list(
		alist(
			SPHERE_FORCES = 3,
			SPHERE_PRIME = 2,
		),
	)

	var/in_origin = "in_origin"
	var/in_target = "in_target"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_origin = MAGICK_PORT_ORIGIN,
		in_target = MAGICK_PORT_TARGET,
	)

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER
	)

/datum/rote_node/effect/fireball/activate(datum/magick_context/context)

	// Temporary - TODO: Add getting + consuming successes handling to base _effect.dm
	var/successes = context.get_available_successes()
	if (!successes || successes < min_success_cost)
		return

	var/origin = context.get_value(in_origin)
	var/target = context.get_value(in_target)

	if (!origin || !target)
		return

	var/obj/projectile/magic/fireball/projectile = new(origin)
	projectile.firer = context.caster
	projectile.aim_projectile(target, origin)
	projectile.set_homing_target(target)
	projectile.can_hit_turfs = TRUE

	/*
	 * TODO: If origin is also the caster, scale this based on Dexterity + Athletics/Firearms?
	 * however, according to (M20, page 543) the caster can just create the fireball on the target when
	 * in line of sight without using correspondence, so with the added nerf for requiring correspondence
	 * to teleport a fireball directly on a target giving it perfect accuracy/homing seems like a fair trade-off
	 */
	// removes all inaccuracy within line of sight distance
	projectile.homing_turn_speed = 360
	// accuracy formula: clamp(accurate_range - (accuracy_falloff * distance), 5, 100)
	projectile.accurate_range = 100 + 7 * MAGICK_LINE_OF_SIGHT_DISTANCE
	projectile.spread = 0
	projectile.homing_inaccuracy_min = 0
	projectile.homing_inaccuracy_max = 0

	// apply successes
	projectile.damage = 2 * (successes + 1) TTRPG_DAMAGE
	projectile.damage_type = AGGRAVATED
	projectile.exp_heavy = max(0, successes - 4)
	projectile.exp_light = clamp(successes - 1, 0, 4)
	projectile.exp_fire = clamp(successes - 1, 0, 3)
	projectile.exp_flash = clamp(successes, 1, 5)

	projectile.fire()
	context.consume_successes(successes)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// Lightning Bolt

/datum/rote_node/effect/lightningbolt
	name = "Lightning Bolt"
	tags = MAGICK_TAG_DAMAGE
	min_success_cost = 2
	complexity = 2
	can_add_success = TRUE
	spheres = list(
		alist(
			SPHERE_FORCES = 3,
			SPHERE_PRIME = 2,
		),
	)

	var/in_origin = "in_origin"
	var/in_target = "in_target"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_origin = MAGICK_PORT_ORIGIN,
		in_target = MAGICK_PORT_TARGET,
	)

	outputs = new(
		out_act = MAGICK_PORT_TRIGGER
	)

/datum/rote_node/effect/lightningbolt/activate(datum/magick_context/context)
	var/successes = context.get_available_successes()
	if (!successes || successes < min_success_cost)
		return

	var/origin = context.get_value(in_origin)
	var/target = context.get_value(in_target)

	if (!origin || !target)
		return

	var/obj/projectile/magic/aoe/lightning/projectile = new(origin)
	projectile.firer = context.caster
	projectile.aim_projectile(target, origin)
	projectile.set_homing_target(target)
	projectile.can_hit_turfs = TRUE

	projectile.homing_turn_speed = 360
	projectile.accurate_range = 100 + 7 * MAGICK_LINE_OF_SIGHT_DISTANCE
	projectile.spread = 0
	projectile.homing_inaccuracy_min = 0
	projectile.homing_inaccuracy_max = 0

	// apply successes
	projectile.damage = 2 * (successes + 1) TTRPG_DAMAGE
	projectile.damage_type = AGGRAVATED
	// tesla_zap only uses zap_range for the first jump. each recursive jump instead
	// uses a hardcoded next_range of 5 (living) / 7 (silicons) and keeps chaining
	// while power >= cutoff (1e3), so keep the power low so the chain dies out fast
	// TODO: Make lightning child class that only overrides tesla zap
	projectile.zap_power = 1000 + 500 * successes
	projectile.zap_range = clamp(successes - 1, 1, 2)
	projectile.zap_flags = ZAP_MOB_DAMAGE | ZAP_LOW_POWER_GEN
	if (successes >= 4)
		projectile.zap_flags |= ZAP_OBJ_DAMAGE

	projectile.fire()
	context.consume_successes(successes)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// Create Fire

/datum/rote_node/effect/createfire
	name = "Create Fire"
	desc = "Magnifies and transmutes the ambient energy in the environment into fire."
	tags = MAGICK_TAG_UTILITY
	min_success_cost = 1
	complexity = 2
	can_add_success = TRUE
	spheres = list(
		alist(
			SPHERE_FORCES = 3,
		)
	)

	var/in_turfs = "in_turfs"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_turfs = alist("name" = "Target(s) (Atom, Origin)", "type" = MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_SINGLE_OR_LIST | MAGICK_DATATYPE_FLAG_ORIGIN),
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
	)

/datum/rote_node/effect/createfire/activate(datum/magick_context/context)
	var/successes = context.get_available_successes()
	if (!successes)
		return

	var/atom_values = context.get_value(in_turfs)
	if (!atom_values)
		return

	// TODO: Clean this up once list behavior is enforced
	// Get all ATOMS in list
	var/list/atoms = list()
	if (islist(atom_values))
		for (var/entry in atom_values)
			var/atom/target
			if (istype(entry, /datum/magick_value))
				var/datum/magick_value/value = entry
				if (istype(value.value, /atom))
					target = value.value
			else if (istype(entry, /atom))
				target = entry
			if (target)
				atoms += target
	else if (istype(atom_values, /datum/magick_value))
		var/datum/magick_value/value = atom_values
		if (istype(value.value, /atom))
			atoms += value.value
	else if (istype(atom_values, /atom))
		atoms += atom_values

	if (!length(atoms))
		return

	// Allocate at least the user-configured min_success (or 1) to potency, the rest for targets
	var/datum/rote_node_data/data = context.get_node_data()
	var/potency_successes = max(1, data?.min_success || 0)
	var/budget = max(0, successes - potency_successes)

	// Turfs scale exponentially (5^(succceses-1)
	// Obj/Mobs consume 1 success per
	// M20 RAI
	var/turf_successes = 0
	var/turf_capacity = 0
	var/turfs_seen = 0

	var/list/turfs = list()
	var/list/mobs = list()
	var/list/objs = list()

	for (var/atom/target as anything in atoms)
		if (isturf(target))
			turfs_seen++
			while (turf_capacity < turfs_seen && budget >= 1)
				budget--
				turf_successes++
				turf_capacity = 5 ** (turf_successes - 1)
			if (turf_capacity >= turfs_seen)
				turfs += target
		else if (isliving(target))
			if (budget >= 1)
				budget--
				mobs += target
		else if (isobj(target))
			if (budget >= 1)
				budget--
				objs += target

	// Leftover successes go back to potency
	potency_successes = min(potency_successes + budget, 5)

	// Turf potency maxes at 30
	var/potency = 5 + 5 * (potency_successes - 1)
	// Fire status effect potency maxes at 20
	var/fire_stacks = min(4 * (potency_successes - 1), MAX_FIRE_STACKS)
	var/fire_temperature = 800 + 425 * (potency_successes - 1) // source i made it up

	if (context.debug)
		to_chat(context.caster, span_info("DEBUG: [name] turfs [length(turfs)], mobs [length(mobs)], objs [length(objs)], remaining budget [budget], potency [potency], mob fire stacks [fire_stacks], obj temp [fire_temperature]"))

	// give turf fire radiate outward effect
	if (length(turfs))
		INVOKE_ASYNC(src, PROC_REF(apply_fire_turfs), turfs, potency, context)
	// ignite mobs/objs directly
	for (var/mob/living/mob in mobs)
		mob.adjust_fire_stacks(fire_stacks)
		mob.ignite_mob()
	for (var/obj/object in objs)
		object.fire_act(fire_temperature, 100)

	// Consume the successes actually used
	context.consume_successes(potency_successes + (successes - 1 - budget))
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

/datum/rote_node/effect/createfire/proc/apply_fire_turfs(list/turfs, power, datum/magick_context/context)
	for (var/turf/target in turfs)
		target.ignite_turf(power)
		sleep(1)
