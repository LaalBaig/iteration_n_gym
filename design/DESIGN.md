# Design decisions: visual overhaul (FT-28, FT-29, FT-30)

Last updated: 2027-01-01. Building in the app started on the branch `visual-overhaul`; the "State" column says what is built.

- **Drawings:** https://claude.ai/artifact/RDLdzAfmsryPB9EALzF4Qh (private to the owner). The newest rows are at the bottom; older rows are rejected or earlier steps.
- **Scripts that made them:** `design/drawings/`.
- **Not this:** `../design.md` describes Claude's own website. Use it for ideas only.

## Goal

The app should feel like a premium app that Apple or Spotify could have made: Apple's structure, Spotify's energy, our own identity. What bothers the owner now: mismatched components, weak hierarchy, uneven alignment and spacing (mainly the Stats tiles), and half-finished stats on the exercise page. Function, visibility and clear affordances come first.

## Status

| Screen | State | Drawings (file names start with) |
|---|---|---|
| Workout tab | **Built.** Agreed: purple, text link. Redrawn with the one system | `N1`, new user `N2` (before: `H1-Link`, `H3-New-User`) |
| Active workout | **Built.** Agreed. Its set rows are also in the exercise page, the routine editor and the past-workout editor | `N14` for the screen and its bottom bar; `N15` for the exercise list; `N13` for the target and start time sheets; `N6` options; `N7` no exercises yet (before: `W1` to `W5`, `N3` to `N5`, `N9` to `N12`) |
| Save workout | **Built.** Agreed | `N13-Save` |
| New record, and workout summary (FT-31) | **Built.** Agreed | `N16`, `N17` |
| Stats tab (FT-29) | **Built.** Agreed | `N8` (before: `X1` to `X6`) |
| Exercise page (FT-30) | **Built.** Agreed | `E1` to `E7`; the "Log sets" sheet in its latest form is `N11-Log-Sets` |
| History, and one past workout (view, edit, delete) | **Built.** Agreed | `N18`, `N19` |
| Routine (new, edit), and add exercises | **Built.** Agreed | `N20`, `N21` |
| Exercises tab, and your own exercise (new, edit) | **Built.** Agreed | `N22`, `N23` |
| Recently deleted, and Profile | **Built.** Agreed | `N25`, `N26` |
| Explore routines, export, onboarding | **Built.** Agreed | `N27`, `N28`, `N29` |

## Decided by the owner

1. **Colour:** graphite and one purple. Copper and lime were drawn and not chosen.
2. **Font:** keep DM Sans.
3. **Start workout** is fixed above the tab bar. It is the only solid white shape on the screen (black in light mode).
4. **Routines are a list**, not tiles. "+ Create" is a labelled, filled button (it was outlined before); Explore is quieter text.
5. **History tile:** two columns. Left, a 9 week heatmap; right, the week streak, the records this month, and a "View history" text link. The whole tile opens the history. No title row, no "See all": they broke the balance.
6. **No badges or medals** for streaks. Records are the reward.
7. **No "Last workout" tile** on the Workout tab.
8. An earlier purple hero card with totals and a streak was "too heavy" (roadmap 7c). Keep this tile quiet.

9. **One system for spacing and corners**, close to Apple's, on all screens.
10. **Few hard lines.** Lines between rows are subtle and do not go edge to edge, as in the iPhone Settings app. The values are in "Spacing, corners and lines".
11. **Stats tab:** three cards (volume, muscles, exercises) in place of six. Rolling periods (7 days, 4 weeks, 12 months, all time) in place of calendar periods, which are empty on the first day. The body view (FT-25) and the radar (FT-24) are two views of the muscles card. On the radar, a set counts once for each body region, at its highest value.
12. **Weekly goal:** 3 training days by default.
13. **The owner often switches between two exercises** in a workout.
14. **Active workout: exercises always stay open** (`N12`). No exercise is closed or made smaller, also when it is not in use, finished or not started. There is no close arrow. Finished sets stay visible.
15. **Any order (`N14`):** most users do not follow the order of the routine, so the app does not guess the next set. No "Complete set" button at the bottom: the tick in the row logs the set. The next open set of every exercise has the same strength; there is no "current" exercise. The page does not scroll by itself. The bottom bar has "Exercises" (a list with progress; a tap jumps to the exercise; "Add exercise") and "Rest". The list stays available during a rest or a timed set. Each row has a handle to change the order (`N15`); this takes the place of the separate reorder page, and "Reorder exercises" in the options opens this list. The routine keeps its own order. The live notification keeps the app's rule: it continues from the exercise where the last set was done.
16. **Add and remove a set (Active workout):** "Add set" is a filled grey button below the last set, with a minus button beside it that removes the last set if it is not done. To remove any other set, swipe its row left or tap its number, then tap Remove. "Undo" shows after each removal. The last remaining set cannot be removed. This replaces the plain "Add set" in `N3` and `N9`, which had no way to remove a set.
17. **A log, not a to-do list (`N11`):** finished sets never fold or disappear. They stay with their numbers at full strength; only the field boxes go. The tick is a square the size of a field, not a round checkbox. Set rows are 52 high.
18. **Notes:** each exercise has a note field below its name. It shows this workout's note, or the last one in grey ("Last time: ..."), with "Add note" or "Edit" in purple. It opens a sheet. The "Log sets" sheet has the same field.
19. **Start time (`N13`):** a tap on the workout time changes only the start; a small pencil shows that this is possible. A time later than now means yesterday, and the sheet says so. The end time is only on the save screen.
20. **Finish (`N13`):** possible at any time when one set is logged. The save screen says how many sets are not done and will not be saved, and how many typed sets without a tick are saved (the app's rule now).
21. **Set states:** suggestion = grey numbers; typed, no tick = full-strength numbers and a purple tick without fill, and it counts; done = filled purple tick, no boxes. "Skipped" shows below the previous set. A gold star below the set number is a record.
22. **Timed sets:** the square button is "play", and a running set shows a large time. A tap on the time sets a target ("Log as done" skips the timer) or corrects a finished set.
23. **The summary rewards the user:** records, the weekly streak and the like come first, not only totals.
24. **New record (`N16`, FT-31):** when the ticked set beats all earlier workouts, the tick turns gold with a star, the numbers turn gold, and one line above the bar says what was beaten. A stronger vibration. About 4 seconds, then the small star stays. Once per exercise in a workout; never the first time an exercise is logged. No confetti. With "reduce motion" on, there is no animation.
25. **Workout summary (`N17`):** the title is the best true thing: new records, else weekly goal reached, else "Workout done" ("First workout done" for a new user). Then: records, this week with the streak, "Better than last time" (only when something is better), and the workout with "View or edit". Never negative: no "streak lost"; when the goal cannot be reached this week, show only the days. Record text: "Your heaviest yet" or, for more reps at a lower weight, "Your most reps at 70 kg".
26. **Exercise page:** the order is your best, last time, progress, earlier sessions, notes. "Log sets" is the main button and opens a sheet, in place of the card at the top. "Best" is the heaviest set (then the most reps), the most reps, or the longest time. The chart uses dates, and its first measure is the heaviest set, not volume. "Past week" is removed: one exercise has one or two sessions in a week. After one session there is no chart.
27. **History (`N18`):** one card for each month, newest first, with the number of workouts. A row has the date, the first exercises, time, duration, sets, the description, and a gold star with the number of records. Edit and Delete are not on each row any more; they are in the workout. The period chips (All, 7 days, 30 days, This year) go away: the list is already in date order. In their place a calendar finds a day; it opens on the month of the latest workout. If a day has two workouts, the calendar lists both. A search shows the sets of the exercise that matches.
28. **Past workout (`N19`):** the same parts as the summary and the exercise page. New: volume, records on the sets, and a tap on an exercise opens its page. The number of exercises is not shown. Edit uses the set rows of Active workout without ticks, a minus on each row, and "Save changes" at the bottom. Delete asks first, then offers Undo.
29. **Routine (`N20`):** the same set rows as the edit page of a past workout. "Save routine" is the main button. The order changes in the list with handles, not in a separate mode. The help banner becomes one text in the empty state. New: an exercise that the user did before starts with the sets of the last time, not with one empty set.
30. **Add exercises (`N21`):** choose several exercises, then "Add 3 exercises" (the app adds one and closes). New: "Used recently", groups and a filter by muscle group, and search in muscle names too. The app has all this data. "Replace" still takes one tap. The same page serves an active workout and the Exercises tab; the question about a deleted exercise (`N21-Restore`) shows only there, as now.
31. **Exercises tab (`N22`):** the order is by last use: Last 7 days, Last 4 weeks, Earlier, Not done yet. A row has the name, the muscles and the last date; "Yours" marks the user's own exercises. New: a filter by muscle group, and search in muscle names too. "+ Add" is small, at the top right, because logged exercises come into the list automatically; the large button shows only when the list is empty. Delete is a swipe with Undo. Recently deleted is a quiet button with a number, and shows only when it has something.
32. **Your own exercise (`N23`):** "How you log it" is one choice (weight and reps, reps only, time) in place of "Exercise Type", "Advanced Options" and "Time-based?". The main muscle and the other muscles are chosen separately, and a body picture shows them. Name problems show below the name, with "Bring it back" for a deleted exercise. New: "Delete exercise" on the edit page (to Recently deleted, with Undo), and a question before changes are lost. During a workout with the exercise, the way to log it cannot change.
33. **Body picture (`N24`):** the figure by Ryan Graves, in our colours, on Stats, the exercise page and the custom exercise. It replaces our own figure; the earlier rows `X1` to `X6` keep the old one. The shapes are in `design/drawings/body_graves.json`, one for each of our 22 muscles on the body, so the app needs no package. Some borders are our own and approximate: the middle and lower chest, Rhomboids, Rotator Cuff and Brachialis.
    - **Licence:** CC BY 4.0. The app must show "Body picture by Ryan Graves, CC BY 4.0, modified", with links to the source and the licence (in Profile, decision 35).
    - **Before the release:** open the [original page](https://www.figma.com/community/file/1320468164820924031) and confirm the licence. Two packages (`muscle_mapper`, `flutter_body_atlas`) state it, but Figma blocks automatic access, so nobody has checked the page itself.
34. **Recently deleted (`N25`):** each row has the name, the muscles, the last date, "Bring back" and a quiet delete button. New: Undo after "Bring back". The order is by last use, because the app does not save when an exercise was deleted. "Delete for good" asks first. Its text follows the app's rule: past workouts show an exercise of the app as "Hack Squat (Deleted)", but keep the name of the user's own exercise.
35. **Profile (`N26`):** one quiet page that fits without scrolling; no purple card. The name, totals, weekly goal, body weight, appearance, export and "Clear all history". Clear is visible, not hidden in a "Danger zone"; the question shows how many workouts and sets are lost and offers "Export first". Export and Clear do not show when there is no history. The name can be empty.
    - **New settings:** the weekly goal (1 to 7 days), and "Auto" for the appearance (the app cannot go back to the iPhone's setting now).
    - **New rows:** "Credits and licences" (the credit of decision 33, and the software licences), the version, and "Privacy policy". Apple asks for that link inside the app; the owner must give the address.
36. **A change of the weekly goal (FT-32):** the new goal starts in the current week. Earlier weeks keep the goal they had, so a higher goal cannot break a streak that exists. The app must save each goal with its start date.
37. **Explore routines (`N27`):** the six ready-made routines in three groups (full body; push, pull, legs; upper and lower body), without "(PPL)" in the names. A tap shows the exercises with muscles, sets and reps. New: "Add all 3" for a group, and Undo. The page stays open after an add, and the row says "Added"; the same routine can be added again from its sheet.
    - **Done in the app (2027-01-01):** the routines now use names from `assets/exercises.json` (`lib/constants/ready_made_routines.dart`). Before, 15 of the 19 names were not in the list, and logging one made a second exercise without muscles. "Triceps Extension (Cable)" became Tricep Extensions and "Overhead Press (Dumbbell)" became Dumbbell Shoulder Press. Saved routines and sets are repaired at launch (`moveToCatalogNames()`); the dumbbell Romanian deadlift stays separate when the user has sets of both.
38. **Export (`N28`):** the same choices as now: all workouts or one exercise, CSV or JSON. The button says what the file contains ("Export 231 workouts"). The list shows only exercises with sets. The page says that the app cannot read the file back in, and JSON is no longer called a backup, because there is no import.
39. **Onboarding (`N29`):** name, body weight, weekly goal (new, 3 days selected), then a last page with the empty week and the goal. The name and the body weight can be skipped; the app requires the name now. No purple glow.
    - **Done in the app (2027-01-01):** the body weight field accepts a comma, here and in Profile. Before, 78,5 became 785. Keep `bodyweightInputFormatter` and `parseBodyweight()` in the new screens.

## Chosen while building, not confirmed by the owner

- **Heatmap steps:** 1 to 7 sets in a day, 8 to 15, 16 or more.
- **History tile without a streak:** "2 days this week", or the number of workouts when this week is empty.
- **Records this month:** an exercise counts once per workout, and not in its first workout (decision 24).
- **Save workout, start:** the sheet has a day wheel too (up to one year back). The drawing shows only the clock, but the app could change the day already. A start later than now cannot be saved.
- **Summary title "Weekly goal reached":** only for the workout that reaches it, not for a fourth day.
- **Summary, "This week":** not shown for a workout that is entered for another week.
- **"Better than last time":** a heavier top set; or more reps in total, when the top weight is not lower and the volume is higher; or a longer total time.
- **Delete a routine:** no question first; "Undo" shows, as for exercises (decision 31).
- **Stats, comparison:** a difference under 2 percent is "about the same". The 12 months are compared with the year before up to the same day. When the time before has no volume, the text says so.
- **Stats, body colours:** three steps, by thirds of the most trained muscle. An exercise that names only a region (Legs, Arms, Back, Shoulders) colours all of that region.
- **Stats, "Record":** not shown for all time, and not for an exercise's first workout.
- **Stats, only timed sets in the period:** no bars, because there is no volume to show.
- **Exercise page, records:** no star on the sets of the first session, as elsewhere (drawing `E6` shows one).
- **Exercise page, chart:** a short history starts at its first day, not at an empty year. Without an earlier period, it compares with the first day.
- **"Log sets":** it starts with the sets of last time. For timed sets, last time's time is the target, and the row has "play". Saving asks no question first; "Undo" shows. What was entered stays when the sheet is closed.
- **Rest on the exercise page:** the round button starts a rest, then shows the time left; a tap opens less, more and "Skip".
- **All sessions, and all notes:** not drawn. They use the rows of the exercise page.
- **History, star:** the number counts each exercise once in a workout, as the tile on the Workout tab does. The workout itself can show "Record" on more sets.
- **History, search:** if more exercises of a workout match, the row shows the sets of each. A workout that matches by its description keeps its normal row.
- **Calendar:** always six weeks high, so that the arrows stay in place. It goes from the month of the first workout to this month.
- **Edit a past workout:** "Remove" on an exercise offers Undo. Sets that were logged outside a workout have only "Time", no end and no duration.
- **Routine, remove an exercise:** it goes at once, with Undo. The "Previous" column is gone: the values of the last time are already filled in.
- **Routine, replace:** the sets stay if both exercises are logged in the same way. If not, the new one gets the sets of its own last time.
- **Order lists** (routine, and "Exercises" in the active workout) have a thin line between the rows, as drawn for the routine.
- **Add exercises, "Used recently":** without the exercises that are already in the routine or workout, and not when the page is opened from the Exercises tab.
- **Add exercises, your own:** listed under the group of its main muscle. "Delete for good" asks first; "Move to Recently deleted" has Undo.
- **Add exercises, create:** with nothing selected, the new exercise is added at once. With a selection, it joins the selection.
- **Add exercises, nothing found in one muscle group:** the page also offers to search all muscles.
- **Replace** starts with the muscle group of the old exercise.
- **Exercises tab, delete:** the red "Delete" appears while you swipe, and a full swipe deletes, as with routines on the Workout tab. The drawing stops half way and waits for a tap.
- **Exercises tab, after adding:** the search and the muscle filter are cleared, so the new exercise is in view.
- **Your own exercise, "Bring it back":** only when you make a new one. On the edit page it would throw your changes away, so there the text says where to find the deleted one.
- **Your own exercise, delete:** closes the exercise page too. The message with Undo shows on the page below.
- **Recently deleted, never done:** the row says "Not done yet" in place of the last date.
- **Recently deleted, "Delete for good":** an exercise of your own keeps its name in past workouts. The same button in Add exercises adds "(Deleted)" to the name.
- **Profile, privacy policy:** the row is hidden until the owner gives the address of the page.
- **Profile, body weight:** an empty field with "Save" means no body weight. "0" shows "Type a weight above 0."
- **Profile, weekly goal:** the seven circles are a little smaller on a 320-point phone, so that they fit in one row.
- **Explore routines, "Added":** shows for a routine that is in your list now, also under its old name "(PPL)". If you change its name or most of its exercises, "Add" comes back.
- **Export, one exercise:** the list also has deleted exercises, because their sets are in your history.
- **Export, order in the file:** the sets of one exercise are together, in the order you did the exercises. Before, the sets of different exercises were mixed.
- **Onboarding, small phone:** no icon, because the keyboard needs the room.
- **Onboarding, saving:** everything is saved after the weekly goal. If you close the app before that, the questions start again.
- **Start of the app:** the purple glow behind the icon is gone here too, to match onboarding.
- **Launch image (iPhone):** the app's icon on the page colour, light and dark, in place of the empty placeholder. The app's own start animation goes on from it. It follows the iPhone's appearance, not the one chosen in Profile, because iOS shows it before the app runs.

## Proposed, not confirmed

- **New work for the streak (FT-32):** built. The streak is in `streak_utils.dart`; the goals with their start dates (decision 36) are in the app's settings (`weekly_goal.dart`), not in the database.
- **Cards, not full width:** cards keep the 16 page margin on all screens. Full width gives 32 points more, and the set row does not need them.
- **Weekly streak:** a week counts when the weekly goal of training days is met (default 3, decided; the user can change it). Rest days do not break it, and the current week cannot break it until it ends. Built; the goal is set in Profile.
- **Hide zeros:** no "0 records" line; no streak line before the first full week.
- **New user:** two of the app's ready-made routines with an "Add" button, in place of an empty box.
- **Active workout:** the bottom bar is for rest, stop and a jump to an exercise. Finish is a quiet grey button. The "coming soon" buttons (Settings, Add To Superset) are removed.

## Rules for every screen

- **One main action** per screen: solid white (black in light mode), near the thumb. Nothing else is solid white. Active workout is the exception: its action is the tick in each row, and only "Skip" (rest) and "Stop" (timed set) are solid white.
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
| Line (outline of a tick circle, selected part of a switch in dark mode) | `#4A4A54` | `#D9D9E1` |
| Text | `#FFFFFF` | `#111114` |
| Secondary text | `#B9B9C3` | `#5A5A64` |
| Purple / on purple | `#A99CFF` / `#0E0A2A` | `#4C3BC9` / `#FFFFFF` |
| Main button / its text | `#FFFFFF` / `#0B0B0D` | `#111114` / `#FFFFFF` |
| Gold | `#E6C47C` | `#7A5B10` |
| Red | `#FF8A80` | `#B81F1F` |
| Heatmap: empty, 1, 2, 3 | `#303037` `#4B4390` `#7A6DCB` `#A99CFF` | `#EDEDF3` `#BDB4F0` `#8072DC` `#4C3BC9` |

The rest timer's bar uses heatmap step 1.

- **Text sizes used:** 34 page title, 20 section and card title, 17 row title and main button, 15 small button and link, 14 secondary, 12 column label. Large numbers: 40, 56. The size 24 was dropped.

### Spacing, corners and lines

`check()` in `design/drawings/10_one_system.py` stops when a drawing leaves these values.

| Use | Value |
|---|---|
| Page margin | 16 |
| Inside a card; between different cards; page title to content | 16 |
| Section title to its content | 12 |
| Related items; cards of one list | 8 |
| Label to value, icon to text | 4 |
| Before a new section | 24 |
| Heights of rows, fields and buttons | 44, 52, 56 (main button), 60, 68 |

20 is allowed between two columns. Exceptions: the iPhone's safe areas, small optical shifts for icons and large numbers, the 3 point inset of the period switch, and heatmap squares (24 high).

- **Corners:** sheet 32, card 24, field or block inside a card 12, small square 4, buttons half their height. An inner corner is the outer corner minus the space between them: 24 - 12 = 12. In Flutter use Apple's continuous corner (`figma_squircle` is already in the app).
- **Lines:** 1 point in the Raised colour, from the start of the text to 16 before the card's edge, and only between rows of a list. Use space between other parts. Fixed bars have no line: content fades out over 24 points. Only the tick circles keep an outline.
- **Measured in the iPhone Settings app (390 points wide):** margin 16, card corner about 26, line `#38383B` on `#1C1C1E`, from the text to 20 before the edge.

## Fix now or later

Rules that repeat on every screen are fixed in the drawings. Details of 1 or 2 points, icon weight, motion and press feedback wait for the real app, because Flutter draws text a little differently from a browser.

## Order

1. Done: all screens are drawn and agreed, and built in the app. Next: try the app on a real iPhone.
2. Release 1.2.0, then move to Xcode 27 (FT-27).
3. In Flutter: shared styles and components first, then one screen at a time, in light and dark mode. Add a test that fails when a theme text colour has too little contrast. At the start of this work, the screens had 17 font sizes, 14 corner sizes, 24 gap sizes and 107 direct colours.

## How to change the drawings

- Each script runs the one before it. Work in a copy, outside the repo. In an empty folder, with `R` as the path of the repo:
  `cp $R/design/drawings/*.py $R/design/drawings/check/* $R/design/drawings/*.json $R/gym_app_winter/assets/exercises.json . && mkdir project && cp support.js project/ && python3 24_explore_export_onboarding.py`
  This writes 206 screens and `canvas.json` into `project/`. The script stops if a screen breaks the spacing rules. The index has 210 screens: `N24-Body-C` and `N24-Body-D` are only on the page, because their sources are not in the repo.
- `support.js` shows a drawing in Chrome without the live page. It is for local tests only: never send it to the page.
- `python3 shots.py 844 N20-Routine-New-Dark N21-Add-Dark` makes `s.png`, a picture of the named screens (844 is the height; up to 6 at once works well).
- `bash press.sh N20-Routine-New-Dark` presses the controls in order and reports errors, cut text and missing values. It can leave a page early (a Back button), so a low count means that not all controls were tested. Test the main path with separate steps too.
- To update the page, use the claude-artifacts tools: `list_files` for the live version, then `publish_files` in `patch` mode with the new files (`project/<name>.dc.html`) and `project/canvas.json`. The last row starts at y 38130 and is 844 high; start the next one at about y 39330, with its title 260 higher.
- The scripts share variable names, and later ones replace earlier ones (`S` is no longer the icon attributes after script 3). For new screens, start a new script and use `i2()` from script 8 for icons.
- The owner can edit the page by hand. Before an update, read the live files and the live `canvas.json`, and keep every difference. Then send only the new files and the index.
- The data in the drawings is an example.
- Stats, the one system and the exercise page were checked in Chrome on a Mac. No drawing was checked on a phone.

## How the owner wants to work

- The owner said on 2027-01-01 to build the design, before the release of 1.2.0. `main` stays ready for that release.
- Lose no function. Before a drawing, read the screen's code and list what it can do. Show only data the app has, and say when a drawing needs new data or a new setting.
- Each screen: dark and light, an empty state for a new user, and working buttons where they help to judge the design. New drawings go in a new row at the bottom of the same page; keep the earlier rows.
- Reply in Simplified Technical English, short and clear. Give an honest opinion and one recommendation. Say what was checked and what was not.
- Update this file when the owner decides something. Commit, merge or push only when the owner asks.
