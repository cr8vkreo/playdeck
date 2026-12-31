"""Send a model from Blender into a game: one self-contained .glb, read with tools/demo_media.gd.

In Blender (also over MCP), with the objects selected:
    import sys; sys.path.insert(0, r'C:/Dev/playdeck/tools'); import blend
    blend.send('redline', 'crate')                        # what is selected
    blend.send('redline', 'crate', objects=['Crate'])     # by name, children come along
A .blend file without opening Blender, with Python that has bpy:
    python tools/blend.py scene.blend redline crate Crate

The scene is left as it was. Makers named on imported assets go to models/CREDITS.txt.
"""
import pathlib, re, sys
import bpy
GAMES = pathlib.Path(__file__).resolve().parent.parent / 'games'
CREDIT = re.compile('attribution|licen[cs]e|credit|author', re.I)
MOST = 100 * 1024**2          # GitHub takes no larger file into a repository

def family(objects):
    found = []
    for o in objects:
        for x in (o, *o.children_recursive):
            if x not in found: found.append(x)
    return found

def credits(folder, name, objects):
    said = sorted({f'{k}: {v}' for o in objects for k, v in o.items() if CREDIT.search(k) and isinstance(v, str) and v.strip()})
    path = folder / 'CREDITS.txt'
    old = path.read_text(encoding='utf-8').splitlines() if path.is_file() else []
    rows = [r for r in old if not r.startswith(name + ' | ')] + [f'{name} | {s}' for s in said]
    if rows: path.write_text('\n'.join(rows) + '\n', encoding='utf-8', newline='\n')
    elif path.is_file(): path.unlink()
    return said

def send(game, name, objects=None, animations=True, quality=85, folder=None):
    """Write games/<game>/models/<name>.glb and say what it weighs."""
    if not re.fullmatch('[a-z0-9_]+', name): raise ValueError('Name it in small letters, digits and _')
    if folder is None:
        if not (GAMES / game / 'game.json').is_file(): raise ValueError(f'There is no game {game} in {GAMES}')
        folder = GAMES / game / 'models'
    folder = pathlib.Path(folder)
    view = bpy.context.view_layer
    chosen = family([bpy.data.objects[n] for n in objects] if objects else [o for o in view.objects if o.select_get()])
    chosen = [o for o in chosen if o.name in view.objects]
    if not any(o.type == 'MESH' for o in chosen): raise ValueError('Select at least one mesh, or name it')
    was, active = [o for o in view.objects if o.select_get()], view.objects.active
    folder.mkdir(parents=True, exist_ok=True)
    out, part = folder / f'{name}.glb', folder / f'.{name}.glb'
    try:
        for o in was: o.select_set(False)
        for o in chosen: o.select_set(True)
        missed = [o.name for o in chosen if not o.select_get()]
        if missed: raise ValueError('Hidden, so they cannot be sent: ' + ', '.join(missed))
        # Modifiers cannot be applied to a mesh with shape keys: the exporter would drop the keys.
        keys = any(o.type == 'MESH' and o.data.shape_keys for o in chosen)
        bpy.ops.export_scene.gltf(filepath=str(part), export_format='GLB', use_selection=True, export_yup=True,
            export_apply=not keys, export_animations=animations, export_image_format='JPEG', export_image_quality=quality,
            export_cameras=False, export_lights=False)
        if part.stat().st_size > MOST: raise ValueError(f'{name} is over 100 MiB: use smaller textures or fewer faces')
        part.replace(out)
    finally:
        part.unlink(missing_ok=True)
        for o in chosen: o.select_set(False)
        for o in was: o.select_set(True)
        view.objects.active = active
    deps = bpy.context.evaluated_depsgraph_get()
    faces = sum(len(o.evaluated_get(deps).data.loop_triangles) or sum(len(p.vertices) - 2 for p in o.evaluated_get(deps).data.polygons) for o in chosen if o.type == 'MESH')
    said = credits(folder, name, chosen)
    return dict(file=str(out), kb=round(out.stat().st_size / 1024, 1), triangles=faces, objects=len(chosen), credits=said)

if __name__ == '__main__':
    if len(sys.argv) < 5: raise SystemExit(__doc__)
    bpy.ops.wm.open_mainfile(filepath=sys.argv[1])
    print(send(sys.argv[2], sys.argv[3], sys.argv[4:]))
