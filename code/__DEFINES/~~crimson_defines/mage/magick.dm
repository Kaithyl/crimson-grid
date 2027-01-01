/// Ritual categories (M20, pp. 538–542)

#define RITUAL_SPONTANEOUS 0
#define RITUAL_BRIEF_RITE 1
#define RITUAL_CEREMONY 2
#define RITUAL_GREAT_WORK 3

#define MAGICK_MAX_SUCCESS_SPONTANEOUS INFINITY
#define MAGICK_MAX_SUCCESS_BRIEF_RITE 5 // 1 - 5
#define MAGICK_MAX_SUCCESS_CEREMONY 10 // 5 - 10
// can exceed 10-20 but capping this to prevent server-destroying effects
#define MAGICK_MAX_SUCCESS_GREAT_WORK 20

/// Difficulties
#define DIFFICULTY_TYPE_INSTRUMENT "instrument_requirement"
#define DIFFICULTY_TYPE_MISSING_INSTRUMENT "instrument_missing"
#define DIFFICULTY_TYPE_INSTRUMENT_DISCARDED "instrument_discarded"
#define DIFFICULTY_TYPE_INSTRUMENT_SPHERE "instrument_matches_sphere"
#define DIFFICULTY_TYPE_FAILED_RITUAL_ROLL "failed_ritual_roll"

#define MAGICK_MAX_DIFFICULTY_BONUS -3
#define MAGICK_MAX_DIFFICULTY_PENALTY 3

#define MAGICK_MIN_DIFFICULTY 1
#define MAGICK_MAX_DIFFICULTY 10

#define MAGICK_FAILED_RITUAL_PENALTY 1 // failed rolls (zero successes) increases ritual difficulties by +1

#define MAGICK_COUNTER_MIN_DIFFICULTY 7 // Minimum difficulty for counterspell dice

/// Constants
#define ROTE_KILLED -1
#define ROTE_SUSPENDED 0
#define ROTE_RUNNING 1

// uses BYOND dir constants (1-10)
// 11 defaults to caster's direction
#define MAGICK_DIRECTION_CASTER 11

// penalty to z-level distance for algorithms like finding closest distance
#define MAGICK_Z_LEVEL_PENALTY 1
