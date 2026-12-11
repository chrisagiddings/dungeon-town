extends Node
## EventBus — cross-system signal hub.
## All game systems communicate through here to avoid tight coupling.
## No system should hold a direct reference to another; use these signals instead.

# ── Economy ──────────────────────────────────────────────────────────────────
signal gold_changed(new_amount: int, delta: int)
signal income_recorded(amount: int, source: String)
signal expense_recorded(amount: int, reason: String)

# ── Time ─────────────────────────────────────────────────────────────────────
signal day_started(day_number: int)
signal time_tick(hour: float)
signal phase_changed(new_phase: int)  # GameState.Phase enum value

# ── Adventurers ──────────────────────────────────────────────────────────────
signal adventurer_spawned(adventurer_id: String)
signal adventurer_entered_dungeon(adventurer_id: String)
signal adventurer_returned(adventurer_id: String, result: Dictionary)
signal adventurer_arrived(adventurer_id: String, gate_tile: Vector2i)
signal chronicle_entry_added(adventurer_id: String, entry: Dictionary)
signal adventurer_calling_revealed(adventurer_id: String, calling: String)
signal adventurer_subclass_chosen(adventurer_id: String, subclass: String)
signal higher_calling_gained(adventurer_id: String, calling_id: String)

# ── Notifications ────────────────────────────────────────────────────────────
signal toast_requested(message: String, category: String)

# ── Dungeon ───────────────────────────────────────────────────────────────────
signal dungeon_run_started(adventurer_id: String)
signal dungeon_run_completed(adventurer_id: String, loot: Dictionary)
signal dungeon_log(line: String)  # combat log line (BBCode) for the dungeon sidebar
signal dungeon_party_updated(party: Array, mobs: Array, room_index: int)
signal dungeon_party_run_finished(result: Dictionary)

# ── Simulation ────────────────────────────────────────────────────────────────
signal sim_speed_changed(new_speed: float)
signal sim_paused(is_paused: bool)

# ── Dungeon Entrance ──────────────────────────────────────────────────────────
signal dungeon_entrance_placed(origin: Vector2i, size: Vector2i)

# ── Building Placement ────────────────────────────────────────────────────────
signal building_placement_started(building_data: BuildingData)
signal building_placed(instance_id: String, origin: Vector2i)
signal building_placement_cancelled()

# ── Building Selection ────────────────────────────────────────────────────────
signal building_selected(instance_id: String)
signal building_deselected()
signal building_demolished(instance_id: String)

# ── Building Upgrades ─────────────────────────────────────────────────────────
signal building_upgrade_started(instance_id: String, target_data_id: String, complete_day: int)
signal building_upgrade_completed(old_instance_id: String, new_instance_id: String)

# ── Building Construction (new placement) ─────────────────────────────────────
signal building_construction_started(instance_id: String, complete_day: int)
signal building_construction_completed(instance_id: String)
signal building_construction_cancelled(instance_id: String)

# ── Roads ─────────────────────────────────────────────────────────────────────
signal road_placed(tile: Vector2i)
signal road_removed(tile: Vector2i)
signal road_mode_entered()
signal road_mode_exited()
signal road_tile_selected(tile: Vector2i)
signal road_tile_deselected()
signal road_upgraded(tile: Vector2i, new_tier: int)

# ── Resources ─────────────────────────────────────────────────────────────────
signal resource_changed(resource_id: String, new_amount: int, delta: int)
signal resource_depleted(resource_id: String)
signal resource_imported(resource_id: String, amount: int, cost: int)

# ── Production ────────────────────────────────────────────────────────────────
signal production_tick(instance_id: String, outputs: Dictionary)
signal production_halted(instance_id: String, missing_resource_id: String)
signal shortage_cleared(instance_id: String)
## Producer skipped its tick because every output is at its stockpile target (#160)
signal production_paused(instance_id: String, resource_id: String)
## Producer halted because its output buffer has no room (#148)
signal production_output_full(instance_id: String, resource_id: String)
## A building's input or output buffer changed (#148)
signal building_storage_changed(instance_id: String)

# ── Save / Load ───────────────────────────────────────────────────────────────
signal game_saved(slot: int)
signal game_loaded(slot: int)

# ── Morale ────────────────────────────────────────────────────────────────────
signal morale_changed(new_value: int, delta: int)

# ── Building toggle ───────────────────────────────────────────────────────────
signal building_toggled(instance_id: String, enabled: bool)

# ── View mode ─────────────────────────────────────────────────────────────────
signal view_mode_changed(mode: int)  # ViewModeController.ViewMode value

# ── Debug / UI ───────────────────────────────────────────────────────────────
signal debug_log_message(message: String)
