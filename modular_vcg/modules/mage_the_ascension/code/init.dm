// Ensures that foci singletons are instantiated before node singletons
GLOBAL_LIST_INIT_TYPED(magick_foci, /datum/magick_focus, init_subtypes_w_path_keys(/datum/magick_focus, list()))

GLOBAL_LIST_INIT_TYPED(rote_nodes, /datum/rote_node, init_subtypes_w_path_keys(/datum/rote_node, list()))
GLOBAL_LIST_INIT(rotebuilder_static_data, init_rotebuilder_static_data())
