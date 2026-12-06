# Bahay ng Lagim: Bago Mag-Umaga — Game Design Document (v1.0)

- **Title:** Bahay ng Lagim: Bago Mag-Umaga
- **Genre:** First-Person Stealth Survival Horror (*Granny*-inspired, Philippine Folklore)
- **Platforms:** Windows (`.exe`), Android (`.apk`), iOS (Web/PWA Safari + optional sideload `.ipa`)
- **Engine:** Godot 4.7.2 (GDScript, Compatibility GLES3 / WebGL 2 renderer)
- **Repository:** `https://github.com/jdsalangsang05-dot/bahay-ng-lagim`
- **Dedicated Supabase Project:** `teadxdmsgidkgeowtyho`

## Setting: The Cursed *Bahay na Bato*
Interconnected multi-level ancestral house:
1. **Silong (Basement / Crawlspace):** Damp stone foundation, pipes, crates, vehicle shed tunnel.
2. **Ground Floor (*Entresuelo*):** Foyer & chained *Tarangkahan* (Main Gate), parlor, *kusina* (kitchen), backyard courtyard & *Balete* tree, back shed with broken tricycle/jeepney.
3. **Second Floor (*Sala* & Bedrooms):** Creaking *narra* floorboards, antique *aparadors* (wardrobes) and *papag* beds (hiding spots), family *altar* room with *santo* statues, *capiz* windows, *azotea* balcony.
4. **Attic (*Bodega* Loft):** Tight rafters, hidden *orasyon* pages, Manananggal torso spawn spots.

## Creatures & Counterplay
- **Aswang / Tiktik:** Primary sound-hunting stalker. Inverted audio cue (*tik-tik* gets quieter when close, louder when far). Countered with *Buntot Pagi* (stun) and *Asin* (salt line).
- **Tiyanak:** Mimics crying baby in dark rooms/crawlspaces; fast ambush. Countered with *Bawang* (garlic) or bright light.
- **Manananggal:** Hunts *azotea*, roof rafters, and unlatched *capiz* windows. Countered by latching windows, killing light, or salting its hidden lower torso.
- **Kapre:** Guards courtyard from the *Balete* tree; cigar smoke & glowing eyes telegraph its gaze (*naliligaw* disorientation). Countered by extinguishing lamp and hugging cover.
- **Duwende:** Non-lethal trickster on Hard/Nightmare that relocates unattended dropped items.

## Difficulty Matrix
- **Easy:** 5 Nights · 1 randomized threat · 0.75x speed/hearing · brighter interior
- **Normal:** 5 Nights · 1 primary + 1 secondary randomized threat · 1.0x · dynamic scares
- **Hard:** 4 Nights · 2 threats + Kapre + Duwende · 1.2x speed / 1.25x hearing · brownouts & hiding memory
- **Nightmare:** 3 Nights · Full folklore roster · 1.35x speed / 1.45x hearing · pitch-black & relentless adaptive AI

## Escape Routes
1. **Tarangkahan (Main Gate):** Bolt Cutter + Heavy Iron Key + Salt/Blessed Water to break the folkloric seal.
2. **Shed Vehicle (Jeepney/Tricycle):** Battery + Spark Plug + Gasoline Can + Ignition Key.
3. **Orasyon Banishment (True Ending):** 3 *Orasyon* pages + altar ritual / salting Manananggal's torso before dawn.
