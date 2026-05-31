# Dungeon Town - Game Design Document

**Version:** 0.10.0
**Author:** Chris Giddings
**Last Updated:** 2026-05-31
**Engine:** Godot 4
**Distribution:** Steam (Windows, macOS, Linux); App Store (macOS, iOS) - future

---

## Table of Contents

1. [Concept & Vision](#1-concept--vision)
2. [Core Design Pillars](#2-core-design-pillars)
3. [Game Loops](#3-game-loops)
4. [Resources & Items](#4-resources--items)
5. [Town Layer](#5-town-layer)
6. [Building Reference](#6-building-reference)
7. [Adventurer System](#7-adventurer-system)
8. [Dungeon Layer](#8-dungeon-layer)
9. [Mob Reference](#9-mob-reference)
10. [Moon Cycle System](#10-moon-cycle-system)
11. [Events System](#11-events-system)
12. [Dungeon Player Control](#12-dungeon-player-control)
13. [Camera Systems](#13-camera-systems)
14. [Economy & Progression](#14-economy--progression)
15. [Placeholder Asset System](#15-placeholder-asset-system)
16. [Tech Stack](#16-tech-stack)
17. [Distribution Strategy](#17-distribution-strategy)

---

## 1. Concept & Vision

### Elevator Pitch

You are the mayor of a small frontier town built around a mysterious dungeon. As adventurers flock to plunder its depths, your job is to build, manage, and grow the town that supports them - providing food, shelter, gear, and services while profiting from their success and surviving their failures.

### Logline

*"What if you were the one running the town the hero leaves behind?"*

### Inspiration

| Game | What We Borrow |
|---|---|
| Caesar III / Anno series | Isometric town-building, citizen pathfinding, production chains |
| Fallout Shelter | Cross-section dungeon visualization, room management |
| RimWorld | Emergent storytelling through systems |
| Dwarf Fortress | Deep simulation, procedural dungeon generation |
| Cities: Skylines | Follow-cam on individual citizens |
| D&D 5e | Adventurer class archetypes, dungeon ecology |

### Fantasy

The player feels like a clever frontier entrepreneur - not a hero, not a dungeon crawler, but the person who figured out how to build a civilization around one. Every dungeon run is a business opportunity. Every dead adventurer is a tragedy *and* an insurance payout. Every new dungeon level discovered is a pressure on the town to level up.

---

## 2. Core Design Pillars

### 1. The Town Serves the Dungeon
Every building, upgrade, and decision exists to support adventurers. The dungeon is the engine; the town is the machine built around it. Players win by being good hosts, not good fighters.

### 2. Emergent Stories
No two runs are the same. Adventurers have names, classes, backstories, and fates. Players should find themselves naming favorites, mourning losses, and building shrines to the fallen.

### 3. Readable Complexity
Systems should feel rich but never opaque. At any moment the player should be able to understand why something is happening. Visual clarity and good feedback loops are non-negotiable.

### 4. Layered Viewing
The world has two spatial layers - the isometric town above ground, and the cross-section dungeon below. The player fluidly moves between them, and can follow any adventurer through both.

### 5. The Dungeon Has Its Own Agenda
The dungeon is not a passive resource. It is a living ecosystem with escalating pressure, overflow events, and emergent behavior. The player manages *around* the dungeon, not over it.

### 6. Sustainable Solo Development
Gameplay systems take priority over art fidelity. Placeholder assets are first-class citizens until funding allows otherwise.

---

## 3. Game Loops

### Macro Loop (Session / Long-term)
```
Dungeon discovered
  → Town founded, basic amenities built
  → Adventurers arrive, explore dungeon
  → New dungeon zones discovered
  → Dungeon difficulty increases, new mob types emerge
  → Town demand increases (better gear, more beds, richer services)
  → Town grows and specializes to meet demand
  → Late-game: legendary dungeon zones, epic adventurers, thriving city
  → Endgame: The Eternal Depth reached, final boss defeated
```

### Micro Loop (Day-to-Day)
```
Morning: New adventurers arrive at town gate
  → Register at Guild Hall (if new)
  → Check inn vacancy, assign lodging
  → Visit merchants for gear, potions, food
  → Head to dungeon entrance via Staging Area
  → Explore dungeon (player watches, tails, or delegates)
  → Return (or don't)
  → Spend loot in town, rest, heal
  → Repeat, building bonds with town and party
```

### Economic Loop
```
Adventurer spends gold in town
  → Town generates income (services, taxes, dungeon loot cut)
  → Player reinvests income into new buildings and upgrades
  → Better town attracts higher-tier adventurers
  → Higher-tier adventurers reach deeper dungeon zones
  → Deeper zones yield more gold and rarer resources
  → Loop accelerates
```

---

## 4. Resources & Items

### Resource Tiers

Resources unlock progressively. Early game is simple; late game has layered production chains.

#### Tier 1 Resources (always available)
| Resource | Source | Used For |
|---|---|---|
| Gold | Adventurer spending, dungeon loot tax | Everything - universal currency |
| Wood | Lumber Camp (town) | Basic construction, furniture |
| Stone | Quarry (town) | Construction, fortifications |
| Grain | Farm | Bread, Ale, Meals |
| Herbs | Herb Garden | Potions, temple medicines |
| Leather | Tannery (from butcher scraps) | Light armor, belts, pouches |
| Water | Well / Aqueduct | Residential needs, Clinic, Brewery |
| Firewood | Lumber Camp T1 (alt output) | Home heating, Tavern, Blacksmith |

#### Tier 2 Resources (unlocked mid-game)
| Resource | Source | Used For |
|---|---|---|
| Iron Ore | Mine (town) | Weapons, heavy armor, tools |
| Iron Ingot | Smelter (processes ore) | Blacksmith inputs |
| Cloth | Weaver (from farm fiber) | Robes, bedding, bandages |
| Ale | Brewery (from grain) | Tavern, morale boost |
| Bread | Bakery (from grain) | Food supply, tavern meals |
| Basic Potions | Alchemist T1 (from herbs) | HP restore, basic buffs |
| Rope & Lumber | Sawmill (from wood) | Construction upgrades, dungeon infrastructure |
| Coal | Deep Mine (town) | Smelter T2, home heating (mid-game alt to firewood) |

#### Tier 3 Resources (unlocked late-game)
| Resource | Source | Used For |
|---|---|---|
| Steel | Smelter T2 (iron + coal) | Master-tier weapons and armor |
| Coal | Deep Mine | Smelting, heating |
| Gemstones | Dungeon loot (floors 6+) | Enchanting, luxury goods, trade |
| Arcane Dust | Magical mob drops, Arcane Farm | Spellcasting gear, scrolls |
| Crystal | Crystal Cavern (dungeon level 5+) | Arcane equipment, magic buildings |
| Fine Cloth | Weaver T2 | Arcane robes, luxury inn rooms |
| Master Potions | Alchemist T2 | Strong healing, stat buffs |

#### Tier 4 Resources (endgame)
| Resource | Source | Used For |
|---|---|---|
| Shadowstone | Dungeon floors 11+ | Legendary buildings, powerful traps |
| Dragon Scale | Dragon boss drops | Legendary armor |
| Soul Crystal | Lich boss drops | Resurrection service, enchanting |
| Mithril | Deep Mine (floor 15+ area) | Legendary weapons |
| Void Essence | Abyssal mobs | Warlock gear, dark shrine upgrades |

### Item Categories

#### Equipment (sold at gear shops, worn by adventurers)
- **Weapons:** Swords, axes, bows, staves, daggers, warhammers, wands
  - Quality tiers: Common → Uncommon → Rare → Epic → Legendary
  - Weapons scale with Blacksmith/Fletcher/Arcane Shop tier
- **Armor:** Light (leather), Medium (chain), Heavy (plate), Robes (arcane)
  - Same 5-tier quality system
- **Accessories:** Rings, amulets, belts, boots, cloaks
  - Found as dungeon loot or purchased from Jeweler (late-game building)

#### Consumables
- Health Potions (minor/standard/major/supreme)
- Mana Potions (minor/standard/major)
- Buff Elixirs (strength, speed, protection, luck - timed)
- Antidotes (cure poison, curse, disease)
- Scrolls (one-use spells: Recall, Fireball, Shield, Identify)
- Rations (extend dungeon runs, prevent fatigue)
- Torches / Lightstones (reduce trap danger, reveal secret rooms)

#### Dungeon Loot (dropped by mobs, found in chests)
- Gold (coins, gems, hoards)
- Equipment (quality scales with floor depth)
- Rare crafting materials (Gemstones, Arcane Dust, etc.)
- Quest items (for Guild quests)
- Dungeon maps (reveal floor layouts, reduce unknown rooms)
- Waystones (single-use fast travel back to town)
- Legendary relics (endgame items with unique effects)

---

## 5. Town Layer

### Visual Style
- Isometric 3D camera (fixed angle, ~45°)
- Modern stylized 3D (Anno 1800 quality target - detailed, non-pixel, non-low-poly)
- Rich lighting: day/night cycle, tavern glow at night, torch-lit streets
- Placeholder phase: color-coded blocks with text labels

### Town Layout
The town grows outward from the **Dungeon Entrance** (fixed anchor point). Early game is a small cluster; late game is a sprawling settlement with distinct districts.

**Town zones (emergent, not forced):**
- Hospitality District (inn, tavern, bathhouse)
- Commerce District (general store, market, bank, auction house)
- Gear District (blacksmith, armorer, fletcher, alchemist)
- Production District (farm, lumber camp, quarry, mine, smelter, brewery, bakery)
- Residential District (housing for town population)
- Civic District (mayor's hall, guild hall, notice board, cemetery, shrine)
- Dungeon Gate District (entrance building, staging area, guard post - always center-map)

### Citizens (Town Workers)
The town has its own NPC population - shopkeepers, innkeepers, craftspeople, guards, farmers. They:
- Live in residential buildings (unstaffed buildings operate at 40% efficiency)
- Staff commercial and production buildings
- Have needs: food, rest, entertainment, safety
- Generate morale scores that affect adventurer attraction and spending
- Can be hired, fired, and reassigned by the player

### Production Chain Summary
```
Farm → Grain
  Grain → Bakery → Bread → Tavern / Market
  Grain → Brewery → Ale → Tavern / Morale boost

Lumber Camp → Wood
  Wood → Sawmill → Rope & Lumber → Construction upgrades
  Wood → basic buildings

Quarry → Stone → Construction

Mine → Iron Ore
  Iron Ore → Smelter → Iron Ingot → Blacksmith
  Iron Ore + Coal → Smelter T2 → Steel → Master weapons/armor

Herb Garden → Herbs → Alchemist → Potions → Alchemist Shop

Livestock Pen → Leather → Tannery → Leather goods → Fletcher / Light armor
```

### Service Area System

Every building that provides a service (tavern, market, clinic, temple, etc.) defines its own coverage zone. Residents and adventurers interact with a building only if they are within its service area. Service areas are **building-defined, not resident-defined**.

Three tiers of service coverage exist, each unlocked by population tier:

| Coverage Tier | Who Benefits | Mechanic | Notes |
|---|---|---|---|
| **Physical Radius** | T1 Workers | Circle/diamond of N tiles around building entrance | Residents physically walk to the building |
| **Road Network Distance** | T2 Skilled Workers | Maximum walk distance *along roads* from entrance | No road connection = no service |
| **Porter-Extended Reach** | T3/T4 Specialists & Nobles | Additional tiles beyond road network, served by porters | Requires Porter Post; gold cost to patron |

**Coverage radius values (per building tier):**

| Building Tier | Physical Radius | Road Distance | Porter Extension |
|---|---|---|---|
| T1 | 5 tiles | 8 tiles | +4 tiles (Porter Post T1) |
| T2 | 7 tiles | 12 tiles | +6 tiles (Porter Post T1) |
| T3 | 10 tiles | 18 tiles | +8 tiles (Porter Post T2) |
| T4 | 14 tiles | 25 tiles | +12 tiles (Porter Post T2) |

**Income-based access model:**
- **T1 Workers:** Physical radius only. Must walk to building. Time cost = reduced productivity.
- **T2 Skilled Workers:** Road network distance. Access is passive once within range.
- **T3/T4 Specialists & Nobles:** Porter-extended reach. Goods delivered to residence. Gold cost per delivery.

> **Design intent:** This creates a visible class divide in town logistics. Poor districts cluster near markets and wells. Wealthy districts can be further from services because porters bridge the gap.

### Residential Zoning System

The player uses a combination of **emergent zoning** and **class-designated zoning** to manage residential development. The ratio of available tools scales with Mayor's Hall tier.

**Phase 1 — Mayor's Hall T1 (Emergent only):**
Residential zones are placed as generic areas. The class level that develops emerges from land value — proximity to services, road access, distance from industrial buildings.

*Land value contributors:*
- +Value: Proximity to market, tavern, temple, guild, park/green space
- +Value: Road access, well/aqueduct in service range
- −Value: Adjacent to mine, smelter, quarry, tannery (noise/pollution)
- −Value: No road access, no food service within radius

**Phase 2 — Mayor's Hall T2 (Protective zoning unlocked):**
- **Reserved Working Class:** Zone cannot upgrade beyond T2. Protects affordable housing.
- **Skilled District:** Targets T2–T3 housing. Won't downgrade to T1.

**Phase 3 — Mayor's Hall T3 (Full class declaration):**
- **Working Class Zone** (forces T1–T2 housing)
- **Skilled District** (targets T2–T3)
- **Specialist Quarter** (T3 housing)
- **Noble Estate** (T4 housing; requires Noble-tier services)

> **Affordability tension:** Upgrading housing increases rent and displaces lower-income residents. A town that upgrades all housing to T3+ loses its worker base. The player must consciously preserve affordable zones.

### Building Storage Buffer System

Every building has an **output buffer** (goods waiting to be collected/delivered) and an **input buffer** (goods waiting to be consumed). Buffers are physically limited — production halts when output is full; consumption halts when input is empty.

**Buffer states:**

| State | Condition | Effect |
|---|---|---|
| Healthy | 0–75% full | Normal operation |
| Filling | 75–95% full | Warning at 80% |
| Full | 100% full | Production halts |
| Low | 25% full (input) | Alert; import fallback activates |
| Empty | 0% (input) | Production halts; "Halted: No inputs" status |

**Buffer sizes (examples):**

| Building | Output Buffer | Input Buffer |
|---|---|---|
| Farm T1/T2/T3 | 20 / 50 / 100 grain | — |
| Smelter T1/T2 | 10 / 20 ingots | 20 / 40 ore |
| Brewery T1 | 12 ale | 15 grain |
| Stockroom T1 | 200 total | 200 total |
| Warehouse T2 | 600 total | 600 total |
| Grand Warehouse T3 | 2000 total | 2000 total |

### Residential Needs System

Homes require a steady supply of goods and services to maintain their tier. Unmet needs reduce satisfaction, cause morale penalties, tier downgrades, or departure.

**Needs by housing tier:**

| Need | T1 Worker | T2 Skilled | T3 Specialist | T4 Noble | Source |
|---|---|---|---|---|---|
| Road access | Required | Required | Required | Required | Road tool |
| Food | Basic | Good (tavern T1+) | Good (tavern T2+) | Premium | Bakery/tavern |
| Water | Optional (+morale) | Required | Required | Required | Well / Aqueduct |
| Fuel | Optional | Required (winter) | Required | Required | Lumber Camp / Mine |
| Entertainment | None | Optional | Tavern T2+ | Tavern T2+ + Guild | Tavern |
| Healthcare | None | Field Clinic | Clinic T2+ | Hospital T3+ | Clinic |
| Safety | None | Guard Post | Guard Post T2+ | Guard Post T2+ | Guard Post |

**Need states and effects:**

| State | Condition | Effect |
|---|---|---|
| Thriving | All needs met + bonus | Eligible for tier upgrade |
| Content | Core needs met | Normal rent |
| Struggling | 1–2 needs unmet | −10% rent; upgrade blocked |
| Suffering | 3+ needs unmet | −25% rent; downgrade risk after 7 days |
| Abandoned | Critical needs absent >14 days | Residents leave |

**Seasonal modifiers:**
- Winter (days 1–15): Fuel need critical for T2+
- Summer: Food +10% consumption; Ale demand rises

### Map Configuration

New game configuration option for map size:

| Map Size | Grid | Starting Gold | Dungeon Entrance Size |
|---|---|---|---|
| Small | 16×16 | 500g | 1×1 |
| Medium | 20×20 | 750g | 3×3 |
| Large | 28×28 | 1000g | 5×5 |

Dungeon entrance spawns at random location within grid bounds.

### Terrain Types

| Terrain | Buildable | Special |
|---|---|---|
| Plains | Yes | Default; farms require plains |
| Forest | Limited | Lumber Camp adjacency; can clear for plains |
| Mountain | No | Mine adjacency required; cannot build on |
| Rocky | Yes | Quarry adjacency bonus |
| Water | No | Aqueduct source; fishing potential |

---

## 6. Building Reference

### Upgrade System Design

**Core principle: Staggered, non-uniform upgrade triggers.**
Buildings do NOT all share the same upgrade thresholds. Each building has a unique combination of requirements drawn from:
- Gold cost
- Resource cost (varies by building type)
- Prerequisite buildings (must exist)
- Dungeon depth unlocked
- Adventurer volume (patronage threshold)
- Town population
- Reputation/faction standing
- Time delay (some upgrades require in-game days to complete)

This intentional variety ensures upgrades feel earned rather than mechanical, and creates interesting sequencing decisions - you may be able to upgrade your Blacksmith before your Inn, creating a gear-rich but rest-poor town that attracts fighters but loses mages.

---

### Building Tiers Key

| Symbol | Meaning |
|---|---|
| 🟩 | Available at start |
| 🟦 | Unlocked mid-game |
| 🟪 | Unlocked late-game |
| 🟥 | Endgame only |

---

### HOSPITALITY

#### Lodging (building line: Tent Camp → Grand Inn → Legendary Rest)

**Tier 1 - Tent Camp** 🟩
- Capacity: 6 adventurers
- Provides: Basic rest (50% HP recovery overnight)
- Produces: Lodging income (1 gold/night/adventurer)
- Upgrade to T2 requires: 200 gold · 20 Wood · 10 Stone · 10 adventurers lodged (lifetime) · 5 in-game days construction

**Tier 2 - Wayfarers Inn** 🟦
- Capacity: 16 adventurers
- Provides: Standard rest (75% HP recovery, minor morale boost)
- Produces: 3 gold/night/adventurer · generates "regular" adventurer bonds
- Upgrade to T3 requires: 800 gold · 40 Stone · 20 Iron Ingot · 60 adventurers lodged (lifetime) · Town population ≥ 20 · Tavern T2 present · 10 days construction

**Tier 3 - Grand Inn** 🟦
- Capacity: 30 adventurers (+ 6 private suites for residents)
- Provides: Full rest (100% HP, stat buffs next run: +5% damage, +5% defense)
- Produces: 6 gold/night · private suite residents pay 12 gold/night · loyalty bonuses for resident adventurers
- Upgrade to T4 requires: 3000 gold · 60 Stone · 40 Steel · Crystal × 5 · Dungeon floor 6 reached · Reputation: Known · 20 days construction

**Tier 4 - Legendary Rest** 🟪
- Capacity: 50 adventurers (+ 12 private suites + 4 luxury suites)
- Provides: Exceptional rest (full HP, full mana, +10% all stats next run, passive XP gain while resting)
- Produces: 10 gold/night · suites at 25-50 gold/night · attracts Veteran+ adventurers
- Special: Legendary adventurers will ONLY stay here

---

#### Tavern (building line)

**Tier 1 - Rough Tavern** 🟩
- Provides: Basic meals (food need met), morale +5
- Requires: Grain supply (10 grain/day) or imports at 2x cost
- Income: 50 gold/day when staffed
- Upgrade to T2 requires: 300 gold · 20 Wood · 10 Cloth · Bakery built · 30 customers served (lifetime) · 5 days

**Tier 2 - Busy Tavern** 🟦
- Provides: Good meals (morale +10), Ale (morale +15, brief speed buff), rumor board (reveals dungeon room type on next run)
- Requires: Grain + Ale supply
- Income: 150 gold/day
- Special: Bards can perform here - if a Bard adventurer is resident, passive morale +5 town-wide
- Upgrade to T3 requires: 1500 gold · 30 Stone · 20 Fine Cloth · Brewery T2 · Dungeon floor 4 reached · 200 customers served · 15 days

**Tier 3 - Grand Tavern** 🟪
- Provides: Exceptional meals (morale +20), Premium Ale, entertainment events (festivals trigger here), quest rumor board (extra guild quests available)
- Income: 400 gold/day + event income
- Special: Generates 1 random positive event per 30 in-game days (caravan, wandering hero, etc.)

---

#### Bathhouse (building line)

**Tier 1 - Public Baths** 🟦
- Unlocks: When population ≥ 15
- Provides: Sanitation (prevents disease events), morale +8, curse resistance (minor)
- Income: 30 gold/day
- Upgrade to T2 requires: 600 gold · 20 Stone · 10 Crystal · Dungeon floor 3 reached · 10 days

**Tier 2 - Healing Baths** 🟦
- Provides: Sanitation + slow HP regen for adventurers between runs, curse cleanse (minor), morale +15
- Income: 80 gold/day + healing fees (5 gold/adventurer visit)

**Tier 3 - Arcane Spa** 🟪
- Provides: Full sanitation, HP + Mana regen, strong curse resistance, morale +25, weekly buff (choose: strength/speed/luck/insight)
- Requires: Crystal × 2/week, Herbs × 5/week
- Income: 200 gold/day + premium services

---

### COMMERCE

#### General Store (building line)

**Tier 1 - General Store** 🟩
- Provides: Basic supplies (rations, rope, torches, minor health potions)
- Requires: Imported goods (auto-purchased, small daily cost) until production chain supplies it
- Income: 60 gold/day
- Upgrade to T2 requires: 400 gold · 20 Wood · 10 Cloth · 3 supply chains active (any production buildings) · 50 customers · 7 days

**Tier 2 - Trading Post** 🟦
- Provides: Broader supplies, better potions, maps, gear accessories
- Income: 150 gold/day
- Special: Unlocks merchant caravan events (positive)
- Upgrade to T3 requires: 2000 gold · 30 Stone · 20 Iron Ingot · Market T1 present · Dungeon floor 5 reached · 10 days

**Tier 3 - Emporium** 🟪
- Provides: Full supply catalog, rare items, enchanted accessories, bulk discounts for resident adventurers
- Income: 400 gold/day
- Special: Can stock dungeon-specific consumables (Shadowstone torches, Void antidotes)

---

#### Market (building line)

**Tier 1 - Market Stalls** 🟦
- Unlocks: When 3+ production buildings exist
- Provides: Dynamic pricing hub (production chain goods sell for +20% vs importing), trade goods for adventurers
- Income: 100 gold/day (scales with number of active supply chains)
- Upgrade to T2 requires: 800 gold · 20 Stone · 5 active production chains · 15 days

**Tier 2 - Town Market** 🟦
- Provides: Full trade hub, inter-building supply routing (auto-routes production to shops), prices adjust with supply/demand
- Income: 250 gold/day

**Tier 3 - Grand Bazaar** 🟪
- Provides: Regional trade hub, attracts traveling merchants (passive income from tolls), rare goods rotation
- Income: 600 gold/day + toll income

---

#### Bank (building line)

**Tier 1 - Money Changer** 🟦
- Unlocks: Town population ≥ 25 · Guild Hall T1 present
- Provides: Gold storage (secure, no decay), converts dungeon loot to gold at fair rate, adventurers can deposit/withdraw
- Income: 2% fee on all transactions
- Upgrade to T2 requires: 1200 gold · 30 Stone · 10 Iron Ingot · 5000 gold total transacted · 10 days

**Tier 2 - Town Bank** 🟦
- Provides: Loans (player can borrow against future income), interest on deposits (adventurer savings generate loyalty), adventurer insurance (payout on death)
- Income: Loan interest + transaction fees

**Tier 3 - Grand Exchange** 🟪
- Provides: Investment system (player puts gold in, gets returns), futures trading on resources, inter-town trade routes (abstract, passive income)
- Income: Investment returns + trade route income

---

#### Auction House (building line)

**Tier 1 - Auction House** 🟪
- Unlocks: Bank T2 present · Dungeon floor 7 reached
- Provides: Rare item trading marketplace, adventurers sell dungeon loot at premium prices, player takes 10% cut
- Income: 10% of all auction sales
- Upgrade to T2 requires: 5000 gold · 50 Stone · 20 Steel · Dungeon floor 10 reached · Reputation: Renowned · 20 days

**Tier 2 - Grand Auction House** 🟥
- Provides: Legendary item trading, cross-region reputation (attracts wealthy merchant visitors), special item commissions (adventurers seek specific items for premium price)
- Income: 15% cut + commission fees

---

### GEAR & SERVICES

#### Blacksmith (building line)

**Tier 1 - Village Smith** 🟩
- Produces: Iron weapons (swords, axes, hammers - Common quality), Iron armor (Common)
- Requires: Iron Ingot × 5/day (or imports)
- Income: 80 gold/day
- Upgrade to T2 requires: 500 gold · 30 Iron Ingot · Mine built · 100 weapons/armor sold (lifetime) · 8 days

**Tier 2 - Town Smithy** 🟦
- Produces: Iron/Steel weapons and armor (Uncommon quality), shields, tools
- Requires: Iron Ingot × 8/day + Steel × 2/day
- Income: 200 gold/day
- Upgrade to T3 requires: 2000 gold · 50 Steel · 10 Gemstones · Dungeon floor 5 reached · 500 items sold · 15 days

**Tier 3 - Master Forge** 🟦
- Produces: Steel weapons and armor (Rare quality), enchantable gear slots
- Requires: Steel × 10/day + Gemstones × 1/week
- Income: 500 gold/day
- Upgrade to T4 requires: 8000 gold · 100 Steel · 20 Crystal · 5 Dragon Scale or 5 Mithril · Dungeon floor 12 reached · Guild Hall T3 present · 25 days

**Tier 4 - Legendary Forge** 🟥
- Produces: Mithril/Dragon Scale weapons and armor (Epic-Legendary quality), unique named weapons
- Requires: Mithril × 2/week + Dragon Scale × 1/week
- Income: 1500 gold/day + commission fees for named weapons
- Special: Named weapons become town lore items (attract Legendary adventurers)

---

#### Fletcher (building line)

**Tier 1 - Fletcher's Stall** 🟦
- Unlocks: Lumber Camp built
- Produces: Bows, crossbows, arrows, bolts (Common quality)
- Requires: Wood × 5/day + Leather × 2/day
- Income: 60 gold/day
- Upgrade to T2 requires: 400 gold · 20 Wood · 20 Leather · 50 bows sold · 7 days

**Tier 2 - Fletcher's Workshop** 🟦
- Produces: Composite bows, hunting crossbows (Uncommon), specialty arrows (fire, poison, piercing)
- Requires: Wood × 8/day + Leather × 4/day + Herbs × 1/day (for specialty arrows)
- Income: 160 gold/day
- Upgrade to T3 requires: 1500 gold · 30 Steel · 10 Arcane Dust · Dungeon floor 6 reached · 200 items sold · 12 days

**Tier 3 - Master Fletcher** 🟪
- Produces: Enchanted bows (Rare-Epic), elemental arrows, Ranger/Rogue-specific gear
- Requires: Steel × 3/day + Arcane Dust × 2/day
- Income: 400 gold/day

---

#### Alchemist (building line)

**Tier 1 - Apothecary** 🟩
- Produces: Minor Health Potions, basic antidotes, bandages
- Requires: Herbs × 8/day
- Income: 70 gold/day
- Upgrade to T2 requires: 600 gold · 20 Stone · Herb Garden T2 · 30 Crystal (any small) · 200 potions sold · 10 days

**Tier 2 - Alchemist's Lab** 🟦
- Produces: Health/Mana Potions (standard), buff elixirs, antidotes (all types), smoke bombs
- Requires: Herbs × 15/day + Arcane Dust × 2/day
- Income: 200 gold/day
- Upgrade to T3 requires: 3000 gold · 30 Crystal · Arcane Shop T1 present · Dungeon floor 7 reached · 500 potions sold · 15 days

**Tier 3 - Grand Alchemist** 🟪
- Produces: Major/Supreme potions, legendary elixirs, transmutation (convert resources), Philosopher's Stone (crafted - reduces all production costs 10% for 30 days)
- Requires: Herbs × 20/day + Crystal × 2/day + Void Essence × 1/week
- Income: 600 gold/day

---

#### Arcane Shop (building line)

**Tier 1 - Curio Shop** 🟦
- Unlocks: Dungeon floor 3 reached (magical creatures start appearing)
- Produces: Spell components, cantrip scrolls, basic staves and wands (Common)
- Requires: Arcane Dust × 5/day (initially imported)
- Income: 100 gold/day
- Upgrade to T2 requires: 1000 gold · 20 Crystal · Arcane Dust × 50 (stored) · Wizard or Sorcerer adventurer as resident · 12 days

**Tier 2 - Arcane Workshop** 🟦
- Produces: Full scroll library, enchanted gear (robes, staves, rings - Uncommon-Rare), spell tomes, identify services
- Requires: Crystal × 3/day + Arcane Dust × 8/day
- Income: 300 gold/day
- Upgrade to T3 requires: 5000 gold · 40 Crystal · 10 Soul Crystal · Dungeon floor 10 reached · Mages Circle reputation: Allied · 20 days

**Tier 3 - Grand Arcanum** 🟥
- Produces: Legendary arcane gear, custom enchantments, permanent buff inscriptions, portal scrolls
- Requires: Crystal × 8/day + Soul Crystal × 1/week + Void Essence × 2/week
- Income: 1000 gold/day
- Special: Unlocks Mages Circle faction quest line

---

#### Temple (building line)

**Tier 1 - Roadside Shrine** 🟩
- Provides: Basic healing service (20% HP restore for 5 gold), death rites (morale impact reduced when adventurer dies)
- Requires: Herbs × 3/day
- Income: 40 gold/day + healing fees
- Upgrade to T2 requires: 500 gold · 20 Stone · 10 Cloth · Temple T1 present for 15 days · Cleric adventurer visits 3+ times · Holy Orders reputation: Neutral · 10 days

**Tier 2 - Town Temple** 🟦
- Provides: Full healing (100% HP + remove minor curse/disease), divine blessing (party buff once/day), minor resurrection (50% gold cost to revive recently-dead adventurer)
- Requires: Herbs × 8/day + Cloth × 2/day
- Income: 120 gold/day + service fees
- Upgrade to T3 requires: 2500 gold · 30 Stone · 20 Crystal · Holy Orders reputation: Friendly · Dungeon floor 6 reached · 15 days

**Tier 3 - Grand Cathedral** 🟪
- Provides: Full resurrection (any dead adventurer, any time, high gold cost), powerful divine blessings (+15% all stats for 3 runs), curse removal (all types), weekly miracle event (random powerful positive effect)
- Requires: Crystal × 4/day + Herbs × 15/day
- Income: 300 gold/day + resurrection fees (250-1000 gold per resurrection based on adventurer level)
- Special: Attracts Paladin and Cleric legendary adventurers exclusively

---

#### Healing Facility (building line)

| Tier | Name | Size | Capacity | Healing | Key Consumes | Upkeep |
|---|---|---|---|---|---|---|
| T1 🟩 | Field Clinic | 2×2 | 4 patients | 30% HP/visit | Herbs ×3/day | 6g |
| T2 🟦 | Clinic | 2×3 | 8 patients | 60% HP/visit | Herbs ×5, Basic Potions ×2, Bread ×3/day | 12g |
| T3 🟦 | Hospital | 3×4 | 20 patients | 85% HP/visit | Herbs ×10, Potions ×5, Bread ×8, Cloth ×3/day | 25g |
| T4 🟪 | Grand Hospital | 4×4 | 40 patients | 100% HP/visit + status cure | Herbs ×18, Potions ×10, Bread ×15, Fine Cloth ×6, Arcane Dust ×3, Ale ×4/day | 50g |

**Efficiency degradation:**
- No herbs → treatment halts entirely
- Missing potions → healing rate −50%
- Missing food → patient recovery time doubled
- Missing fine cloth (T3+) → −40% efficiency
- Missing arcane components (T4) → cannot treat curses/magical ailments
- Understaffed → capacity halved

**Conditions treated by tier:**
- T1: Minor wounds, fatigue
- T2: Moderate wounds, basic disease, adventurer battle injuries
- T3: Serious wounds, all diseases, basic trauma, basic curse (with Cleric)
- T4: All wounds/diseases, curses, magical ailments, battle trauma

---

#### Specialised Guild Halls

The Adventurers Guild Hall is the general registration hub. Specialised guilds are **optional bonus infrastructure** — having one attracts and buffs their aligned archetype, but is not required. All have `max_instances = 1` (one per town).

| Building | Archetypes | Faction | Unlock | Key Benefit |
|---|---|---|---|---|
| Thieves Guild T1/T2 | Rogue, Warlock | Thieves Guild | Dungeon floor 2+ | Doubled Rogue/Warlock spawn; black market |
| Mages Tower + Arcane Academy T2 | Wizard, Sorcerer | Mages Circle | Dungeon floor 2+ | +10/20% XP for arcane classes |
| Holy Sanctuary + Order Chapter House T2 | Cleric, Paladin | Holy Orders | Temple T1 present | +10/20% XP for divine classes |
| Hunters Lodge + Druids Circle T2 | Ranger, Druid | Wilderness | Stables T1 present | Beast pelt bonus; wilderness resources |
| Bardic College T1/T2 | Bard | Bardic | Tavern T2 present | +8/18% town-wide morale; performance income |
| Monastery T1/T2 | Monk | Order of the Fist | Dojo T1 present | Sparring counts toward Monk level requirements |

---

#### Adventurers Guild (building line)

**Tier 1 - Guild Post** 🟩
- Provides: Adventurer registration (new arrivals must register, 10 gold fee - town income), basic quest board (3 active quests at a time), guild membership benefits (slight morale bonus)
- Income: Registration fees + 5% of quest rewards
- Upgrade to T2 requires: 700 gold · 20 Stone · 20 Wood · 30 adventurers registered (lifetime) · Dungeon floor 3 reached · 10 days

**Tier 2 - Guild Hall** 🟦
- Provides: Full quest board (10 active quests), training room (+5% XP gain for members), guild ranks (Initiate → Bronze → Silver), faction introductions (Holy Orders, Mages Circle, Thieves Guild contacts)
- **Mayor-Commissioned Resource Quests:** Mayor visits Guild Hall to commission quests targeting specific resources. Pay gold upfront; adventurers gather the resource and deliver it to town stockpile. Useful for resources not yet in local production. Cost = 1.5× market rate for the resource; delivery time scales with rarity and dungeon depth required.
- **Guild Materials Exchange (T2 unlock):** See Materials Exchange section below.
- Income: 200 gold/day + quest fees + Materials Exchange tax
- Upgrade to T3 requires: 3000 gold · 40 Stone · 20 Iron Ingot · 100 quests completed (lifetime) · Dungeon floor 7 reached · 15 days

**Tier 3 - Grand Guild** 🟪
- Provides: Epic quest board (20 quests including out-of-town expeditions), advanced training (+10% XP, unlock subclass abilities), Gold-Legendary guild ranks, inter-faction quests, tournament events
- **Mayor-Commissioned Resource Quests:** Expanded - can now commission out-of-town expeditions for rare resources not found in the dungeon at all
- Income: 600 gold/day + tournament income + Materials Exchange tax (higher volume)
- Special: Adventurers of Veteran+ level will only commit to residency in towns with Grand Guild

---

#### Guild Materials Exchange

**Unlocks:** Guild Hall T2

The Guild Hall hosts an internal marketplace where adventurers sell dungeon loot directly and town craftspeople buy raw materials. Every transaction generates a tax paid to the town's treasury.

**How it works:**

1. **Adventurers sell:** On returning from a dungeon run, adventurers can sell mob drops, raw materials, and dungeon finds at the Exchange (instead of selling to general merchants). Exchange prices are slightly better than general stores.
2. **Craftspeople buy:** Blacksmith, Alchemist, Arcane Shop, Fletcher, and other production buildings post "buy orders" at the Exchange for materials they need. When adventurers bring matching materials, the transaction completes automatically.
3. **Town tax:** Every transaction generates a tax paid directly to the town treasury. Tax rate scales with item quality tier.

**Transaction Tax Rates:**

| Item Quality | Tax Rate | Example |
|---|---|---|
| Common | 5% | Goblin loot, Iron Ore |
| Uncommon | 8% | Gemstones, Arcane Dust |
| Rare | 12% | Crystal, Dragon Scale (small) |
| Epic | 18% | Shadowstone, Wyvern Venom |
| Legendary | 25% | Dragon Scale (full), Soul Crystal, Void Essence |

**Strategic implications:**
- As dungeon depth increases, materials become rarer and more valuable → tax income scales dramatically
- Players can indirectly influence what gets traded by posting buy orders from specific buildings
- A thriving Materials Exchange is a strong passive income source in mid-to-late game
- Adventurers earn more selling here than at general merchants → incentivizes deeper runs
- Guild rank discount: Diamond+ rank adventurers pay 2% lower tax (loyalty perk)

**Mayor-Commissioned Resource Quests (detailed):**

Once Guild Hall T2 is built, the mayor interacts directly with the guild to post resource-gathering quests.

| Quest Tier | Resource Target | Gold Cost | Delivery Time | Notes |
|---|---|---|---|---|
| Basic | T1 resources (Wood, Stone, Grain, Herbs) | 50-150 gold | 1-2 days | Useful early when production is slow |
| Standard | T2 resources (Iron Ore, Ale, Arcane Dust) | 200-500 gold | 2-4 days | Requires adventurers of Apprentice+ level |
| Advanced | T3 resources (Crystal, Steel, Gemstones) | 600-1500 gold | 4-7 days | Requires Journeyman+ and dungeon floor 6+ |
| Rare | T4 resources (Shadowstone, Dragon Scale) | 2000-5000 gold | 7-14 days | Requires Veteran+ and appropriate zone cleared |
| Legendary | Unique materials (Ignarax's Heart, etc.) | 10,000+ gold | 14-30 days | Requires Master+ and zone boss defeated |

---

### PRODUCTION

All production buildings follow a consistent pattern:
- T1 unlocks at start or early game
- T2 requires relevant infrastructure + time in operation
- T3 requires dungeon resource inputs + late-game prerequisites

| Building | T1 Output | T2 Output | T3 Output | Notes |
|---|---|---|---|---|
| Farm | Grain × 10/day | Grain × 25/day | Grain × 50/day + rare crops | T2 needs Irrigation (road network extended) |
| Herb Garden | Herbs × 8/day | Herbs × 20/day | Herbs × 40/day + magical herbs | T3 needs Arcane Dust input |
| Lumber Camp | Wood × 15/day | Wood × 35/day | - | 2 tiers only |
| Sawmill | Lumber × 5/day (from Wood) | Lumber × 12/day | - | Requires Lumber Camp nearby |
| Quarry | Stone × 12/day | Stone × 30/day | Stone × 60/day | T3 unlocks with Deep Mine |
| Mine | Iron Ore × 8/day | Iron Ore × 20/day | Mithril Ore × 2/day | T3 requires Dungeon floor 15+ |
| Smelter | Iron Ingot × 5/day | Steel × 4/day | Mithril Ingot × 1/day | T2 needs Coal; T3 needs T3 Mine |
| Tannery | Leather × 5/day | Leather × 12/day | Fine Leather × 4/day | |
| Brewery | Ale × 6/day | Ale × 15/day + special brews | - | 2 tiers only |
| Bakery | Bread × 8/day | Bread × 20/day | - | 2 tiers only |
| Weaver | Cloth × 6/day | Fine Cloth × 4/day | - | 2 tiers only |

---

### CIVIC

| Building | Tiers | Function | Notes |
|---|---|---|---|
| Mayor's Hall | 3 | Town policy, upgrade center, population cap increase | Each tier increases population cap by 20 |
| Notice Board | 2 | Public quests, town announcements, dungeon advisories | T2 adds bounty system |
| Cemetery | 2 | Fallen adventurer memorial, morale management | T2 adds Monument (permanent named memorial, strong morale bonus) |
| Shrine (General) | 3 | Morale boost, attracts faithful adventurers | Choose patron deity at T2, affecting which classes it attracts |
| Dark Shrine | 2 | Attracts Warlocks/Rogues, Thieves Guild quests | Slight town reputation penalty with Holy Orders |
| Guard Post | 3 | Crime prevention, town defense during mob raids | T3 enables active patrol (reduces raid damage) |
| Prison | 2 | Holds captured dungeon creatures (research bonuses) | Unlocks at Dungeon floor 5 |
| Library | 3 | Passive XP bonus to all adventurers, Wizard/Bard attraction | T3 houses ancient dungeon lore, reveals dungeon secrets |
| Dojo / Sparring Ring | 2 | Monk/Fighter training, active training sessions | T2 adds tournament events |
| Stables | 3 | Mount rental, courier service, speed bonuses to town movement | T3 enables mounted adventurers (faster dungeon traversal) |
| Jeweler | 2 | Accessory crafting, gem cutting, enchanting support | Unlocked after Dungeon floor 4 |
| Porter Post | 2 | Delivery services extending building reach for T3+ residents | See Service Area System |
| Well | 1 | Water supply (6-tile radius) | Required for T2+ housing |
| Aqueduct Hub | 1 | Water supply (14-tile radius) + sanitation bonus | Enables Bathhouse |
| Stockroom | 1 | Storage (200 units) | Acts as redistribution node |
| Warehouse | 1 | Storage (600 units) | Bulk Porter contracts; +20% hauling efficiency |
| Grand Warehouse | 1 | Storage (2000 units) | Town-wide stockpile visibility; Porter Master slots |

#### Porter Post (building line)

Porter Posts are dispatch hubs for residential delivery services. Porters carry goods from warehouses/market stalls to homes that can afford their services.

**Tier 1 — Porter Post** 🟦
- Footprint: 1×2
- Unlocks: Population ≥20, Warehouse T1 present
- Staff: 2 porters
- Porter range: +4 tiles to any building's service radius for T3+ residents within 6 tiles
- Income: 3–8g per delivery
- Upkeep: 8g/day
- Upgrade: 600g · 20 Wood · 10 Stone · 50 deliveries · 8 days

**Tier 2 — Porter House** 🟦
- Footprint: 2×2
- Staff: 5 porters
- Porter range: +8 tiles, extended to T2+ residents within 10-tile radius
- Income: 5–15g per delivery; bulk contracts available
- Upkeep: 18g/day
- Special: Porter Master reduces delivery time 25%, unlocks bulk material hauling

#### Well / Aqueduct (building line)

**Tier 1 — Public Well** 🟩
- Footprint: 1×1
- Provides: Water supply to all buildings within 6-tile radius
- Required by: Clinic T1+, homes T2+, Brewery (reduces import cost)
- Income: 5g/day
- Upkeep: 3g/day
- Special: Without water in service range, residential growth capped at T1
- Upgrade: 400g · 20 Stone · Population ≥15 · 5 days

**Tier 2 — Aqueduct Hub** 🟦
- Footprint: 2×1
- Provides: Water supply radius 14 tiles; Sanitation bonus (reduces disease spread)
- Income: 12g/day
- Upkeep: 10g/day
- Special: Enables Bathhouse T1+

#### Storage (building line)

**Tier 1 — Stockroom** 🟩
- Footprint: 2×2
- Capacity: 200 units (all resources combined)
- Staff: 1
- Upkeep: 5g/day
- Special: Opens Stockpile Panel; redistribution node for workers
- Upgrade: 600g · 20 Wood · 15 Stone · 5 days

**Tier 2 — Warehouse** 🟦
- Footprint: 3×3
- Capacity: 600 units
- Staff: 2
- Upkeep: 12g/day
- Special: Bulk Porter contracts; worker hauling +20% within 10 tiles
- Upgrade: 1500g · 40 Stone · 30 Wood · 10 Iron Ingot · 10 days

**Tier 3 — Grand Warehouse** 🟪
- Footprint: 4×4
- Capacity: 2000 units
- Staff: 4
- Upkeep: 25g/day
- Special: Full stockpile visibility; worker routing hub; Porter Master slots (2)

---

## 7. Adventurer System

### Adventurer Classes and Key Needs

| Class | Key Facility Needs | Dungeon Role | Residence Attraction |
|---|---|---|---|
| Fighter | Blacksmith, Inn | Tank / DPS | Barracks (future), Dojo |
| Paladin | Temple T2+, Blacksmith | Tank / Healer | Grand Cathedral, Holy Orders reputation |
| Barbarian | Tavern T2+, basic shelter | DPS | Tavern (brawl events), Sparring Ring |
| Rogue | Guild Hall, dark market access | Scout / DPS | Thieves Guild contact, Dark Shrine |
| Ranger | Stables, Fletcher T2+ | Scout / DPS | Stables T2, wilderness proximity |
| Wizard | Arcane Shop T2+, Library | DPS / Control | Arcanum, Library T2+ |
| Sorcerer | Arcane Shop T1+, Inn | DPS | Arcane Shop, Grand Inn suite |
| Warlock | Dark Shrine, Arcane Shop | DPS / Utility | Dark Shrine T2, Thieves Guild |
| Cleric | Temple T2+, General Store | Healer / Support | Grand Cathedral, Holy Orders quests |
| Druid | Herb Garden, Nature Shrine | Healer / Control | Nature Shrine (Shrine variant), Herb Garden |
| Bard | Tavern T2+ (stage), Inn | Support / Scout | Performing at Grand Tavern |
| Monk | Temple T1+, Dojo | DPS / Utility | Dojo T2, Temple T2 |

---

### Adventurer Patron Tier and Housing Requirements

Adventurers will not take up residency without appropriate housing. Forcing an adventurer into below-tier housing causes morale penalties and eventual departure.

| Guild Rank | Min Housing Tier | Notes |
|---|---|---|
| F–E (Novice/Apprentice) | T1 (Cottage, Tent Camp) | Cannot afford T3+; T3 housing unused |
| D–C (Journeyman/Veteran) | T2 (Wayfarers Inn or Craftsman Quarter) | T1 housing causes morale penalty |
| B–A (Expert/Master) | T3 (Grand Inn, Specialist Villa, or Party Lodge) | Will not stay at T1; T2 acceptable |
| S–SS (Legendary/Mythic) | T4 (Legendary Rest or Heroes' Bastion) | Leaves if T4 unavailable |

### Party Housing

Bonded parties (10+ shared runs) may claim a **Party Lodge** rather than individual inn rooms. Party lodges serve adventuring parties only.

| Tier | Building | Bond Req | Guild Rank | Bonus |
|---|---|---|---|---|
| T1 | Party Lodge | 10+ shared runs | D+ | +5% party chemistry bonus per night |
| T2 | Party Stronghold | Bond score 50+ | C+ | Full rest + +10% party stats next run |
| T3 | Heroes' Bastion | Bond score 80+ | B+ | Permanent town passive while resident |

---

### Class Progression & Gear Requirements

Every adventurer levels up through a combination of XP, gold, guild rank milestones, and **class-specific material requirements**. Materials must be available in the adventurer's gear inventory, purchased from town shops, or acquired via guild quests. The mayor can commission guild resource quests to ensure supply.

This system creates a direct feedback loop between dungeon depth, mob drops, town shop quality, and adventurer capability. A Wizard who can't find Crystal won't hit Level 10. A Paladin whose town has no Temple T2 is capped at Level 9.

---

#### Shared Leveling Requirements (All Classes)

Every adventurer, regardless of class, needs these at each milestone:

| Level Milestone | XP Required | Gold Cost | Consumable Requirement | Guild Rank Required |
|---|---|---|---|---|
| Level 3 | 580 XP | 100–200 gold | Minor Potion × 5 | Initiate |
| Level 6 | 3,580 XP | 300–500 gold | Standard Potion × 5 | Bronze |
| Level 10 | 19,380 XP | 700–1,200 gold | Standard Potion × 10 | Silver |
| Level 14 | 57,380 XP | 2,000–3,500 gold | Major Potion × 5 | Gold |
| Level 17 | 107,380 XP | 5,000–8,000 gold | Major Potion × 10 | Platinum |
| Level 20 | 137,380 XP | 12,000–18,000 gold | Supreme Potion × 5 | Diamond |
| Legendary+ | Per milestone | 25,000+ gold | Supreme Potion × 10 | Legendary |

*Gold ranges reflect class variation — gold-heavy classes (Wizard, Paladin) are at the top of the range; scrappy classes (Barbarian, Rogue) are at the bottom.*

---

#### Class-Specific Leveling Requirements

In addition to shared requirements, each class needs unique materials at level milestones that reflect their archetype, power source, and playstyle. These materials must be sourced from dungeon drops, production chains, or guild quests.

---

##### 🗡️ Fighter
*Power source: Physical mastery, weapon and armor expertise.*
*Key town dependencies: Blacksmith, Dojo*

| Level | Unique Materials Required |
|---|---|
| 3 | Iron Ingot × 3 (weapon maintenance) |
| 6 | Iron Ingot × 8 + Leather × 5 (armor reinforcement) |
| 10 | Steel × 5 + Goblin Champion Crest × 1 (proof of strength in battle) |
| 14 | Steel × 12 + Armored Skeleton Plate × 2 (mastery vs fortified foes) |
| 17 | Mithril × 3 + Magma Titan Core × 1 (heat-forged endurance) |
| 20 | Mithril × 8 + Vorzathax Scale Fragment × 1 + Legendary Forge access |

**Gear Tiers:**
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Iron Ingot × 5 + Leather × 3 |
| T2 | Uncommon | Iron Ingot × 10 + Goblin Champion Crest × 1 |
| T3 | Rare | Steel × 8 + Armored Skeleton Plate × 2 |
| T4 | Epic | Steel × 15 + Dragon Scale × 3 + Magma Titan Core × 1 |
| T5 | Legendary | Mithril × 5 + Dragon Scale × 8 + Legendary Forge (Master Smith) |

---

##### ⚔️ Paladin
*Power source: Divine faith, martial + holy fusion.*
*Key town dependencies: Temple T2+, Blacksmith T2+, Holy Orders faction*

| Level | Unique Materials Required |
|---|---|
| 3 | Herbs × 5 + Temple blessing (visit Temple T1) |
| 6 | Iron Ingot × 6 + Cloth × 5 + Temple blessings × 3 |
| 10 | Steel × 3 + Soul Mote × 5 (first communion with fallen) |
| 14 | Steel × 8 + Soul Crystal × 2 + Holy Orders reputation: Friendly |
| 17 | Mithril × 2 + Soul Crystal × 5 + Temple T3 blessing |
| 20 | Mithril × 6 + Dragon Scale × 4 + Holy Orders: Allied + Cathedral T3 |

**Gear Tiers:**
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Iron Ingot × 5 + Cloth × 3 |
| T2 | Uncommon | Iron Ingot × 10 + Soul Mote × 3 + Cloth × 5 |
| T3 | Rare | Steel × 8 + Soul Crystal × 1 + Fine Cloth × 3 |
| T4 | Epic | Steel × 12 + Soul Crystal × 4 + Dragon Scale × 2 |
| T5 | Legendary | Mithril × 4 + Soul Crystal × 8 + Dragon Scale × 5 + Cathedral T3 |

---

##### 🪓 Barbarian
*Power source: Primal rage, physical toughness, instinct over technique.*
*Key town dependencies: Tavern T2+, Dojo/Sparring Ring*

| Level | Unique Materials Required |
|---|---|
| 3 | Ale × 10 + Goblin Warrior Trophy × 3 (battle trophies) |
| 6 | Ale × 20 + Goblin Champion Head × 1 (dominant kill trophy) |
| 10 | Ale × 30 + Bone Dust × 10 + Dojo sparring sessions × 10 |
| 14 | Troll Bone × 5 + Magma Core Fragment × 1 + Dojo T2 present |
| 17 | Magma Titan Core × 2 + Moon Silver × 3 (moon-rage channeling) |
| 20 | Void Essence × 3 + Balor Tusk × 1 (Zone 4 trophy) + Dojo T2 |

*Note: Barbarian is gold-light but material-heavy in trophies. Trophy drops come from specific named mobs. This means Barbarians push deeper for materials that other classes don't need.*

**Gear Tiers** *(minimal armor, maximum weapon):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Leather × 8 + Iron Ingot × 3 |
| T2 | Uncommon | Leather × 15 + Iron Ingot × 8 + Goblin Champion Head × 1 |
| T3 | Rare | Leather × 20 + Steel × 5 + Troll Bone × 3 |
| T4 | Epic | Dragon Scale × 5 + Steel × 10 + Moon Silver × 4 |
| T5 | Legendary | Dragon Scale × 12 + Void Essence × 5 + Mithril × 3 |

---

##### 🗝️ Rogue
*Power source: Stealth, precision, underworld contacts, shadow materials.*
*Key town dependencies: Guild Hall, Dark Shrine, Thieves Guild faction*

| Level | Unique Materials Required |
|---|---|
| 3 | Lockpick Set × 2 (crafted at Fletcher T1) + Guild rank: Bronze |
| 6 | Lockpick Set × 5 + Shadow Essence × 5 + Thieves Guild: Neutral |
| 10 | Shadow Essence × 15 + Fae Crystal × 3 + Thieves Guild: Friendly |
| 14 | Shadow Essence × 30 + Blood Gem × 2 + Thieves Guild: Allied |
| 17 | Void Essence × 3 + Shadowstone × 5 + Black Market access (Dark Shrine T2) |
| 20 | Void Essence × 8 + Shadowstone × 12 + Thieves Guild: Revered |

**Gear Tiers** *(light, flexible, shadow-woven):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Leather × 6 + Iron Ingot × 3 |
| T2 | Uncommon | Fine Leather × 4 + Shadow Essence × 5 + Iron Ingot × 5 |
| T3 | Rare | Fine Leather × 8 + Shadow Essence × 15 + Steel × 4 |
| T4 | Epic | Shadow Essence × 25 + Shadowstone × 3 + Steel × 8 + Blood Gem × 2 |
| T5 | Legendary | Void Essence × 6 + Shadowstone × 8 + Mithril × 2 + Thieves Guild: Revered |

---

##### 🏹 Ranger
*Power source: Wilderness mastery, precision archery, tracking, beast affinity.*
*Key town dependencies: Fletcher T2+, Stables T1+*

| Level | Unique Materials Required |
|---|---|
| 3 | Wood × 10 + Beast Pelt × 3 (from Zone 1 beasts) |
| 6 | Beast Pelt × 8 + Wyvern Feather × 2 (Zone 6 drop, or guild quest) |
| 10 | Wyvern Feather × 5 + Leather × 15 + Stables T1 present |
| 14 | Wyvern Feather × 12 + Moon Silver × 2 (moon-blessed arrows) |
| 17 | Dragon Scale × 2 + Wyvern Venom × 4 (poison-tipped specialty arrows) |
| 20 | Dragon Scale × 6 + Wyvern Venom × 10 + Ignarax Heart Fragment × 1 |

*Note: Rangers are the primary consumers of Wyvern drops. This makes them dependent on Zone 6 progress — either their own runs or guild-commissioned hunts.*

**Gear Tiers** *(medium armor, ranged focus):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Wood × 10 + Leather × 6 |
| T2 | Uncommon | Wood × 15 + Beast Pelt × 5 + Leather × 10 |
| T3 | Rare | Steel × 4 + Wyvern Feather × 8 + Leather × 15 |
| T4 | Epic | Steel × 8 + Dragon Scale × 3 + Wyvern Venom × 5 |
| T5 | Legendary | Mithril × 2 + Dragon Scale × 8 + Ignarax Heart Fragment × 1 |

---

##### 📚 Wizard
*Power source: Studied arcane mastery, spell research, accumulated knowledge.*
*Key town dependencies: Arcane Shop T2+, Library T2+, Mages Circle faction*

| Level | Unique Materials Required |
|---|---|
| 3 | Arcane Dust × 8 + Library T1 study visit |
| 6 | Arcane Dust × 20 + Crystal × 2 + Library T2 |
| 10 | Crystal × 8 + Soul Mote × 10 + Arcane Shop T2 |
| 14 | Crystal × 20 + Soul Crystal × 3 + Mages Circle: Friendly |
| 17 | Crystal × 35 + Void Essence × 5 + Grand Arcanum access |
| 20 | Crystal × 50 + Soul Crystal × 8 + Void Essence × 12 + Mages Circle: Allied |

*Wizards are the most resource-expensive class in terms of arcane materials. Towns without a strong Crystal supply pipeline will struggle to level Wizards.*

**Gear Tiers** *(robes, staves, arcane foci):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Cloth × 5 + Arcane Dust × 5 + Wood × 3 |
| T2 | Uncommon | Fine Cloth × 4 + Arcane Dust × 15 + Crystal × 1 |
| T3 | Rare | Fine Cloth × 8 + Crystal × 5 + Soul Mote × 10 |
| T4 | Epic | Fine Cloth × 10 + Crystal × 12 + Soul Crystal × 2 |
| T5 | Legendary | Crystal × 20 + Soul Crystal × 6 + Void Essence × 8 + Grand Arcanum |

---

##### ✨ Sorcerer
*Power source: Innate wild magic — born with it, can't learn it.*
*Key town dependencies: Arcane Shop T1+, Inn (rest is important for wild magic stabilization)*

| Level | Unique Materials Required |
|---|---|
| 3 | Arcane Dust × 5 + Ember Crystal × 2 (elemental affinity attunement) |
| 6 | Arcane Dust × 12 + Fae Crystal × 3 + Wild Surge stabilization (Arcane Shop visit × 5) |
| 10 | Crystal × 5 + Ember Crystal × 5 + Arcane Shop T2 |
| 14 | Crystal × 15 + Elemental Core × 1 (from The Confluence, Zone 3 boss drop) |
| 17 | Elemental Core × 3 + Void Essence × 4 |
| 20 | Elemental Core × 5 + Void Essence × 10 + Soul Crystal × 5 |

*Sorcerers are elemental-material dependent where Wizards are Crystal-heavy. Elemental Core is a Zone 3 boss drop — Sorcerers past Level 14 require Zone 3 completion.*

**Gear Tiers** *(lighter than Wizard, elemental-woven):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Cloth × 4 + Arcane Dust × 4 |
| T2 | Uncommon | Fine Cloth × 3 + Ember Crystal × 3 + Arcane Dust × 10 |
| T3 | Rare | Fine Cloth × 6 + Elemental Core × 1 + Crystal × 4 |
| T4 | Epic | Crystal × 10 + Elemental Core × 2 + Void Essence × 3 |
| T5 | Legendary | Crystal × 15 + Elemental Core × 4 + Void Essence × 8 + Soul Crystal × 3 |

---

##### 🕯️ Warlock
*Power source: Pact with a dark patron — power borrowed, not earned.*
*Key town dependencies: Dark Shrine T1+, Arcane Shop, Thieves Guild contacts*

| Level | Unique Materials Required |
|---|---|
| 3 | Void Essence × 3 + Dark Shrine offering × 3 |
| 6 | Void Essence × 8 + Shadow Essence × 8 + Thieves Guild: Neutral |
| 10 | Void Essence × 15 + Blood Gem × 3 + Dark Shrine T2 |
| 14 | Shadowstone × 8 + Blood Gem × 6 + Soul Crystal × 2 + Thieves Guild: Friendly |
| 17 | Shadowstone × 15 + Void Essence × 15 + Soul Crystal × 5 |
| 20 | Void Essence × 25 + Soul Crystal × 10 + Shadowstone × 25 + Grand Arcanum T3 |

*Warlocks are the primary consumers of Void Essence and Shadowstone — deep-dungeon materials. They structurally require Zone 4+ progress to reach Level 14+.*

**Gear Tiers** *(darkly ornate, pact-marked):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Cloth × 3 + Shadow Essence × 5 |
| T2 | Uncommon | Fine Cloth × 3 + Void Essence × 5 + Shadow Essence × 10 |
| T3 | Rare | Fine Cloth × 5 + Shadowstone × 3 + Void Essence × 8 |
| T4 | Epic | Shadowstone × 8 + Void Essence × 15 + Blood Gem × 4 |
| T5 | Legendary | Shadowstone × 15 + Void Essence × 20 + Soul Crystal × 6 + Dark Shrine T2 |

---

##### ✝️ Cleric
*Power source: Active divine channel — faith expressed through deeds, not just belief.*
*Key town dependencies: Temple T2+, Holy Orders faction, healing deed count*

| Level | Unique Materials Required |
|---|---|
| 3 | Herbs × 8 + Temple donation (50 gold) + 5 healing deeds performed |
| 6 | Herbs × 20 + Cloth × 5 + 20 healing deeds + Holy Orders: Neutral |
| 10 | Crystal × 3 + Soul Mote × 8 + Temple T2 + Holy Orders: Friendly |
| 14 | Soul Crystal × 3 + Crystal × 8 + 100 healing deeds + Holy Orders: Friendly |
| 17 | Soul Crystal × 6 + Crystal × 15 + Resurrection performed × 2 + Holy Orders: Allied |
| 20 | Soul Crystal × 12 + Crystal × 25 + Cathedral T3 + Holy Orders: Revered |

*Cleric leveling is deed-gated — they must have actually healed allies in dungeon runs. This makes them uniquely behavior-driven; a Cleric that doesn't support their party doesn't level.*

**Gear Tiers** *(holy symbols, maces, shields, robes):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Cloth × 5 + Iron Ingot × 3 + Herbs × 5 |
| T2 | Uncommon | Fine Cloth × 4 + Iron Ingot × 8 + Soul Mote × 5 |
| T3 | Rare | Fine Cloth × 8 + Steel × 4 + Soul Crystal × 1 |
| T4 | Epic | Fine Cloth × 10 + Steel × 8 + Soul Crystal × 3 + Crystal × 5 |
| T5 | Legendary | Mithril × 3 + Soul Crystal × 8 + Crystal × 15 + Cathedral T3 |

---

##### 🌿 Druid
*Power source: Natural world connection, shapeshifting, moon-attuned magic.*
*Key town dependencies: Herb Garden T2+, Nature Shrine, Moon cycle awareness*

| Level | Unique Materials Required |
|---|---|
| 3 | Herbs × 10 + Beast Pelt × 2 + Nature Shrine visit |
| 6 | Herbs × 25 + Fae Crystal × 3 + Herb Garden T2 |
| 10 | Herbs × 40 + Moon Silver × 3 + Nature Shrine T2 |
| 14 | Moon Silver × 8 + Fae Crystal × 8 + Nature Shrine established (built) |
| 17 | Moon Silver × 15 + Elemental Core × 1 + Nature Shrine T3 |
| 20 | Moon Silver × 25 + Elemental Core × 3 + Fae Crystal × 15 + Nature Shrine T3 |

*Moon Silver is a Zone 5 drop (werewolves). Druids structurally require Zone 5 progress at Level 10+. Interestingly, Moon Silver drops more at full moon — the very conditions that make Zone 5 dangerous.*

**Gear Tiers** *(living wood, hide, nature-woven):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Leather × 5 + Wood × 8 + Herbs × 5 |
| T2 | Uncommon | Leather × 10 + Beast Pelt × 5 + Herbs × 15 |
| T3 | Rare | Leather × 15 + Fae Crystal × 4 + Moon Silver × 2 |
| T4 | Epic | Moon Silver × 6 + Fae Crystal × 8 + Elemental Core × 1 |
| T5 | Legendary | Moon Silver × 15 + Elemental Core × 3 + Fae Crystal × 15 |

---

##### 🎵 Bard
*Power source: Performance magic, social influence, jack of all trades.*
*Key town dependencies: Tavern T2+, multiple faction contacts, performance count*

| Level | Unique Materials Required |
|---|---|
| 3 | Fine Cloth × 2 + Tavern performance × 5 (booked at Rough Tavern) |
| 6 | Fine Cloth × 5 + Arcane Dust × 5 + Tavern T2 + 20 performances |
| 10 | Arcane Dust × 15 + Fae Crystal × 3 + Grand Tavern booking × 1 + Mages Circle: Neutral |
| 14 | Fae Crystal × 8 + Arcane Dust × 25 + 100 total performances + any 2 factions at Friendly |
| 17 | Fae Crystal × 15 + Soul Mote × 8 + Grand Tavern T3 present |
| 20 | Fae Crystal × 25 + Soul Crystal × 4 + all factions at Neutral or better |

*Bards are faction-gated in unique ways — they need broad social reach, not deep faction commitment. A town with no Mages Circle relationship blocks Bard Level 10. This makes Bards good diagnostics for a well-rounded town.*

**Gear Tiers** *(enchanted instruments, light weapons, performance wear):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Fine Cloth × 3 + Wood × 5 + Leather × 3 |
| T2 | Uncommon | Fine Cloth × 6 + Arcane Dust × 8 + Fae Crystal × 1 |
| T3 | Rare | Fine Cloth × 10 + Fae Crystal × 5 + Arcane Dust × 15 |
| T4 | Epic | Fine Cloth × 12 + Fae Crystal × 10 + Soul Mote × 10 + Arcane Dust × 20 |
| T5 | Legendary | Fae Crystal × 20 + Soul Crystal × 3 + Arcane Dust × 30 + Grand Tavern T3 |

---

##### 🥋 Monk
*Power source: Internal ki energy, physical and spiritual discipline combined.*
*Key town dependencies: Dojo T1+, Temple T1+, training session count*

| Level | Unique Materials Required |
|---|---|
| 3 | Herbs × 5 (meditation teas) + Dojo visit × 5 + Temple visit × 3 |
| 6 | Herbs × 12 + Crystal × 1 (meditation focus) + Dojo T1 + 50 sparring sessions |
| 10 | Crystal × 5 + Soul Mote × 5 + Dojo T2 + Temple T2 |
| 14 | Crystal × 12 + Soul Mote × 15 + 200 sparring sessions + Temple: Friendly |
| 17 | Soul Crystal × 2 + Crystal × 20 + Dojo T2 present + Dojo tournament win × 1 |
| 20 | Soul Crystal × 6 + Crystal × 30 + Void Essence × 3 (void ki mastery) + Temple T3 |

*Monks are time-gated more than resource-gated — sparring session counts mean they need consistent dungeon runs AND regular town activity. A monk that goes on long solo runs without returning to spar falls behind.*

**Gear Tiers** *(minimal armor, ki-focusing equipment):*
| Tier | Quality | Materials |
|---|---|---|
| T1 | Common | Cloth × 4 + Leather × 3 + Herbs × 5 |
| T2 | Uncommon | Fine Cloth × 4 + Crystal × 2 + Leather × 6 |
| T3 | Rare | Fine Cloth × 8 + Crystal × 6 + Soul Mote × 8 |
| T4 | Epic | Crystal × 15 + Soul Mote × 15 + Steel × 3 |
| T5 | Legendary | Crystal × 25 + Soul Crystal × 4 + Void Essence × 5 |

---

#### Cross-Class Material Demand Summary

This table shows which classes compete for the same rare materials — useful for balancing party compositions and understanding supply bottlenecks.

| Material | Primary Consumers | Zone Source |
|---|---|---|
| Iron Ingot | Fighter, Paladin, Cleric | Town production |
| Steel | Fighter, Paladin, Ranger, Monk, Barbarian | Town production (Smelter T2) |
| Leather / Beast Pelt | Barbarian, Ranger, Druid | Zone 1 drops, Tannery |
| Arcane Dust | Wizard, Sorcerer, Bard | Zone 2–3 drops, Arcane Farm |
| Crystal | Wizard, Monk, Paladin, Cleric, Sorcerer | Zone 3+ drops |
| Soul Mote / Soul Crystal | Wizard, Paladin, Cleric, Monk, Warlock | Zone 2 drops (Lich) |
| Fae Crystal | Rogue, Ranger, Druid, Bard, Sorcerer | Zone 5 drops (Dark Fae) |
| Shadow Essence | Rogue, Warlock | Zone 2 drops |
| Moon Silver | Barbarian, Ranger, Druid | Zone 5 drops (Werewolves) — more at full moon |
| Void Essence | Warlock, Barbarian (late), Monk (late) | Zone 4+ drops |
| Shadowstone | Rogue, Warlock | Zone 4+ drops, Dungeon floors 11+ |
| Elemental Core | Sorcerer, Druid | Zone 3 Boss drop (The Confluence) |
| Dragon Scale | Fighter, Paladin, Ranger | Zone 6 drops, Ignarax boss |
| Wyvern materials | Ranger exclusively | Zone 6 drops |

*Supply insight: Moon Silver is competed for by Barbarians, Rangers, and Druids — all three will push Zone 5 hard. Soul Crystal is competed for by almost every support and arcane class. Crystal shortages will bottleneck most of the roster past Level 10.*

---

### Adventurer Levels and Dungeon Floor Access

Adventurers have levels **1–100**. The level cap matches the dungeon depth — a Level 100 adventurer is the pinnacle of mortal achievement.

**Level Tiers:**

| Level Range | Tier Label | Guild Rank | Dungeon Floor Access | Arrival Trigger |
|---|---|---|---|---|
| 1–3 | Novice | F | Floors 1–2 | Any inn + Guild Post |
| 4–6 | Apprentice | E | Floors 3–5 | Inn T2 + Guild Hall T1 |
| 7–10 | Journeyman | D | Floors 6–10 | Inn T2 + Guild Hall T2 + Blacksmith T2 |
| 11–15 | Veteran | C | Floors 11–20 | Inn T3 + Guild Hall T2 + T2 gear shops |
| 16–20 | Expert | B | Floors 21–30 | Inn T3 + Grand Guild + T3 gear shops |
| 21–30 | Master | A | Floors 31–45 | Inn T4 + Grand Guild + T3/T4 gear shops |
| 31–45 | Heroic | S | Floors 46–60 | Inn T4 + Grand Guild + T4 gear shops + fame: Renowned |
| 46–60 | Champion | S | Floors 61–75 | Grand Guild + full T4 services + Waystone 75 discovered |
| 61–80 | Legendary | SS | Floors 76–90 | Grand Guild + Legendary Forge + fame: Legendary |
| 81–99 | Mythic | SS | Floors 91–98 | Grand Guild + all T4 services + 3 zone bosses defeated |
| 100 | Transcendent | SS | Floor 99–100 | Only adventurers who have reached Level 99 may attempt the final floor |

**Minimum floor access is enforced** — the Guild Hall will not authorize a party beyond their readiness level. Emergency override is possible but carries severe stat penalties and triple death risk.

---

### Adventurer XP and Leveling

**XP Sources:**
| Source | XP Reward |
|---|---|
| Kill common mob | 5-15 XP (scales with floor depth) |
| Kill elite mob | 30-80 XP |
| Kill champion mob | 100-250 XP |
| Kill floor boss | 500-2000 XP |
| Kill zone boss | 2000-10000 XP |
| Clear a room | 10 XP flat |
| Complete a guild quest | 100-500 XP |
| Discover a new dungeon floor | 50 XP |
| Discover a secret room | 25 XP |
| Survive a run (no deaths) | 20 XP |

**XP Curve:**

XP required scales in tiers. Lower levels climb fast; the Mythic and Transcendent tiers are multi-year in-game investments.

| Level Band | XP Per Level | Notes |
|---|---|---|
| 1–5 | 100–800 | Tutorial pace |
| 6–10 | 1,200–3,600 | Early dungeon progression |
| 11–20 | 5,000–15,000 | Mid-game; Zone 1–2 depth |
| 21–30 | 25,000–60,000 | Master tier; Zone 3–4 depth |
| 31–45 | 80,000–200,000 | Heroic tier; Zone 4–5 depth |
| 46–60 | 300,000–700,000 | Champion tier; Zone 5–6 depth |
| 61–80 | 1,000,000–3,000,000 | Legendary tier; Zone 7–8 depth |
| 81–99 | 5,000,000–15,000,000 | Mythic tier; Zone 9 depth |
| 99→100 | 50,000,000 | The Transcendent threshold — a town-wide event when any adventurer achieves it |

**XP Sources (extended):**
| Source | XP Reward |
|---|---|
| Kill common mob | 5–15 XP base × floor multiplier |
| Kill elite mob | 30–80 XP base × floor multiplier |
| Kill champion mob | 100–250 XP base × floor multiplier |
| Kill floor boss | 500–2,000 XP base |
| Kill zone boss | 2,000–10,000 XP base |
| Kill Zone 7–9 bosses | 25,000–100,000 XP |
| Clear a room | 10 XP flat |
| Complete a guild quest | 100–5,000 XP (scales with quest tier) |
| Discover a new floor | 50–500 XP (scales with zone depth) |
| Discover a secret room | 25–250 XP |
| Survive a run without death | 20–500 XP (scales with zone) |
| Activate a Waystone | 1,000 XP (one-time per waystone) |
| Defeat a Zone Boss | +10% bonus XP for the entire party |
| Party chemistry bonus (Veteran party+) | +5–20% XP multiplier |

*Floor multiplier: approximately `1 + (floor × 0.05)` — Floor 100 mobs yield ~6× base XP.*

**Level Up Bonuses (class-dependent):**
- HP increase (Fighters/Barbarians get more per level)
- Damage increase
- Class ability unlock (every 5 levels, unique to class/subclass)
- Gear quality requirement increases (higher-level adventurers demand and benefit from better gear)
- At Level 50: Subclass evolution (choose an advanced subclass variant)
- At Level 75: Prestige ability unlock (one unique signature ability)
- At Level 100 (Transcendent): Town-wide permanent passive bonus granted by the adventurer's presence

---

### Adventurer Characteristics

Every generated adventurer receives a randomized set of **Characteristics** — personality traits, habits, and traumas that define who they are beyond class and stats. Characteristics directly affect party chemistry, morale, and dungeon performance.

**Generation:** Each adventurer receives:
- 2–3 **Personality Traits** (mix of positive and negative)
- 1–2 **Habits** (behavioral patterns, mostly negative but some positive)
- 0–2 **Traumas/Fears** (rare; more likely in adventurers from deeper zones or with dark backstories)

Characteristics are visible to the player in the adventurer detail panel. They are surfaced progressively — traumas only reveal themselves when triggered in the dungeon (first encounter with the fear trigger).

---

#### Personality Traits

**Positive Traits:**

| Trait | Effect |
|---|---|
| Brave | +10% combat effectiveness vs feared/dark mobs; never flees voluntarily |
| Protective | Actively intercepts attacks targeting lower-HP party members; +aggro |
| Loyal | Bond scores grow 50% faster; won’t leave a party while any member lives |
| Inspiring | Passive morale aura: +5% stats to adjacent party members during combat |
| Perceptive | +25% secret room discovery chance; reveals 1 extra trap per floor |
| Resourceful | 15% chance to find bonus loot in any treasure room |
| Scholarly | +8% XP from all sources; reads dungeon lore for bonus floor info |
| Patient | No performance degradation on long dungeon runs; no fatigue debuff |
| Generous | Shares loot equitably; accelerates bond growth with all party members |
| Charismatic | 10% better prices at town shops; accelerates reputation growth |
| Lucky | 10% chance of a minor positive random event per dungeon run |
| Battle-Hardened | Reduced morale penalty from party member deaths |
| Mentor | Lower-level party members gain +15% XP; relationship builds fast |
| Night Owl | +8% stats during night dungeon runs; -5% during morning |
| Early Riser | +8% stats during morning dungeon runs; -5% at night |
| Team Player | +5% stats when actively using a support action on a party member |

**Negative Traits:**

| Trait | Effect |
|---|---|
| Arrogant | -8% party cohesion; conflicts with other dominant personalities; bond growth slower with most |
| Cowardly | 20% chance to flee from champion or boss encounters unless Brave ally is present |
| Reckless | 30% chance to trigger traps before Rogue can scout; rushes ahead in unknown rooms |
| Paranoid | -10% effectiveness in undiscovered dungeon rooms; takes extra time to enter new areas |
| Vengeful | Refuses to retreat even when party HP is critical; high wipe risk in bad situations |
| Loner | Bond scores grow 25% slower with everyone; -5% stats in parties of 4+ |
| Impulsive | Sometimes attacks before party is ready, triggering earlier combat at disadvantage |
| Distrustful | Refuses to bond quickly with new party members; -5% to party for first 10 runs |

---

#### Habits

Habits are behavioral patterns. Most are negative with situational relief; a few are positively toned.

| Habit | Effect | Relief Condition |
|---|---|---|
| **Lazy** | -10% action speed; occasionally skips optional rooms | None (permanent) |
| **Greedy** | Attempts to grab extra loot from chests before others; triggers traps 15% more | None; causes party conflict if Generous ally present |
| **Gambler** | Randomly takes high-risk actions for better loot; variance is wild | None; can pay off spectacularly or catastrophically |
| **Glutton** | Consumes 2× food and 1.5× potions per run; creates supply pressure | Tavern T3 can satisfy at higher cost |
| **Alcoholic** | Needs Ale daily or takes -15% morale and -10% stats; performs better drunk (+5%) | Tavern T2+ Ale supply; Teetotaler party members clash |
| **Gambler (Debt)** | Has existing debts; creditors occasionally appear, causing stress events | Bank T2 can manage debt; ignoring it causes morale crashes |
| **Talkative** | Occasionally reveals party position in dungeon (noise event, minor) | None; Rogues hate this |
| **Superstitious** | -10% stats at full moon (bad omen); +5% at new moon | None; interesting with lunar mob interactions |
| **Bookworm (Habit)** | Must visit Library before dungeon runs or -5% stats | Library T1+ required |
| **Meditative** | Must meditate at Temple/Shrine before runs or -5% focus; if meditated, +8% to focus-based actions | Temple T1+; Monks especially benefit |
| **Disciplined** | Executes run plans precisely; +5% to planned/prepared actions; no improvisation bonus | Positive habit |
| **Teetotaler** | Refuses Ale; full morale from other sources; conflicts with Alcoholic party members | Positive; mild conflict driver |
| **Risk-Averse** | +15% effectiveness in trap rooms; rarely takes gambles; misses some loot | Positive; useful for Rogue parties |

---

#### Traumas & Fears

Traumas are **hidden until triggered**. The first time a trigger condition occurs in the dungeon, the trauma reveals itself with a narrative event and then becomes a known characteristic.

| Trauma | Trigger | Effect | Treatment |
|---|---|---|---|
| **Arachnophobia** | Giant Spiders (Zone 1), Zone 5 Plague Rats (adjacent) | Freezes for 1 combat round; -25% effectiveness for rest of that room | Temple blessing (costs gold); Monk party member can talk them through it |
| **Kobold Trauma** | Any Kobold encounter | Freezes for 1 round; -15% effectiveness for the floor | Guild therapy quest (costs gold + time) |
| **Undead Revulsion** | Zone 2 entry | -20% effectiveness for entire Zone 2 runs | Temple T2 cleansing ritual; fades after 5 successful Zone 2 runs |
| **Darkness Terror** | Unlit dungeon rooms (no Light Installation) | -15% in dark rooms, -30% if all Lightstone supply is depleted | Lighting infrastructure; Wizard’s Light spell counters it |
| **Claustrophobia** | Tight corridor room types | -10% in corridor rooms; occasional panic (misses 1 action) | No cure; Bard’s song can suppress it per-run |
| **Survivor’s Guilt** | Party wipe (sole survivor) | -25% morale and stats for 7 in-game days | Temple T2 grief counseling; Grand Inn private suite rest |
| **Betrayal Scar** | Random backstory trigger (specific to adventurer lore) | Bond score cap of 40 with all new members for 14 days | Time + consistent party membership; or Bard social intervention |
| **Fire Trauma** | Fire Elementals, Fire Drake breath | -20% effectiveness vs all fire mobs | Alchemist’s fire-resistance elixir (temporary); repeated exposure slowly reduces effect |
| **Companion Loss** | Death of a specific bonded party member (Bond Score 80+) | -20% morale for 10 days; refuses to enter the floor where they died | Time; Cemetery memorial; new bonded ally |
| **Dungeon Dread** | After 3 consecutive failed runs | -15% effectiveness for next 5 runs | Mandatory rest (Inn T2+, 3 nights); Grand Tavern morale event |
| **Cursed** | Returned from Cursed Chamber un-cleansed | Random debuff activates each run until cleansed | Temple T2 curse removal (required; won’t resolve on its own) |
| **Height Fear** | Tall vertical dungeon chambers (Zone 3+) | -10% in large open cavern rooms | No cure; Monk’s mental focus training reduces it over time |

---

### Party Formation & Chemistry

**Parties are semi-persistent**, not fixed. The system balances emergent bonds against practical composition needs, modified by adventurer characteristics.

#### Core Party Rules

**1. Party size: 3–5 members**
The minimum of 3 ensures viable combat coverage. The maximum of 5 keeps parties tight and accountable. The old “6-man raid” format doesn’t fit the town-scale setting. Optimal floor composition is 4 (tank + healer + 2 DPS/utility) but 3- and 5-person parties are fully viable with smart composition.

**2. No duplicate classes**
The Guild Hall does not authorize parties with two members of the same class. Each class fills a distinct tactical role; duplication creates blind spots and redundancy. The Guild’s suggested party list enforces this. Exception: established parties (50+ runs) can petition for a class exception — a rare event with Guild rank requirements.

**3. Guild rank proximity: ±1 rank**
Parties form naturally among adventurers of similar experience. The Guild recommends groupings within one rank of each other (e.g., a D-rank can party with C-ranks or E-ranks, but not A-ranks). Mismatched parties can form but suffer a chemistry penalty.

| Rank Spread | Effect |
|---|---|
| Same rank | +5% chemistry bonus (natural peer dynamic) |
| ±1 rank | Standard; no modifier |
| ±2 ranks | -15% chemistry; allowed only if Mentor trait is present |
| ±3+ ranks | Guild won’t authorize; emergency override possible with -30% penalty |

*Mentor exception:* An adventurer with the **Mentor** trait can join a party up to 2 ranks below them. The lower-ranked members gain +15% XP; the Mentor gains reduced XP (-20%) but strong bond growth.

**4. Role balance weighting**
The Guild smart-suggests compositions weighted toward role coverage:

| Role | Classes that fill it |
|---|---|
| Tank / Frontline | Fighter, Paladin, Barbarian, Monk |
| Healer / Support | Cleric, Druid, Bard, Paladin |
| DPS / Ranged | Rogue, Ranger, Sorcerer, Wizard, Warlock |
| Utility / Control | Wizard, Bard, Druid, Ranger |

A party missing a healer is possible but risks higher casualty rates. A party missing a tank clears faster but dies faster. The Guild flags these gaps at formation.

**5. Formation algorithm (Guild Hall T1+)**

When a party slot opens or a new adventurer joins:
1. Filter all unpartyied adventurers within ±1 guild rank
2. Remove any class already in the party
3. Score candidates:
   - +30 pts: fills a missing role (tank/healer/DPS)
   - +20 pts: same guild rank as party average
   - +15 pts: positive trait compatibility with existing members
   - +10 pts: existing bond score ≥30 with any party member
   - −20 pts: personality clash with any existing member
   - −15 pts: known trauma that’s triggered by current floor range
4. Top candidates offered as suggestions; adventurers can accept or decline
5. **Loner** trait: 40% chance to decline any party invitation
6. **Distrustful** trait: Requires bond score ≥20 before accepting a new party member

**6. Party persistence and dissolution**
- Parties can merge (two 2-person groups become one 4-person party)
- Parties split on: severe personality conflict events, bond score collapse (<10 average), or member death that breaks core bond
- On dissolution, any established bonds are preserved — two adventurers who were Bonded (score 90+) will actively seek to re-party together

---

#### Party Chemistry System

Chemistry is a composite score calculated for every party on every run. It combines **experience tier**, **bond scores**, and **characteristic compatibility**.

**Chemistry = Experience Tier modifier + Bond Score modifier + Characteristic modifier**

---

**Experience Tier (runs together):**

| Runs Together | Tier Label | Modifier | Unlocks |
|---|---|---|---|
| 0–2 | Fresh | -8% all stats | None (coordination penalty) |
| 3–10 | Learning | ±0% | None |
| 11–25 | Familiar | +5% all stats | Nickname for the party |
| 26–50 | Bonded | +10% all stats | Party title + HUD icon |
| 51–100 | Veteran | +15% all stats | Signature move (class-combo ability) |
| 101–200 | Elite | +18% all stats | Second signature move |
| 200+ | Legendary | +20% all stats + fame boost per run | Legendary party monument in town |

---

**Bond Score modifier (per party):**
Average all pairwise bond scores in the party.

| Avg Bond Score | Modifier |
|---|---|
| 0–19 | -5% |
| 20–39 | ±0% |
| 40–59 | +3% |
| 60–79 | +5% |
| 80–94 | +8% |
| 95–100 | +10% + “Inseparable” title |

---

**Characteristic Compatibility:**

Each pair of adventurers in the party is checked for characteristic clashes and synergies. Modifiers are summed.

*Clashes (negative):*

| Trait A | Trait B | Effect |
|---|---|---|
| Greedy | Generous | -12% party cohesion; bond growth stops between this pair |
| Reckless | Paranoid | -10% coordination (one rushes, one hesitates) |
| Alcoholic | Teetotaler | -8% morale for both |
| Arrogant | Inspiring | -6% (competing leadership) |
| Cowardly | Vengeful | -8% (coward retreats when vengeful won’t; lethal in bad situations) |
| Loner | Team Player | -5% |
| Impulsive | Risk-Averse | -6% |
| Gambler | Disciplined | -5% |
| Distrustful | Generous | -4% (generous one can’t break through distrust) |

*Synergies (positive):*

| Trait A | Trait B | Effect |
|---|---|---|
| Protective | Cowardly | +8% (protector covers for them; unexpected synergy) |
| Mentor | Any lower-level adventurer | +10% XP for lower-level; +5% bond growth |
| Inspiring | Loyal | +10% bond growth rate for whole party |
| Brave | Brave | +5% combat bonus (fearless pair) |
| Scholarly | Bookworm (Habit) | +8% XP together |
| Patient | Risk-Averse | +5% trap survival |
| Lucky | Gambler | +10% loot variance (wild swings, usually good) |
| Loyal + Loyal | (pair) | +15% bond growth between them |
| Battle-Hardened | Survivor’s Guilt (trauma) | +6% (hardened one provides stability) |
| Charismatic | Loner | +4% (charismatic one draws them out slowly) |
| Night Owl | Night Owl | +5% on night runs |
| Early Riser | Early Riser | +5% on morning runs |

*Trauma interactions:*

| Trauma | Party Condition | Effect |
|---|---|---|
| Arachnophobia | Brave ally in party | -5% instead of -25% (ally keeps them steady) |
| Fire Trauma | Ranger with fire-resist arrows in party | -10% instead of -20% |
| Darkness Terror | Wizard/Sorcerer in party (Light spell) | Negated |
| Survivor’s Guilt | Battle-Hardened ally in party | Recovery time halved |
| Claustrophobia | Bard in party (song) | Suppressed for that run |

---

**Final Party Chemistry Score:**

Sum all modifiers. Apply as a flat percentage to all stats for the entire run.

| Chemistry Score | Result |
|---|---|
| Below -15% | **Dysfunctional** — party may dissolve mid-run |
| -15% to -5% | **Tense** — visible conflict indicators, reduced effectiveness |
| -5% to +5% | **Neutral** — standard performance |
| +5% to +15% | **Cohesive** — smooth coordination |
| +15% to +25% | **Tight-Knit** — performing well above individual capability |
| Above +25% | **Legendary Chemistry** — party is greater than the sum of its parts; earns bonus fame |

**Party composition bonuses (structural, apply on top of chemistry):**
- Full party of 4+: +10% dungeon XP
- Balanced composition (tank + healer + DPS): +5% survival chance
- All-same-class party: High damage, fragile — risky but potentially high-reward
- Mixed faction party: ± based on faction relations between members' guilds

---

### Solo Adventuring

Adventurers can take on dungeon runs and guild quests **alone**, without a party. Solo play is a distinct mode with its own risk/reward curve — higher XP per kill, but sharply limited enemy scope.

---

#### Solo XP Bonus

Going alone means no one to share experience with.

| Activity | Party XP | Solo XP | Notes |
|---|---|---|---|
| Kill common mob | Base | Base × 1.5 | +50% solo multiplier |
| Kill elite mob | Base | Base × 1.3 | Reduced bonus (riskier fight) |
| Clear a room | Base | Base × 1.4 | |
| Complete a solo quest | Base | Base × 1.6 | Solo quests give extra XP above party rate |
| Discover a new floor | Base | Same | Waystones require party witness (see below) |

Solo XP bonus is capped: an adventurer who consistently runs easy solo floors they’ve outgrown gets diminishing returns (same as party play).

---

#### Solo Combat Scope

The solo bonus comes with real limits. Going alone means going carefully.

| Enemy Tier | Solo Outcome |
|---|---|
| Common mob | Viable at appropriate level; standard combat |
| Elite mob | High risk; -30% effectiveness vs elites; survivable with good gear/high level |
| Champion mob | Very dangerous; typically requires 5+ level advantage to attempt safely |
| Floor Boss | Near-certain death at appropriate level; feasible only when 10+ levels over the floor |
| Zone Boss | Essentially suicidal; only Legendary+ adventurers can realistically attempt |

**The practical result:** A solo adventurer on Floor 5 is farming Goblin Warriors for XP. A party on Floor 5 is clearing the whole floor including the Goblin Champion and Floor Boss. The absolute XP output can be similar for well-planned solo runs; the difference is floor access depth and boss rewards.

---

#### Solo Quest Types

The Guild offers specific quests designed for solo adventurers. These account for single-person limitations.

| Quest Type | Description | Best Class |
|---|---|---|
| Scouting Run | Map a specific section of a floor without triggering combat | Rogue, Ranger |
| Stealth Retrieval | Recover an item from a specific room, avoiding all combat | Rogue |
| Reconnaissance | Count enemy patrol patterns on a floor (unlocks floor map detail for parties) | Ranger, Rogue |
| Courier | Deliver a message to an NPC deeper in the dungeon | Any |
| Solo Bounty | Kill one specific named Common or Elite mob | Any (with level advantage) |
| Dungeon Survey | Map unexplored sections of a zone (no combat requirement) | Any |
| Herbalist Dive | Collect rare herbs from specific dungeon rooms (no combat required, only environmental hazards) | Druid, Ranger |

**Solo quests reward:** Higher XP than equivalent party quests, plus a **Solo Commendation** item (tracked in the Chronicle, earns respect at the Guild — each contributes toward Solo Veteran trait, see below).

---

#### Traits and Solo Predisposition

Personality traits and habits push adventurers toward or away from solo activity.

**Solo-inclined (prefer or perform better alone):**

| Trait / Habit | Solo Tendency | Solo Effect |
|---|---|---|
| **Loner** | Strongly prefers solo; 40% chance to decline party invites | +10% bonus XP stacked on top of standard solo bonus |
| **Arrogant** | Frequently splits from party; prone to unplanned solo moments | No bonus; increases party accident risk |
| **Distrustful** | Refuses new parties until trust is built; goes solo in the meantime | Standard solo XP |
| **Reckless** | Charges ahead of party; effectively solo in opening rooms | No bonus; increases trap/ambush risk |
| **Vengeful** | May go on solo revenge run after a party member dies | Standard solo XP; ignores mob-tier limits when enraged (death risk) |
| **Risk-Averse** | Prefers scouting solo before committing the party | Better performance on scouting-type solo quests (+15%) |
| **Night Owl / Early Riser** | May prefer solo runs during their optimal time window | Solo bonus applies during preferred time |

**Party-inclined (perform worse alone):**

| Trait / Habit | Solo Tendency | Solo Effect |
|---|---|---|
| **Loyal** | Strongly prefers party; uncomfortable alone | -10% solo XP bonus (they’re distracted thinking about their allies) |
| **Inspiring** | Loses primary ability solo (no one to inspire) | -15% effectiveness; main buff is wasted |
| **Protective** | No one to protect; anxious | -8% effectiveness solo |
| **Team Player** | Explicitly worse alone | -15% solo XP; performance noticeably drops |
| **Generous** | Misses the social aspect of sharing loot | -5% morale on solo runs |
| **Glutton** | Eats all supplies faster when unsupervised | 2.5× consumable consumption solo (vs 2× in party) |

**Class natural solo viability:**

| Class | Solo Rating | Reason |
|---|---|---|
| Rogue | ⭐⭐⭐⭐⭐ | Stealth avoids most encounters; specialized solo quests |
| Ranger | ⭐⭐⭐⭐⭐ | Self-sufficient; wilderness survival; avoidance skills |
| Wizard | ⭐⭐⭐⭐ | AoE handles groups; fragile but can disengage |
| Druid | ⭐⭐⭐⭐ | Wild Shape provides flexibility; self-sufficient |
| Monk | ⭐⭐⭐⭐ | Self-healing ki; mobile; can evade |
| Barbarian | ⭐⭐⭐ | Tough but no self-healing; attrition wins eventually |
| Fighter | ⭐⭐⭐ | Durable but needs healing over long runs |
| Cleric | ⭐⭐⭐ | Infinite self-sustain; very slow kill speed |
| Sorcerer | ⭐⭐⭐ | High burst damage; mana-limited solo |
| Warlock | ⭐⭐⭐ | Eldritch Blast is reliable; limited versatility |
| Paladin | ⭐⭐ | Aura abilities wasted solo; decent but inefficient |
| Bard | ⭐⭐ | Most abilities are party-focused; weakest solo class |

---

#### Solo Veteran Trait

An adventurer who completes **25+ solo quests** unlocks the **Solo Veteran** trait (added to their Characteristics, logged in Chronicle).

*Effect:* +10% effectiveness on all solo runs permanently; elite mobs no longer impose the -30% penalty. Solo Veteran adventurers are the only ones the Guild trusts to go genuinely deep alone.

*Waystone restriction lifted for Solo Veterans:* They can activate Waystones alone — their Chronicle is the witness.

---

#### Solo / Party XP Balance Summary

The system is designed so neither is strictly superior — they fill different roles:

| Scenario | XP Rate | Access |
|---|---|---|
| Solo, easy floor | High per-kill XP, limited mobs per floor | Low floors only |
| Party, easy floor | Lower per-kill XP, many mobs per floor | Low floors; faster clear |
| Party, hard floor | Lower per-kill XP, high mob count, boss rewards | Mid/deep floors |
| Solo, hard floor | Very high per-kill XP on commons | Dangerous; elite/boss fights likely fatal |

A Rogue with Loner trait solo-farming Floor 8 Goblin Warriors earns excellent XP efficiently. The same Rogue in a party pushing Floor 15 earns more total XP per session, faster advancement, and boss drops the solo run can’t touch.

---

### Dungeon Teleportation (Waystone System)

Adventurers can fast-travel within the dungeon via **Waystones**.

**Waystone Locations (11 total across 100 floors):**

Waystones become increasingly scarce as the dungeon deepens. Activating each one is a milestone event.

| Floor | Phase | Notes |
|---|---|---|
| 5 | Early game | First waystone, teaches the system |
| 10 | Early game | Zone 1 Boss floor |
| 15 | Early game | Mid-Zone 2 |
| 20 | Early game | Zone 2 Boss floor |
| 30 | Mid game | Zone 3 Boss floor |
| 40 | Mid game | Zone 4 Boss floor |
| 50 | Mid game | Zone 5 Boss floor |
| 60 | Mid game | Zone 6 Boss floor |
| 75 | Late game | Zone 7 Boss floor - long gap before this |
| 90 | Late game | Zone 8 Boss floor |
| 98 | Endgame | Zone 9 Boss floor - final waystone before The Eternal Depth |

The widening gaps (every 5 → every 10 → irregular) create escalating commitment. A party heading for Floor 75 without the waystone faces a very long return trip.

**Discovery:**
- A Waystone Shrine is located on each floor listed above
- First party to reach a Waystone activates it - triggers a town-wide notification and fame bonus
- Activated Waystones persist permanently (dungeon does not reset them)

**Usage:**
- From the Dungeon Entrance, adventurers can choose to teleport to any discovered Waystone
- Travel time is reduced to near-instant (a few in-game minutes vs hours of dungeon traversal)
- Reduces wear/consumable cost for parties targeting deep floors
- Does NOT bypass dungeon threat - floors between the entrance and the Waystone still have active mobs

**Teleport Items:**
| Item | Effect | Source |
|---|---|---|
| Scroll of Recall | One-use: instantly return to town surface | Alchemist, dungeon loot |
| Waystone Token | One-use: teleport to any discovered Waystone | Rare dungeon loot |
| Ring of Waystones | Unlimited Waystone teleport (equipped) | Legendary dungeon loot, Auction House |
| Arcane Gate Scroll | One-use: open portal between two points (advanced) | Arcane Shop T3, rare loot |

**Class-based teleport abilities:**
- Wizard (Level 15+): Innate Teleport ability, once per dungeon run
- Sorcerer (Level 17+): Wild Surge Teleport (random floor - risk/reward)
- Warlock (Level 14+): Eldritch Gate (teleport + short AoE on arrival)

---

### Guild Membership and Quests

**The Guild Hall is the social and economic hub for adventurers.**

**Guild Ranks (F through SS):**

The guild uses a prestige ladder familiar to anyone from a fighting tradition. Newly registered adventurers start at F. SS is reserved for those who have conquered the deepest floors.

| Rank | Level Req | Quests | Boss Kills | Additional Requirements | Benefits |
|---|---|---|---|---|---|
| **F** | 1+ | 0 (registered) | — | — | Quest board access, basic insurance |
| **E** | 3+ | 5 | — | — | Better quest selection, 3% gear discount |
| **D** | 6+ | 15 | 1 floor boss | — | Training room access, +5% XP |
| **C** | 10+ | 35 | 3 floor bosses | Zone 1 cleared | Priority lodging, +8% XP, rare quest access |
| **B** | 20+ | 75 | 1 zone boss | Zone 2 cleared | Named room at Grand Inn, +12% XP, epic quest access |
| **A** | 35+ | 150 | 3 zone bosses | Zone 4 cleared | Legendary item commissions, +15% XP, reduced tax on Materials Exchange |
| **S** | 55+ | 300 | 5 zone bosses | Zone 6 cleared | Town monument (named), +18% XP, tribute from F–D rank arrivals |
| **SS** | 80+ | 500 | All 9 zone bosses | Floor 98 reached | Eternal monument, +20% XP, 2% passive income to town coffers daily, legendary party formation only |

*SS rank is a town-defining event. The day an adventurer reaches SS, the town gets a week-long festival, a large fame bonus, and the adventurer's name is permanently inscribed in the Mayor's Hall.*

**Quest Types:**

*In-Dungeon Quests:*
- Exterminate: Kill X of mob type on floor Y
- Recovery: Retrieve item from specific room
- Escort: Bring NPC safely from floor X to surface
- Scouting: Map a specific section of a floor
- Boss Hunt: Defeat specific floor or zone boss

*In-Town Quests:*
- Procurement: Bring X resource to the Guild
- Training: Complete sparring with another adventurer
- Mentorship: Help a Novice adventurer complete their first run

*Out-of-Town Expeditions (unlocked at Guild T3):*
- These are multi-day absences - adventurers leave the dungeon region entirely
- Rewards: rare resources, new adventurer recruits, faction reputation
- Risk: adventurers may not return (higher risk than dungeon runs)

---

### Magic Classes: Spell System

#### Magic Tier Classification

| Tier | Classes | Spell Slots | Multi-cast Potential | Primary Role |
|---|---|---|---|---|
| **Full Caster** | Wizard, Sorcerer, Warlock, Cleric, Druid | High (10–20+ spells known) | High | Magic is primary tool |
| **Half-Caster** | Paladin, Ranger, Bard | Medium (4–10 spells known) | Moderate | Magic augments martial |
| **Non-Caster** | Fighter, Barbarian, Rogue, Monk | None (scroll use only) | None | Physical; scroll use with Library access |

---

#### Spell Registry

Every magic-capable adventurer has a **Spell Registry** — the list of spells they know, each with its own mastery level. This is visible on the adventurer’s profile under a **Spells** tab.

**Spell acquisition:**
- Starting spells: 2–3 at class creation (class-appropriate)
- New spells learned via: Library visits, Arcane Shop spell tomes, Mages Circle / Holy Orders / Nature Shrine quests, Guild quests (spell exchange), leveling milestones (one new spell every 5 levels)
- Some spells are class-restricted; others are cross-class (utility spells like Light, Identify)
- Rare spells (Epic/Legendary quality) require Arcane Shop T3, Grand Arcanum, or specific dungeon loot

**Spell categories:**

| Category | Examples | Who Uses It |
|---|---|---|
| Attack (Single) | Firebolt, Frost Lance, Divine Smite, Eldritch Blast | All full/half casters |
| Attack (AoE) | Fireball, Blizzard, Chain Lightning, Moonbeam | Wizard, Sorcerer, Druid |
| Healing (Single) | Cure Wounds, Lay on Hands, Healing Word | Cleric, Paladin, Druid, Bard |
| Healing (AoE) | Mass Cure Wounds, Prayer of Healing | Cleric, Druid |
| Buff (Single target) | Bless, Haste, Stoneskin, Shield of Faith | Cleric, Paladin, Bard, Druid |
| Buff (Aura / party) | Aura of Protection, Inspire Courage, Bardic Inspiration | Paladin, Bard, Cleric |
| Debuff | Slow, Blind, Weaken, Bestow Curse, Hex | Warlock, Wizard, Bard |
| Utility | Light, Detect Traps, Identify, Mage Hand | Wizard, Bard, Ranger |
| Summon | Familiar, Elemental, Spirit Wolf, Shadow Servant | Wizard, Druid, Warlock |
| Control | Web, Entangle, Hold Person, Forcecage | Wizard, Druid, Sorcerer |
| Teleport | Misty Step, Dimension Door, Greater Teleport | Wizard, Sorcerer, Warlock |
| Shapeshifting | Wild Shape, Polymorph | Druid only |

---

#### Spell Mastery System

Each spell has an independent mastery level that grows with use. Mastery is tracked as a **usage count** that thresholds into 5 tiers. Higher mastery improves **accuracy**, **power**, **mana efficiency**, and **cast speed**.

**Mastery Tiers:**

| Tier | Label | Usage Count | Improvements |
|---|---|---|---|
| T1 | Initiate | 1–15 uses | Base stats; occasional misfire chance |
| T2 | Practiced | 16–50 uses | -10% mana cost; +5% power/accuracy; misfire eliminated |
| T3 | Adept | 51–150 uses | -20% mana; +10% power; +10% accuracy; cast time reduced 15% |
| T4 | Master | 151–400 uses | -30% mana; +20% power; +15% accuracy; AoE radius expanded 20%; secondary effect unlocked |
| T5 | Legendary | 401+ uses | -40% mana; +30% power; +25% accuracy; instant cast for cantrips; **Legendary variant unlocked** |

**Secondary effects at T4 (examples):**
- *Fireball T4:* Leaves burning terrain for 2 rounds (DoT)
- *Cure Wounds T4:* Removes one status condition in addition to healing
- *Bless T4:* Stacks with other buff spells instead of replacing them
- *Eldritch Blast T4:* Applies patron debuff on hit (class-specific)

**Legendary variants at T5 (examples):**
- *Fireball T5 “Inferno”:* Double radius, ignites the room, persists 3 rounds
- *Cure Wounds T5 “Miracle Touch”:* Full HP restore + resurrection chance on the recently-dead
- *Bardic Inspiration T5 “Anthemic Surge”:* Party-wide Haste for 2 rounds
- *Eldritch Blast T5 “Void Rend”:* Tears a rift, exposing enemy to void damage

**Mastery and the Chronicle:** When a spell reaches T3, T4, or T5, it’s logged as a Chronicle entry: *“[Day X, Year Y] Mastered Fireball (Adept).”*

---

#### Multi-Cast System

Multi-casting is the ability to sustain or fire more than one spell simultaneously. It is **rare**, **class-gated**, and **requires spell mastery prerequisites** — not just adventurer level.

**Multi-cast types:**

| Type | Description | Primary Classes |
|---|---|---|
| **Sustained Multi-cast** | Maintain multiple active buffs/auras simultaneously | Bard, Cleric, Paladin |
| **Rapid Multi-cast** | Fire multiple instances of the same attack spell in a single action | Sorcerer (specialty) |
| **Split Cast** | Fire the same spell at multiple targets simultaneously | Wizard, Druid |
| **Composite Cast** | Combine two different spells into a unique hybrid effect | Wizard (specialty, rare) |
| **Eldritch Split** | Divide Eldritch Blast into multiple targeting beams | Warlock (innate at higher levels) |

**Multi-cast unlock tiers:**

| Tier | Slots | Unlock Condition | Notes |
|---|---|---|---|
| **Single cast** | 1 | Default | All magic classes |
| **Dual cast** | 2 | 3 spells at T3 mastery + class level 20+ | Rare in early game; common late |
| **Triple cast** | 3 | 5 spells at T4 mastery + Level 50+ + Grand Arcanum or equivalent | Very rare; major power milestone |
| **Quad cast** | 4 | 3 spells at T5 mastery + Level 75+ + faction: Revered | Legendary; < 1% of adventurers reach this |

**Important:** Multi-cast slots do NOT all have to be the same spell or even the same category. A Bard at dual cast might sustain *Bardic Inspiration* while simultaneously casting *Healing Word*. A Wizard at triple cast might fire *Fireball* + *Hold Person* + maintain *Mage Armor*.

---

#### Buff/Debuff Multi-casting vs. Healer Power Scaling

Giddy’s design intent: **multi-buff casters are rarer and more powerful than wide-AoE healers**. This is intentional and has significant party balance implications.

**Two paths for support magic:**

**Path A — Power Healer** (more accessible)
- Healer focuses on mastery of fewer spells
- T4 Cure Wounds heals more HP per cast
- T5 Cure Wounds becomes Miracle Touch (full restore)
- AoE heal (Mass Cure Wounds) covers the whole party
- Does NOT require multi-cast
- Unlocks through: spell mastery alone + Temple/Holy Orders progression
- *Example:* A Cleric with T5 Mass Cure Wounds doesn’t need multi-cast — one spell handles the party

**Path B — Multi-Buff Support** (rare, more complex)
- Caster learns multiple buff spells and can sustain them simultaneously
- Dual cast: maintain *Haste* on the Fighter while casting *Bless* on the Paladin
- Triple cast: *Haste* + *Bless* + *Bardic Inspiration* active simultaneously
- Each additional sustained spell costs ongoing mana (drains faster)
- Requires: multi-cast unlocks + deep spell mastery across multiple buff spells
- *Example:* A Bard who can triple-cast is extraordinary — they’re buffing three party members simultaneously with different effects, all maintained through a fight
- Multi-buff characters are disproportionately effective in high-floor parties and attract specific party compositions

**Design implication:** Players running deep floors will eventually *want* a multi-cast buff support more than a healer, because at high adventurer levels the damage mitigation from pre-combat buffs outweighs reactive healing. This creates a natural late-game party meta shift.

---

#### Per-Class Multi-cast Profile

| Class | Multi-cast Type | Max Slots (achievable) | Specialty |
|---|---|---|---|
| Wizard | Split Cast + Composite | Quad (very rare) | Composite spells; unmatched spell library depth |
| Sorcerer | Rapid Multi-cast | Triple | Same spell × 3 on different targets; wild magic surge can unlock temporary Quad |
| Warlock | Eldritch Split + Sustained | Dual (most); Triple (rare) | Eldritch Blast splits naturally at high levels without multi-cast slots |
| Cleric | Sustained Multi-cast | Triple | Best buff/heal simultaneous sustain; Path A and B both viable |
| Druid | Split Cast + Sustained | Dual (most); Triple (rare) | Nature buffs and Wild Shape can overlap; unique |
| Paladin | Sustained Multi-cast | Dual | Aura stacking (Aura of Protection + Aura of Courage) is core feature |
| Ranger | Split Cast (arrows) | Dual | Can imbue multiple arrows with different elements simultaneously |
| Bard | Sustained Multi-cast | Triple (achievable); Quad (legendary) | **Most natural multi-buff class**; their magic is designed to be simultaneous |

**The Bard exception:** Bards are the most naturally inclined multi-buff casters. Their magic is performative and ambient — they’re already projecting multiple effects (inspiration, music, enchantment) at once. A legendary Bard with Quad cast and T5 mastery across their buff repertoire is arguably the most party-transformative adventurer in the game.

---

### Weapon Proficiency System

For non-magic and partial-magic classes, **weapon proficiency** is the primary combat progression axis — the direct parallel to spell mastery for casters. Two independent proficiency values stack on every combat roll: **weapon type proficiency** and **specific weapon proficiency**.

---

#### Weapon Type Proficiency

Each weapon type (e.g., Battleaxes, Longswords, Longbows) has a mastery level that builds through combat use. Type proficiency is earned across all weapons of that type — it does not reset when a weapon breaks or is replaced.

**Proficiency Tiers (6 tiers):**

| Tier | Label | Combat Uses | Modifiers |
|---|---|---|---|
| T0 | **Unfamiliar** | Not class-proficient | -15% accuracy, -10% damage, -5% defense — visible debuff indicator |
| T1 | **Initiate** | 1–25 uses | Base stats |
| T2 | **Practiced** | 26–75 uses | +8% accuracy, +5% damage |
| T3 | **Adept** | 76–200 uses | +15% accuracy, +10% damage, +5% crit chance |
| T4 | **Expert** | 201–500 uses | +22% accuracy, +16% damage, +8% crit, combat style passive unlocked |
| T5 | **Master** | 501–1000 uses | +28% accuracy, +22% damage, +10% crit, signature technique unlocked |
| T6 | **Legendary** | 1001+ uses | +35% accuracy, +30% damage, +12% crit, unique class-specific weapon ability |

**T0 (Unfamiliar) triggers when:**
- Adventurer equips a weapon type outside their class’s D&D proficiency list
- Can be cleared with 25 combat uses (transitions to T1), but the adventurer performs poorly until then
- Some weapon types are completely locked (see Class Weapon Access table)

**Combat style passives at T4 (examples):**
- Battleaxe T4: *Cleave* — hits can splash to adjacent enemies
- Longsword T4: *Riposte* — parry counter on block
- Longbow T4: *Eagle Eye* — ignores cover/distance penalty
- Quarterstaff T4: *Trip* — chance to knock enemy prone on hit
- Dagger T4: *Exploit Opening* — bonus damage when target is flanked or debuffed

**Signature techniques at T5 (examples):**
- Battleaxe T5: *Executioner* — 25% bonus damage to targets below 25% HP
- Longsword T5: *Bladestorm* — once per run, hit all enemies in melee range
- Longbow T5: *Rain of Arrows* — once per dungeon, AoE arrow volley hitting entire room
- Dagger T5: *Coup de Grace* — chance to instantly kill stunned targets

---

#### Specific Weapon Proficiency

Each individual weapon item — *“Grimsever the Battleaxe”* or *“Old Reliable Shortbow”* — has its own familiarity score that builds separately from type proficiency. This represents the adventurer learning the weight, balance, and feel of that specific piece of equipment.

**Specific weapon familiarity tiers:**

| Uses With This Weapon | Bonus | Notes |
|---|---|---|
| 0 (new) | ±0% | No bonus, no penalty |
| 1–10 | +1% accuracy | Still feeling it out |
| 11–30 | +3% accuracy, +2% damage | Getting comfortable |
| 31–75 | +5% accuracy, +4% damage | Natural handling |
| 76–150 | +7% accuracy, +6% damage | Second nature |
| 151+ | **Bonded** — +10% accuracy, +8% damage | The weapon feels like an extension of their body |

**Bonded status:**
- A Bonded weapon is displayed with a ❤️ icon in the equipment panel
- Chronicle entry logged: *“[Day X] Bonded with [Weapon Name] after [N] battles together.”*
- If a Bonded weapon is broken or lost, it’s a Chronicle event: *“[Day X] LOSS — [Weapon Name] destroyed. [N] battles together. Bond severed.”*

---

#### Proficiency Stacking

Both proficiency values apply simultaneously to every combat action.

**Example — Giddy’s battleaxe scenario:**

> *Aldus is a Fighter with Battleaxe Type Proficiency: T4 Expert.
> His weapon — Grimsever (Battleaxe, Rare) — has 170 uses. Bonded status.
> In a Cursed Chamber, Grimsever is destroyed.*

| Situation | Type Proficiency | Specific Weapon | Total Modifier |
|---|---|---|---|
| With Grimsever (Bonded) | +22% accuracy, +16% dmg | +10% accuracy, +8% dmg | **+32% accuracy, +24% dmg** |
| New battleaxe (0 uses) | +22% accuracy, +16% dmg | +0% | **+22% accuracy, +16% dmg** |
| Unfamiliar weapon type (e.g., longsword, T0) | -15% accuracy, -10% dmg | +0% | **-15% accuracy, -10% dmg** |

The player can immediately see why the Fighter is less effective. They know what the problem is. And they know the fix is either: get Grimsever repaired, or keep using the new battleaxe until its specific proficiency builds back up.

---

#### Weapon Durability

Weapons degrade with use. Durability is tracked per weapon item.

| Durability State | Range | Visual | Effect |
|---|---|---|---|
| Perfect | 90–100% | No indicator | Full stats |
| Good | 65–89% | No indicator | Full stats |
| Worn | 40–64% | Minor chip icon | -3% damage |
| Damaged | 20–39% | Crack icon | -8% damage, -5% accuracy |
| Critical | 5–19% | Red crack icon | -15% damage, -10% accuracy; break risk |
| Broken | 0% | Broken icon | Unusable until repaired |

**Durability loss per run** scales with floor depth and mob encounters.

**Repair options:**
- Blacksmith repairs any weapon (restores durability to 100%; specific weapon proficiency fully preserved)
- Repair cost = base weapon value × (1 − durability%) × quality multiplier
- Emergency field repair (Rope + Leather from inventory): restores to 40% max, only once per run

**Destruction vs repair:**
- Some events can destroy weapons beyond repair: boss special attacks, certain dungeon events, critical failure in cursed rooms
- Destroyed weapons are gone permanently— specific weapon proficiency is lost
- Chronicle records the loss
- If the weapon was Bonded, the adventurer suffers a temporary morale debuff (-10% for 5 days, “Mourning a companion”)

---

#### Class Weapon Access (D&D 5e rules)

**Weapon type categories:**

*Simple Melee:* Club, Dagger, Handaxe, Javelin, Mace, Quarterstaff, Sickle, Spear
*Simple Ranged:* Dart, Light Crossbow, Shortbow, Sling
*Martial Melee:* Battleaxe, Flail, Glaive, Greataxe, Greatsword, Halberd, Longsword, Maul, Morningstar, Pike, Rapier, Scimitar, Shortsword, Trident, Warhammer, War Pick, Whip
*Martial Ranged:* Hand Crossbow, Heavy Crossbow, Longbow
*Monk Special:* Unarmed (Fists) — unique weapon type, see note below
*Arcane Focus:* Staff, Wand, Orb, Rod — used by full casters (separate system)

**Class access table:**

| Class | Simple Melee | Simple Ranged | Martial Melee | Martial Ranged | Notes |
|---|---|---|---|---|---|
| **Fighter** | ✅ All | ✅ All | ✅ All | ✅ All | Broadest weapon access in the game |
| **Paladin** | ✅ All | ✅ All | ✅ All | ✅ All | Same as Fighter; divine weapons |
| **Barbarian** | ✅ All | ✅ All | ✅ All | ✅ All | Rage bonus applies to melee only |
| **Ranger** | ✅ All | ✅ All | ✅ All | ✅ All | Specialist in bows/crossbows; dual-wield |
| **Rogue** | ✅ All | ✅ All | Longsword, Rapier, Shortsword, Hand Crossbow only | Hand Crossbow only | Finesse weapons preferred |
| **Bard** | ✅ All | ✅ All | Longsword, Rapier, Shortsword, Hand Crossbow only | Hand Crossbow only | Social/performance role |
| **Monk** | ✅ All | ✅ All | Shortsword only | ❌ | Fists count as T-class weapon |
| **Cleric** | ✅ All | ✅ All | War Cleric subclass only | War Cleric only | Mace/staff preferred |
| **Druid** | Clubs, Daggers, Javelins, Maces, Quarterstaffs, Scimitars, Sickles, Slings, Spears only | Darts, Slings only | ❌ (no metal) | ❌ | Nature-weapon flavor; avoids metal |
| **Wizard** | Dagger, Quarterstaff only | Darts, Light Crossbow, Sling only | ❌ | ❌ | Rarely uses weapons; arcane focus preferred |
| **Sorcerer** | Dagger, Quarterstaff only | Darts, Light Crossbow, Sling only | ❌ | ❌ | Same as Wizard |
| **Warlock** | ✅ All Simple Melee | ✅ All Simple Ranged | ❌ | ❌ | Eldritch Blast preferred; weapons are backup |

---

#### Monk Fist Proficiency

Monk’s unarmed strikes (Fists) have their own proficiency track, independent of all weapon types. Fist mastery follows the same 6-tier system. At T4+, monks unlock increasingly powerful ki abilities:
- T4 *Stunning Strike:* Chance to stun on hit
- T5 *Flurry of Blows:* Extra attack per action in melee
- T6 *Empty Body:* Brief ethereal state (dodge all attacks for 1 round, once per run)

Monk’s fist damage also scales with mastery tier, making a Legendary-tier Monk’s unarmed strikes comparable to T3 martial weapons.

---

#### Proficiency and the Chronicle

Weapon type milestones are logged automatically:
```
[Day 31, Year 1]  Achieved Practiced proficiency with Battleaxes (26 uses).
[Day 88, Year 1]  Achieved Adept proficiency with Battleaxes (76 uses).
                  Passive: Cleave unlocked.
[Day 122, Year 1] Bonded with Grimsever (Battleaxe, Rare) — 150 uses.
[Day 203, Year 1] LOSS — Grimsever (Battleaxe, Rare) destroyed by Ignarax's
                  breath (Floor 57). 231 uses. Bond severed.
                  Debuff: Mourning (5 days).
[Day 204, Year 1] Equipped Ashen Edge (Battleaxe, Epic). Specific proficiency: 0.
                  Type proficiency retained: Adept.
```

---

#### Partial Casters: Dual Proficiency

Paladin, Ranger, and Bard have **both** weapon proficiency AND spell mastery. The two systems operate independently and stack:
- A Paladin with Expert Longsword proficiency + T4 Divine Smite is a formidable dual-system fighter
- A Ranger with Legendary Longbow proficiency + T4 Hunter’s Mark delivers exceptional sustained ranged damage
- A Bard with Adept Rapier proficiency + T5 Bardic Inspiration is simultaneously a capable fighter and party-transforming supporter

This dual-progression makes partial casters the most versatile adventurers in the game — but also the hardest to level fully, since they have twice the progression axes to advance.

---

### Adventurer Residency - Incentives to Live in Town

By default adventurers are **visitors** - they come, run the dungeon, and potentially leave. Residency converts them to **permanent town members**, dramatically increasing their contribution and commitment.

**Residency requires:**
- Permanent lodging (private suite at Inn T3+ or housing unit)
- Bank account opened
- Guild rank Bronze or higher
- Town reputation: Known or better

**Residency benefits for the adventurer:**
| Benefit | Effect |
|---|---|
| Home Base bonus | +10% XP, +5% all stats while town is their registered home |
| Gear familiarity | Discount at shops they've used 20+ times (relationship bonus) |
| Priority quests | First access to newly posted quests |
| Insurance | Bank covers gear replacement cost if they die |
| Town bonds | Relationships with NPCs (innkeeper, smith, etc.) provide passive buffs |
| Inheritance | If they die, their gold and gear stays in town (not lost) |
| Retirement option | End-game: legendary adventurers can "retire" - become NPC fixtures with permanent bonuses |

**Residency benefits for the player:**
- Resident adventurers count toward population for building upgrades
- Residents spend more per visit than visitors (higher loyalty = higher spending)
- Residents spread town reputation to incoming adventurers (+5% new arrival rate)
- Resident deaths trigger town-wide morale events (stronger narrative)
- Legendary resident retirements unlock unique buildings (e.g., "The Dragonslayer's Forge" - named after a specific retired adventurer)

---

### Adventurer Chronicle System

Every adventurer has a **Chronicle** — an automatically generated history log that builds over their lifetime in Dungeon Town. The chronicle is read-only. The player cannot edit or delete entries. It is the dungeon’s memory of who this person was.

The Chronicle is the primary content of the **Adventurer’s Tale** panel, accessible by clicking any adventurer in the world.

---

#### Chronicle Entry Types

Events are automatically logged with:
- **In-game date** (Day X, Year Y)
- **Event type** (color-coded by category)
- **Participants** (who was present, linked to their own chronicles)
- **Location** (floor, room type, or town building)
- **Outcome** (if applicable)

| Category | Color | Examples |
|---|---|---|
| Arrival & Origin | Warm gold | Arrived in town, joined the guild |
| Milestones | Bright blue | Level-up, guild rank promotion, waystone activation |
| Combat | Red | First elite kill, champion kill, boss kill, zone boss kill |
| Injury | Dark orange | Critical injury, near-death event |
| Trauma | Purple | First trauma trigger, mental break in combat |
| Bonds & Relationships | Green | Party formed, bond milestone, Inseparable title |
| Loss | Dark grey | Party member death (with name), party dissolution |
| Town | Teal | Residency, room rented, house purchased, faction joined |
| Title | Bright gold | Nickname or title conferred by Mayor |
| Quest | Silver | Quest accepted, completed, or failed |
| Retirement / Death | Black | Retired to town, killed in dungeon |

---

#### Example Chronicle (Aldus Griffon, Fighter, Level 23)

```
────────────────────────────────────────────────
 The Chronicle of Aldus "The Bear" Griffon
 Fighter • Level 23 • Guild Rank C
────────────────────────────────────────────────
[Day 4, Year 1]    Arrived at Dungeon Town. Checked in to Tent Camp.
[Day 5, Year 1]    Registered at the Adventurers' Guild. Rank F.
[Day 6, Year 1]    Formed a party with Mira Coldwater (Cleric) and
                   Finch (Rogue). Named: "The Scratch Three".
[Day 7, Year 1]    First dungeon run. Reached Floor 3. Cleared 9 rooms.
[Day 9, Year 1]    Killed first Elite: Goblin Elite, Floor 2.
                   Party: Mira, Finch.
[Day 14, Year 1]   Reached Level 4. Promoted to Apprentice.
[Day 21, Year 1]   CRITICAL INJURY — Mauled by Goblin Champion,
                   Floor 4. HP reduced to 0; stabilized by Mira.
                   Spent 5 days recovering at the Temple.
[Day 31, Year 1]   Cleared Floor 5. Grix the Warchief defeated.
                   Party: Mira, Finch, Orin Blackwood.
                   Guild Rank promoted to D.
[Day 44, Year 1]   LOSS — Orin Blackwood (Fighter) killed by Floor 7
                   Boss. Aldus was present. Bond score was 72.
[Day 47, Year 1]   Moved into private suite at Wayfarers Inn.
                   Officially registered as a town resident.
[Day 61, Year 1]   Bond with Mira Coldwater reached 90. "Inseparable."
[Day 78, Year 1]   Trauma revealed: UNDEAD REVULSION — froze for
                   1 round on entering Zone 2. First time encountering
                   Skeletons on Floor 11. Party present: Mira, Finch.
[Day 90, Year 1]   🏅 TITLE CONFERRED: "The Bear" — bestowed by the
                   Mayor after clearing 50 combat rooms and reaching
                   Level 15. Grants: +15% HP, +10% melee damage.
[Day 103, Year 1]  Completed guild quest: "Clear the Crypt Entrance"
                   (Floor 12). Reward: 800 gold, 350 XP.
[Day 115, Year 1]  Reached Level 20. Promoted to Expert.
                   Guild Rank promoted to B.
────────────────────────────────────────────────
```

---

#### Adventurer Profile Panel Layout

Clicking any adventurer opens their full profile. All fields are read-only (except mayor-conferred title, which uses a UI control).

```
┌────────────────────────────────────────────────────────────────────┐
│  [PORTRAIT]  Aldus "The Bear" Griffon                           │
│             Fighter (Champion Subclass) • Level 23             │
│             Guild Rank C • Resident • Status: Healthy          │
├──────────────┤  TABS  ├─────────────────────────────────────────┤
│  Overview | Equipment | Relationships | Chronicle              │
├────────────────────────────────────────────────────────────────────┤
│  OVERVIEW TAB:                                                  │
│  Stats: HP 340/340 | DMG 88 | DEF 52 | SPD 72 | LCK 41        │
│  XP: 145,200 / 200,000 (Level 24)                             │
│  Gold: 1,240 gp                                                │
│                                                                │
│  Traits: Brave, Battle-Hardened, Loyal                        │
│  Habits: Alcoholic (Ale supply met ✓)                         │
│  Traumas: Undead Revulsion (revealed)                         │
│                                                                │
│  Titles: "The Bear" (+15% HP, +10% melee dmg)                 │
│  [Mayor: Confer Title ▼]   [Current: "The Bear"]              │
│                                                                │
│  Factions: Guild Rank C | Holy Orders: Neutral                 │
│  Party: The Scratch Three (Familiar • 31 runs)                 │
│  Bonds: Mira Coldwater 94 ★ | Finch 71                        │
│  Town: Resident | Private Suite, Wayfarers Inn                 │
├────────────────────────────────────────────────────────────────────┤
│  EQUIPMENT TAB:                                                │
│  Weapon:  Steel Longsword (Rare) +12 dmg                      │
│  Shield:  Iron Buckler (Uncommon) +8 def                      │
│  Armor:   Town Smithy Chainmail (Rare) +18 def                │
│  Helm:    Iron Greathelm (Uncommon) +6 def                    │
│  Ring:    Ring of Endurance (Uncommon) +20 HP                 │
│  Amulet:  — (empty)                                            │
│  Boots:   Leather Boots (Common) +5 spd                       │
│  Pouch:   Health Potion ×2 | Standard Potion ×1              │
└────────────────────────────────────────────────────────────────────┘
```

---

### Mayor-Conferred Titles & Nicknames

The Mayor can bestow a **title or nickname** on any eligible adventurer. This is the player’s one direct act of personalization for adventurers. Once conferred, the title appears in the adventurer’s name, their Chronicle, and any town records.

**Name format:**
- Nickname style: `Aldus "The Bear" Griffon`
- Honorific suffix: `Lucille Poppyseed, Magus`
- Both styles: `Theron "The Undying" Blackmoor, Paragon`

**Title Categories:**

#### 1. Free Nicknames (cosmetic, any text)
Unlocked when adventurer reaches **Level 10**. The mayor types any nickname they like. No buff. Pure flavor. The name persists on all records forever.

*Examples:* "The Bear", "Moonwalker", "Silverhand", "Poppyseed", "Old Bones"

#### 2. Achievement Titles (earned by feat, grant permanent buffs)
These unlock specific achievement titles. When the unlock condition is met, the Mayor receives a notification and can choose to confer the title. **The buff only activates once the Mayor officially confers it** — it’s a deliberate mayoral act, not automatic.

| Title | Unlock Condition | Permanent Buff |
|---|---|---|
| **"The Bear"** | Level 15 + Fighter/Barbarian + 50 combat rooms cleared | +15% max HP, +10% melee damage |
| **"The Swift"** | Level 15 + Rogue/Ranger + 30 secret rooms discovered | +15% movement speed, +10% dodge |
| **"The Iron"** | Level 15 + Fighter/Paladin + 0 retreats in 20 consecutive runs | +10% damage reduction, immune to Knockback |
| **"The Magus"** | Level 20 + Wizard/Sorcerer + Mages Circle: Friendly | +15% spell damage, +10% Arcane Dust efficiency |
| **"The Faithful"** | Level 20 + Cleric/Paladin + Holy Orders: Allied | +15% healing power, +10% divine damage |
| **"Shadowstep"** | Level 20 + Rogue + 50 traps disarmed | +20% stealth effectiveness, traps never trigger in scouted rooms |
| **"The Whisperer"** | Level 20 + Bard + 200 performances | +20% morale aura radius, +10% faction reputation gain |
| **"The Undying"** | Survived 5 critical injury events (any class) | +20% max HP, revive once per dungeon run at 1 HP |
| **"Town Champion"** | Participated in 3 town defense events (raids/overflow) | +15% damage during town defense; enemies target them last |
| **"Warchief’s Bane"** | Killed Grix (Zone 1 Boss) | +20% damage vs Goblin-type mobs |
| **"The Undead’s End"** | Killed Malachar (Zone 2 Boss) | +20% damage vs Undead-type mobs; immune to Undead Revulsion trauma |
| **"Confluence’s Master"** | Killed The Confluence (Zone 3 Boss) | +15% elemental damage resistance |
| **"Hellbreaker"** | Killed Vorzathax (Zone 4 Boss) | +20% damage vs Demon-type mobs; immune to Fear effects |
| **"Moonwalker"** | Level 30 + Druid/Ranger + 5 full-moon dungeon runs completed | Full moon gives +20% stats instead of using lunar debuffs |
| **"Dragonslayer"** | Killed Ignarax (Zone 6 Boss) | +20% damage vs Dragon-type mobs; Fire Trauma immunity |
| **"Paragon"** | Level 50 + Guild Rank S | +10% all stats, +10% XP gain permanently |
| **"The Eternal"** | Guild Rank SS | +15% all stats; passive 50 fame/day while in town |
| **"The Transcendent"** | Level 100 | +10% all stats; town gains +5% income while they are alive and resident |

#### 3. Honorific Suffixes (class mastery, unlocked per class)

Honorifics reflect class mastery and are appended after the full name.

| Honorific | Class | Unlock |
|---|---|---|
| Magus | Wizard | Level 20 + Arcane Shop T2 |
| Arcanist | Sorcerer | Level 20 |
| Warlock of the Pact | Warlock | Level 20 + Dark Shrine T2 |
| Paladin-Commander | Paladin | Level 25 + Holy Orders: Allied |
| Grand Rogue | Rogue | Level 25 + Thieves Guild: Allied |
| Warden | Ranger | Level 25 + Stables T2 |
| Fist of [Deity] | Monk | Level 25 + Temple T2 + Dojo T2 |
| Bladestorm | Fighter | Level 30 + Legendary Forge access |
| High Druid | Druid | Level 30 + Nature Shrine T3 |
| Champion of [Town Name] | Any | Level 30 + SS rank in town |

#### 4. Mayor’s Own Titles (unique, player-invented)
At Mayor’s Hall T3+, the mayor can create **one custom title** per adventurer that doesn’t appear in any list. This title is logged in the Chronicle as *“Conferred by the Mayor”* with the date. No mechanical buff — purely narrative. This is the rarest form of recognition.

---

#### Title Stacking Rules
- Each adventurer may hold **one Free Nickname** + **one Achievement Title** + **one Honorific Suffix** simultaneously
- Switching a title is allowed, but the old title is logged in the Chronicle (including the date it was removed)
- If a conferred title is removed and re-conferred, the buff resets (no exploit)
- **The buff of a removed title is lost** — choose carefully
- Town records (Mayor’s Hall) display all adventurers who have ever held a title, even deceased ones

---

## 8. Dungeon Layer

### Visual Style
- Cross-section / vertical slice view (Fallout Shelter layout)
- Clean, stylized 3D (not pixel art, not low-poly)
- Camera zooms into the dungeon cross-section when player enters dungeon view
- Each dungeon level is a floor in the cross-section
- Rooms are visible, populated, animated

### Dungeon Zone Structure

The dungeon spans **100 floors** divided into **9 Zones** plus an endgame finale. Zones grow longer as you descend - early zones are 10 floors, late zones stretch to 15. The dungeon is fully explorable but demands increasingly elite adventurers and town infrastructure.

```
Surface: Dungeon Entrance
│
├── Zone 1: Goblin Warrens         (Floors  1-10)   Zone Boss: Floor 10
├── Zone 2: Undead Crypts          (Floors 11-20)   Zone Boss: Floor 20
├── Zone 3: Elemental Rifts        (Floors 21-30)   Zone Boss: Floor 30
├── Zone 4: Demon Warrens          (Floors 31-40)   Zone Boss: Floor 40
├── Zone 5: The Cursed Kingdom     (Floors 41-50)   Zone Boss: Floor 50
├── Zone 6: The Dragon's Domain    (Floors 51-60)   Zone Boss: Floor 60
├── Zone 7: The Void Wastes        (Floors 61-75)   Zone Boss: Floor 75
├── Zone 8: The Primordial Chaos   (Floors 76-90)   Zone Boss: Floor 90
├── Zone 9: The Eternal Dark       (Floors 91-98)   Zone Boss: Floor 98
└── Endgame: The Eternal Depth     (Floors 99-100)  Final Boss: Floor 100
```

Each zone has:
- A distinct visual theme (biome-specific aesthetic)
- A mob roster (3-4 common mob types + elite + champion variants)
- Unique room types
- A Zone Boss (unique, named, multi-phase)
- A Mini-Boss appearing every 2-3 floors within the zone
- Moon Cycle interactions (see §10)

### Floor Bosses vs Zone Bosses

**Floor Bosses (every floor):**
- A powerful champion-tier version of the floor's dominant mob type
- NOT unique - they're strong mobs, not narrative characters
- Drops: Enhanced loot (2x standard), small fame bonus
- HP: ~5x the standard champion mob for that zone

**Mini-Bosses (every 2-3 floors within a zone):**
- Named, semi-unique mobs (e.g., "Grak the Vicious" - an orc warlord)
- Have 1-2 special abilities (charge attack, summon minions, rage at 30% HP)
- NOT the same encounter twice - names and abilities are procedurally varied
- Drops: Rare loot, special materials
- HP: ~10x standard champion

**Zone Bosses (every 5th floor - Floor 5, 10, 15, 20):**
- Fully unique, named characters with persistent lore
- Multiple phases (HP thresholds trigger behavior changes)
- Special mechanics requiring specific class abilities or party compositions
- Drops: Legendary loot, unique crafting materials, zone-specific title for killing party
- Town impact: Zone Boss kill = major fame event, town celebration, morale boost
- HP: See Mob Reference

### Room Types

| Type | Contents | Adventurer Behavior | Special |
|---|---|---|---|
| Entry Chamber | Staircase, sparse weak mobs | Cautious approach | Always first room of a floor |
| Combat Room | Standard mob encounter | Fight | Most common room |
| Elite Room | Elite mob(s) | Harder fight, better loot | ~20% of rooms per floor |
| Trap Room | Environmental hazards (spikes, gas, pressure plates) | Rogue scouts ahead | Rangers also reduce trap triggers |
| Puzzle Room | Lock/key, mechanism, riddle | Wizard/Bard solve | Failure = trap activation |
| Treasure Room | Locked chests, gold piles | Loot collection | Rogue can pick locks; failure triggers trap |
| Rest Alcove | Safe zone, bonfire | Party takes short rest | No monsters; HP partial recovery |
| Boss Chamber | Floor/Mini/Zone boss | Full party engagement | Large room, special terrain |
| Secret Room | Hidden entrance (Rogue/Ranger discover) | Explore | Rare loot, lore fragments, occasionally a shortcut |
| Shrine Room | Dungeon waystone or blessing altar | Activate / pray | Waystones on every 5th floor |
| Merchant Outpost | Player-funded shop in dungeon (mid/late game) | Restock mid-run | Player builds this via Dungeon Control |
| Cursed Chamber | Powerful curse aura, twisted mobs | High risk, high reward | Temple T3 needed to safely cleanse aftermath |

---

## 9. Mob Reference

### HP Philosophy

HP values scale significantly per zone. Values below are **base HP** for unprepared, unlucky encounters. Well-equipped parties will find these manageable; under-leveled parties will find them lethal.

Combat is resolved via stat comparison:
`party_attack × class_bonus vs mob_defense → damage → mob_HP`

---

### Zone 1: Goblin Warrens (Floors 1-5)

| Mob | Type | Base HP | Abilities | Drops |
|---|---|---|---|---|
| Goblin Scout | Common | 25 | None | Minor gold, junk |
| Goblin Warrior | Common | 45 | Block (reduces damage 20%) | Small gold, Common weapon |
| Goblin Shaman | Common | 35 | Poison bolt | Herbs, Minor Potion |
| Cave Rat (Swarm) | Common | 15 each (swarm of 8) | Swarm (ignores armor) | Nothing |
| Giant Spider | Common | 60 | Web (immobilize 1 adventurer for 1 round) | Silk (crafting), Minor Potion |
| Goblin Elite | Elite | 150 | Enrage at 50% HP (+30% damage), Shield Bash | Gold, Uncommon item |
| Kobold Trapper | Elite | 120 | Trap placement (doubles trap room danger) | Trap components |
| Goblin Champion | Champion | 400 | Summon 4 Warriors, Rage (+50% dmg), Heavy Armor | Rare item, Gemstone |
| **Floor Boss** | Floor Boss | 800 | Shield Wall + Goblin Horde (summon 6 Warriors at 50% HP) | 2x Rare items, zone loot |
| **Grix, Warchief of the Warren** | Zone Boss (Floor 5) | 5,000 | Phase 1: Cleave + War Drums (buffs all goblins); Phase 2 (50% HP): Berserker Fury + poison fog; Phase 3 (20% HP): Last Stand (summons champion guards, AoE war cry) | Legendary item, Warchief's Helm (equippable), large gold hoard, +500 fame |

---

### Zone 2: Undead Crypts (Floors 6-10)

| Mob | Type | Base HP | Abilities | Drops |
|---|---|---|---|---|
| Skeleton | Common | 80 | Resistant to slashing (50% reduction) | Bone dust, small gold |
| Zombie | Common | 120 | Slow, high HP, infect on hit (disease) | Rotten gear (salvage) |
| Ghost | Common | 70 | Ethereal (immune to physical; magic required) | Soul mote (Arcane Dust) |
| Shadow | Common | 90 | Darkness aura (reduces adventurer accuracy) | Shadow essence |
| Armored Skeleton | Elite | 350 | High physical defense, Counter Strike | Iron scraps, Uncommon armor |
| Revenant | Elite | 400 | Self-revive once at 1 HP | Soul Crystal (rare), Rare item |
| Lich Apprentice | Champion | 1,200 | Spellcasting (AoE frost, drain), Undead summon × 4 | Arcane Dust, Crystal, Rare+ item |
| **Floor Boss** | Floor Boss | 2,500 | Undead Horde (summons 6 mixed undead), Life Drain (heals self) | Rare+ item, Soul Crystal |
| **Malachar the Undying** | Zone Boss (Floor 10) | 20,000 | Phase 1: Summon undead wave, necromantic bolts; Phase 2 (60% HP): Phylactery Shield (immune until phylactery destroyed in separate room); Phase 3 (30% HP): Death Nova (massive AoE), animated party member (controlled by Malachar) | Legendary+ item, Soul Crystal × 5, Lich's Staff, +1500 fame |

---

### Zone 3: Elemental Rifts (Floors 11-15)

| Mob | Type | Base HP | Abilities | Drops |
|---|---|---|---|---|
| Fire Elemental | Common | 200 | Burn (DoT), immunity to fire | Arcane Dust, Ember Crystal |
| Ice Wraith | Common | 180 | Freeze (stun 1 round), cold aura | Crystal, Frost Essence |
| Stone Golem | Common | 350 | High physical defense, slow, Seismic Stomp | Stone, Golem Core |
| Wind Sprite | Common | 150 | Fly (avoids ground traps), Gust (knockback) | Arcane Dust |
| Magma Titan | Elite | 900 | Lava Pool (DoT terrain), Resistance to all except water/ice | Shadowstone, Fire Crystal |
| Frost Lich | Elite | 800 | Blizzard (AoE), Ice Tomb (single-target freeze for 3 rounds) | Crystal × 3, Rare+ item |
| Elemental Lord | Champion | 4,000 | Elemental Shift (changes damage type each phase), Elemental Rift (summons 4 elementals) | Crystal × 8, Arcane Dust × 10, Epic item |
| **Floor Boss** | Floor Boss | 8,000 | Elemental Fusion (all four element damage types), Rift Tear (teleports adventurers to random room) | Epic item, Crystal × 5 |
| **The Confluence** | Zone Boss (Floor 15) | 80,000 | Phase 1: 4 elemental forms in sequence, each with unique mechanics and elemental immunity; Phase 2 (50% HP): All 4 elements active simultaneously; Phase 3 (20% HP): Planar Collapse (shrinks arena, all DoT active, massive AoE) | Legendary item × 2, Void Essence × 5, Elemental Core (unique building material), +5000 fame |

---

### Zone 4: Demon Warrens (Floors 16-20)

| Mob | Type | Base HP | Abilities | Drops |
|---|---|---|---|---|
| Imp | Common | 300 | Firebolt, teleport (dodges melee) | Void Essence |
| Hellhound | Common | 450 | Charge, Burning Bite (bleed + burn) | Void Essence, Leather |
| Demon Soldier | Common | 600 | Heavy armor, Demonic Strength (+50% physical) | Shadowstone, Rare item |
| Succubus/Incubus | Common | 400 | Charm (converts 1 adventurer for 2 rounds), AoE fear | Void Essence, Arcane Dust |
| Pit Fiend | Elite | 2,500 | Summon Imps × 4, Hellfire Column (AoE), Regeneration | Shadowstone × 3, Epic item |
| Balor Spawn | Elite | 3,000 | Flaming whip (chain pull), Death Throes (AoE explosion on death) | Void Essence × 4, Epic item |
| Archdemon Lieutenant | Champion | 12,000 | Phase abilities, summon Demon Soldiers × 6, Demonic Pact (buff all demons), Reality Warp (random debuffs) | Legendary item, Void Essence × 10 |
| **Floor Boss** | Floor Boss | 25,000 | Demonic Surge (double action speed), Corruption Aura (DoT to all) | Legendary item, Shadowstone × 5 |
| **Vorzathax, Prince of the Abyss** | Zone Boss (Floor 20) | 300,000 | Phase 1: Demonic Court (8 Archdemon Lieutenants fight alongside); Phase 2 (60% HP): True Form (size doubles, all resistances, Hellfire Storm AoE); Phase 3 (30% HP): Dimensional Rift (opens portal, waves of Imps infinite until portal closed, requires Wizard/Warlock to seal) | Legendary item × 3, Dragon Scale × 10, Void Essence × 20, Vorzathax's Sigil (unique building material), +25000 fame |

---

### Zone 5: The Cursed Kingdom (Floors 41-50)

*Visual theme: Ruined medieval kingdom, moonlit halls, cursed stone, rotting banners.*

> **Moon Cycle interaction:** Werewolves and Vampire Lords are dramatically affected. See §10.

| Mob | Type | Base HP | Abilities | Drops |
|---|---|---|---|---|
| Cursed Knight | Common | 500 | Heavy armor, Curse Strike (reduces max HP 10%) | Shadowstone, Rare armor |
| Werewolf | Common | 600 | Feral Charge, Pack Howl (buffs allies), Lunar Rage (full moon: +50% HP, +30% dmg) | Moon Silver (rare crafting), Leather |
| Dark Fae | Common | 350 | Illusion (misdirects 1 adventurer), Glamour Aura | Arcane Dust, Fae Crystal |
| Plague Rat (Swarm) | Common | 80 each (swarm of 12) | Disease (infects adventurer, spreads to town on return) | Nothing |
| Vampire Thrall | Elite | 900 | Drain (heals self from damage), Hypnosis (stuns 1 for 2 rounds) | Blood Gem, Arcane Dust |
| Banshee | Elite | 700 | Wail (AoE fear), Possession (temporarily controls 1 adventurer) | Soul Crystal |
| Alpha Werewolf | Champion | 5,000 | Full moon: regenerates 500 HP/round; Pack Summon × 6; Savage Frenzy | Moon Silver × 3, Epic item |
| **Floor Boss** | Floor Boss | 12,000 | Cursed Knight Commander: Rally (buffs all knights), Curse Aura (zone DoT) | Epic item, Shadowstone × 3 |
| **Lady Seraphine, the Eternally Cursed** | Zone Boss (Floor 50) | 350,000 | Phase 1: Vampire Queen - charm, drain, summon thralls; Phase 2 (60% HP): True Form - bat swarm transformation, AoE drain, summon Banshees; Phase 3 (25% HP): Moonblood Rage - if full moon, +100% all stats; if new moon, weakened (25% debuff) - strategic moon timing matters | Legendary item × 2, Blood Gem × 10, Seraphine's Fang (unique weapon), Moon Silver × 8, +10,000 fame |

---

### Zone 6: The Dragon's Domain (Floors 51-60)

*Visual theme: Vast volcanic caverns, ancient dragon lairs, treasure hoards, scorched stone.*

| Mob | Type | Base HP | Abilities | Drops |
|---|---|---|---|---|
| Kobold Cultist | Common | 400 | Dragon worship buff (buffs dragon mobs nearby), Firebolt | Gold, Arcane Dust |
| Drake (Fire) | Common | 800 | Firebreath (AoE cone), Wing Buffet | Dragon Scale (small), Fire Crystal |
| Drake (Frost) | Common | 800 | Frost Cone (AoE slow), Ice Armor | Dragon Scale (small), Crystal |
| Wyvern | Elite | 2,500 | Flyby Strike (unblockable), Venom Stinger (DoT) | Dragon Scale, Wyvern Venom (rare crafting) |
| Elder Drake | Elite | 3,500 | Twin Breath (fire + frost), Tail Sweep (knockback all) | Dragon Scale × 3, Epic item |
| Ancient Wyvern | Champion | 14,000 | Air Superiority (ranged attacks only viable), Venom Cloud (AoE), Dive Bomb | Dragon Scale × 8, Legendary item |
| **Floor Boss** | Floor Boss | 30,000 | Drake Patriarch: Elemental Infusion (switches breath type each turn), Spawn Drakes × 4 | Legendary item, Dragon Scale × 5 |
| **Ignarax the World-Scorcher** | Zone Boss (Floor 60) | 500,000 | Phase 1: Lair Defense - treasure horde terrain (difficult movement), tail/claw/bite; Phase 2 (65% HP): Full Flight - becomes aerial, only archers/mages effective; Phase 3 (35% HP): Scorched Earth - destroys room terrain, constant burn DoT, final breath weapon charge; Phase 4 (10% HP): Ancient Fury - all abilities simultaneously | Legendary item × 3, Dragon Scale × 20, Ignarax's Heart (unique crafting material: enables Dragon Forge), +20,000 fame |

---

### Zones 7-9: Placeholder (Designed in Later Milestones)

**Zone 7: The Void Wastes (Floors 61-75)**
*Theme: Cosmic horror, shattered reality, mind flayers, void-touched creatures.*
Zone Boss (Floor 75): TBD - cosmic entity, multi-dimensional mechanics
Moon interaction: Full moon tears reality further - void creatures gain phase-shifting ability

**Zone 8: The Primordial Chaos (Floors 76-90)**
*Theme: Ancient pre-world creatures, titanic monstrosities, primordial elements.*
Zone Boss (Floor 90): TBD - primordial titan, environmental-scale encounter
Moon interaction: Primordial cycles override moon - moon phases shift faster in this zone

**Zone 9: The Eternal Dark (Floors 91-98)**
*Theme: Pure darkness, reality breaking down, fragments of all previous zones.*
Zone Boss (Floor 98): TBD - the dungeon's own consciousness made manifest
Moon interaction: Eternal eclipse - permanent full moon effects for all lunar-affected mobs

---

### Endgame: The Eternal Depth (Floors 99-100)

Fully hand-crafted endgame sequence. Two floors; no procedural generation.

**The Eternal Depth - Final Boss (Floor 100):**
- HP: ~5,000,000 (tunable in production)
- Mechanics: Draws from all 9 zone boss ability sets, adapts to party composition, has "memory" of failed attempts within the same session (adjusts resistances to frequently used damage types)
- Moon Cycle: Eternal eclipse - all lunar buffs permanently active during this fight
- Defeating it triggers the game's ending sequence

---

## 10. Moon Cycle System

### Overview

The world of Dungeon Town orbits under a 28-day moon cycle. As the moon waxes toward full, specific mob types become more dangerous. Players can observe the moon phase on the HUD and plan dungeon runs accordingly - or race to push deeper before a full moon makes it significantly harder.

### Moon Phases

| Phase | Day | Lunar Illumination | Effect |
|---|---|---|---|
| New Moon | Day 1 | 0% | Lunar mobs weakened (-15% HP, -10% dmg) |
| Waxing Crescent | Days 2-6 | 1-49% | No effect |
| First Quarter | Day 7 | 50% | Mild warning - lunar mobs gain +5% HP |
| Waxing Gibbous | Days 8-13 | 51-99% | Lunar mobs gain +15% HP, +10% dmg |
| Full Moon | Day 14 | 100% | Lunar mobs: +30% HP, +20% dmg, +15% loot quality |
| Waning Gibbous | Days 15-20 | 99-51% | Lunar mobs gain +10% HP, +5% dmg |
| Last Quarter | Day 21 | 50% | Mild - lunar mobs gain +5% HP |
| Waning Crescent | Days 22-27 | 49-1% | No effect |
| New Moon (repeat) | Day 28/1 | 0% | Weakened again |

### Lunar-Affected Mob Types

Only specific mob types respond to the moon cycle. Others are unaffected.

| Mob Type | Zone | Full Moon Effect | New Moon Effect | Notes |
|---|---|---|---|---|
| Werewolf | Zone 5 | +50% HP, +30% dmg, regeneration | -30% HP, -20% dmg, slowed | Most dramatic swing of any mob type |
| Alpha Werewolf | Zone 5 | Regenerates 500 HP/round, Pack Summon doubled | Cannot use Pack Summon | Strategic moon timing makes this fight entirely different |
| Lady Seraphine (Zone Boss) | Zone 5 | Phase 3 becomes +100% all stats | Phase 3: -25% all stats | Players should attempt this fight at new moon |
| All Undead (Skeleton, Zombie, Revenant, etc.) | Zone 2 | +25% HP, +15% dmg | -10% HP | Undead draw strength from moonlight |
| Ghost / Shadow / Banshee | Zones 2, 5 | Ethereal duration doubled, AoE doubled | Barely manifest - -25% HP | |
| Malachar the Undying (Zone Boss) | Zone 2 | Phylactery regenerates (must be destroyed twice) | Phylactery appears immediately (no search) | Full moon significantly extends this fight |
| Vampire Thrall | Zone 5 | +20% HP, Drain heals 2x | No change | Vampires prefer moonlight but aren't as dramatic as werewolves |
| Dark Fae | Zone 5 | Illusions double (2 misdirections), AoE glamour | -10% dmg | |
| Zone 7 Void Creatures (future) | Zone 7 | Reality tears more frequently, phase-shift ability unlocked | Weakened manifest form | |

### Player-Facing Moon Information

- **Moon phase HUD indicator:** Small moon icon in the top HUD, always visible, shows current phase and days until next full/new moon
- **Full moon warning event:** 3 in-game days before full moon, the Guild Hall posts a warning on the notice board
- **Dungeon status overlay:** When in dungeon view, a moon phase indicator shows which rooms currently have lunar-enhanced mobs
- **Strategizing:** Players may want to push undead/werewolf floors at new moon, or hold off on Zone 5 runs when the full moon is close
- **The risk-reward angle:** Full moon mobs have +15% loot quality. Some players will deliberately run hard floors at full moon for better drops.

### Moon Cycle and Town Effects

- **Full moon events:** Some negative events have higher trigger probability at full moon (Dungeon Overflow, Curse Outbreak, Monster Raid)
- **Town morale:** Workers and adventurers have slight morale changes near full moon (superstition, restlessness)
- **Temple bonus:** Temple T2+ provides a "Lunar Warding" buff during full moon: reduces mob difficulty for parties that pray before entering dungeon (-10% lunar mob buff, stackable with gear)
- **Shrine of the Moon:** A special shrine variant (unlocked at Zone 5 discovery) that, when built, converts full moon from a pure threat into a double-edged buff - lunar mobs are still harder, but player's adventurers also gain +10% damage during full moon

---

## 11. Events System

Events fire based on game time, dungeon depth reached, and random triggers. Events are weighted - beneficial and neutral events occur more often than catastrophic ones, but difficulty rises with dungeon depth.

### Event Categories

**Negative Events (challenge the player):**

| Event | Trigger | Effect | Response |
|---|---|---|---|
| Dungeon Overflow | Dungeon floor 3+ reached, probability increases each floor | Mobs pour from dungeon entrance into town - wave-based town defense event | Guard Posts defend automatically; player can fund emergency adventurer patrols |
| Monster Raid | Random (forest/wilderness threat, increases after floor 6) | Organized monster warband attacks town from outside | Guard Post T2+ required; adventurers in town join defense |
| Goblin Stampede | Zone 1 cleared, goblin population spikes | Wave of goblins from dungeon, targeting Lumber Camp and Quarry | Fast event, low damage; Guard Post T1 sufficient |
| Undead Plague | Zone 2 reached | Disease spreads through workers, reduces efficiency 30% for 5 days | Temple T2 required to cure; Bathhouse T2 prevents spread |
| Curse Outbreak | Cursed Chamber visited, probability-based | Several adventurers return cursed, infect inn and tavern (spread mechanic) | Temple T2+ needed; uncleansed curse spreads to citizens |
| Dragon Sighting | Random (floor 8+, or triggered by Legendary Spawn event) | Dragon threatens region - trade routes cut, worker fear (-20% morale) for 10 days unless defeated | Requires Veteran+ party to hunt dragon; Zone Boss-level encounter |
| Dungeon Collapse | Random (floor 5+) | A floor section collapses - party trapped inside | Rescue mission generated, time-limited; Miners (Production T2) can assist |
| Bandit Attack | Town gold > 5000, reputation: Known+ | Organized bandits target Market/Bank | Guard Post T2+; can bribe (gold loss) or fight |
| Guild Feud | Two high-bond adventurer parties have conflict | One party leaves town (reputation loss) or fight breaks out (morale damage) | Mayor can intervene (policy decision) |
| Resource Shortage | Supply chain broken (building destroyed or worker shortage) | Production halted, shops run dry, adventurers gear up worse | Repair/restaff buildings; emergency imports available at 3x cost |
| Legendary Mob Escape | Zone Boss defeated but enraged - probability | Zone Boss escapes dungeon, rampages through town | Major crisis - requires multiple Veteran+ adventurers, significant town damage if unchecked |

**Positive Events (reward and assist the player):**

| Event | Trigger | Effect |
|---|---|---|
| Wandering Hero | Random, increases with fame | Legendary-tier adventurer passes through - can be recruited to permanent residency (one-time opportunity, limited window) |
| Merchant Caravan | Trading Post T1+ built | Traveling merchants arrive with rare goods at 75% market price (time-limited, 2 in-game days) |
| Divine Blessing | Temple T2+, Holy Orders: Friendly | Patron deity blesses town - all adventurers get +10% stat bonus for 7 days |
| Dungeon Bonanza | Random (floor 4+) | Unusually rich dungeon period - loot drops 2x for 5 in-game days |
| Festival Season | Mayor's Hall T2, every 30 days | Tourism spike - 2x adventurer arrivals, 1.5x spending for 3 days; player can choose festival type (morale, XP, gold) |
| Master Craftsman | Blacksmith T3 or Arcane Shop T2, random | Legendary craftsperson seeks to set up shop - adds unique T4 variant building if player agrees |
| Ancient Map Discovered | Dungeon floor 4+ | Partial dungeon map revealed - reduces exploration time for 3 floors, reveals 1 Secret Room location |
| Adventurer Tournament | Grand Guild present | Multiple adventurers compete - winner gains XP bonus, town gains fame; player observes |
| Caravan Escort Quest | Trading Post T2+ | Profitable trade run - escort a caravan for large gold reward and trade relationship |
| Dungeon Shrine Awakening | Random (floor 5+) | A dormant shrine activates in dungeon, granting all adventurers a permanent minor passive buff |

**Neutral Events (create decisions and opportunities):**

| Event | Trigger | Effect |
|---|---|---|
| Seasonal Change | Every 15 in-game days | Farm output varies (spring/summer: +20%; winter: -40%); outdoor morale affected |
| Trade Delegation | Reputation: Known+, Market T2 | Foreign merchants propose a trade route - investment required, passive income unlocked |
| New Dungeon Anomaly | After new floor discovered | A new room type or mechanic appears on that floor - discovery event, adds variety |
| Population Migration | Mayor's Hall T2 present, random | Group of workers seeks settlement - player chooses to accept (housing needed) or redirect |
| Old Veteran Returns | Random, post-floor 10 | Former adventurer returns to town (retired NPC) - adds unique dialogue, passive bonus to one building |
| Thieves Guild Contact | Dark Shrine or Rogue resident | Thieves Guild offers a relationship - unlocks black market (rare goods, some illegal), slight law-and-order tension |

---

## 12. Dungeon Player Control

**Design philosophy:** The player is a mayor, not a dungeon lord. The dungeon has its own ecology and agenda. Player influence over the dungeon is indirect, infrastructure-based, and policy-driven - not direct control of mobs or rooms.

This creates meaningful asymmetry: the town is yours, the dungeon is not. You manage the relationship between them.

### What Players CAN Control

**Dungeon Entrance Infrastructure:**
| Feature | Unlocks | Effect |
|---|---|---|
| Dungeon Gate (T1→T3) | Start | T1: Open entrance; T2: Controlled access (sets adventurer level floor); T3: Reinforced gate (reduces Dungeon Overflow damage by 50%) |
| Staging Area | M0 | Pre-dungeon buff zone; Alchemist can staff it for free potion dispensing |
| Guard Station (at entrance) | Guard Post T2 | Blocks escaping mobs; reduces overflow event frequency |
| Dungeon Lamp Posts | Quarry T2 | Lit entrance reduces Fear debuff on Novice adventurers |

**Dungeon Infrastructure (fund/commission):**
| Feature | Unlocks | Effect |
|---|---|---|
| Waystone Expedition Fund | Guild Hall T2 | Pay to send a dedicated scouting party to activate the next Waystone faster |
| Merchant Outpost (dungeon) | Trading Post T2 + Guild T2 | Player-funded shop on a specific floor; adventurers restock mid-run; costs gold to establish and maintain |
| Light Installation | Mine T2 + rope supply | Reduces trap trigger chance on a specific floor for 10 days; must be re-installed after mob events |
| Emergency Barricade | Sawmill T2 | Temporary blocker at a floor staircase; slows Dungeon Overflow events; adventurers can destroy it |
| Floor Lockout | Guild Hall T1 | Marks a floor as "restricted" below a certain adventurer level; Guild Hall enforces it |

**Dungeon Policy (via Mayor's Hall and Guild Hall):**
| Policy | Effect |
|---|---|
| Floor Lockout (per floor) | Restrict access by adventurer level; prevents underleveled runs |
| Bounty Board (per mob/boss) | Post a bounty for a specific target; adventurers prioritize it for a gold bonus from the town |
| Expedition Fund | Pay for a dedicated party to clear a specific threat (dungeon collapse rescue, escaped boss retrieval) |
| Dungeon Survey | Pay guild to map a specific floor section (reduces unknown rooms, reveals secret rooms) |
| Overflow Defense Drill | Train Guard Post to handle a specific mob type better (+25% effectiveness vs that mob in raids) |

### What Players CANNOT Control
- Room layout (procedurally generated by the dungeon)
- Mob spawning (the dungeon's own ecology)
- Boss positioning (narrative-driven)
- Trap placement (dungeon's passive defense)
- Whether adventurers succeed in a specific room

This creates the core tension: you can prepare excellently (town services, gear, policies) and still watch a beloved adventurer die to bad luck. That's the game. Mourn, adapt, recruit.

---

## 13. Camera Systems

### Town View (Default)
- Isometric 3D camera, ~45° angle
- Pan: WASD / middle mouse drag
- Zoom: scroll wheel (min street level, max full-town overview)
- Rotate: Q/E keys (4 fixed isometric angles) or free rotate with right-click drag

### Dungeon View
- Cross-section camera looking at the dungeon slice
- Horizontal pan to view different sections of a level
- Vertical pan to view different dungeon levels
- Zoom: scroll wheel

### Follow-Cam Mode
- Player clicks on any adventurer or citizen → camera locks to that character
- Seamlessly transitions between Town View and Dungeon View as adventurer moves
- HUD shows adventurer stats, current action, party status, active buffs/debuffs
- ESC or click elsewhere to release follow-cam
- **Director Mode:** Auto-follow the party making the most dramatic progress; switches to key moments (boss fights, deaths, level discoveries)

### Camera Transitions
- Town → Dungeon: zoom into dungeon entrance, dissolve to cross-section view
- Dungeon → Town: reverse dissolve, zoom out from entrance
- Follow transitions: smooth interpolation, never hard cuts
- Zone transitions (new zone discovered): cinematic pan down through all floors to new zone entrance

---

## 14. Economy & Progression

### Income Sources
| Source | Notes |
|---|---|
| Lodging fees | Per night, scales with inn tier |
| Merchant sales cut | % of all shop transactions |
| Dungeon tax | Mayor's share of all loot brought back (configurable 5–25%) |
| Service fees | Temple, bathhouse, alchemist, etc. |
| Guild fees | Registration, quest completion cuts |
| Guild Materials Exchange tax | 5–25% per transaction, scales with item quality; grows dramatically with dungeon depth |
| Bank fees | Loan interest, transaction fees |
| Event income | Festivals, tournaments, caravans |
| Trade routes | Late-game passive income from established trade |

### Expenses
| Expense | Notes |
|---|---|
| Building construction | One-time cost |
| Building upkeep | Daily maintenance |
| Worker wages | Weekly payroll |
| Emergency services | Overflow defense, rescue missions, event response |
| Dungeon infrastructure | Waystone expeditions, merchant outposts, barricades |
| Import costs | Goods not yet produced locally, at premium price |

### Town Reputation System
- **Fame Score:** Global metric driving adventurer arrival rate
- **Faction Reputations:** Fighters Guild, Mages Circle, Thieves Guild, Holy Orders, Merchants League
  - Each faction has its own 5-tier reputation: Unknown → Neutral → Friendly → Allied → Revered
  - Different factions attract/gate different adventurer classes and quest types
- Reputation damaged by: poor facilities, preventable adventurer deaths, crime, unchecked corruption

### Progression Gates
New content unlocks via combination of:
- **Town Level** (population + buildings milestone)
- **Dungeon Depth** (zones discovered)
- **Reputation** (faction standing + global fame)
- **Wealth** (accumulated gold milestones)
- **Adventurer Roster** (specific class or level threshold reached)

### Housing Economy

Residential buildings generate town income through rent, consumption spending, and tax. Higher-tier housing generates more income but requires more expensive services.

**Rent income by housing tier:**

| Housing Tier | Daily Rent per Unit | Notes |
|---|---|---|
| T1 Worker (Cottage/Bunkhouse) | 2–4g | Low rent; high volume; core workforce |
| T2 Skilled (Craftsman's Terrace) | 6–12g | Moderate rent; mid-tier workforce |
| T3 Specialist (Specialist Villa) | 18–35g | High rent; specialists staff premium buildings |
| T4 Noble (Manor/Grand Estate) | 50–120g | Very high rent; mostly adventurer-class |

**Land value → rent multiplier:**

| Land Value | Rent Multiplier |
|---|---|
| 0–20 (poor) | ×0.7 |
| 21–40 (basic) | ×1.0 |
| 41–60 (comfortable) | ×1.3 |
| 61–80 (desirable) | ×1.6 |
| 81–100 (premium) | ×2.0 |

**Displacement mechanics:**
When a zone's land value rises above the affordable threshold for its current occupants, those residents vacate within 3 in-game days. They are replaced by higher-income residents (if available) or the zone sits empty. Empty housing generates no income and does not staff buildings.

> **Player implication:** Uncontrolled gentrification collapses production by removing the workforce. Mayor's Hall T2 zone protection is the primary counter-tool.

---

## 15. Placeholder Asset System

### Philosophy
All placeholder assets are 3D primitives (boxes, cylinders, planes) colored and labeled to clearly communicate their identity and footprint. They are production-quality in terms of correct collision, scale, and anchor points - only the visuals are temporary.

### Naming Convention
`[CATEGORY]_[TYPE]_[VARIANT]`

**Categories:**
- `BLD` - Building
- `ADV` - Adventurer
- `MON` - Monster
- `ITM` - Item / Prop
- `ENV` - Environment (terrain, floor, wall)
- `UI` - UI element placeholder

**Examples:**
```
BLD_INN_T1          → Inn, Tier 1
BLD_INN_T4          → Legendary Rest, Tier 4
BLD_BLACKSMITH_T2   → Town Smithy, Tier 2
ADV_FIGHTER_M       → Fighter adventurer, male variant
ADV_WIZARD_F        → Wizard adventurer, female variant
MON_GOBLIN_COMMON   → Goblin Warrior (common)
MON_GOBLIN_ELITE    → Goblin Elite
MON_GRIX_BOSS       → Grix Zone Boss
ENV_DUNGEON_WALL    → Dungeon wall tile
ENV_TOWN_ROAD       → Town road segment
```

### Color Coding
| Category | Color |
|---|---|
| Hospitality buildings | Warm orange |
| Commerce buildings | Gold/yellow |
| Gear buildings | Steel grey |
| Production buildings | Earthy brown |
| Residential buildings | Muted green |
| Civic buildings | Royal blue |
| Adventurers | Bright cyan |
| Town citizens | Warm white |
| Monsters - Zone 1 | Olive green |
| Monsters - Zone 2 | Pale blue |
| Monsters - Zone 3 | Orange-red |
| Monsters - Zone 4 | Deep red/purple |
| Monsters - Zone 5 | Void black |
| Floor Bosses | Bright yellow outline |
| Zone Bosses | Gold outline + glow |
| Environment (town) | Tan/brown |
| Environment (dungeon) | Dark grey/purple |

### Asset Registry
All placeholder assets tracked in `assets/ASSET_REGISTRY.md`.

---

## 16. Tech Stack

### Engine
**Godot 4** (latest stable)
- Primary language: **GDScript** (prototyping speed) with migration path to C# for performance-critical systems
- Scene architecture: modular scenes per building type, adventurer, dungeon room

### Code Editor
**JetBrains Rider** with Godot plugin

### Version Control
**Git** - hosted on GitHub (`chrisagiddings/dungeon-town`)

### Project Folder Structure
```
dungeon-town/
├── project.godot
├── scenes/
│   ├── town/
│   ├── dungeon/
│   ├── ui/
│   └── shared/
├── scripts/
│   ├── systems/        # Economy, reputation, time, events
│   ├── entities/       # Adventurers, citizens, monsters
│   ├── buildings/      # Building logic, production chains
│   └── dungeon/        # Room, level, encounter, boss logic
├── assets/
│   ├── placeholder/    # Labeled 3D primitives
│   ├── audio/          # SFX, music (placeholder)
│   └── ui/             # UI assets
├── addons/             # Godot plugins (GodotSteam, etc.)
└── docs/               # GDD, milestone plan, changelogs
```

### Key Godot Systems Used
- **3D SceneTree** - town and dungeon rendering
- **NavigationServer3D** - citizen and adventurer pathfinding
- **TileMapLayer** - dungeon cross-section grid
- **AnimationPlayer** - building animations, character movement
- **AudioStreamPlayer** - ambient audio, SFX
- **Resource system** - data definitions for buildings, adventurers, items, mobs
- **GodotSteam plugin** - Steam integration, achievements, leaderboards

---

## 17. Distribution Strategy

### Primary
**Steam** - Windows + macOS + Linux
- Target audience: Colony sim / management game players
- Price point: $19.99-$24.99 (Early Access), $29.99 (full release)
- Wishlist strategy: Steam "Coming Soon" page live during M7 milestone

### Secondary (future)
- **Mac App Store** - macOS native build
- **iOS App Store** - iPad-optimized build (touch controls, adapted UI)

### Funding Path
1. **Phase 1:** Self-funded prototype (placeholder assets, core mechanics - M0-M4)
2. **Phase 2:** Steam Early Access launch (fund continued development - M5-M7)
3. **Phase 3:** Kickstarter campaign (fund final art assets, audio, polish)
4. **Phase 4:** 1.0 full release

### AI-Assisted Development Policy
Development uses AI tools (Claude Code, Cursor) for code generation and iteration speed. Gameplay quality, design integrity, and player experience are the standards - tooling is a means, not an end.

---

*End of GDD v0.2.0*
