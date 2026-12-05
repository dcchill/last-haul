import json
d = json.load(open("basement_rooms.json"))
print("rooms:", len(d["rooms"]))
for r in d["rooms"]:
    print(" ", r["id"], r["archetype"], r["size"], "doors=", len(r["doors"]), "elev=", r.get("elevation", False), "platforms=", len(r.get("platforms", [])))
