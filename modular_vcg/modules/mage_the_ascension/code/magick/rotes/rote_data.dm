/// Partial implementation split across rote.dm and rote_data.dm
/// These are passed by ref or copied into magick_context for each new cast
/// pretend these are const/final vars
/// because modifying them in magick_context will mutate the entire graph
/datum/magick_rote
	// alist <node_id, alist<output_port_key, list<list(out_port_key, in_port_key, child_node_id)>>>
	VAR_PRIVATE/alist/rote_graph
	// alist <node_id, alist<input_port_key, list<list(out_port_key, in_port_key, source_node_id)>>>
	VAR_PRIVATE/alist/rote_graph_reverse
	// alist <node_id, /datum/rote_node_data>
	VAR_PRIVATE/alist/node_data
	// list of all node ids
	VAR_PRIVATE/list/node_ids

	// alist <node_id, alist<port_key, /datum/magick_value>>
	VAR_PRIVATE/alist/init_port_values
	// list <alist<"id" = node_id, "scope" = magick_scope, "success" = successes allocated>>
	VAR_PRIVATE/list/init_activation_list

/datum/magick_rote/proc/set_rote_data(alist/rote_graph, alist/rote_graph_reverse, alist/node_data, alist/port_values, list/activation_list)
	src.rote_graph = rote_graph
	src.rote_graph_reverse = rote_graph_reverse
	src.node_data = node_data
	src.init_port_values = port_values
	src.init_activation_list = activation_list
	src.node_ids = list()
	for (var/node_id as anything in node_data)
		src.node_ids += node_id

// Returns the node singleton for a node id
/datum/magick_rote/proc/get_node(node_id)
	RETURN_TYPE(/datum/rote_node)
	var/datum/rote_node_data/data = node_data?[node_id]
	return data?.node

/datum/magick_rote/proc/get_node_label(node_id)
	var/datum/rote_node_data/data = node_data?[node_id]
	return data?.label

// Returns userdata for node: alist<node_id, /datum/rote_node_data>
/datum/magick_rote/proc/get_node_data()
	return node_data

// Returns a list of all node ids
/datum/magick_rote/proc/get_node_ids()
	return node_ids

// Returns output edges of node: alist<out_port, list<list(out_port, in_port, child_id)>>
/datum/magick_rote/proc/get_edges(node_id)
	return rote_graph?[node_id]

// Returns edges of specific output port: list<list(out_port, in_port, child_id)>
/datum/magick_rote/proc/get_port_edges(node_id, port)
	return rote_graph?[node_id]?[port]

/datum/magick_rote/proc/input_connected(node_id, port)
	return !isnull(rote_graph_reverse?[node_id]?[port])

// Returns deep copy of the execution stack
/datum/magick_rote/proc/copy_init_activation_list()
	var/list/copy = list()
	for (var/alist/task as anything in init_activation_list)
		copy += list(task.Copy())
	return copy

// Returns deep copy of port values
/datum/magick_rote/proc/copy_init_port_values()
	var/alist/copy = alist()
	for (var/node_id as anything in init_port_values)
		var/alist/node_values = init_port_values[node_id]
		var/alist/node_values_copy = alist()
		for (var/port as anything in node_values)
			var/datum/magick_value/payload = node_values[port]
			node_values_copy[port] = payload ? new /datum/magick_value(payload.value, payload.type_flags) : null
		copy[node_id] = node_values_copy
	return copy
