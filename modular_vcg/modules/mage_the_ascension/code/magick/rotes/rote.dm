/datum/magick_rote
	var/name
	var/desc

	var/datum/action/innate/rote/action

	// Compressed rote json using lz-string uri-safe
	var/rote_code

	// Sphere requirements to cast this rote
	var/alist/spheres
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

	/*
	 *	Compiled rote data
	 */
	var/datum/rote_data/rote_data
	// alist<node_id, alist<port_key, magick_value>>
	var/alist/port_values = new()

	/*	ROTE_EXECUTION_DATA = list<alist<"id" = node_id, "scope" = magick_scope, "success" = successes allocated>>
	 *	Execution signals are breadth-first and go to the back
	 *	Data updates are depth-first and go to the front
	 */
	var/list/activation_list

// Write once read many data to prevent future people working on nodes from accidentally altering rotes
// via mutation during execution, because byond doesn't have constants set at execution time.
// This avoids sending lists or copying them by using callbacks instead
// If for some reason this produces too much CPU overhead, move these back into magick_rote
/datum/rote_data
	// alist <node_id, alist<output_port_key, list<list(out_port_key, in_port_key, child_node_id)>>>
	var/alist/rote_graph
	// alist <node_id, alist<input_port_key, list<list(out_port_key, in_port_key, source_node_id)>>>
	var/alist/rote_graph_reverse
	// alist <node_id, /datum/rote_node_data>
	var/alist/node_data

/datum/rote_data/New(alist/rote_graph, alist/rote_graph_reverse, alist/node_data)
	src.rote_graph = rote_graph
	src.rote_graph_reverse = rote_graph_reverse
	src.node_data = node_data

// Returns the node singleton for a node id
/datum/rote_data/proc/get_node(node_id)
	RETURN_TYPE(/datum/rote_node)
	var/datum/rote_node_data/data = node_data?[node_id]
	return data?.node

/datum/rote_data/proc/get_node_label(node_id)
	var/datum/rote_node_data/data = node_data?[node_id]
	return data?.label

/datum/rote_data/proc/has_reverse_edge(node_id, port)
	return !isnull(rote_graph_reverse?[node_id]?[port])

/datum/rote_data/proc/for_each_node(datum/callback/callback)
	if (!node_data)
		return
	for (var/node_id as anything in node_data)
		var/datum/rote_node_data/data = node_data[node_id]
		callback.Invoke(node_id, data?.node)

/datum/rote_data/proc/for_each_port(node_id, datum/callback/callback)
	var/alist/edges = rote_graph?[node_id]
	if (!edges)
		return
	for (var/out_port as anything in edges)
		callback.Invoke(out_port)

/datum/rote_data/proc/for_each_edge(node_id, port, datum/callback/callback)
	var/list/tuples = rote_graph?[node_id]?[port]
	if (!tuples)
		return
	for (var/list/tuple as anything in tuples)
		callback.Invoke(tuple[2], tuple[3])

/datum/magick_rote/Destroy()
	if (action)
		action.rote = null
		action = null
	clear()
	return ..()

/datum/magick_rote/proc/clear()
	activation_list = null
	port_values = null
	rote_data = null
	preview_images = null

/datum/magick_rote/proc/set_port_value(node_id, port, value, type_flags)
	var/alist/node_values = port_values[node_id]
	if (node_values == null)
		node_values = new()
		port_values[node_id] = node_values
	node_values[port] = new /datum/magick_value(value, type_flags)

// Whether the cast is suspended waiting for the caster to pick a target
/datum/magick_rote/proc/is_awaiting_target()
	return ROTE_IS_CASTING(src) && active_context.status == ROTE_AWAITING_TARGET

// The suspended node is always re-queued at the front of the stack
/datum/magick_rote/proc/get_awaiting_target_node()
	if (!is_awaiting_target() || !length(active_context.activation_list))
		return null
	var/alist/task = active_context.activation_list[1]
	return task["id"]

/datum/magick_rote/proc/count_remaining_targets()
	if (!ROTE_IS_CASTING(src))
		return 0
	// list used as a mutable counter shared with the callback
	var/list/counter = list(0)
	rote_data?.for_each_node(CALLBACK(src, PROC_REF(count_target_nodes), counter))
	return max(counter[1], 1)

/datum/magick_rote/proc/count_target_nodes(node_id, node, list/counter)
	var/datum/rote_node/source/source_node = node
	if (!istype(source_node) || !isnull(active_context.read(node_id, source_node.out_value)))
		return
	if (source_node.requires_crosshair(active_context, node_id))
		counter[1]++

/datum/magick_rote/proc/show_target_previews(mob/caster, turf/mouse_turf, atom/hovered_atom)
	clear_target_previews(caster)
	var/node_id = get_awaiting_target_node()
	if (isnull(node_id))
		return
	var/datum/rote_node/source/node = rote_data?.get_node(node_id)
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

/datum/magick_rote/proc/pre_cast(mob/clicker)
	var/datum/splat/mage/mage_splat = get_mage_splat(clicker)

	if (!mage_splat)
		return FALSE

	// Push promises
	rote_data?.for_each_node(CALLBACK(src, PROC_REF(push_promises), clicker))

	// var/datum/magick_context/context = new(activation_list.Copy(), port_values.Copy())
	// Make a deep copy to avoid accidentally editing write-once data
	var/list/activation_list_copy = list()
	for (var/alist/task as anything in activation_list)
		activation_list_copy += list(task.Copy())

	var/alist/port_values_copy = alist()
	for (var/node_id as anything in port_values)
		var/alist/node_values = port_values[node_id]
		var/alist/node_values_copy = alist()
		for (var/port as anything in node_values)
			var/datum/magick_value/payload = node_values[port]
			node_values_copy[port] = payload ? new /datum/magick_value(payload.value, payload.type_flags) : null
		port_values_copy[node_id] = node_values_copy

	var/datum/magick_context/context = new(activation_list_copy, port_values_copy)
	context.caster = clicker
	context.mage_splat = mage_splat
	context.willpower_auto_success = willpower_auto_success
	context.quint_diff_reduction = quint_diff_reduction

	// Pass precompiled execution data by ref
	context.rote_data = rote_data

	// TEMP
	context.debug = TRUE

	// TEMP - Lock casting to this rote until arete has been rolled
	active_context = context
	mage_splat.set_active_rote(src)
	action?.build_all_button_icons(UPDATE_BUTTON_OVERLAY)

	return resume_cast(context)

/datum/magick_rote/proc/push_promises(node_id, datum/rote_node/node, mob/clicker)
	if (!node)
		return
	for (var/port_key as anything in node.inputs)
		if (rote_data?.has_reverse_edge(node_id, port_key))
			continue
		var/alist/def = node.inputs[port_key]
		if (def["promise"] == "caster")
			set_port_value(node_id, port_key, clicker, def["type"])

/datum/magick_rote/proc/resume_cast(datum/magick_context/context)
	context.status = ROTE_NOT_INTERRUPTED
	cast(context)

	if (context.status == ROTE_AWAITING_TARGET && active_context == context)
		action?.begin_targeting(context)
		return FALSE

	return finish_cast(context)

/datum/magick_rote/proc/cancel_cast()
	if (!ROTE_IS_CASTING(src))
		return
	var/datum/magick_context/context = active_context
	var/was_awaiting = context.status == ROTE_AWAITING_TARGET
	context.status = ROTE_INTERRUPT_CANCEL
	if (was_awaiting)
		action?.stop_targeting()
		finish_cast(context)

/datum/magick_rote/proc/finish_cast(datum/magick_context/context)
	// TEMP - The spell counts as cast once arete has been rolled
	if (active_context == context)
		active_context = null
	var/datum/splat/mage/mage_splat = context.mage_splat
	if (mage_splat?.active_rote == src)
		mage_splat.set_active_rote(null)
	action?.build_all_button_icons(UPDATE_BUTTON_OVERLAY | UPDATE_BUTTON_STATUS)

	if (context.status != ROTE_NOT_INTERRUPTED)
		return FALSE
	return TRUE
