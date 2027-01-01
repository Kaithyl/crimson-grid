// Helper functions

// converts PATTERN port's stored JSON into a list of [x, y] offsets relative
// to the origin (which is always [0, 0]). The origin cell is only included if
// it was selected. Format: {"origin": [ox, oy], "selected": [[x, y], ...]}
/proc/parse_pattern(raw)
	var/list/parsed = json_decode(raw)
	if(!islist(parsed))
		return list()
	var/list/origin = parsed["origin"]
	if(!islist(origin) || length(origin) < 2)
		return list()
	var/origin_x = origin[1]
	var/origin_y = origin[2]
	var/list/offsets = list()
	var/list/selected = parsed["selected"]
	if(islist(selected))
		for(var/list/cell in selected)
			if(!islist(cell) || length(cell) < 2)
				continue
			offsets += list(list(cell[1] - origin_x, origin_y - cell[2]))
	return offsets

/proc/rotate_pattern(list/offsets, direction)
	var/angle = dir2angle(direction)
	if(angle == null)
		return list()
	var/cos = cos(angle)
	var/sin = sin(angle)
	var/list/result = list()
	for(var/list/offset in offsets)
		var/x = offset[1]
		var/y = offset[2]
		// round(n, 1) rounds to nearest; single-arg round() floors, which turns float error like -6e-17 into -1
		result += list(list(round(x * cos + y * sin, 1), round(-x * sin + y * cos, 1)))
	return result

/proc/prefill_ports(alist/port_values, id, port_key, alist/def, alist/raw_values)
	var/value = raw_values ? raw_values["port_[port_key]"] : null
	if(isnull(value))
		value = def["default_value"]
	// If default value is still null/not set
	if(isnull(value))
		return
	if(def["type"] & MAGICK_DATATYPE_NUMBER)
		if(istext(value))
			value = text2num(value)
		if(!isnum(value))
			value = def["default_value"]
		// If still null, return
		if(isnull(value))
			return
	else if(def["type"] & MAGICK_DATATYPE_PATTERN)
		value = parse_pattern(value)
	var/alist/node_values = port_values[id]
	if(node_values == null)
		node_values = new()
		port_values[id] = node_values
	node_values[port_key] = new /datum/magick_value(value, def["type"])

// returns max total complexity along any execution path
// any updates need to be mirrored in maxPathCost() in RoteBuilder/lib/graph.ts
/proc/rote_max_path_complexity(alist/rote_graph, alist/node_instances, start_id, alist/memo, list/visiting)
	if(!start_id || !node_instances[start_id])
		return 0
	if(memo[start_id] != null)
		return memo[start_id]
	if(visiting[start_id])
		return 0
	visiting[start_id] = TRUE
	var/datum/rote_node/node = node_instances[start_id]
	var/self_cost = node?.complexity || 0
	var/best = 0
	var/alist/edges = rote_graph[start_id]
	if(edges)
		for(var/out_key in edges)
			for(var/list/tuple in edges[out_key])
				best = max(best, rote_max_path_complexity(rote_graph, node_instances, tuple[3], memo, visiting))
	visiting.Remove(start_id)
	memo[start_id] = self_cost + best
	return self_cost + best

// Returns a tuple <alist(rote_data), failure_message>
// TODO: This could be handled in rust-g instead
/proc/compile_rote(mob/living/user, rote_data_raw)
	RETURN_TYPE(/list)

	var/list/parsed = json_decode(rote_data_raw)
	if(!istype(parsed) || !islist(parsed["nodes"]) || !islist(parsed["connections"]))
		return list(null, "rote data has no 'nodes'/'connections' lists (raw: [copytext(rote_data_raw, 1, 256)])")

	var/list/nodes = GLOB.rotebuilder_static_data["nodes"]
	var/list/type_counts = list()
	var/list/known_ids = list()
	var/list/types_by_id = list()
	var/list/node_instances = list()
	var/list/connected_inputs = list()
	// "[node_id]:[port_key]"
	var/list/connected_ports = list()
	var/list/source_nodes = list()
	var/alist/port_values = new()
	var/list/raw_port_values = list()
	// alist<node_id, alist<output_port_key, list<list(out_port_key, in_port_key, child_node_id)>>>
	var/alist/rote_graph = new()
	// alist<node_id, alist<input_port_key, list<list(out_port_key, in_port_key, source_node_id)>>>
	var/alist/rote_graph_reverse = new()
	var/alist/node_data = new()
	// alist<sphere, highest level used>
	var/alist/rote_spheres = new()
	// alist<skill type path, highest level used>
	var/alist/rote_skills = new()

	// OR of all node paradigm flags
	var/rote_paradigm = NONE

	var/highest_sphere = 0
	var/cast_count = 0
	var/node_count = 0

	for(var/list/node in parsed["nodes"])
		if(!islist(node))
			return list(null, "node #[node_count + 1] is not a list: [json_encode(node)]")

		node_count++
		if(node_count > ROTE_MAX_NODES)
			return list(null, "node count [node_count] exceeds max of ([ROTE_MAX_NODES])")

		var/id = "[node["id"]]"
		if(!length(id) || known_ids[id])
			return list(null, "node #[node_count] has invalid/duplicate id '[id]'")
		known_ids[id] = TRUE

		var/type_index = isnum(node["type_index"]) ? round(node["type_index"]) : text2num("[node["type_index"]]")
		if(isnull(type_index) || type_index < 1 || type_index > length(nodes))
			return list(null, "node #[node_count] (id '[id]') has out of range type_index '[type_index]' (nodes: [length(nodes)])")

		var/list/node_def = nodes[type_index]
		types_by_id[id] = node_def

		// check if node count meets max per type
		var/max_nodes = node_def["max_nodes"]
		if(max_nodes)
			if((type_counts[node_def["type"]] || 0) >= max_nodes)
				return list(null, "node #[node_count] (id '[id]') exceeds max_nodes [max_nodes] for node '[node_def["name"]]'")
			type_counts[node_def["type"]] = (type_counts[node_def["type"]] || 0) + 1

		// calculate sphere requirements used (unmet requirements block casting, not compilation)
		var/list/options = node_def["spheres"]
		if(options)
			var/sphere_index = isnum(node["sphere_index"]) ? round(node["sphere_index"]) : text2num("[node["sphere_index"]]")
			// Default to the first option if the client omitted the index
			if(isnull(sphere_index))
				sphere_index = 1
			if(sphere_index >= 1 && sphere_index <= length(options))
				for (var/sphere as anything in options[sphere_index])
					var/level = options[sphere_index][sphere]
					if (rote_spheres[sphere] == null || level > rote_spheres[sphere])
						rote_spheres[sphere] = level
					highest_sphere = max(highest_sphere, level)

		// calculate skill requirements used (unmet requirements block casting, not compilation)
		var/list/skill_options = node_def["skills"]
		if(skill_options)
			var/skill_index = isnum(node["skill_index"]) ? round(node["skill_index"]) : text2num("[node["skill_index"]]")
			// Default to the first option if the client omitted the index
			if(isnull(skill_index))
				skill_index = 1
			if(skill_index >= 1 && skill_index <= length(skill_options))
				for (var/skill as anything in skill_options[skill_index])
					var/level = skill_options[skill_index][skill]
					if (rote_skills[skill] == null || level > rote_skills[skill])
						rote_skills[skill] = level

		// accumulate paradigm requirements (unmet requirements block casting, not compilation)
		var/node_paradigm = node_def["paradigm"]
		if(node_paradigm)
			rote_paradigm |= node_paradigm

		// resolve node singletons
		var/node_type = text2path(node_def["type"])
		var/datum/rote_node/node_singleton = GLOB.rote_nodes[node_type]
		if(!node_singleton)
			return list(null, "node #[node_count] (id '[id]') has unknown node type '[node_def["type"]]'")

		// set per-node data
		var/datum/rote_node_data/node_data_entry = new()
		node_data_entry.node = node_singleton
		if(node["port_values"])
			raw_port_values[id] = node["port_values"]
		if(node["userdata"])
			var/list/userdata = node["userdata"]
			node_data_entry.label = userdata["label"]
			//node_data_entry.success_percentage = userdata["success_percentage"]
			node_data_entry.min_success = userdata["min_success"]
			node_data_entry.max_success = userdata["max_success"]
			if(islist(userdata["port_counts"]))
				node_data_entry.port_counts = userdata["port_counts"]
		node_data[id] = node_data_entry

		node_instances[id] = node_singleton

		if(node_def["tags"] & MAGICK_TAG_RITUAL)
			cast_count++

	if(!cast_count)
		return list(null, "rote has no cast node")

	// build connections
	var/list/trigger_out_used = list() // Used to enforce trigger port link number
	for(var/list/connection in parsed["connections"])
		if(!islist(connection))
			return list(null, "connection is not a list: [json_encode(connection)]")

		var/out_id = "[connection["out_id"]]"
		var/in_id = "[connection["in_id"]]"
		var/out_key = "[connection["out_port"]]"
		var/in_key = "[connection["in_port"]]"
		if(!known_ids[out_id] || !known_ids[in_id] || !length(out_key) || !length(in_key))
			return list(null, "connection out_id '[out_id]' -> in_id '[in_id]' (out_port '[out_key]', in_port '[in_key]') references unknown nodes or empty ports")

		var/datum/rote_node/source = node_instances[out_id]
		var/datum/rote_node/target = node_instances[in_id]

		var/alist/source_outputs = source.outputs
		var/alist/target_inputs = target.inputs
		var/alist/out_port_data = source_outputs ? source_outputs[out_key] : null
		var/alist/in_port_data = target_inputs ? target_inputs[in_key] : null
		if(out_port_data == null || in_port_data == null)
			return list(null, "connection out_id '[out_id]' (port '[out_key]') -> in_id '[in_id]' (port '[in_key]') references unknown ports")

		if(!MAGICK_DATATYPES_VALID(out_port_data["type"], in_port_data["type"]))
			return list(null, "connection out_id '[out_id]' (port '[out_key]', '[out_port_data["name"]]', type [out_port_data["type"]]) -> in_id '[in_id]' (port '[in_key]', '[in_port_data["name"]]', type [in_port_data["type"]]) has incompatible port types")

		// trigger ports can only have one output
		if(out_port_data["type"] & MAGICK_DATATYPE_TRIGGER)
			var/out_slot = "[out_id]:[out_key]"
			if(trigger_out_used[out_slot])
				return list(null, "connection out_id '[out_id]' (port '[out_key]', '[out_port_data["name"]]') is an execution output that can only drive one line")
			trigger_out_used[out_slot] = TRUE

		connected_inputs[in_id] = TRUE
		connected_ports["[in_id]:[in_key]"] = TRUE

		// build effect graph dict
		if(!rote_graph[out_id])
			rote_graph[out_id] = alist()
		if(!rote_graph[out_id][out_key])
			rote_graph[out_id][out_key] = list()
		rote_graph[out_id][out_key] += list(list(out_key, in_key, in_id))

		if(!rote_graph_reverse[in_id])
			rote_graph_reverse[in_id] = alist()
		if(!rote_graph_reverse[in_id][in_key])
			rote_graph_reverse[in_id][in_key] = list()
		rote_graph_reverse[in_id][in_key] += list(list(out_key, in_key, out_id))

	// get root nodes
	for(var/id in known_ids)
		if(connected_inputs[id])
			continue
		var/datum/rote_node/source_singleton = node_instances[id]
		if(!length(source_singleton?.required_inputs) || source_singleton?.has_required_values(raw_port_values[id]))
			source_nodes += id

	if(!length(source_nodes))
		return list(null, "rote has no source nodes")

	// check for islands
	for(var/id in known_ids)
		if(connected_inputs[id])
			continue

		var/datum/rote_node/node_singleton = node_instances[id]
		if(!length(node_singleton?.required_inputs) || node_singleton?.has_required_values(raw_port_values[id]))
			continue

		var/list/node_def = types_by_id[id]
		var/list/inputs = node_def["inputs"]
		var/has_required_input = FALSE
		for(var/list/input_data in inputs)
			if(isnull(input_data["default_value"]) && !input_data["optional"])
				has_required_input = TRUE
				break

		if(has_required_input)
			return list(null, "node '[id]' ('[node_def["name"]]') is unreachable but has required inputs")

	// every required input port must be connected or given a value
	// any changes should be mirrored in RoteBuilder/lib/validator.ts/validateRote()
	for(var/id in known_ids)
		var/datum/rote_node/node_singleton = node_instances[id]
		var/alist/input_defs = node_singleton?.inputs
		if(!input_defs)
			continue
		for(var/port_key as anything in input_defs)
			var/alist/port_def = input_defs[port_key]
			if(port_def == null)
				continue
			if(port_def["type"] & MAGICK_DATATYPE_TRIGGER)
				continue
			// has default value
			if(!isnull(port_def["default_value"]) || port_def["optional"])
				continue
			// is wired
			if(connected_ports["[id]:[port_key]"])
				continue
			// has player input value
			if(!isnull(raw_port_values[id]?["port_[port_key]"]))
				continue
			var/list/node_def = types_by_id[id]
			return list(null, "node '[id]' ('[node_def["name"]]') is missing a required value for input '[port_def["name"]]'")

	var/cast_id
	for(var/id in known_ids)
		var/list/cast_def = types_by_id[id]
		if(cast_def["tags"] & MAGICK_TAG_RITUAL)
			cast_id = id
			break

	// Complexity cost of the rote (mirrors getStats() in RoteBuilder/lib/graph.ts)
	var/complexity = 0
	if(cast_id)
		complexity += rote_max_path_complexity(rote_graph, node_instances, cast_id, alist(), list())
	for(var/id in source_nodes)
		if(id == cast_id)
			continue
		var/datum/rote_node/source_node = node_instances[id]
		complexity += source_node?.complexity || 0

	// extended casting requires at least one focus in the foci chain
	if(cast_id)
		var/has_extend_value = !isnull(raw_port_values[cast_id]?["port_in_succ"])
		var/has_extend_connection = connected_ports["[cast_id]:in_succ"]
		if(has_extend_value || has_extend_connection)
			var/list/foci_queue = list()
			var/alist/foci_edges = rote_graph[cast_id]
			if(foci_edges && foci_edges["out_act_foci"])
				for(var/list/tuple in foci_edges["out_act_foci"])
					foci_queue += tuple[3]
			var/list/foci_visited = list()
			var/has_foci = FALSE
			while(length(foci_queue))
				var/cur = foci_queue[1]
				foci_queue.Cut(1, 2)
				if(foci_visited[cur])
					continue
				foci_visited[cur] = TRUE
				var/list/def = types_by_id[cur]
				if(def["tags"] & MAGICK_TAG_FOCI)
					has_foci = TRUE
					break
				var/alist/edges = rote_graph[cur]
				if(edges)
					for(var/out_key in edges)
						for(var/list/tuple in edges[out_key])
							foci_queue += tuple[3]
			if(!has_foci)
				return list(null, "cast node '[cast_id]' is set to cast as extended but has no foci")

	// precompute initial execution stack
	var/list/data_roots = list()
	var/list/trigger_roots = list()
	for(var/id in source_nodes)
		var/datum/rote_node/node = node_instances[id]
		if(node?.outputs_trigger_signal)
			trigger_roots += id
		else
			data_roots += id
	var/list/call_stack = list()
	for(var/id in data_roots + trigger_roots)
		call_stack += list(ROTE_EXECUTION_DATA(id, null))

	// precompute port values from user input
	for(var/id in known_ids)
		var/datum/rote_node/node = node_instances[id]
		if(!node)
			continue
		var/alist/in_edges = rote_graph_reverse[id]
		var/alist/raw_values = raw_port_values[id]
		for(var/port_key as anything in node.inputs)
			if(in_edges?[port_key])
				continue
			prefill_ports(port_values, id, port_key, node.inputs[port_key], raw_values)
		for(var/port_key as anything in node.outputs)
			var/alist/def = node.outputs[port_key]
			if(!def?["manual"])
				continue
			prefill_ports(port_values, id, port_key, def, raw_values)

	return list(alist(
		"call_stack" = call_stack,
		"rote_graph" = rote_graph,
		"rote_graph_reverse" = rote_graph_reverse,
		"node_data" = node_data,
		"port_values" = port_values,
		"spheres" = rote_spheres,
		"skills" = rote_skills,
		"paradigm" = rote_paradigm,
		"highest_sphere" = highest_sphere,
		"complexity" = complexity,
	), null)

// Returns type_flag for the value
/proc/magick_get_datatype(value)
	if(islist(value))
		var/common_flags = null
		var/type_union = 0
		for(var/datum/magick_value/item in value)
			type_union |= item.type_flags
			if(common_flags == null)
				common_flags = item.type_flags
			else
				common_flags &= item.type_flags
		if(common_flags == null)
			common_flags = 0

		common_flags &= ~MAGICK_DATATYPE_FLAG_SINGLE


		var/type_mask = MAGICK_DATATYPE_NUMBER | MAGICK_DATATYPE_STRING | MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_OBJ | MAGICK_DATATYPE_MOB | MAGICK_DATATYPE_PATTERN
		if((common_flags & type_mask) == 0)
			var/leaves = type_union & type_mask
			if(leaves != 0)
				if((leaves & ~MAGICK_DATATYPE_STRING) == 0)
					common_flags |= MAGICK_DATATYPE_STRING
				else if((leaves & ~MAGICK_DATATYPE_ATOM) == 0)
					common_flags |= MAGICK_DATATYPE_ATOM
				else
					common_flags |= MAGICK_DATATYPE_ANY

		return MAGICK_DATATYPE_FLAG_LIST | common_flags

	if(isnum(value))
		return MAGICK_DATATYPE_NUMBER | MAGICK_DATATYPE_FLAG_SINGLE

	if(istext(value))
		return MAGICK_DATATYPE_STRING | MAGICK_DATATYPE_FLAG_SINGLE

	if(istype(value, /turf))
		return MAGICK_DATATYPE_TURF | MAGICK_DATATYPE_FLAG_SINGLE

	if(istype(value, /obj))
		return MAGICK_DATATYPE_OBJ | MAGICK_DATATYPE_FLAG_SINGLE

	if(istype(value, /mob))
		return MAGICK_DATATYPE_MOB | MAGICK_DATATYPE_FLAG_SINGLE

	return MAGICK_DATATYPE_FLAG_SINGLE
