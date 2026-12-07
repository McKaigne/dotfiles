"""Re-emit every CSS rule of an extension that uses one of its own colours,
with that colour swapped for a Modus one, inside an @-moz-document block.

usage: _recolor.py MAP.json URL-REGEX FILE.css...

MAP.json maps "r,g,b" of the extension's colour to {"bg": "#hex", "fg": "#hex"}:
backgrounds take "bg", everything else (text, borders, fills) takes "fg".
"""

import json
import re
import sys

colour_map = json.load(open(sys.argv[1]))
url_regex = sys.argv[2]

HEX = re.compile(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b")
COLOURED = re.compile(r"(background|color|border|outline|fill|stroke|box-shadow)")
RGB = re.compile(r"rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*([\d.]+)\s*)?\)")


def triplet(hexcode):
    h = hexcode.lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    return ",".join(str(int(h[i : i + 2], 16)) for i in (0, 2, 4))


def recolour(prop, value):
    kind = "bg" if prop.startswith("background") else "fg"
    changed = False

    def swap_hex(m):
        nonlocal changed
        target = colour_map.get(triplet(m.group(0)))
        if not target:
            return m.group(0)
        changed = True
        return target[kind]

    def swap_rgb(m):
        nonlocal changed
        target = colour_map.get(",".join(m.group(i) for i in (1, 2, 3)))
        if not target:
            return m.group(0)
        changed = True
        rgb = triplet(target[kind])
        return f"rgba({rgb},{m.group(4)})" if m.group(4) else f"rgb({rgb})"

    value = RGB.sub(swap_rgb, HEX.sub(swap_hex, value))
    return value if changed else None


def rules(css):
    """Yield (prelude, body) for each top-level block, recursing is left to the caller."""
    i, depth, start = 0, 0, 0
    prelude_start = 0
    while i < len(css):
        c = css[i]
        if c == "{":
            if depth == 0:
                start = i
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                yield css[prelude_start:start].strip(), css[start + 1 : i]
                prelude_start = i + 1
        elif c == ";" and depth == 0:
            prelude_start = i + 1
        i += 1


def convert(css):
    out = []
    for prelude, body in rules(css):
        if prelude.startswith(("@media", "@supports")):
            inner = convert(body)
            if inner:
                out.append(f"{prelude} {{\n{inner}\n}}")
        elif prelude.startswith("@"):
            continue
        else:
            decls = []
            for decl in body.split(";"):
                if ":" not in decl:
                    continue
                prop, value = decl.split(":", 1)
                prop = prop.strip().lower()
                value = value.replace("!important", "").strip()
                new = recolour(prop, value)
                # Keep the rule's other colours too, so its states still
                # override each other in the extension's own order.
                if new is None and COLOURED.match(prop) and (HEX.search(value) or RGB.search(value)):
                    new = value
                if new is not None:
                    decls.append(f"  {prop}: {new} !important;")
            if decls:
                out.append(prelude + " {\n" + "\n".join(decls) + "\n}")
    return "\n".join(out)


body = []
for path in sys.argv[3:]:
    css = re.sub(r"/\*.*?\*/", "", open(path).read(), flags=re.S)
    body.append(convert(css))

print(f'@-moz-document regexp("{url_regex}") {{')
print("\n".join(b for b in body if b))
print("}")
