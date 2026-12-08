// partial implementation of context vars are split between context.dm, execution.dm and scope.dm
/datum/magick_context
	var/datum/magick_rote/rote

	/*  Execution stack that determines order of node activations
	 *	ROTE_EXECUTION_DATA = list<alist<"id" = node_id, "scope" = magick_scope, "success" = successes allocated>>
	 *
	 *	Execution signals are breadth-first and go to the back
	 *	Data updates are depth-first and go to the front
	 */
	var/list/activation_list = new()
	var/alist/port_values

	// State-tracking vars
	var/current_node_id

	var/has_consumed_successes = FALSE
	var/status = ROTE_NOT_INTERRUPTED
	var/ritual_category

	var/alist/difficulty_mods = new()

// Queues to back of execution list
/datum/magick_context/proc/enqueue_stack(node_id, successes = 0)
	var/alist/task = ROTE_EXECUTION_DATA(node_id, current_scope, successes)
	activation_list += list(task)

// Pushes to front of execution list
/datum/magick_context/proc/push_stack(node_id, successes = 0)
	var/alist/task = ROTE_EXECUTION_DATA(node_id, current_scope, successes)
	activation_list.Insert(1, list(task))

// Pops from front of execution list
/datum/magick_context/proc/pop_stack()
	RETURN_TYPE(/alist)
	if (!length(activation_list))
		return null
	var/alist/task = activation_list[1]
	activation_list.Cut(1, 2)
	return task

/datum/magick_context/proc/push_outputs(node_id)
	var/datum/rote_node/node = get_node(node_id)
	// alist<child_id, TRUE = back of queue / FALSE = front of queue>
	var/alist/queued = alist()
	for (var/out_port as anything in rote?.get_edges(node_id))
		var/alist/out_def = node?.outputs?[out_port]
		// Trigger ports are activated manually
		if (out_def != null && (out_def["type"] & MAGICK_DATATYPE_TRIGGER))
			continue
		var/datum/magick_value/payload = read(node_id, out_port)
		if (isnull(payload))
			continue
		for (var/list/tuple as anything in rote?.get_port_edges(node_id, out_port))
			var/in_port = tuple[2]
			var/child_id = tuple[3]
			var/datum/rote_node/child = get_node(child_id)
			var/alist/in_def = child?.inputs?[in_port]
			if (in_def == null)
				continue
			current_node_id = child_id
			assign(in_port, payload)
			// Nodes that require activation are only queued when pulsed
			if (child.in_act in child.required_inputs)
				continue
			if (!(child_id in queued))
				queued[child_id] = FALSE
	current_node_id = node_id
	for (var/child_id as anything in queued)
		push_stack(child_id, current_scope.successes)

/datum/magick_rote/proc/cast(datum/magick_context/context)
	for (var/steps = 0 to ROTE_MAX_TRAVERSAL)
		if (context.status != ROTE_NOT_INTERRUPTED || !length(context.activation_list))
			break

		var/alist/task = context.pop_stack()
		var/node_id = task["id"]
		var/datum/rote_node/node = context.get_node(node_id)
		if (!node)
			continue
		context.current_node_id = node_id
		context.current_scope.successes = task["success"]

		node.activate(context)

		//context.visited_nodes |= node_id
		//context.visited_node_types |= node.type

		if (context.debug)
			node.debug(context)

		if (!context.has_consumed_successes && istype(node, /datum/rote_node/effect/))
			var/datum/rote_node/effect/effect_node = node
			if (effect_node.min_success_cost > 0)
				context.has_consumed_successes = TRUE

		context.push_outputs(node_id)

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
