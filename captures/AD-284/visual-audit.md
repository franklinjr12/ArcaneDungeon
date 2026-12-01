# Visual audit: captures/AD-284/full_frame_1280x720_workshop.png

## Open pass (unanchored)
Yes — here are the visual issues I spotted in [full_frame_1280x720_workshop.png](file:///workspace/repos/ArcaneDungeon-AD-284/captures/AD-284/full_frame_1280x720_workshop.png), grouped by where they appear on screen:

### 1. HUD & UI Overlaps
- **Top-center banner and narration box (`Traders Guild Outpost...` / `Something in the Uncatalogued Ruins...`):** Extends down over the top wall of the room, obscuring the top-center area and clipping/covering a bookshelf on the upper-right wall (you can see the bottom of the shelf peeking out beneath the box).
- **Right-side `Sigil Desk` / `Loadout` panel:** Overlaps the right edge of the workshop room, crowding the `EXIT (F)` label and right stone wall.
- **Left and bottom outer edges:** Uneven dark navy void margins appear outside the left and bottom stone walls, while the top and right edges are covered by UI panels.
- **Right panel stats (`Effects on dummies: | Combos 0`):** Lower-right section shows an empty space after `Effects on dummies:` before the `|` separator, and inconsistent capitalization (`active spells 0`, `mana 120` vs `Combos 0`, `Chain procs 0`).

### 2. Walls, Door & Floor Tiling
- **Exit door (`EXIT (F)`, middle-right):** The grey stone doorway is placed on the wooden floor tiles slightly away from the right wall rather than embedded into the wall, making it look like a freestanding box.
- **Wooden floor planks (entire room):** The plank texture has bright tan highlight strips along the top of alternating rows with abrupt vertical seams, creating a noisy, repetitive horizontal-striped pattern across the floor.
- **Top-wall furniture (top-left and top-right walls):** The bookshelves and noticeboard sit very high up against/overlapping the top stone wall border rather than cleanly below the wall face.

### 3. Sigil Desk & Lighting (Top-Center)
- **`SIGIL DESK` floating label:** Overlaps the top of the desk and the two orange lanterns flanking it.
- **Lantern glow:** The orange halos around the two desk lanterns look like flat, sharp-edged semi-transparent circles rather than blended/dithered pixel-art light.
- **Floor rune circle:** The purple circle on the floor in front of the desk is partially overlapped by the desk's base.

### 4. Practice Idols / Dummies (Center & Right-Center)
- **Dummy `7` missing a mat (right-center, below `EXIT (F)`):** Dummies `1`–`3` and `4`–`6` stand on two long tan rugs, whereas Dummy `7` stands directly on the bare wood floor.
- **Low-contrast purple markings:** The purple dashed lines and circles behind dummies `1`–`6` on the tan mats are faint and get clipped behind the dummy sprites.
- **Dummy numbers (`1`–`7`):** Drawn directly over the wooden posts without a backing or outline, making them slightly noisy to read against the post texture.
- **Floating HP bars:** Each dummy's red health bar floats quite high above its head with no visual tether, and Dummy `1`'s bar sits very close to the Sigil Desk's purple floor circle.

### 5. Guild Factor NPC & Bottom-Right Props
- **`GUILD FACTOR` label and rug (bottom-center-right):** The `GUILD FACTOR` sign overlaps the top edge of the purple rug, and the rug + adjacent red-and-white market stall are pressed flush against the bottom stone wall with no breathing room.
- **Guild Factor sprite:** Very minimal facial detail (two dark dots on a plain oval) compared to the more detailed wizard sprite on the left.
- **Duplicate crate/barrel clusters (bottom-left and middle-right):** Both clusters use the exact same combined prop sprite.

## Checklist pass
Visual QA of [full_frame_1280x720_workshop.png](file:///workspace/repos/ArcaneDungeon-AD-284/captures/AD-284/full_frame_1280x720_workshop.png):

### 1. Sprites/props crossing, overlapping, or poking through walls or outside the room
- **Bottom-center-right (`x ~ 620–690, y ~ 570–650`)**: The **Guild Factor** NPC's purple mat (including its white bottom fringe) extends down over the top edge of the bottom stone perimeter wall.
- **Right wall (`x ~ 800–845, y ~ 305–355`)**: The **exit door** frame slightly overlaps the inner/outer seam of the right stone wall.
- **Top wall (`x ~ 585–655, y ~ 105–145`)**: The top-right bookshelf/table against the upper wall is partially covered by the top-center narrative UI box.

### 2. Duplicate or placeholder sprites drawn on top of final sprites
- **None observed.** The player, 7 practice idols, Sigil Desk with lanterns, crates/barrels, Guild Factor, and merchant stall each appear as single sprites without duplicate/placeholder layers underneath or on top.

### 3. Objects overlapping each other or wrong z-order
- **Top-center (`x ~ 380–875, y ~ 65–125`)**: The narrative box (*"Something in the Uncatalogued Ruins has opened a rift..."*) hangs down over the room's top wall, covering the top-right bookshelf/table and crowding the `"SIGIL DESK"` label directly below it.
- **Top-center (`x ~ 375–490, y ~ 130–158`)**: The `"SIGIL DESK"` floating label overlaps the upper edge of the Sigil Desk's lanterns/desk area.
- **Bottom-center-right (`x ~ 605–745, y ~ 545–575`)**: The `"GUILD FACTOR"` label overlaps the top of the NPC's purple mat/head area and its right edge crowds/touches the red-and-white striped merchant stall (`x ~ 735–825`).
- **Right-center (`x ~ 710–828, y ~ 270–315`)**: Dummy 7's health bar sits very close to the `"EXIT (F)"` label (not overlapping, but tight).

### 4. Empty/unused screen bands or a world that does not fill the screen; UI panels covering or shifting the world
- **Full frame (`1280x720`)**: The game world only occupies `x ~ 10–865, y ~ 55–675`, leaving **empty dark-slate bands** along the top (`y ~ 0–55`), bottom (`y ~ 675–720`), and far left (`x ~ 0–10`).
- **Right third (`x ~ 875–1275, y ~ 55–715`)**: A permanent tall UI panel (*Sigil Desk / Loadout / stats*) occupies the entire right third of the screen, squeezing the playable room to the left.
- **Top-center (`x ~ 380–875, y ~ 65–125`)**: The narrative banner/popup covers the upper portion of the room.

### 5. Items resting in the wrong place
- **Bottom-center-right (`x ~ 640–825, y ~ 540–645`)**: The **Guild Factor** NPC stands on a purple rug in the open floor *next to* the red-and-white striped stall rather than behind the stall counter (which has small bottles/items sitting on it unattended).

### 6. Floor/zones: customer area vs. staff work area
- **Whole room**: Not distinguishable at a glance. The entire room uses the same dark-brown brick/plank floor tile from wall to wall. Aside from the two light-tan runner mats under dummies 1–6, the small purple sigil circle in front of the Sigil Desk, and the purple rug under the Guild Factor, there are no distinct floor materials, counters, or safety lines separating customer/player space, staff/guild space, and the practice firing range.

### 7. Queue/crowd logic
- **None observed.** Only the player (`x ~ 130–165, y ~ 335–395`) and one NPC (`x ~ 650–680, y ~ 575–625`) are present; no characters are stacked or blocking the exit door.

### 8. Mixed pixel density, perspective mismatches, missing contact shadows, unreadable text, UI style clash
- **Mixed pixel density & UI style clash (across all UI)**: Smooth, high-resolution anti-aliased TTF text and thin-bordered dark UI panels/labels (*"Traders Guild Outpost..."*, *"SIGIL DESK"*, *"EXIT (F)"*, *"GUILD FACTOR"*, and the right-hand panel) clash starkly with the chunky low-res pixel-art world.
- **Missing contact shadows (all entities)**: The player, all 7 practice idols, the Guild Factor NPC, the Sigil Desk, and the crate/barrel clusters lack ground contact shadows, making them look pasted onto the floor.
- **Perspective/scale mismatch (floor tiles)**: The floor tiles look like large horizontal wall bricks with thick dark mortar lines, which feels out of scale and perspective compared to the smaller stone perimeter wall bricks and character sprites.
- **Text readability**: Text itself is legible and high-contrast, though world-space labels look like heavy floating UI boxes rather than part of the world.

SEVERITY: BLOCKER - World does not fill the 1280x720 frame; wide unused dark-slate bands surround the room on the top, bottom, and left while a permanent right-hand UI panel squeezes the playable space.
SEVERITY: BLOCKER - Top-center narrative popup ("Something in the Uncatalogued Ruins...") hangs over the room's top wall and covers the top-right bookshelf/wall props.
SEVERITY: MAJOR - Guild Factor's purple rug/mat at bottom-center-right extends into and overlaps the bottom stone wall.
SEVERITY: MAJOR - Floating "GUILD FACTOR" label overlaps the NPC's space and crowds the adjacent merchant stall; "SIGIL DESK" label overlaps the upper desk/lanterns and crowds the narrative popup.
SEVERITY: MAJOR - Guild Factor NPC stands on a rug in the open floor beside an empty red-and-white stall instead of behind the counter.
SEVERITY: MAJOR - No visual zoning on the floor; identical brick-like floor tiles are used across the entire room with no clear separation between player/customer space, staff/guild area, and firing range.
SEVERITY: MAJOR - Mixed pixel density and UI style clash: smooth, high-resolution vector/TTF text and thin UI frames sit over chunky low-res pixel art.
SEVERITY: MAJOR - Missing ground contact shadows under the player, practice idols, Guild Factor NPC, and furniture, making entities look pasted onto the floor.
SEVERITY: MINOR - Floor tile pattern resembles large horizontal wall bricks, creating a mild perspective/scale mismatch with the smaller stone perimeter walls and character sprites.
SEVERITY: MINOR - Exit door frame on the right wall slightly overlaps the stone wall seam, and Dummy 7 stands off-mat near the "EXIT (F)" label.

# Visual audit: captures/AD-284/full_frame_1920x1080_workshop.png

## Open pass (unanchored)
Yes, there are several visual and layout issues visible in [full_frame_1920x1080_workshop.png](file:///workspace/repos/ArcaneDungeon-AD-284/captures/AD-284/full_frame_1920x1080_workshop.png):

1. **Top-center banner overlapping the room and right sidebar**
   - **Where:** Top-center of the screen (`"Traders Guild Outpost - Sigil Desk - exit door on the right (F)"` and the `"Something in the Uncatalogued Ruins..."` box below it).
   - **Issue:** The lower box hangs down over the room's top stone wall, covering the wall props/bookshelves behind the Sigil Desk, and its top-right corner overlaps the top-left border of the right-hand `"Sigil Desk"` panel.

2. **`Pause (Esc)` button overlapping the sidebar border**
   - **Where:** Top-right corner of the screen.
   - **Issue:** The `"Pause (Esc)"` button sits directly on top of the upper-right border of the `"Sigil Desk"` sidebar panel.

3. **`SIGIL DESK` label crowding the desk lanterns**
   - **Where:** Upper-center of the room, just above the Sigil Desk.
   - **Issue:** The `"SIGIL DESK"` floating label touches the bottom edge of the top-center lore box and overlaps the tops of the two orange lanterns flanking the desk.

4. **`GUILD FACTOR` label and rug overlapping the stall and bottom wall**
   - **Where:** Bottom-right of the room, near the Guild Factor NPC and market stall.
   - **Issue:** The `"GUILD FACTOR"` label overlaps the top of the purple rug and the left edge of the market stall's red-and-white awning. Additionally, the bottom fringe of the NPC's purple rug extends down over the room's bottom stone wall.

5. **Exit door and `EXIT (F)` label crowding Dummy 7 and the right wall**
   - **Where:** Middle-right of the room, next to the right wall.
   - **Issue:** The `"EXIT (F)"` floating label nearly touches the right edge of Dummy 7's health bar, and the stone-framed exit door sits awkwardly over the right-hand brick wall border rather than cleanly recessed into it.

6. **Practice dummy health bars, numbers, and missing mat on Dummy 7**
   - **Where:** Center and middle-right of the room (dummies `1`–`7`).
   - **Issue:**
     - The red health bars float noticeably high above the dummies, detaching them visually from the sprites (especially near the Sigil Desk).
     - The white numbers (`1`–`7`) are drawn directly over the light-brown lower bodies of the dummies, reducing legibility/contrast.
     - Dummies `1`–`3` and `4`–`6` stand on long tan mats with purple dashed lines, whereas Dummy `7` stands directly on the wooden floor with no mat.

7. **Busy wooden floor plank contrast**
   - **Where:** Across the entire interior floor of the room.
   - **Issue:** The repeating dark horizontal seams and bright plank edges create strong horizontal striping that competes visually with the player character, dummies, and floor props.

8. **Empty/incomplete status line and minor text alignment in the right sidebar**
   - **Where:** Right-hand `"Sigil Desk"` panel (upper instructions and bottom stats).
   - **Issue:** At the bottom, `Effects on dummies: | Combos 0` shows an empty value before the `|` separator. Near the top, `Test-cast slot 4 on a dummy` is slightly indented without a bullet/prefix compared to the `>` lines above and below it.

9. **Dark unused margins around the room**
   - **Where:** Far-left, top-left, and bottom-left edges outside the room walls.
   - **Issue:** The room does not fill the left viewport area, leaving flat dark-grey/black margins around the outer stone walls.

## Checklist pass
Visual QA of [full_frame_1920x1080_workshop.png](file:///workspace/repos/ArcaneDungeon-AD-284/captures/AD-284/full_frame_1920x1080_workshop.png) (1920×1080, guild workshop hub):

### 1. Sprites/props crossing, overlapping, or poking through walls or outside the room
- **Exit door (`x ~ 62%–66%`, `y ~ 42%–50%`)**: Placed on the right-hand wall, with its frame extending past the inner wall edge and slightly protruding over/outside the right stone wall border.
- **Guild Factor purple rug (`x ~ 50%–56%`, `y ~ 78%–90%`)**: The bottom edge and fringe of the rug overlap directly onto the bottom stone wall (`y ~ 88%–90%`).
- **Top-wall furniture (`x ~ 7.5%–12%`, `y ~ 14%–20%` and `x ~ 46%–51%`, `y ~ 16%–20%`)**: Bookcases/tables overlap the lower courses of the top stone wall; the notice board (`x ~ 17%–22%`, `y ~ 13%–20%`) overlaps the upper wall trim.

### 2. Duplicate or placeholder sprites drawn on top of final sprites
- **No duplicate character/prop stacks observed**, though the **Guild Factor mat (`x ~ 50%–56%`, `y ~ 78%–90%`)** looks like a simple flat purple rectangle compared to the detailed pixel props, and the **crate+barrel cluster** is stamped identically in two corners (bottom-left `x ~ 3.5%–8%`, `y ~ 79%–87%` and mid-right `x ~ 59.5%–64%`, `y ~ 60%–68%`).

### 3. Objects overlapping each other or wrong z-order
- **Top-center narrative box (`x ~ 33%–69%`, `y ~ 8%–17%`)**: Drawn on top of the room's upper wall and **partially covers the upper-right bookcase/table** (`x ~ 46%–51%`, `y ~ 16%–20%`), which visibly peeks out underneath the box.
- **`SIGIL DESK` world label (`x ~ 29%–38.5%`, `y ~ 18%–22%`)**: Overlaps the top of the Sigil Desk's two flanking lantern pedestals.
- **`GUILD FACTOR` world label (`x ~ 47.5%–58%`, `y ~ 76%–79.5%`)**: Overlaps the top border of the purple rug and sits right up against the left edge of the merchant booth (`x ~ 58%–64%`).
- **Dummy `1`–`7` index numbers**: Drawn directly over the lower torso/base of each dummy sprite rather than beside or below them.
- **`Pause (Esc)` button (`x ~ 89.5%–98.5%`, `y ~ 2%–7%`)**: Slightly overlaps the top-right border of the `Sigil Desk` sidebar panel.

### 4. Empty/unused screen bands or a world that does not fill the screen; UI panels covering or shifting the world
- **Unused dark viewport bands**: The playable room occupies only the left ~67% of the frame (`x ~ 0.5%–67%`, `y ~ 7%–94%`), leaving unused dark slate/navy margins at the **top** (`y ~ 0%–7%`), **bottom** (`y ~ 94%–100%`), and **far left** (`x ~ 0%–0.5%`).
- **Persistent large sidebar (`x ~ 68%–99%`, `y ~ 7%–99%`)**: The `Sigil Desk` / `Loadout` panel permanently consumes ~31% of the screen width during normal play, shifting/constraining the world to the left two-thirds.
- **Top-center banner + story box (`x ~ 30%–72%`, `y ~ 2%–17%`)**: Hangs down into the room and obscures the upper wall and furniture.

### 5. Items resting in the wrong place
- **Dummy 7 (`x ~ 56%–58%`, `y ~ 46%–55%`)**: Stands alone directly on the floorboards to the right, whereas Dummies 1–3 (`x ~ 25%–53%`, `y ~ 36%–47%`) and Dummies 4–6 (`x ~ 25%–53%`, `y ~ 57%–68%`) are grouped on dedicated tan practice mats.
- **Merchant booth (`x ~ 58%–64%`, `y ~ 75%–89%`)**: Sits unmanned—no shopkeeper is behind or beside the stall, while the Guild Factor NPC stands on a separate rug to its left (`x ~ 52%`, `y ~ 83%`).

### 6. Floor/zones: can you tell the customer area from the staff work area at a glance?
- **No**: The entire room uses one uniform horizontal wood-plank floor (`x ~ 3%–64%`, `y ~ 16%–87%`) with no architectural dividers, rugs, or floor-material changes separating the player/combat range, the Sigil Desk crafting area, and the Guild Factor/merchant zone.

### 7. Queue/crowd logic that looks wrong
- No crowd or queue stacking (only the player at `x ~ 11%`, `y ~ 50%` and the Guild Factor NPC at `x ~ 52%`, `y ~ 83%` are present).
- However, **Dummy 7 (`x ~ 56%–58%`, `y ~ 46%–55%`)** sits very close to the **Exit door (`x ~ 62%–66%`, `y ~ 42%–50%`)**, partially crowding the exit approach.

### 8. Mixed pixel density, perspective mismatches, missing contact shadows, unreadable text, UI style clashing with the world
- **Perspective mismatch on Exit door (`x ~ 62%–66%`, `y ~ 42%–50%`)**: Drawn as a flat **front-facing (north-wall) doorway** even though it is placed on the **east (right) wall**, making it look pasted onto the wall rather than recessed into a side wall.
- **Mixed pixel density / UI style clash**: Chunky low-res pixel-art sprites and tiles are paired with crisp high-resolution smooth vector/TTF fonts (`SIGIL DESK`, `EXIT (F)`, `GUILD FACTOR`, top banners, and the large modern dark-slate sidebar), creating a strong debug-HUD vs. pixel-art clash.
- **Missing contact shadows**: The player (`x ~ 11%`, `y ~ 50%`), Guild Factor NPC (`x ~ 52%`, `y ~ 83%`), merchant booth, bookcases, and crate piles lack grounded contact shadows on the floorboards.
- **Small/low-contrast text**: Dummy index numbers (`1`–`7`) are small white digits over textured dummy sprites; `Slot 1: Basic Bolt [LOCKED]` in the right panel (`x ~ 70%–97%`, `y ~ 53%–56%`) is dim gray-on-gray.

---

SEVERITY: BLOCKER - Exit door at (62%-66%, 42%-50%) uses a front-facing doorway sprite on the right side wall and protrudes past the wall boundary.
SEVERITY: BLOCKER - Top-center story dialog box (33%-69%, 8%-17%) overlaps the room's top wall and clips/covers the upper-right bookcase.
SEVERITY: BLOCKER - Playable world only fills ~67% of the screen width with unused dark bands at top/bottom/left and a permanent 31%-width sidebar UI covering the right third during normal play.
SEVERITY: MAJOR - Guild Factor purple rug (50%-56%, 78%-90%) overlaps onto the bottom stone wall, and the unmanned merchant booth sits beside it with no clear staff/customer floor zone separation.
SEVERITY: MAJOR - Strong visual clash between low-res pixel-art world sprites and high-res smooth vector UI/floating world labels (SIGIL DESK, EXIT (F), GUILD FACTOR, right sidebar).
SEVERITY: MAJOR - Missing grounded contact shadows under the player, Guild Factor NPC, merchant booth, and room props.
SEVERITY: MINOR - World labels overlap nearby geometry (SIGIL DESK overlaps desk lanterns; GUILD FACTOR touches the merchant booth; Pause (Esc) overlaps the sidebar border).
SEVERITY: MINOR - Dummy 7 stands alone on bare floorboards near the exit door instead of on a practice mat like Dummies 1-6, and small white dummy numbers (1-7) are drawn directly over the sprites.

VISUAL AUDIT RESULT: blockers=5 majors=9 -> FAIL
