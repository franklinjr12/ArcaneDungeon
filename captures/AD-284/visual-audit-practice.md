# Visual audit: captures/AD-284/ad284_1280x720_practice.png

## Open pass (unanchored)
Yes — here are the visual issues visible in `ad284_1280x720_practice.png`, organized by where they appear on screen:

1. **Top-center (Dialogue / Header Banner)**
   - The `"Traders Guild Outpost - Sigil Desk..."` / `"Something in the Uncatalogued Ruins..."` overlay overlaps the upper wall and bookshelves of the room, and its right edge slightly overlaps the top-left border of the right-hand Sigil Desk UI panel.

2. **Upper-center (Sigil Desk)**
   - The `SIGIL DESK` floating label crowds and slightly overlaps the top edges of the two glowing orange lanterns flanking the desk.

3. **Entire room (Wooden Floor Tiling)**
   - The wooden plank floor has thick, uneven horizontal dark gaps/stripes between rows of planks and inconsistent vertical joints, making the floor tiling look misaligned or stretched.
   - Characters, idols, and props (such as the player wizard in the upper-left, the idols, and the crates/barrels in the bottom-left and middle-right) lack consistent ground shadows, making them feel slightly pasted onto the floor.

4. **Center & Center-right (Practice Idols 1–7)**
   - The number labels (`1`–`7`) are rendered directly on top of the lower base of each idol sprite, causing visual clutter.
   - Idols `1`–`3` and `4`–`6` sit on beige rugs/platforms with dashed purple lines, whereas idol `7` (on the right) stands alone on the bare wooden floor without a matching platform/rug.

5. **Middle-right (Exit Door & Label)**
   - The exit door on the right wall is drawn as a front-facing doorway pasted onto the side wall/floor edge with a bright gray/light-blue border, which clashes with the room's wall perspective.
   - The floating `EXIT (F)` label crowds the area near idol `7`'s health bar and idol `3`.

6. **Bottom-right (Guild Factor)**
   - The `GUILD FACTOR` label overlaps the top edge of the purple rug/alcove, and the vertical fringe ticks along the bottom of that purple rug overlap the bottom stone wall border.

7. **Right-hand UI Panel (Text consistency)**
   - Minor UI note: the right panel still refers to `"dummy"` / `"dummies"` (`Test-cast slot 4 on a dummy` and `Effects on dummies: | Combos 0`) rather than practice idols.

## Checklist pass
Visual QA of [ad284_1280x720_practice.png](file:///workspace/repos/ArcaneDungeon-AD-284/captures/AD-284/ad284_1280x720_practice.png):

### 1. Sprites/props crossing, overlapping or poking through walls or outside the room
- **Top-center narrative box (`x ~32%–68%, y ~9%–17%`)**: The `"Something in the Uncatalogued Ruins..."` panel hangs down over the top stone wall and clips/covers the bookshelves along the upper wall.
- **Bottom-center Guild Factor rug (`x ~51%–56%, y ~87%–90%`)**: The purple mat and its bottom fringe extend over and sit on top of the bottom stone wall border.
- **Right-wall exit door (`x ~62%–66%, y ~43%–50%`)**: The grey doorway sprite sits on top of the right stone wall border and slightly protrudes past the wall's inner edge.
- **Upper-left bulletin board (`x ~17%–21%, y ~13%–20%`)**: Slightly overlaps the bottom edge of the top stone wall trim.

### 2. Duplicate or placeholder sprites drawn on top of final sprites
- **No stacked duplicate sprites** (single sprite per object/NPC), **however**:
  - **Practice targets 1–7 (`x ~26%–58%, y ~34%–68%`)**: Instead of pure practice idols, all 7 targets are wooden post dummies with **bullseye rings drawn on their chests** (and the right-hand UI explicitly calls them `"dummy"` / `"dummies"`). Each stands over a faint purple rune circle on the floor/rug.

### 3. Objects overlapping each other or wrong z-order
- **Top-center narrative box (`x ~32%–68%, y ~9%–17%`)** overlaps the top wall and upper-wall bookshelves.
- **`SIGIL DESK` label (`x ~29%–38%, y ~18%–22%`)** overlaps the tops of the two orange lanterns and the upper edge of the Sigil Desk.
- **`GUILD FACTOR` label (`x ~47%–58%, y ~76%–79%`)** overlaps the top of the purple rug and touches the left edge of the merchant stall (`x ~58%–64%`).
- **`EXIT (F)` label (`x ~58%–65%, y ~38%–42%`)** overlaps the right wall border just above the exit door.
- **Target `1`–`3` HP bars (`x ~25%–50%, y ~31%–33%`)** sit very close to/nearly touching the bottom of the Sigil Desk and its floor rune circle.
- **Target `1`–`7` number labels** are drawn directly over the lower posts of the dummy sprites.

### 4. Empty/unused screen bands or world not filling the screen; UI panels covering/shifting the world
- **Empty screen bands**: The room does not fill the 1280×720 frame—there is an empty dark navy/slate band along the **top (`y ~0%–7%`, especially top-left)**, a wide empty dark band along the **bottom (`y ~92%–100%`)**, and a thin dark margin on the **far left (`x ~0%–1%`)**.
- **UI panels covering/shifting the world**:
  - The **right-hand Sigil Desk / Loadout panel (`x ~68%–100%, y ~7%–99%`)** takes up roughly the right third of the screen, confining the playable room to the left two-thirds.
  - The **top-center title and narrative boxes (`x ~29%–72%, y ~2%–17%`)** cover the top wall and upper-wall props.

### 5. Items resting in the wrong place
- **Target 7 (`x ~56%–58%, y ~46%–54%`)**: Placed alone on the bare wooden floor to the right of the two tan practice rugs, whereas Targets 1–3 and 4–6 are aligned on the two tan practice mats.
- Desk/shelf/stall items (books/orb/quill on the Sigil Desk, bottles on the top-left shelf and bottom-right stall) are properly resting on surfaces.

### 6. Floor/zones: customer area vs. staff work area
- Not a traditional customer/staff shop, but **zone separation is weak**:
  - The two tan practice mats (`x ~25%–53%, y ~39%–47%` and `y ~61%–68%`) clearly mark the target-practice lanes, and the Sigil Desk (`x ~30%–38%, y ~22%–30%`) marks the crafting station.
  - However, the **Guild Factor / merchant stall (`x ~51%–64%, y ~75%–89%`)** is tucked against the bottom-right wall with no distinct floor zone or boundary separating it from the combat/practice floor, and **Target 7** sits awkwardly in the middle-right walkway between the practice lanes, exit door, and merchant area.
  - Uniform dark-brown plank flooring with harsh horizontal dark seam lines across the whole room reduces zone readability.

### 7. Queue/crowd logic
- No character stacking or queue overlap (only the player at `x ~17%, y ~39%` and Guild Factor at `x ~53%, y ~83%`).
- **Minor path/door crowding**: **Target 7 (`x ~57%, y ~50%`)** and the **crates/barrel (`x ~62%, y ~63%`)** sit close to the **Exit door (`x ~64%, y ~46%`)**, crowding the right-side exit approach.

### 8. Mixed pixel density, perspective mismatches, missing contact shadows, unreadable text, UI style clashing
- **Mixed pixel density**: High-res smooth vector fonts in all UI panels, world-space labels (`SIGIL DESK`, `EXIT (F)`, `GUILD FACTOR`), and especially the tiny `1`–`7` numbers on the dummies clash with the chunky low-res pixel-art world. The thin, crisp borders on the floating red HP bars also clash with the pixel art.
- **Perspective mismatch**: The **exit door (`x ~64%, y ~46%`)** is drawn front-facing (facing the camera) while placed on the east/right vertical wall.
- **Missing contact shadows**: The player (`x ~17%, y ~39%`), 7 dummies, crates/barrels (`x ~4%–8%, y ~79%–87%` and `x ~60%–64%, y ~60%–67%`), and Guild Factor NPC lack ground contact shadows.
- **Unreadable / awkward text**:
  - Target numbers `1`–`7` on the dummy bases are tiny and low-contrast against the wood sprites.
  - Right-hand stats line `"Effects on dummies: | Combos 0"` (`x ~70%–90%, y ~73%`) has an empty/blank value before the `|` separator.
- **Visual/tile artifact**: Harsh dark horizontal seam bands repeat across the wooden floor planks.

---

SEVERITY: BLOCKER - Bullseye target dummies (labeled "dummies" in UI) are shown instead of the expected practice idols across targets 1–7 (center and middle-right).
SEVERITY: BLOCKER - Top-center narrative box ("Something in the Uncatalogued Ruins...") overlaps and covers the room's top wall and upper bookshelves (x ~32%–68%, y ~9%–17%).
SEVERITY: MAJOR - Empty dark screen bands border the top (y ~0%–7%) and bottom (y ~92%–100%) of the 1280x720 frame instead of the world filling the viewport.
SEVERITY: MAJOR - Guild Factor's purple mat overlaps the bottom stone wall border (x ~51%–56%, y ~87%–90%).
SEVERITY: MAJOR - Exit door on the right wall (x ~62%–66%, y ~43%–50%) uses a front-facing perspective on a side wall and protrudes over the wall border.
SEVERITY: MAJOR - Target 7 (x ~56%–58%, y ~46%–54%) is stranded off-mat on the bare floor, crowding the exit door approach.
SEVERITY: MAJOR - Mixed pixel density between chunky pixel-art sprites/tiles and high-res smooth vector text/HP bars, especially the tiny `1`–`7` labels over dummy bases.
SEVERITY: MAJOR - Missing ground contact shadows under the player, dummies, Guild Factor NPC, and crates/barrels.
SEVERITY: MINOR - World-space labels (`SIGIL DESK`, `GUILD FACTOR`, `EXIT (F)`) overlap adjacent lanterns, rugs, stalls, and wall borders.
SEVERITY: MINOR - Wooden floor tiles show harsh repeating dark horizontal seam bands across the room, weakening zone readability.
SEVERITY: MINOR - Right-panel stat line `"Effects on dummies: | Combos 0"` displays an empty value before the pipe separator.

# Visual audit: captures/AD-284/ad284_1920x1080_practice.png

## Open pass (unanchored)
Here are the visual issues visible in `ad284_1920x1080_practice.png`, organized by where they appear on screen:

1. **Top-center dialogue/banner overlapping room art & right UI panel**
   - **Where:** Top-center (`"Traders Guild Outpost - Sigil Desk..."` and `"Something in the Uncatalogued Ruins..."` boxes).
   - **Issue:** The lower dialogue box hangs down over the top wall of the room, covering the bookshelf/props on the upper-right wall. Its right edge also touches/overlaps the top-left corner of the right-hand Sigil Desk panel.

2. **`Pause (Esc)` button overlapping the right-hand panel border**
   - **Where:** Top-right corner.
   - **Issue:** The `Pause (Esc)` button sits directly over the top-right frame/border of the Sigil Desk UI panel instead of fitting cleanly inside or above it.

3. **Wall props overlapping the top stone wall trim**
   - **Where:** Upper-left to upper-center wall.
   - **Issue:** The notice/bulletin board (upper-left) overlaps the dark stone brick trim at the top of the wall. The `SIGIL DESK` label box (upper-center) also covers the upper wall and crowds the tops of the two flanking lanterns.

4. **Wooden floor tiling seams**
   - **Where:** Across the entire room floor (left two-thirds of the screen).
   - **Issue:** Thick, dark horizontal gaps/seams repeat across the wooden plank floor every few rows, making the floor look banded/striped rather than a continuous plank surface.

5. **Detached health bars & low-contrast numbers on practice idols**
   - **Where:** Center of the room (idols `1`–`6` on the two tan mats, and idol `7` on the middle-right).
   - **Issue:**
     - Each idol's red health bar floats noticeably high above its head with a large empty gap.
     - The white numbers (`1`–`7`) are drawn directly over the lower bodies of the idols, reducing readability against the brown pixel art.
     - Idol `7` (middle-right) is missing the tan mat, purple circle, and dashed connector line that idols `1`–`6` have, and the purple interaction circle in front of the Sigil Desk is partially tucked under the desk's front edge.

6. **Right-side `EXIT (F)` door & label alignment**
   - **Where:** Middle-right edge of the room (just left of the Sigil Desk UI panel).
   - **Issue:** The grey stone doorway protrudes across the inner edge of the right wall and lacks a clear floor threshold, while the `EXIT (F)` label box overlaps the outer stone wall border.

7. **`GUILD FACTOR` label overlapping the rug and merchant stall**
   - **Where:** Bottom-center-right of the room.
   - **Issue:** The `GUILD FACTOR` nameplate overlaps the top edge of the purple rug the NPC stands on, and its right edge crowds/touches the red-and-white striped awning of the stall next to it.

8. **Unused dark void margins around the room**
   - **Where:** Far-left edge and top-left corner outside the stone walls.
   - **Issue:** Because the room is framed to the left of the wide UI panel, there is a plain dark-blue/slate empty border visible along the left and top-left outside the dungeon walls.

## Checklist pass
Visual QA of [ad284_1920x1080_practice.png](file:///workspace/repos/ArcaneDungeon-AD-284/captures/AD-284/ad284_1920x1080_practice.png) (`1920x1080`):

1. **Sprites/props crossing, overlapping, or poking through walls or outside the room:**
   - **Top-center (`x≈33%–68%, y≈8%–17%`):** The narration box (*"Something in the Uncatalogued Ruins has opened a rift..."*) hangs down over the top stone wall and clips the upper half of the right-side bookshelf (`x≈46%–52%, y≈14%–17%`).
   - **Middle-right (`x≈62%–66%, y≈42%–51%`):** The exit door sprite straddles the right wall and protrudes slightly past the inner wall edge into the outer border, with the `EXIT (F)` label extending across the wall line.
   - **Bottom-center-right (`x≈48%–55%, y≈78%–88%`):** The purple rug under the Guild Factor NPC sits flush into/overlaps the bottom stone wall trim.

2. **Duplicate or placeholder sprites drawn on top of final sprites:**
   - **None observed.** All 7 practice targets (`1`–`7`) are rendered as carved practice idols (not bullseye dummies), with no duplicate or placeholder sprites stacked underneath or on top of them.

3. **Objects overlapping each other or wrong z-order:**
   - **Top-center (`x≈30%–72%, y≈2%–8%`) & top-right (`x≈89%–99%, y≈2%–7%`):** Both the top-center title banner and the `Pause (Esc)` button overlap the top corners of the right-hand `Sigil Desk` UI panel.
   - **Top-center (`x≈29%–38%, y≈18%–22%`):** The `SIGIL DESK` floating label overlaps the tops of the two desk lanterns and the upper edge of the desk.
   - **Bottom-center (`x≈47%–58%, y≈76%–80%`):** The `GUILD FACTOR` floating label overlaps the purple mat and clips the left edge of the merchant stall's red-and-white awning (`x≈57%–58%`).
   - **Middle-right (`x≈55%–65%, y≈38%–44%`):** Idol 7's red health bar sits very close to the `EXIT (F)` label.

4. **Empty/unused screen bands or world not filling the screen; UI covering/shifting the world:**
   - **Top (`y≈0%–7%`), bottom (`y≈92%–100%`), and left edge (`x≈0%–0.5%`):** Empty dark-slate bands frame the room instead of the world filling the viewport.
   - **Right third (`x≈68%–100%, y≈7%–99%`):** The `Sigil Desk` panel occupies the right third of the screen; while mostly beside the room, its top-left corner is overlapped by the top-center title/narration boxes.

5. **Items resting in the wrong place:**
   - Desk items (scroll, rune tablet, quill) and merchant stall bottles sit properly on their counters.
   - **Middle-right (`x≈56%–59%, y≈46%–56%`):** Practice idol `7` stands directly on bare floor planks off to the side, whereas idols `1`–`3` and `4`–`6` stand neatly aligned on light-tan runner mats.

6. **Floor/zones (customer vs. staff/work area):**
   - **Entire room (`x≈2%–65%, y≈14%–89%`):** The entire floor uses identical horizontal brown wooden planks. Aside from the two runner mats under idols `1`–`6` and the small purple mat under the Guild Factor, there is no visual floor zoning separating the Sigil Desk workstation, the practice range, the Guild Factor stall, and the exit path.

7. **Queue/crowd logic:**
   - **No defects.** Only the player wizard (`x≈16%–19%, y≈36%–44%`) and the Guild Factor NPC (`x≈51%–54%, y≈80%–87%`) are present; neither is stacked or blocking a doorway (though idol `7` sits near the exit approach).

8. **Mixed pixel density, perspective mismatches, contact shadows, unreadable text, UI style clashing:**
   - **Mixed pixel density:** Crisp high-DPI UI text, floating labels, and idol numbers (`1`–`7`) contrast with chunky low-res pixel art. The exit door (`x≈62%–66%, y≈42%–51%`) appears smoother/differently scaled than the surrounding pixel-art walls.
   - **Missing contact shadows:** The player, practice idols `1`–`7`, crates/barrels, lanterns, desk, and merchant stall lack soft/pixel contact shadows on the floor.
   - **Floor contrast:** Thick black horizontal gaps between floor planks create strong visual noise behind foreground sprites.
   - **UI copy / style:** The clean dark-slate/gold UI clashes slightly with the pixel-art world, and the right panel text (`x≈70%–95%, y≈18%–21%`) reads *"Test-cast slot 4 on a dummy"* even though the targets are practice idols.

SEVERITY: MAJOR - Top-center narration box overlaps the room's back wall and clips the upper-right bookshelf, while the title banner and Pause (Esc) button overlap the top corners of the right-hand UI panel.
SEVERITY: MAJOR - Room does not fill the viewport, leaving empty dark-slate bands along the top (~7%) and bottom (~8%) of the screen.
SEVERITY: MAJOR - Exit door sprite straddles the right wall boundary and looks smoother/differently scaled than the surrounding pixel art.
SEVERITY: MAJOR - Practice idol 7 stands on bare floor planks without a runner mat like idols 1–6, and the right-hand UI copy still says "dummy" instead of "idol".
SEVERITY: MINOR - Floating labels ("SIGIL DESK", "GUILD FACTOR") overlap adjacent lanterns, desk top, and merchant stall awning.
SEVERITY: MINOR - Uniform horizontal floor planks with heavy black gaps give no visual zone separation between the desk, practice range, and Guild Factor stall.
SEVERITY: MINOR - Missing contact shadows under the player, idols, crates, and furniture, plus mixed resolution between pixel art and high-DPI labels/numbers.

# Visual audit: captures/AD-284/ad284_1280x720_overview.png

## Open pass (unanchored)
Yes — here are the visual issues visible in [ad284_1280x720_overview.png](file:///workspace/repos/ArcaneDungeon-AD-284/captures/AD-284/ad284_1280x720_overview.png), grouped by where they appear on screen:

1. **Top-center (narrative banner over the upper wall):**
   - The `"Something in the Uncatalogued Ruins has opened a rift..."` popup hangs down over the room's upper wall, partially covering the bookshelf/table props on the upper-right wall.

2. **Top-center of the room (`SIGIL DESK` area):**
   - The `"SIGIL DESK"` floating label overlaps the tops of the two orange lanterns flanking the desk.
   - The purple magic circle on the floor in front of the desk is off-center to the left (sitting under the left side/lantern rather than centered in front of the desk) and is partially clipped by the desk's front edge.

3. **Center of the room (practice idols `1`–`7`):**
   - Idols `1`–`3` and `4`–`6` stand on two tan rectangular mats with a purple dashed line, while idol `7` (on the right) has no mat underneath it and stands directly on the dark wood floor.
   - The target numbers (`1`–`7`) are drawn directly over the idols' lower bodies/pedestals, making them blend into the dark outlines and reducing readability.
   - The red health bars float quite high above the idols' heads; idol `1`'s health bar sits very close to the Sigil Desk's purple floor circle/left lantern.

4. **Right edge of the room (`EXIT (F)` and right UI panel):**
   - The right-hand `Sigil Desk` UI panel overlaps the room's right stone wall, crowding the `"EXIT (F)"` label and the exit door right up against the panel's left border.
   - The exit door sprite itself looks like a front-facing stone doorway with a bright grey/white outline placed in front of the right wall, rather than a side-wall doorway integrated into the wall.

5. **Bottom-center-right (`GUILD FACTOR` & market stall):**
   - The `"GUILD FACTOR"` label overlaps the top edge of the purple rug/alcove behind the NPC.
   - The red-and-white striped stall to the right is placed very tightly against the purple rug's right edge and the bottom stone wall.

6. **Entire room floor (wood planking):**
   - The dark brown floor tiles have bright tan horizontal plank highlights that repeat in a very noticeable, blocky grid pattern across the room.

7. **Right-hand UI panel (text/terminology):**
   - Under **Sigil Desk** (`"Test-cast slot 4 on a dummy"`) and at the bottom (`"Effects on dummies: | Combos 0"`), the UI still refers to `"dummy"` / `"dummies"` instead of practice idols, and `"Effects on dummies: |"` has an empty value before the `|` separator.

## Checklist pass
Here is the visual QA review of [ad284_1280x720_overview.png](file:///workspace/repos/ArcaneDungeon-AD-284/captures/AD-284/ad284_1280x720_overview.png):

1. **Sprites/props crossing, overlapping or poking through walls or outside the room**
   - **Middle-right wall (~x=64%, y=46%)**: The exit door sprite sits directly on top of the right-hand brick wall border and slightly extends to its outer edge.
   - **Top wall (~x=30–65%, y=8–17%)**: The top-center narrative dialog box overlaps the top wall and partially covers the upper-right bookshelf.

2. **Duplicate or placeholder sprites drawn on top of final sprites**
   - **Center & center-right (~x=26–58%, y=36–67%)**: Practice targets 1–7 are stone/wood idol posts that still have **bullseye target rings** drawn on their chests (and the right-hand UI still refers to `"dummy"` / `"dummies"`), rather than clean practice idols without bullseye dummy markings.
   - **Top wall (~x=4%, y=13%; ~x=15%, y=13%; ~x=24%, y=13%)**: Dark vertical rectangular wall markers sit behind/between the bookshelves and noticeboard, looking like placeholder wall/door blocks.

3. **Objects overlapping each other or wrong z-order**
   - **Top-center (~x=30–70%, y=2–17%)**: The `"Traders Guild Outpost - Sigil Desk..."` header bar overlaps the top border of the `"Something in the Uncatalogued Ruins..."` narrative box, and that box in turn overlaps the upper-right bookshelf and sits right against the `SIGIL DESK` label.
   - **Bottom-center-right (~x=47–64%, y=76–88%)**: The `GUILD FACTOR` floating label overlaps the Guild Factor NPC's head area and touches/crowds the red-and-white merchant stall canopy to its right.
   - **Bottom-left (~x=4–8%, y=79–87%) & middle-right (~x=60–64%, y=61–69%)**: Wooden barrel sprites clip/overlap directly into the adjacent wooden crates.
   - **Top-center (~x=32–36%, y=28–33%)**: The purple rune circle in front of the Sigil Desk is partially clipped underneath the desk sprite.

4. **Empty/unused screen bands or a world that does not fill the screen; UI panels covering or shifting the world**
   - **Top, left, and bottom edges**: Dark empty void bands surround the room (top ~0–8% height, left ~0–1% width, bottom ~91–100% height), so the game world does not fill the viewport.
   - **Right third (~x=68–100%, y=7–100%)**: The large `Sigil Desk` / `Loadout` UI panel occupies the entire right third of the screen, confining the room to the left two-thirds.
   - **Top-center (~x=30–70%, y=2–17%)**: The stacked banner and narrative box hang over the top of the room.

5. **Items resting in the wrong place**
   - **Center-right (~x=57%, y=51%)**: Practice idol #7 stands alone directly on the bare wooden floor, whereas idols 1–6 are arranged in two rows on tan practice mats.
   - **Bottom-center-right (~x=53–64%, y=75–87%)**: The Guild Factor NPC stands on a small purple rug beside the merchant stall rather than behind the stall counter.

6. **Floor/zones**
   - **Entire room (~x=2–65%, y=11–90%)**: The whole room uses the exact same brown wooden plank floor texture. Aside from the two tan strips under idols 1–6 and the tiny purple rug under the Guild Factor, there is no visual separation between the casting/combat practice zone, the Sigil Desk area, and the Guild Factor/merchant area.

7. **Queue/crowd logic**
   - No stacking, line-cutting, or door-blocking characters observed (only the player wizard at left-center and the Guild Factor at bottom-center-right are present, and the exit door path is clear).

8. **Mixed pixel density, perspective mismatches, missing contact shadows, unreadable text, UI style clashing**
   - **Mixed pixel density**: Crisp high-resolution sans-serif UI text (`Sigil Desk`, `Loadout`, `Pause (Esc)`, narrative banner) clashes with chunky pixel-art world sprites and coarse floor planks; in-world labels (`SIGIL DESK`, `EXIT (F)`, `GUILD FACTOR`) mix pixel fonts with thin UI-style frames.
   - **Perspective mismatch (middle-right, ~x=64%, y=46%)**: The exit door is drawn as a front-facing (north-wall) doorway pasted onto a side (east) wall.
   - **Missing contact shadows**: The player wizard (~x=11%, y=50%), crates/barrels, merchant stall, and bookshelves lack grounded contact shadows on the floor.
   - **Low-contrast text (right panel, ~x=70–97%, y=51%)**: `Slot 1: Basic Bolt [LOCKED]` uses dim grey text on a dark grey button.

SEVERITY: BLOCKER - Top-center narrative dialog box overlaps the top wall and covers the upper-right bookshelf, while stacked header/narrative boxes crowd the Sigil Desk area.
SEVERITY: BLOCKER - World does not fill the screen (unused dark void bands on top, left, and bottom) and is squeezed into the left two-thirds by the right-side UI panel.
SEVERITY: MAJOR - Practice targets 1–7 display bullseye target rings on their chests and UI text refers to "dummy/dummies" instead of practice idols.
SEVERITY: MAJOR - Exit door on the middle-right wall uses a front-facing perspective on a side wall and overlaps the wall border.
SEVERITY: MAJOR - Practice idol #7 sits alone on the bare floor instead of on a practice mat like idols 1–6.
SEVERITY: MAJOR - Entire room shares one uniform wooden plank floor with no clear visual zone differentiation between practice, desk, and merchant areas.
SEVERITY: MAJOR - Mixed pixel density and clashing UI style between crisp high-res sans-serif panels, coarse floor planks, and pixel-art sprites.
SEVERITY: MAJOR - Missing contact shadows under the player character, crates/barrels, merchant stall, and bookshelves.
SEVERITY: MINOR - `GUILD FACTOR` floating label crowds the merchant stall canopy and overlaps the NPC's head area.
SEVERITY: MINOR - Barrel sprites clip into adjacent crates in the bottom-left and middle-right corners.
SEVERITY: MINOR - `Slot 1: Basic Bolt [LOCKED]` button text has low contrast against its dark background.

VISUAL AUDIT RESULT: blockers=4 majors=16 -> FAIL
