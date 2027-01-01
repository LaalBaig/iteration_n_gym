# Design decisions: visual overhaul (FT-28, FT-29, FT-30)

Last updated: 2027-01-01. Nothing here is built in the app yet.

- **Drawings:** https://claude.ai/artifact/RDLdzAfmsryPB9EALzF4Qh (private to the owner). The newest rows are at the bottom; older rows are rejected or earlier steps.
- **Scripts that made them:** `design/drawings/`.
- **Not this:** `../design.md` describes Claude's own website. Use it for ideas only.

## Goal

The app should feel like a premium app that Apple or Spotify could have made: Apple's structure, Spotify's energy, our own identity. What bothers the owner now: mismatched components, weak hierarchy, uneven alignment and spacing (mainly the Stats tiles), and half-finished stats on the exercise page. Function, visibility and clear affordances come first.

## Status

| Screen | State | Drawings (file names start with) |
|---|---|---|
| Workout tab | Agreed: purple, text link | `H1-Link`, new user `H3-New-User` |
| Active workout | Drawn, waiting for the owner's comments | `W1` to `W5` |
| Stats tab (FT-29) | Next | |
| Exercise page (FT-30) | Next | |
| All other screens | Not started | |

## Decided by the owner

1. **Colour:** graphite and one purple. Copper and lime were drawn and not chosen.
2. **Font:** keep DM Sans.
3. **Start workout** is fixed above the tab bar. It is the only solid white shape on the screen (black in light mode).
4. **Routines are a list**, not tiles. "+ Create" is a labelled, outlined button; Explore is quieter text.
5. **History tile:** two columns. Left, a 9 week heatmap; right, the week streak, the records this month, and a "View history" text link. The whole tile opens the history. No title row, no "See all": they broke the balance.
6. **No badges or medals** for streaks. Records are the reward.
7. **No "Last workout" tile** on the Workout tab.
8. An earlier purple hero card with totals and a streak was "too heavy" (roadmap 7c). Keep this tile quiet.

## Proposed, not confirmed

- **Weekly streak:** a week counts when the weekly goal of training days is met (proposed default: 3, user can change it). Rest days do not break it, and the current week cannot break it until it ends. The app has no streak code now (`weekStreak` was removed) and no weekly goal setting.
- **Hide zeros:** no "0 records" line; no streak line before the first full week.
- **New user:** two of the app's ready-made routines with an "Add" button, in place of an empty box.
- **Active workout:** one main button at the thumb says what comes next (complete set, rest, stop). Other exercises are closed to one line. Finish is a quiet grey button. The "coming soon" buttons (Settings, Add To Superset) are removed.
- **Open questions:** does the owner often switch between two exercises (then more than one must stay open)? Is 3 days a good default goal?

## Rules for every screen

- **One main action** per screen: solid white (black in light mode), near the thumb. Nothing else is solid white. The one addition is "Skip rest", which takes the main button's place during a rest.
- **Purple** means progress (trained days, ticks, bars) and text links. **Gold** is only for records. **Red** is only for delete and discard.
- **Depth comes from layers**, not borders and shadows: page, card, raised.
- **Text:** three strengths at most, and never half-transparent grey. Contrast at least 4.5:1.
- **Touch areas** at least 44 points high. Icon-only buttons need a spoken label.
- **Alignment:** one shared left edge per column, and equal padding on all sides of a tile. Large numbers align by the top of the digit, not by the text box.
- **Long names must show in full** in the app (FT-16). The drawings cut off only secondary text.

## Values

| Role | Dark | Light |
|---|---|---|
| Page | `#000000` | `#F2F2F6` |
| Card | `#242429` | `#FFFFFF` |
| Raised | `#3A3A42` | `#E7E7EE` |
| Line | `#4A4A54` | `#D9D9E1` |
| Text | `#FFFFFF` | `#111114` |
| Secondary text | `#B9B9C3` | `#5A5A64` |
| Purple / on purple | `#A99CFF` / `#0E0A2A` | `#4C3BC9` / `#FFFFFF` |
| Main button / its text | `#FFFFFF` / `#0B0B0D` | `#111114` / `#FFFFFF` |
| Gold | `#E6C47C` | `#7A5B10` |
| Red | `#FF8A80` | `#B81F1F` |
| Heatmap: empty, 1, 2, 3 | `#303037` `#4B4390` `#7A6DCB` `#A99CFF` | `#EDEDF3` `#BDB4F0` `#8072DC` `#4C3BC9` |

The rest timer's bar uses heatmap step 1.

- **Text sizes used:** 34 page title, 20 section and card title, 17 row title and main button, 15 small button and link, 14 secondary, 12 column label. Large numbers: 40, 56. The drawings also use 24 in two places; merge or drop it when the styles are fixed.
- **Corners:** 16 card, 12 input, 20 sheet top, full for buttons.
- **Spacing:** 4, 8, 12, 16, 20. Page margin 20 (16 on Active workout). The drawings still use 6, 10 and 14 in places; settle this when the styles are built.

## Fix now or later

Rules that repeat on every screen are fixed in the drawings. Details of 1 or 2 points, icon weight, motion and press feedback wait for the real app, because Flutter draws text a little differently from a browser.

## Order

1. Draw Stats and the exercise page; get the owner's comments on Active workout.
2. Release 1.2.0, then move to Xcode 27 (FT-27).
3. In Flutter: shared styles and components first, then one screen at a time, in light and dark mode. Add a test that fails when a theme text colour has too little contrast. At the start of this work, the screens had 17 font sizes, 14 corner sizes, 24 gap sizes and 107 direct colours.

## How to change the drawings

- Each script runs the one before it. Work in a copy, outside the repo: `mkdir project && python3 8_active_workout.py` writes all 44 screens and `canvas.json` into `project/`.
- The scripts share variable names, and later ones replace earlier ones (`S` is no longer the icon attributes after script 3). For new screens, start a new script and use `i2()` from script 8 for icons.
- The owner can edit the page by hand. Before an update, read the live files and the live `canvas.json`, and keep every difference. Then send only the new files and the index.
- The data in the drawings is an example.
- The layouts were checked by measurement and not on a phone.
