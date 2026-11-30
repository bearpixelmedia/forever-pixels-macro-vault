# Forever Pixels: Macro Vault Pro

## Install

Install the `MacroVaultPro` and `ForeverPixels` folders from their respective
ZIPs into `Interface/AddOns`. Enable Forever Pixels, Polestar, and Polestar
Settings in the AddOns list. This build targets WoW Forever 1.60.1, build 71139,
interface 16001, game type camelot, and Polestar 0.4.3.1.

Open `/fp`, choose **Open** on Macro Vault Pro's dashboard row, and select
**Open workspace**. The workbench's **Forever Pixels** button returns to its
module settings. The suite owns the minimap launcher. Existing slash commands
and keybinding definitions still use the `MacroVaultPro` package. Startup
loading preserves the press runtime and existing login behavior.

Legacy preferences import into Account once. Account and Character each store
the Welcome opt-out, guide visibility, preferred macro scope, My Macros filter
and sort, sounds, rumble, and action flashes. Reset applies to the active profile.
Macro content, draft and version history, sheets, placement, and keybindings
retain their existing storage. Polestar supplies the skin, font, reduced motion,
and Guide window scale. The workbench shrinks further to fit the screen.

## Player-facing surfaces

| Surface | Controls and states |
| --- | --- |
| Forever Pixels hub | Shared launcher and tooltip, dashboard discovery, module settings, Account and Character dropdown, reset confirmation, diagnostics, dependency and load status |
| Welcome and navigation | Shared emblem and wordmark, startup preference, walkthrough links, tab bar, focused Go to tab search, no-results state |
| My Macros and Library | Scope and sort controls, searchable rows, macro and preset details, spell availability, empty and missing results, pickup, delete confirmation, scope warnings |
| Maker | Source tabs, search, drag targets and ghost, step tree and preview, conditions, command and pause editors, recording, run and reset choices, saved blocks, drafts, versions, share and GSE exchange, empty and over-limit drafts |
| Sheet | Account and character layouts, empty and missing slots, drag and placement feedback, layout menu, Undo and confirmation |
| Editor and Macro Skills | Editable name, icon and body, focus indicators, character limit, syntax and token palettes, scoped save, discard confirmation, read-only scope for existing macros, lesson tree and examples |
| Tools and feedback | Client tool tiles, diagnostics and error log, disabled controls, copy field, feedback status, combat refusal and errors |
| Gameplay surfaces | Pickup banner and gamepad pickup grid, press dock, bar and key picker, unarmed and unavailable states, contextual tooltips |

The native settings shell renders the hub. The workbench uses Polestar's skin
painters, typography, color bindings, button, tab, edit-focus, and tooltip APIs.
Its draggable and secure controls keep their existing event handlers. The TOC
logo and its tintable window mark resolve through Forever Pixels. Welcome uses
the shared Polestar `emblem` and `wordmark` textures.

## Verification

In the Forever client, the module appeared in the hub and opened its native
settings and workbench. All eight workbench tabs were viewed. Maker changed and
restored a spell target, the out-of-combat press dock advanced from Frostbolt
to the first pause, and picking up MO Frostbolt showed the pickup HUD. The
Go to tab search opened Maker with Enter. The workbench and hub were checked
under Polestar and Hearth. At 80% scale, the final Maker source labels fit
after widening the buttons and reducing their icon tiles. A Character sort change persisted across reload
and the Account values remained separate. The test preference, Account
selection, original skin, and 100% scale were restored.

Offline checks exercised the Lua 5.1 sources, suite registration and migration,
current-profile reset, dropdown validation, Maker and its layouts, protected
macro writes and pickup, press arming and bar binding in simulated combat,
One Button Pad, and the Forever Pixels and Polestar smoke tests. Live combat
lockdown and every individual dialog or error branch were outside the live pass.
