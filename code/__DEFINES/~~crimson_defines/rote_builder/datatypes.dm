// Any changes should be updated in RoteBuilder\lib\constants.ts and ports.ts

// This uses a hierarchical pattern to make flag checking easier, ie a MOB also has datatype ATOM
#define MAGICK_DATATYPE_ANY						(~(1<<0)) // All flags except for TRIGGER
#define MAGICK_DATATYPE_TRIGGER					(1<<0)
#define MAGICK_DATATYPE_STRING_OR_NUMBER		((1<<1) | MAGICK_DATATYPE_ANY)
#define MAGICK_DATATYPE_NUMBER  				((1<<2) | MAGICK_DATATYPE_STRING_OR_NUMBER)
#define MAGICK_DATATYPE_STRING  				((1<<3) | MAGICK_DATATYPE_STRING_OR_NUMBER)
#define MAGICK_DATATYPE_ATOM     				((1<<4) | MAGICK_DATATYPE_ANY)
#define MAGICK_DATATYPE_TURF    				((1<<5) | MAGICK_DATATYPE_ATOM)
#define MAGICK_DATATYPE_OBJ     				((1<<6) | MAGICK_DATATYPE_ATOM)
#define MAGICK_DATATYPE_MOB     				((1<<7) | MAGICK_DATATYPE_ATOM)
#define MAGICK_DATATYPE_PATTERN					((1<<8) | MAGICK_DATATYPE_ANY)

#define MAGICK_DATATYPE_FLAG_DIRECTION			(1<<19) // Currently a flag for DATATYPE_NUMBER
#define MAGICK_DATATYPE_FLAG_ORIGIN				(1<<20)
#define MAGICK_DATATYPE_FLAG_SINGLE_OR_LIST		(1<<21)
#define MAGICK_DATATYPE_FLAG_SINGLE				((1<<22) | MAGICK_DATATYPE_FLAG_SINGLE_OR_LIST)
#define MAGICK_DATATYPE_FLAG_LIST				((1<<23) | MAGICK_DATATYPE_FLAG_SINGLE_OR_LIST)

// This is just here to make type checking function easier
// Any new parent types should be added here
#define MAGICK_DATATYPE_PARENT_TYPES			(MAGICK_DATATYPE_STRING_OR_NUMBER | MAGICK_DATATYPE_ATOM | MAGICK_DATATYPE_PATTERN | MAGICK_DATATYPE_FLAG_SINGLE_OR_LIST)
// Flags that require an exact match
#define MAGICK_DATATYPE_REQUIRED_FLAGS 			MAGICK_DATATYPE_FLAG_ORIGIN

// Any changes to this function should be reflected in
// tgui\packages\tgui\interfaces\RoteBuilder\lib\ports.ts\validLink()
#define MAGICK_DATATYPES_VALID(out_flags, in_flags) ( \
    ((out_flags & MAGICK_DATATYPE_REQUIRED_FLAGS) == \
     (in_flags & MAGICK_DATATYPE_REQUIRED_FLAGS)) && \
    !(in_flags & ~out_flags & MAGICK_DATATYPE_PARENT_TYPES) \
)
