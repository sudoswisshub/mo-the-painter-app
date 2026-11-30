"""Strip an SVG down to black line art: light/coloured fills -> none, dark -> black, editor junk removed."""
import re, xml.etree.ElementTree as ET
SVG = "http://www.w3.org/2000/svg"; XLINK = "http://www.w3.org/1999/xlink"
NAMED = {"black": (0,0,0), "white": (255,255,255), "none": None}
def parse_color(v, cur="#000"):
    v = (v or "").strip().lower()
    if not v or v in ("none", "transparent"): return None
    if v == "currentcolor": v = cur
    if v.startswith("url("): return "url"
    if v in NAMED: return NAMED[v]
    m = re.fullmatch(r"#([0-9a-f]{3})", v)
    if m: return tuple(int(c*2, 16) for c in m.group(1))
    m = re.fullmatch(r"#([0-9a-f]{6})", v)
    if m: return tuple(int(m.group(1)[i:i+2], 16) for i in (0,2,4))
    m = re.fullmatch(r"rgb\(\s*(\d+)%?\s*,\s*(\d+)%?\s*,\s*(\d+)%?\s*\)", v)
    if m: return tuple(int(x) for x in m.groups())
    return (128,128,128)
def lum(c): return (0.299*c[0] + 0.587*c[1] + 0.114*c[2]) / 255
SHAPES = {"path","circle","ellipse","rect","polygon","polyline","line","text","tspan","use"}
DROP = {"metadata","title","desc","script","foreignObject","image","namedview"}
PAINT = ("fill","stroke","opacity","fill-opacity","stroke-opacity","stroke-width","stroke-linecap","stroke-linejoin","display","visibility","stroke-dasharray","fill-rule","stroke-miterlimit","font-size","font-family","font-weight")

def sanitize(text):
    text = re.sub(r"<!DOCTYPE[^>]*(\[.*?\])?\s*>", "", text, flags=re.S)
    # entities like &ns_svg; used by Illustrator exports
    text = re.sub(r"&ns_[a-z_]+;", "http://ns.adobe.com/x", text)
    root = ET.fromstring(text.encode("utf-8"))
    # inline simple class rules
    rules = {}
    for st in root.iter(f"{{{SVG}}}style"):
        for sel, body in re.findall(r"([^{}]+)\{([^}]*)\}", st.text or ""):
            for s in sel.split(","):
                s = s.strip()
                if re.fullmatch(r"\.[\w-]+", s): rules.setdefault(s[1:], "")
                if re.fullmatch(r"\.[\w-]+", s): rules[s[1:]] += ";" + body
    parent = {c: p for p in root.iter() for c in p}
    for el in list(root.iter()):
        tag = el.tag.split("}")[-1]
        ns = el.tag[1:].split("}")[0] if el.tag.startswith("{") else SVG
        if el is not root and (ns != SVG or tag in DROP or tag == "style"):
            parent[el].remove(el); continue
    def walk(el, inherited):
        tag = el.tag.split("}")[-1]
        style = {}
        for cls in (el.get("class") or "").split():
            for decl in rules.get(cls, "").split(";"):
                if ":" in decl: k, v = decl.split(":", 1); style[k.strip()] = v.strip()
        for k in PAINT:
            if el.get(k) is not None: style[k] = el.get(k)
        for decl in (el.get("style") or "").split(";"):
            if ":" in decl: k, v = decl.split(":", 1); style[k.strip()] = v.strip()
        # clean attributes
        for k in list(el.attrib):
            if k.startswith("{") and not k.startswith(f"{{{XLINK}}}"): del el.attrib[k]
            elif k in ("class", "style") or k in PAINT: del el.attrib[k]
        href = el.attrib.pop(f"{{{XLINK}}}href", None)
        if href: el.set("href", href)
        state = dict(inherited)
        for k in ("fill", "stroke"):
            if k in style:
                c = parse_color(style[k])
                if c is None: state[k] = "none"
                elif c == "url": state[k] = "none" if k == "fill" else "#000"
                elif k == "fill": state[k] = "#000" if lum(c) < 0.3 and max(c) - min(c) < 60 else "none"
                else: state[k] = "#000" if lum(c) < 0.85 else "none"
        for k in ("stroke-width","stroke-linecap","stroke-linejoin","display","visibility","stroke-dasharray","fill-rule","stroke-miterlimit","font-size","font-family","font-weight"):
            if k in style: state[k] = style[k]
        for k in ("opacity","fill-opacity","stroke-opacity"):
            if k in style:
                try:
                    o = float(style[k].rstrip("%"))
                    if o < 0.25: state["display"] = "none"
                    elif o < 0.6 and k != "stroke-opacity": state["fill"] = "none"
                except ValueError: pass
        if tag in SHAPES or tag in ("svg", "g", "symbol", "a", "switch"):
            for k, v in state.items(): el.set(k, v)
        for c in el: walk(c, state)
    walk(root, {"fill": "#000"})
    for el in root.iter():
        if el.tag.split("}")[-1] in ("linearGradient","radialGradient","pattern","filter"):
            pass
        if el.get("filter"): del el.attrib["filter"]
        if el.get("mask"): del el.attrib["mask"]
    return root

def viewbox(root):
    vb = root.get("viewBox")
    if vb:
        return [float(x) for x in re.split(r"[\s,]+", vb.strip())]
    def num(v):
        m = re.match(r"([\d.]+)\s*(mm|cm|in|pt|pc|px)?", v or "")
        if not m: return None
        f = {"mm": 3.7795, "cm": 37.795, "in": 96, "pt": 1.3333, "pc": 16}.get(m.group(2), 1)
        return float(m.group(1)) * f, float(m.group(1))
    w, h = num(root.get("width")), num(root.get("height"))
    return [0, 0, w[1], h[1]]

def to_string(root):
    ET.register_namespace("", SVG)
    return ET.tostring(root, encoding="unicode")
