# Phase 3.3 shortcut changes

The table lists the Phase 3.2 component and action IDs. Unlisted bindings stay unchanged. Karousel remains disabled. Raniel Shell retains Ctrl+Meta+Space.

| Key | Original assignments | Phase 3.3 |
|---|---|---|
| Meta+1 | [kwin]karousel-focus-1 · [plasmashell]activate task manager entry 1 | karousel-focus-1 → none (others retained) |
| Meta+2 | [kwin]karousel-focus-2 · [plasmashell]activate task manager entry 2 | karousel-focus-2 → none (others retained) |
| Meta+3 | [kwin]karousel-focus-3 · [plasmashell]activate task manager entry 3 | karousel-focus-3 → none (others retained) |
| Meta+4 | [kwin]karousel-focus-4 · [plasmashell]activate task manager entry 4 | karousel-focus-4 → none (others retained) |
| Meta+5 | [kwin]karousel-focus-5 · [plasmashell]activate task manager entry 5 | karousel-focus-5 → none (others retained) |
| Meta+6 | [kwin]karousel-focus-6 · [plasmashell]activate task manager entry 6 | karousel-focus-6 → none (others retained) |
| Meta+7 | [kwin]karousel-focus-7 · [plasmashell]activate task manager entry 7 | karousel-focus-7 → none (others retained) |
| Meta+8 | [kwin]karousel-focus-8 · [plasmashell]activate task manager entry 8 | karousel-focus-8 → none (others retained) |
| Meta+9 | [kwin]karousel-focus-9 · [plasmashell]activate task manager entry 9 | karousel-focus-9 → none (others retained) |
| Meta+A | [kwin]karousel-focus-left · [plasmashell]next activity | karousel-focus-left → none, plasmashell → switch to next activity |
| Meta+Ctrl+A | [kwin]Activate Window Demanding Attention · [kwin]karousel-columns-squeeze-left | karousel-columns-squeeze-left → none (others retained) |
| Meta+Ctrl+X | [kwin]karousel-columns-width-equalize · [plasmashell]clipboard_action | karousel-columns-width-equalize → none (others retained) |
| Meta+D | [kwin]KrohnkiteDecrease · [kwin]Show Desktop · [kwin]karousel-focus-right | KrohnkiteDecrease → Meta+Alt+Shift+D, karousel-focus-right → none (others retained) |
| Meta+L | [ksmserver]Lock Session · [kwin]KrohnkiteFocusRight | KrohnkiteFocusRight → Meta+Alt+Shift+L (others retained) |
| Meta+R | [kwin]KrohnkiteRotate · [kwin]karousel-cycle-preset-widths | karousel-cycle-preset-widths → none (others retained) |
| Meta+Shift+A | [kwin]karousel-window-move-left · [plasmashell]previous activity | karousel-window-move-left → none, plasmashell → switch to previous activity |
| Meta+T | [kwin]Edit Tiles · [kwin]KrohnkiteTileLayout | KrohnkiteTileLayout → Meta+Ctrl+Shift+T (others retained) |
| Meta+W | [kwin]Overview · [kwin]karousel-focus-up | karousel-focus-up → none (others retained) |

## Guest dispatch checks

In Plasma 6.8.4, KGlobalAccel originally returned KrohnkiteFocusRight for Meta+L. With these changes it returned Lock Session. A physical key event produced LockedHint=yes, and authentication cleared it. The guest emitted the intended globalShortcutPressed actions for the three replacements, Rotate, Show Desktop, Edit Tiles, Overview, attention, the launcher and task entries 1–9. On French AZERTY use Shift with the digits. The unshifted physical 6 key is minus and invoked Zoom Out. A second Show Desktop event was the deliberate toggle back.

Plasma discarded the two legacy activity names. The current action IDs were tested with live reassignment. Meta+A and Meta+Shift+A switched between two distinct activities. These checks cover dispatch for the affected keys. They do not measure each application's response or all unrelated shortcuts.

**Clipboard exception pending approval.** The source retains the Phase 3.2 Plasma binding for Meta+Ctrl+X. The fresh account reset clipboard_action to none. The guest includes plasma6.8-remove-action-menu-shortcut.upd. KGlobalAccel returned no owner and pressing the key emitted no clipboard action. No workaround was forced. A decision is pending on leaving it disabled or explicitly restoring it.
