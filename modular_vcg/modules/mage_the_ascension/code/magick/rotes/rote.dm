/// Partial implementation split across rote.dm and rote_data.dm
/datum/magick_rote
	var/name
	var/desc

	var/datum/action/innate/rote/action

	// Compressed rote json using lz-string uri-safe
	var/rote_code

	// Sphere requirements to cast this rote
	var/alist/spheres
	// Skill requirements to cast this rote
	var/alist/skills
	// Paradigm requirements to cast this rote
	var/paradigm = NONE
	// Highest sphere dots used by this rote
	var/highest_sphere

	/// Casting

	// context of current spell requiring instruments
	var/datum/magick_context/active_context
	// Tile preview images shown to the caster while targeting
	var/list/preview_images

	// TODO: Make this clickable icons on the action to toggle on/off
	var/willpower_auto_success = FALSE
	var/quint_diff_reduction = 0

	var/expected_success_cost = 0
	var/expected_quint_cost = 0

	// Total complexity cost of the rote
	var/complexity = 0

/datum/magick_rote/Destroy()
	if (action)
		action.rote = null
		action = null
	clear()
	return ..()

/datum/magick_rote/proc/clear()
	init_call_stack = null
	rote_graph = null
	rote_graph_reverse = null
	node_data = null
	node_ids = null
	init_port_values = null
	preview_images = null

// Whether the cast is suspended waiting for the caster to pick a target
/datum/magick_rote/proc/is_awaiting_target()
	return ROTE_IS_CASTING(src) && active_context.status == ROTE_SUSPENDED

// The suspended node is always re-queued at the front of the stack
/datum/magick_rote/proc/get_awaiting_target_node()
	if (!is_awaiting_target() || !length(active_context.call_stack))
		return null
	var/alist/task = active_context.call_stack[1]
	return task["id"]

/datum/magick_rote/proc/count_remaining_targets()
	if (!ROTE_IS_CASTING(src))
		return 0
	var/count = 0
	for (var/alist/task as anything in active_context.call_stack)
		var/node_id = task["id"]
		var/datum/rote_node/source/node = get_node(node_id)
		if (!istype(node) || !isnull(active_context.read(node_id, node.out_value)))
			continue
		if (node.requires_user_input(active_context, node_id))
			count++
	return count

/datum/magick_rote/proc/show_target_previews(mob/caster, turf/mouse_turf, atom/hovered_atom)
	clear_target_previews(caster)
	var/node_id = get_awaiting_target_node()
	if (isnull(node_id))
		return
	var/datum/rote_node/source/node = get_node(node_id)
	if (!istype(node))
		return
	var/atom/origin = node.get_preview_origin(caster, mouse_turf, hovered_atom)
	if (!origin)
		return
	node.show_target_preview(src, active_context, node_id, caster, origin)

/datum/magick_rote/proc/clear_target_previews(mob/caster)
	if (!length(preview_images))
		return
	if (caster?.client)
		caster.client.images -= preview_images
	preview_images = null

// temp
/datum/magick_rote/proc/get_requirement_failure(mob/living/user)
	if (!user)
		return "invalid caster"
	for (var/sphere as anything in spheres)
		var/have = user.st_get_stat(ALL_SPHERES[sphere])
		if (have < spheres[sphere])
			return "requires [sphere] [spheres[sphere]] (you have [have])"
	for (var/skill as anything in skills)
		var/have = user.mind?.get_skill_level(skill) || SKILL_LEVEL_NONE
		if (have < skills[skill])
			var/datum/skill/skill_ref = GetSkillRef(skill)
			return "requires [skill_ref?.name || "[skill]"] [skills[skill]] (you have [have])"
	var/datum/splat/mage/mage_splat = get_mage_splat(user)
	var/user_paradigm = mage_splat?.paradigm || NONE
	if (paradigm && !(user_paradigm & paradigm))
		return "paradigm flags do not match [user_paradigm], [paradigm]"
	return null

/datum/magick_rote/proc/pre_cast(mob/clicker)
	var/datum/splat/mage/mage_splat = get_mage_splat(clicker)

	if (!mage_splat)
		return FALSE

	var/failure = get_requirement_failure(clicker)
	if (failure)
		to_chat(clicker, span_warning("You cannot cast [name]: [failure]."))
		return FALSE

	var/alist/init_port_values = copy_init_port_values()

	push_promises(init_port_values, clicker)

	var/datum/magick_context/context = new(copy_init_call_stack(), init_port_values)
	context.caster = clicker
	context.mage_splat = mage_splat
	context.willpower_auto_success = willpower_auto_success
	context.quint_diff_reduction = quint_diff_reduction

	// Pass precompiled execution data by ref
	context.rote = src

	// TEMP
	context.debug = TRUE

	// TEMP - Lock casting to this rote until arete has been rolled
	active_context = context
	mage_splat.set_active_rote(src)
	action?.build_all_button_icons(UPDATE_BUTTON_OVERLAY)

	return resume_cast(context)

/datum/magick_rote/proc/push_promises(alist/port_values, mob/clicker)
	for (var/node_id as anything in get_node_ids())
		var/datum/rote_node/node = get_node(node_id)
		if (!node)
			continue
		for (var/port_key as anything in node.inputs)
			// If port is connected to input, skip
			if (input_connected(node_id, port_key))
				continue
			// If port has another value, skip
			if (!isnull(port_values[node_id]?[port_key]))
				continue
			var/alist/def = node.inputs[port_key]
			switch(def["promise"])
				if ("caster")
					preload_port_values(port_values, node_id, port_key, clicker, def["type"])
				// Should be set dynamically rather than at the start of casting
				//if ("caster_dir")
				//	preload_port_values(port_values, node_id, port_key, caster?.dir || NORTH, def["type"])

// Helper proc for preloading port values
/datum/magick_rote/proc/preload_port_values(alist/port_values, node_id, port, value, type_flags)
	var/alist/node_values = port_values[node_id]
	if (node_values == null)
		node_values = new()
		port_values[node_id] = node_values
	node_values[port] = new /datum/magick_value(value, type_flags)
