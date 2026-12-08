export const MAX_ROTENAME_CHARS = 40;

// DM Constants
// Any changes should be updated in ~~crimson_defines/rote_builder/nodes.dm
export const MAX_NODES = 20;

export const TAG_RITUAL = 1 << 0;
export const TAG_FOCI = 1 << 1;
export const TAG_DATA = 1 << 2;
export const TAG_UTILITY = 1 << 3;
export const TAG_DAMAGE = 1 << 4;
export const TAG_BUFF = 1 << 5;
export const TAG_DEBUFF = 1 << 6;

// Any updates should be reflected in ~~crimson_defines/rote_builder/datatypes.dm
export const FLAG_ANY = ~(1 << 0);
export const FLAG_TRIGGER = 1 << 0;
export const FLAG_STRING_OR_NUMBER = (1 << 1) | FLAG_ANY;
export const FLAG_NUMBER = (1 << 2) | FLAG_STRING_OR_NUMBER;
export const FLAG_STRING = (1 << 3) | FLAG_STRING_OR_NUMBER;
export const FLAG_ATOM = (1 << 4) | FLAG_ANY;
export const FLAG_TURF = (1 << 5) | FLAG_ATOM;
export const FLAG_OBJ = (1 << 6) | FLAG_ATOM;
export const FLAG_MOB = (1 << 7) | FLAG_ATOM;
export const FLAG_PATTERN = (1 << 8) | FLAG_ANY;

export const FLAG_DIRECTION = 1 << 19;
export const FLAG_ORIGIN = 1 << 20;
export const FLAG_SINGLE_OR_LIST = 1 << 21;
export const FLAG_SINGLE = (1 << 22) | FLAG_SINGLE_OR_LIST;
export const FLAG_LIST = (1 << 23) | FLAG_SINGLE_OR_LIST;

export const FLAG_PARENT_TYPES =
  FLAG_STRING_OR_NUMBER | FLAG_ATOM | FLAG_PATTERN | FLAG_SINGLE_OR_LIST;

// Flags that require an exact match
export const FLAG_REQUIRED_FLAGS = FLAG_ORIGIN;

// UI Constants
export const GRID_SIZE = 900;
export const BG_SCALE = 0.5;
export const GRID_TILE = GRID_SIZE * BG_SCALE;

export const WIRE_COLOR = '#4682b4';
export const WIRE_WIDTH = 5;

// primary activate ports always render at top of node
export const PRIMARY_ACTIVATE_KEYS = ['in_act', 'out_act'];

// from IntegratedCircuit/constants.ts
export const MOUSE_BUTTON_LEFT = 0;
export const TIME_UNTIL_PORT_RELEASE_WORKS = 100;
export const PLACEMENT_GRAB = { x: 24, y: 16 };
