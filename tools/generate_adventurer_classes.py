#!/usr/bin/env python3
"""Regenerate resources/adventurers/*.tres from data/adventurer_classes.json.

data/adventurer_classes.json is the source of truth for the 12 adventurer
class profiles (issue #27). Run from the repo root:

    python3 tools/generate_adventurer_classes.py

Weapon entries starting with "@" expand to the named weapon group.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "data", "adventurer_classes.json")
OUT_DIR = os.path.join(ROOT, "resources", "adventurers")


def expand(weapons, groups):
    out = []
    for w in weapons:
        items = groups[w[1:]] if w.startswith("@") else [w]
        for item in items:
            if item not in out:
                out.append(item)
    return out


def gd_str(s):
    return json.dumps(s, ensure_ascii=False)


def gd_str_array(values):
    return "Array[String]([%s])" % ", ".join(gd_str(v) for v in values)


def gd_dict(d):
    parts = []
    for k, v in d.items():
        if isinstance(v, list):
            parts.append("%s: %s" % (gd_str(k), gd_str_array(v)))
        elif isinstance(v, str):
            parts.append("%s: %s" % (gd_str(k), gd_str(v)))
        else:
            parts.append("%s: %s" % (gd_str(k), v))
    return "{" + ", ".join(parts) + "}"


def render(c, groups):
    sub_weapons = {k: expand(v, groups) for k, v in c.get("subclass_weapon_access", {}).items()}
    r, g, b = c["placeholder_color"]
    lines = [
        '[gd_resource type="Resource" script_class="AdventurerData" load_steps=2 format=3]',
        "",
        '[ext_resource type="Script" path="res://resources/AdventurerData.gd" id="1_script"]',
        "",
        "[resource]",
        'script = ExtResource("1_script")',
        "id = %s" % gd_str(c["id"]),
        "display_name = %s" % gd_str(c["display_name"]),
        "class_label = %s" % gd_str(c["display_name"]),
        "description = %s" % gd_str(c["description"]),
        "base_hp = %d" % c["base_hp"],
        "base_attack = %d" % c["base_attack"],
        "base_defense = %d" % c["base_defense"],
        "dungeon_roles = %s" % gd_str_array(c["dungeon_roles"]),
        "key_needs = %s" % gd_dict(c["key_needs"]),
        "attraction_buildings = %s" % gd_dict(c["attraction_buildings"]),
        "weapon_access_tier = %s" % gd_str(c["weapon_access_tier"]),
        "weapon_access = %s" % gd_str_array(expand(c["weapon_access"], groups)),
        "subclass_weapon_access = %s" % gd_dict(sub_weapons),
        "starting_weapon_proficiencies = %s" % gd_str_array(c["starting_weapon_proficiencies"]),
        "magic_tier = %s" % gd_str(c["magic_tier"]),
        "starting_spells = %s" % gd_str_array(c["starting_spells"]),
        "subclasses = %s" % gd_str_array(c["subclasses"]),
        "subclass_evolutions = %s" % gd_dict(c.get("subclass_evolutions", {})),
        "subclass_support = %s" % gd_dict(c.get("subclass_support", {})),
        "subclass_fallback = %s" % gd_dict(c.get("subclass_fallback", {})),
        "rare_subclasses = %s" % gd_str_array(c.get("rare_subclasses", [])),
        "starting_gold_min = %d" % c["starting_gold"][0],
        "starting_gold_max = %d" % c["starting_gold"][1],
        "starting_gear = %s" % gd_dict(c["starting_gear"]),
        "first_names = %s" % gd_str_array(c["first_names"]),
        "last_names = %s" % gd_str_array(c["last_names"]),
        "placeholder_color = Color(%s, %s, %s, 1)" % (r, g, b),
        "",
    ]
    return "\n".join(lines)


def main():
    with open(SRC, encoding="utf-8") as f:
        data = json.load(f)
    groups = data["weapon_groups"]
    os.makedirs(OUT_DIR, exist_ok=True)
    for c in data["classes"]:
        path = os.path.join(OUT_DIR, c["id"] + ".tres")
        with open(path, "w", encoding="utf-8") as f:
            f.write(render(c, groups))
        print("wrote", os.path.relpath(path, ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
