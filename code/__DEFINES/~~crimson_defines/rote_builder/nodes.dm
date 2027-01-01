// Any changes should be updated in RoteBuilder\lib\constants.ts

// Search tags for the rote builder
#define MAGICK_TAG_RITUAL						(1<<0)
#define MAGICK_TAG_FOCI							(1<<1)
#define MAGICK_TAG_DATA							(1<<2) 	// For effects that do nothing besides data processing
#define MAGICK_TAG_UTILITY						(1<<3)
#define MAGICK_TAG_DAMAGE						(1<<4)
#define MAGICK_TAG_BUFF							(1<<5)
#define MAGICK_TAG_DEBUFF						(1<<6)

// Helper defines for casting
#define ROTE_NODE_VISITED(context, node_id) ((node_id) in (context)?.visited_nodes)
#define ROTE_NODE_TYPE_VISITED(context, node_type) ((node_type) in (context)?.visited_node_types)

#define ROTE_IS_CASTING(rote) (!isnull((rote)?.active_context))

#define ROTE_SPHERES_VALID(user, option, result) \
	result = TRUE; \
	for(var/_sphere_key in (option)) { \
		if((user).st_get_stat(ALL_SPHERES[_sphere_key]) < (option)[_sphere_key]) { \
			result = FALSE; \
			break; \
		} \
	}

#define ROTE_SKILLS_VALID(user, option, result) \
	result = TRUE; \
	for(var/_skill_key in (option)) { \
		if(((user).mind?.get_skill_level(_skill_key) || SKILL_LEVEL_NONE) < (option)[_skill_key]) { \
			result = FALSE; \
			break; \
		} \
	}
