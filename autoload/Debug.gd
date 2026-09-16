extends Node
## Debug — single source of truth for developer conveniences (debug keys, etc).
##
## Flip `enabled` to false for release builds; all debug affordances check this.
## Keeping one flag avoids hunting scattered debug code before shipping.

## Master switch. Set false to disable ALL debug keys/cheats in one place.
const ENABLED: bool = true
