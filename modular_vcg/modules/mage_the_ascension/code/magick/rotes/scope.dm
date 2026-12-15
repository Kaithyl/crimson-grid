/// Partial implementation of context vars are split between context.dm, execution.dm and scope.dm
/datum/magick_context
	VAR_PRIVATE/scope_id = 0
	var/datum/magick_scope/current_scope = new(0, null)

// Scopes are sub-contexts for split execution, like "for loop" or "while" nodes
/datum/magick_scope/
	var/id
	var/datum/magick_scope/parent
	// alist<magick_scope, TRUE/NULL>
	var/alist/children = new()
	// Successes allocated to this execution branch
	var/successes = 0
	// Number of tasks enqueued into this scope
	var/pending = 0
	// alist<node_id, alist<port_key, magick_value>>
	var/alist/port_values = new()

/datum/magick_scope/New(id, datum/magick_scope/parent)
	src.id = id
	src.parent = parent
	parent?.children[src] = TRUE

// Writes a port value to this scope and propagates it down to all children scopes
/datum/magick_scope/proc/set_port_value(node_id, port, payload)
	var/alist/node_values = port_values[node_id]
	if (node_values == null)
		node_values = new()
		port_values[node_id] = node_values
	node_values[port] = payload
	for (var/datum/magick_scope/child as anything in children)
		child.set_port_value(node_id, port, payload)

// Enter a new execution scope to handle split branches. Returns its ID.
/datum/magick_context/proc/push_scope()
	current_scope = new /datum/magick_scope(++scope_id, current_scope)
	return current_scope.id

// Context does not keep track of scope list, so cleanup will be handled by garbage collection
/datum/magick_context/proc/pop_scope()
	if (current_scope.parent == null)
		// TODO: Throw error message that root was being popped
		return
	current_scope = current_scope.parent

// called when a scope runs out of nodes
/datum/magick_context/proc/finish_scope(datum/magick_scope/scope)
	while (scope && scope.pending <= 0)
		var/spares = scope.successes
		scope.successes = 0
		var/datum/magick_scope/parent = scope.parent
		if (parent == null)
			// root scope finished, nothing left to redistribute to
			return
		// get sibling scopes
		var/list/datum/magick_scope/running = list()
		for (var/datum/magick_scope/sibling as anything in parent.children)
			if (sibling == scope)
				continue
			if (sibling.pending > 0)
				running += sibling
		if (length(running))
			var/share = spares / length(running)
			var/remainder = spares % length(running)
			for (var/i = 1 to length(running))
				var/datum/magick_scope/sibling = running[i]
				sibling.successes += share + (i <= remainder ? 1 : 0)
			return
		// if no siblings, give spare successes to parent instead
		parent.successes += spares
		scope = parent

// Get port value from the current scope first
// if none, check each parent scope
/datum/magick_context/proc/read(node_id, port)
	RETURN_TYPE(/datum/magick_value)
	var/datum/magick_scope/scope = current_scope
	while (scope)
		var/datum/magick_value/payload = scope.port_values[node_id]?[port]
		if (!isnull(payload))
			return payload
		scope = scope.parent
	return null
