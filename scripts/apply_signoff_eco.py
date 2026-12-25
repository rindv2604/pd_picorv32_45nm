"""Replay the GPDK045 layout edits on the exact merged input used for DRC."""
import argparse
import hashlib
import json
from pathlib import Path

import klayout.db as db


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    edits = json.loads(args.manifest.read_text())
    if hashlib.sha256(args.source.read_bytes()).hexdigest() != edits["input_sha256"]:
        parser.error("Expected the original merged layout identified by input_sha256")
    if args.output.exists() or args.output.suffix != ".gds":
        parser.error("Choose a new .gds output path")

    layout = db.Layout()
    layout.read(str(args.source))
    top = layout.cell("picorv32")
    for layer, left, bottom, right, upper in edits["vt_rectangles"]:
        top.shapes(layout.layer(layer, 0)).insert(db.Box(left, bottom, right, upper))

    # Each move shifts a via array and extends both landing pads back to the route.
    metals = {2: 9, 3: 11, 4: 31, 5: 33, 6: 35, 7: 38}
    for name, x, y, dx, dy in edits["via_moves"]:
        layout.update()
        origin = db.Vector(x, y)
        nearby = top.each_overlapping_inst(db.Box(x - 1, y - 1, x + 1, y + 1))
        via, = (inst for inst in nearby
                if inst.cell.name == name and inst.trans.disp == origin)
        offset = db.Vector(dx, dy)
        for metal in name.split("_")[:2]:
            index = layout.layer(metals[int(metal[1:])], 0)
            for shape in via.cell.shapes(index).each():
                pad = shape.bbox().transformed(via.trans)
                top.shapes(index).insert(pad + pad.moved(offset))
        via.transform(db.Trans(offset))
    layout.update()
    layout.write(str(args.output))


if __name__ == "__main__":
    main()
