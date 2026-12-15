// List

/datum/rote_node/source/lists/
	abstract_type = /datum/rote_node/source/lists/
	tags = MAGICK_TAG_DATA
	complexity = 0

	inputs = new()

	var/val_type
	var/val_id
	var/val_name

	var/out_list = "out_list"
	extendable_ports = new()

/datum/rote_node/source/lists/New()
	. = ..()
	if(!val_id)
		return

	for(var/i = 0 to ROTE_NODE_MAX_LIST_SIZE)
		inputs[val_id+num2text(i)] = alist("name" = val_name, "type" = val_type, "optional" = TRUE, "manual" = TRUE)

	extendable_ports[val_id] = alist("min" = 1, "max" = ROTE_NODE_MAX_LIST_SIZE, "default" = 3)

/datum/rote_node/source/lists/activate(datum/magick_context/context)
	var/list/values = list()
	for (var/port_key as anything in inputs)
		var/value = context.get_value(port_key)
		if (value != null)
			values += new /datum/magick_value(value, val_type)
	context.assign(out_list, values)

	if (outputs?[out_act])
		context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

/datum/rote_node/source/lists/strings
	name = "List (Text)"

	val_type = MAGICK_DATATYPE_STRING | MAGICK_DATATYPE_FLAG_SINGLE
	val_id = "in_string"
	val_name = "Text"

	outputs = new(
		out_list = alist("name" = "Text", "type" = MAGICK_DATATYPE_STRING | MAGICK_DATATYPE_FLAG_LIST),
	)

// Iteration

/datum/rote_node/effect/iterate_list
	name = "Iterate (List)"
	desc = "Perform a for each loop over a list of targets."
	tags = MAGICK_TAG_DATA
	max_nodes = 1
	can_add_success = TRUE

	var/in_targets = "in_targets"
	var/out_act_loop = "out_act_loop"
	var/out_target = "out_target"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_targets = MAGICK_PORT_TARGETS,
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_act_loop = alist("name" = "Loop", "type" = MAGICK_DATATYPE_TRIGGER),
		out_target = MAGICK_PORT_TARGET,
	)

/datum/rote_node/effect/iterate_list/activate(datum/magick_context/context)
	var/list/targets = context.get_value(in_targets)
	if (!length(targets))
		context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)
		return

	var/datum/magick_scope/parent_scope = context.current_scope
	var/datum/rote_node_data/data = context.get_node_data()

	var/split_amount = parent_scope.successes
	if (!isnull(data?.max_success) && data.max_success > 0)
		split_amount = min(split_amount, data.max_success)

	var/count = min(length(targets), ROTE_FOR_LOOP_MAX_LIST)
	var/base = split_amount / count
	var/remainder = split_amount % count

	for(var/i = 1 to count)
		// Briefly enter a new execution scope and pass port values to it
		context.push_scope()
		var/datum/magick_scope/child = context.current_scope
		child.successes = base + (i <= remainder ? 1 : 0)
		context.assign(out_target, targets[i])
		context.assign(out_act_loop, TRUE, MAGICK_DATATYPE_TRIGGER)
		context.pop_scope()

	parent_scope.successes -= split_amount
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// List Atom add

/datum/rote_node/list_atom_add
	name = "Add to List (Atom)"
	desc = "Add an Atom to a list of Atoms."
	tags = MAGICK_TAG_DATA

	var/in_list = "in_list"
	var/in_atom = "in_atom"
	var/out_list = "out_list"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_list = alist("name" = "List", "type" = MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_LIST),
		in_atom = MAGICK_PORT_TARGET,
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_list = alist("name" = "List", "type" = MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_LIST),
	)

/datum/rote_node/list_atom_add/activate(datum/magick_context/context)
	var/list/atoms = context.get_value(in_list)
	var/datum/magick_value/atom_value = context.get(in_atom)

	var/list/result = islist(atoms) ? atoms.Copy() : list()
	if (atom_value)
		result += atom_value

	context.assign(out_list, result, MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_LIST)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// List Atom add origin

/datum/rote_node/list_atom_add_origin
	name = "Add to List (Atom, Origin)"
	desc = "Add an origin Atom to a list of origin Atoms."
	tags = MAGICK_TAG_DATA

	var/in_list = "in_list"
	var/in_atom = "in_atom"
	var/out_list = "out_list"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_list = alist("name" = "List", "type" = MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_LIST),
		in_atom = MAGICK_PORT_ORIGIN,
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_list = alist("name" = "List", "type" = MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_LIST),
	)

/datum/rote_node/list_atom_add_origin/activate(datum/magick_context/context)
	var/list/atoms = context.get_value(in_list)
	var/datum/magick_value/atom_value = context.get(in_atom)

	var/list/result = islist(atoms) ? atoms.Copy() : list()
	if (atom_value)
		result += atom_value

	context.assign(out_list, result, MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_FLAG_ORIGIN | MAGICK_DATATYPE_FLAG_LIST)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)

// List random pick

/datum/rote_node/list_random_pick
	name = "Pick Random (List)"
	desc = "Pick a random value from a list."
	tags = MAGICK_TAG_DATA

	var/in_list = "in_list"
	var/out_value = "out_value"

	inputs = new(
		in_act = MAGICK_PORT_TRIGGER,
		in_list = alist("name" = "List", "type" = MAGICK_DATATYPE_ANY | MAGICK_DATATYPE_FLAG_LIST),
	)
	outputs = new(
		out_act = MAGICK_PORT_TRIGGER,
		out_value = alist("name" = "Value", "type" = MAGICK_DATATYPE_ANY | MAGICK_DATATYPE_FLAG_SINGLE),
	)

/datum/rote_node/list_random_pick/activate(datum/magick_context/context)
	var/list/values = context.get_value(in_list)
	if (!length(values))
		return

	var/datum/magick_value/picked = pick(values)
	context.assign(out_value, picked)
	context.assign(out_act, TRUE, MAGICK_DATATYPE_TRIGGER)
