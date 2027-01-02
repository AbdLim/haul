# Haul design

Haul is a quiet native tool. It is open all day and looked at for seconds: "is
it done yet, how long, did anything go wrong". The screen answers those and
then stays out of the way.

Agreed with the owner in January 2027.

## Principles

1. **What is moving stands out; what is finished rests.** A running download has
   a bar and a speed. A finished one is a plain line of text.
2. **Orange means motion or the main action.** Progress, the speed graph, and the
   one primary button in a view. Selection, switches and "Done" are neutral. If two orange things compete, one of them is wrong.
3. **Every way out is in view.** Pause, cancel and retry sit on the row itself. A
   right-click menu may repeat an action, never be the only place for it.
4. **Say it in words.** Plain sentences in sentence case. No codes, no capitals
   for emphasis, no dots or dashes joining fragments.
5. **Look at home.** System font, system spacing habits, light and dark alike.

## Tokens

All in `app/lib/app/theme`. Widgets never choose a colour or a gap themselves.

| Role | Light | Dark | Use |
| --- | --- | --- | --- |
| `bgWindow` | `#F6F7F9` | `#14171C` | The window |
| `bgSurface` | `#FFFFFF` | `#1C2027` | Settings groups, the detail panel, a hovered row |
| `bgElevated` | `#FFFFFF` | `#232831` | Dialogs and menus |
| `selection` | text at 8% | text at 10% | The chosen row, filter or pane |
| `textPrimary`, `textSecondary` | `#14171C`, `#4A5360` | `#F4F5F7`, `#A3ABB8` | Names, then details |
| `accent` | `#F25C05` | `#F25C05` | Motion and the main action |
| `success`, `warning`, `danger` | | | A state, never decoration |

**Type.** The system font at 12, 13 and 15; 13 is the base. Space Grotesk only
for the wordmark, view titles and the speed readout. Digits that change use
tabular figures.

**Space.** 4, 8, 12, 16, 24, 32 (`HaulSpace`). **Corners.** 8 for controls, 10 for
rows and groups, 14 for dialogs.

**Motion.** Only to show what changed: a bar moving, a row arriving, a tick
drawing once. Under Reduce Motion everything is a short fade.

## The list

```
[icon]  ubuntu-desktop-amd64.iso                     7.63 MB/s  ||  x
        195 MB of 572 MB, 49s left
        =========-----------------------

[icon]  design-system-handbook.pdf                                  v
        17.2 MB
```

- The bar lines up with the text, and only shows when there is progress to show:
  connecting, downloading, paused, or stopped part way.
- Speed has its own right-aligned column, so the running rows can be compared.
- Unfinished rows always show their buttons. A finished row shows a quiet tick,
  and on hover a button to find the file.
- A waiting row does not animate. Nothing is happening yet.

## The menu bar

- A plain system menu, not a window of our own. Status first, then what needs a
  look, then actions, with Quit last.
- It names up to five running downloads and counts the rest. Lines with nothing
  to say are left out rather than shown empty.
- With its window closed Haul is not in the Dock.

## Settings

- Panes are grouped by what someone came to change: the app, downloads, the
  network. Everything about the browser is in one pane.
- A label says what the setting is. Help text is there only if it adds something.
- Changes save at once, so "Done" just closes: it is not a primary button.

## Dialogs

- A dialog is titled with the words of the button that opens it: **Add
  download**.
- The confirming button names the action. Cancel comes before it.
- A destructive action is written in `danger` and is never the filled button.

## States

Every list and form has empty, loading, error and long-content states. Long names
end in an ellipsis; long paths keep their end, which says the most.
