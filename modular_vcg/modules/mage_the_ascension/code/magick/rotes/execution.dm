/// Partial implementation of context vars are split between context.dm, execution.dm and scope.dm
/datum/magick_context
	var/datum/magick_rote/rote

	var/list/logs = new()

	/*  Call stack executes front to back
	 *	ROTE_EXECUTION_DATA = list<alist<"id" = node_id, "scope" = magick_scope>>
	 *
	 *	Execution signals are breadth-first/queued to the back
	 *	Data updates are depth-first/pushed to the front
	 */
	var/list/call_stack = new()
	var/alist/port_values

	// alist <node_id, TRUE>
	var/alist/visited = new()

	// State-tracking vars
	var/current_node_id
	var/status = ROTE_RUNNING
	var/skip_foci = FALSE

	var/has_rolled_arete = FALSE
	var/ritual_category

	var/alist/difficulty_mods = new()

/datum/magick_context/proc/log(string as text, announce = TRUE)
	var/datum/rote_node/node = get_node()
	logs += "([current_node_id]) <[node?.name]> [string]"
	if (announce)
		to_chat(caster, span_info(string))

// Queues to back of execution list
/datum/magick_context/proc/enqueue_stack(node_id)
	var/alist/task = ROTE_EXECUTION_DATA(node_id, current_scope)
	current_scope.pending++
	call_stack += list(task)

// Pushes to front of execution list
/datum/magick_context/proc/push_stack(node_id)
	var/alist/task = ROTE_EXECUTION_DATA(node_id, current_scope)
	current_scope.pending++
	call_stack.Insert(1, list(task))

// Pops from front of execution list
/datum/magick_context/proc/pop_stack()
	RETURN_TYPE(/alist)
	if (!length(call_stack))
		return null
	var/alist/task = call_stack[1]
	call_stack.Cut(1, 2)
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
		push_stack(child_id)

/datum/magick_rote/proc/cast(datum/magick_context/context)
	for (var/steps = 0 to ROTE_MAX_TRAVERSAL)
		if (context.status != ROTE_RUNNING || !length(context.call_stack))
			break

		var/alist/task = context.pop_stack()
		var/node_id = task["id"]
		var/datum/magick_scope/scope = task["scope"]
		scope.pending--
		var/datum/rote_node/node = context.get_node(node_id)
		if (!node)
			if (scope.pending <= 0)
				context.finish_scope(scope)
			continue
		context.current_node_id = node_id
		context.current_scope = scope

		// only roll arete when a node uses successes
		if (!context.has_rolled_arete && istype(node, /datum/rote_node/effect/))
			var/datum/rote_node/effect/effect_node = node
			var/datum/rote_node_data/node_data = context.rote?.get_node_data()?[node_id]
			if (effect_node.can_add_success && (isnull(node_data?.max_success) || node_data.max_success > 0))
				if (context.complexity < context.rote?.complexity)

					var/rote_complexity = context.rote?.complexity
					var/missing_ratio = rote_complexity ? (rote_complexity - context.complexity) / rote_complexity : 0
					var/complexity_penalty = 0
					// if 66% to 100% of complexity is missing, +3 diff -1 wp
					if (missing_ratio > 0.66)
						complexity_penalty = 3
					// if 33% to 66% of complexity is missing, +2 diff -1 wp
					else if (missing_ratio > 0.33)
						complexity_penalty = 2
					// if any complexity is missing, +1 diff -1 wp
					else if (missing_ratio > 0)
						complexity_penalty = 1

					if (complexity_penalty > 0)
						context.difficulty_mods[DIFFICULTY_TYPE_MISSING_INSTRUMENT] += complexity_penalty
						var/mob/living/caster = context.caster
						if (caster?.st_get_stat(STAT_TEMPORARY_WILLPOWER) >= MAGICK_WILLPOWER_NO_INSTRUMENT)
							caster.st_change_stat(STAT_TEMPORARY_WILLPOWER, -MAGICK_WILLPOWER_NO_INSTRUMENT)
						else
							to_chat(caster, span_warning("You lack the willpower to cast without instruments."))
							context.status = ROTE_KILLED
							return
				context.roll_arete()

		node.activate(context)

		//context.visited_nodes |= node_id
		//context.visited_node_types |= node.type

		if (context.debug)
			node.debug(context)

		if (!context.skip_foci && istype(node, /datum/rote_node/effect/))
			var/datum/rote_node/effect/effect_node = node
			if (effect_node.min_success_cost > 0)
				context.skip_foci = TRUE

		context.push_outputs(node_id)

		// A scope is finished once every task enqueued into it has been activated
		if (scope.pending <= 0)
			context.finish_scope(scope)

/datum/magick_context/proc/roll_arete()
	var/mob/living/caster = src.caster
	if (!caster)
		return
	var/datum/splat/mage/mage_splat = src.mage_splat
	if (!mage_splat)
		return

	var/difficulty_mod = 0
	for (var/mod_type as anything in difficulty_mods)
		difficulty_mod += difficulty_mods[mod_type]
	difficulty_mod = clamp(difficulty_mod, MAGICK_MAX_DIFFICULTY_BONUS, MAGICK_MAX_DIFFICULTY_PENALTY)

	if (debug)
		var/mods_text = ""
		for (var/mod_type as anything in difficulty_mods)
			mods_text += "[mod_type]: [difficulty_mods[mod_type]]; "
		to_chat(caster, span_warning("DEBUG: difficulty_mods [mods_text]"))

	var/highest_level = mage_splat.active_rote?.highest_sphere || 0

	var/datum/storyteller_roll/arete/arete = new()
	arete.difficulty = highest_level + 3 + difficulty_mod
	arete.st_roll(caster, caster)

	// Cap successes based on ritual category
	var/max_successes = MAGICK_MAX_SUCCESS_SPONTANEOUS
	switch (ritual_category)
		if (RITUAL_BRIEF_RITE)
			max_successes = MAGICK_MAX_SUCCESS_BRIEF_RITE
		if (RITUAL_CEREMONY)
			max_successes = MAGICK_MAX_SUCCESS_CEREMONY
		if (RITUAL_GREAT_WORK)
			max_successes = MAGICK_MAX_SUCCESS_GREAT_WORK

	// If arete is somehow > cap, use arete instead
	max_successes = max(max_successes, caster.st_get_stat(STAT_ARETE))

	for (var/die in arete.last_success_dice)
		if (length(successes) >= max_successes)
			break
		successes += die

	current_scope.successes = length(successes)
	has_rolled_arete = TRUE

/datum/magick_rote/proc/resume_cast(datum/magick_context/context)
	context.status = ROTE_RUNNING
	cast(context)

	if (context.status == ROTE_SUSPENDED && active_context == context)
		action?.begin_targeting(context)
		return FALSE

	return finish_cast(context)

/datum/magick_rote/proc/cancel_cast()
	if (!ROTE_IS_CASTING(src))
		return
	var/datum/magick_context/context = active_context
	var/was_awaiting = context.status == ROTE_SUSPENDED
	context.status = ROTE_KILLED
	if (was_awaiting)
		action?.stop_targeting()
		finish_cast(context)

/datum/magick_rote/proc/finish_cast(datum/magick_context/context)
	if (active_context == context)
		active_context = null
	var/datum/splat/mage/mage_splat = context.mage_splat
	if (mage_splat?.active_rote == src)
		mage_splat.set_active_rote(null)
	action?.build_all_button_icons(UPDATE_BUTTON_OVERLAY | UPDATE_BUTTON_STATUS)

	if (context.status != ROTE_RUNNING)
		return FALSE
	return TRUE
