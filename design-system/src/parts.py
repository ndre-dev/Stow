"""The markup of every part. Previews are built from these, so a part looks the
same on its own card and inside a screen."""
from html import escape

# Stand-ins for SF Symbols. The app uses the real symbols, by name.
SYMBOLS = {
    "banknote": '<rect x="3" y="6" width="18" height="12" rx="2"/><circle cx="12" cy="12" r="2.500"/>',
    "house": '<path d="M4 11 12 4l8 7v9h-5v-6H9v6H4z"/>',
    "briefcase": '<rect x="3" y="8" width="18" height="12" rx="2"/><path d="M9 8V5h6v3M3 13h18"/>',
    "building.columns": '<path d="M3 20h18M5 9h14L12 4zM7 9v8M12 9v8M17 9v8M5 17h14"/>',
    "chevron.left.forwardslash.chevron.right": '<path d="m8 7-5 5 5 5M16 7l5 5-5 5M13.500 5l-3 14"/>',
    "paintbrush": '<path d="M4 20l1-4L16 5l3 3L8 19zM14 7l3 3"/>',
    "photo": '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m4 17 5-5 4 4 3-3 4 4"/><circle cx="15.500" cy="9" r="1.500"/>',
    "film": '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m10 9 5 3-5 3z"/>',
    "waveform": '<path d="M4 10v4M8 7v10M12 4v16M16 8v8M20 10v4"/>',
    "shippingbox": '<path d="M4 8l8-4 8 4v8l-8 4-8-4zM4 8l8 4 8-4M12 12v8"/>',
    "doc.text": '<path d="M6 3h8l4 4v14H6zM9 11h6M9 14.500h6M9 18h4"/>',
    "clock": '<circle cx="12" cy="12" r="8.500"/><path d="M12 7v5h3.500"/>',
    "folder.badge.plus": '<path d="M20 11V8.500A1.500 1.500 0 0 0 18.500 7H11L9 5H4.500A1.500 1.500 0 0 0 3 6.500v10A1.500 1.500 0 0 0 4.500 18H13M18 14v6M15 17h6"/>',
    "magnifyingglass": '<circle cx="10.500" cy="10.500" r="6"/><path d="m15 15 5 5"/>',
    "plus": '<path d="M12 5v14M5 12h14"/>',
    "menubar.dock.rectangle": '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 8.500h18M8 16h8"/>',
    "arrow.down.circle": '<circle cx="12" cy="12" r="9"/><path d="M12 7.500v9M8.500 13l3.500 3.500 3.500-3.500"/>',
    "sidebar.left": '<rect x="3" y="5" width="18" height="14" rx="2.500"/><path d="M9 5v14"/>',
    "folder": '<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
    "chevron.down": '<path d="m7 10 5 5 5-5"/>',
    "ellipsis": '<path d="M5 12h.01M12 12h.01M19 12h.01" stroke-width="3"/>',
    "exclamationmark.triangle": '<path d="M12 4 2.500 20h19zM12 10v5M12 17.500v.01"/>',
    "tray": '<path d="M3 13l3-8h12l3 8v6H3zM3 13h5l1.500 3h5L16 13h5"/>',
    "tray.full": '<path d="M3 13l3-8h12l3 8v6H3zM3 13h5l1.500 3h5L16 13h5M8.500 8.500h7"/>',
}
FOLDER_SYMBOL = {
    "Money": "banknote", "Home": "house", "Work": "briefcase", "Legal": "building.columns",
    "Code": "chevron.left.forwardslash.chevron.right", "Design": "paintbrush", "Photos": "photo",
    "Videos": "film", "Audio": "waveform", "Installers and archives": "shippingbox",
    "Documents": "doc.text", "Pictures": "photo", "Videos and audio": "film",
}


def icon(name, size=16):
    return (f'<svg class="st-i" aria-hidden="true" width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" '
            f'stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">{SYMBOLS[name]}</svg>')


# Stand-ins for Quick Look previews of made-up files. Their colours belong to
# the files, so they are not tokens.
def line(y, w, c="#c3c7cf", x=11):
    return f'<rect x="{x}" y="{y}" width="{w}" height="2" rx="1" fill="{c}"/>'


def _page(*rows):
    return ('<path d="M8 3h17l7 7v27H8z" fill="#fff" stroke="#a9aeb8"/><path d="M25 3v7h7" fill="#edeff3" stroke="#a9aeb8"/>'
            + "".join(rows))


def _shot(inner, fill="#fff"):
    return f'<rect x="2.500" y="7.500" width="35" height="25" rx="2" fill="{fill}" stroke="#a9aeb8"/>{inner}'


PLAY = '<circle cx="20" cy="20" r="6" fill="#fff"/><path d="m18.500 17 4.500 3-4.500 3z" fill="#1c1c1f"/>'
ART = {
    "pay": _page(line(8, 10, "#0a64d0"), line(15, 18), line(19, 18), line(23, 18), line(30, 8, "#1c1c1f", 21)),
    "report": _page(line(8, 8, "#c2410c"), '<rect x="11" y="14" width="18" height="9" fill="#f6e3d7"/>', line(27, 18), line(31, 12)),
    "doc": _page(line(8, 11, "#1c1c1f"), line(14, 18), line(18, 16), line(22, 18), line(26, 14), line(30, 17)),
    "list": _page(line(8, 8, "#1c1c1f"), *(f'<circle cx="12.500" cy="{y+1}" r="1.200" fill="#5f5f67"/>' + line(y, 13, x=16) for y in (15, 20, 25, 30))),
    "code": '<rect x="4" y="5" width="32" height="30" rx="3" fill="#20242c" stroke="#6b7280"/>' + line(11, 8, "#7db5ff", 8) + line(16, 14, "#f0ac5c") + line(21, 10, "#8ed1a6") + line(26, 17),
    "log": _page(line(8, 10), line(14, 18), line(18, 18, "#d64545"), line(22, 14, "#d64545"), line(26, 18), line(30, 12)),
    "mock": _shot('<rect x="3" y="8" width="34" height="4" fill="#dcdce1"/><rect x="5" y="15" width="14" height="3" fill="#1c1c1f"/><rect x="5" y="20" width="11" height="2" fill="#c3c7cf"/><rect x="5" y="25" width="8" height="4" rx="2" fill="#0a64d0"/><rect x="22" y="15" width="13" height="14" fill="#f2c6b0"/>'),
    "logo": _shot('<circle cx="16" cy="20" r="6" fill="#e0752d"/><circle cx="24" cy="20" r="6" fill="#1c1c1f" fill-opacity=".85"/>'),
    "beach": _shot('<circle cx="29" cy="13" r="3" fill="#fff1b8"/><path d="M3 19h34v7H3z" fill="#3c93b8"/><path d="M3 26c10-4 21 1 34-2v8H3z" fill="#ebcf9a"/>', "#a9d8ee"),
    "dog": _shot('<path d="M3 27h34v5H3z" fill="#7fae6b"/><circle cx="20" cy="20" r="7" fill="#b98454"/><path d="M13 14l4 1-3 6zM27 14l-4 1 3 6z" fill="#7d5330"/>', "#cfe3c4"),
    "movie": _shot('<rect x="6" y="11" width="16" height="12" rx="1" fill="#56657a"/><rect x="18" y="16" width="16" height="12" rx="1" fill="#8fa2ba"/>' + PLAY, "#2b3340"),
    "film": _shot('<path d="M3 27 14 17l8 7 6-5 9 7v6H3z" fill="#8a6fb5"/>' + PLAY, "#4b3a66"),
    "box": '<path d="M6 13 20 6l14 7v15l-14 7-14-7z" fill="#d9b98c" stroke="#a98550"/><path d="M6 13l14 7 14-7M20 20v15" fill="none" stroke="#a98550"/>',
    "text": _page(line(8, 9, "#1c1c1f"), line(14, 14), line(18, 16), line(22, 9), line(28, 18), line(32, 14)),
    "cake": _page('<circle cx="25" cy="17" r="4" fill="#f2d668"/>', line(8, 9, "#1c1c1f"), line(15, 7), line(19, 7), line(25, 18), line(30, 15)),
    "ticket": _page('<rect x="11" y="8" width="18" height="8" fill="#cfe0f2"/>', line(20, 18), line(24, 10), '<rect x="11" y="29" width="6" height="5" fill="#1c1c1f"/>'),
    "grey": _shot('<path d="M3 28 13 18l7 6 5-4 12 9v3H3z" fill="#9aa1ae"/>', "#d7dae0"),
    "people": _shot('<circle cx="14" cy="18" r="4" fill="#c98f6b"/><circle cx="26" cy="18" r="4" fill="#8f5f3f"/><path d="M7 32c0-6 3-9 7-9s7 3 7 9zM19 32c0-6 3-9 7-9s7 3 7 9z" fill="#4f6f94"/>', "#e9dfd2"),
    "chat": _shot('<rect x="6" y="11" width="16" height="6" rx="3" fill="#dcdce1"/><rect x="16" y="19" width="18" height="6" rx="3" fill="#2f7fe6"/><rect x="6" y="27" width="10" height="3" rx="1.500" fill="#dcdce1"/>'),
}


def pic(kind, size=40, extra=""):
    return f'<svg aria-hidden="true" {extra} width="{size}" height="{size}" viewBox="0 0 40 40">{ART[kind]}</svg>'


# Folder picture, 96 by 72. Numbers match the geometry table in the guide.
BACK = "M0 14a5 5 0 0 1 5-5h22a5 5 0 0 1 3.500 1.500L35 15h56a5 5 0 0 1 5 5v47a5 5 0 0 1-5 5H5a5 5 0 0 1-5-5z"
PEEK = {1: [(29, 0, -3)], 2: [(13, 0, -6), (45, 2, 5)], 3: [(5, 2, -7), (29, 0, 1), (53, 3, 7)]}
PILE = [(8, 14, -6), (36, 11, 4), (65, 15, -3), (91, 12, 7), (12, 38, 5), (41, 36, -5), (68, 39, 3), (92, 37, -6),
        (6, 62, -3), (35, 61, 6), (63, 64, -7), (90, 62, 4)]
LOOSE = [(8, 20, -5), (36, 16, 3), (64, 21, 6), (20, 43, 4), (49, 42, -4), (74, 45, 2)]


def _peek(kinds):
    return "".join(f'<g transform="translate({x} {y}) rotate({r} 19 19)">{pic(k, 38)}</g>'
                   for k, (x, y, r) in zip(kinds, PEEK.get(min(len(kinds), 3), [])))


def folder_art(name, state, kinds=()):
    """state: closed (blue), open (files show), quiet (grey), new (dashed, not on the disk)."""
    if state == "new":
        mark = FOLDER_SYMBOL.get(name)
        top = 32 if kinds else 22
        return (f'<span class="st-tile__art"><svg aria-hidden="true" viewBox="0 0 96 72"><path class="st-dash" d="M.75 {top}V14A4.250 4.250 0 0 1 5 9.750h22a5 5 0 0 1 3.500 1.500L35 15.750h56a4.250 4.250 0 0 1 4.250 4.250V{top}"/><g class="st-peek">{_peek(kinds)}</g>'
                f'<rect class="st-dash st-dash--front" x=".75" y="{top}" width="94.5" height="{71.25 - top:g}" rx="5"/>'
                + (f'<g class="st-mark" transform="translate(38 {top + (72-top)/2 - 10:g})">{icon(mark, 20)}</g>' if mark else "") + '</svg></span>')
    top = 32 if state == "open" else 22
    peek = _peek(kinds)
    mark = FOLDER_SYMBOL.get(name)
    return (f'<span class="st-tile__art"><svg aria-hidden="true" viewBox="0 0 96 72"><path class="st-back" d="{BACK}"/>{peek}'
            f'<rect class="st-front" y="{top}" width="96" height="{72-top}" rx="5"/>'
            + (f'<g class="st-mark" transform="translate(38 {top + (72-top)/2 - 10:g})">{icon(mark, 20)}</g>' if mark else "") + '</svg></span>')


def desk_art(kinds=()):
    loose = "".join(f'<g transform="translate({x} {y}) rotate({r} 9 9)">{pic(k, 18)}</g>' for k, (x, y, r) in zip(kinds, LOOSE))
    return (f'<span class="st-tile__art"><svg aria-hidden="true" viewBox="0 0 96 72"><rect class="st-desk" y="8" width="96" height="64" rx="5"/>'
            f'<path class="st-desk-bar" d="M0 13a5 5 0 0 1 5-5h86a5 5 0 0 1 5 5v1H0z"/><rect class="st-desk-line" x=".5" y="8.5" width="95" height="63" rx="4.5"/>{loose}</svg></span>')


def tile(name, note, art, selected=False, cls=""):
    return (f'<button type="button" role="option" aria-selected="{str(selected).lower()}" class="st-tile {cls}" aria-label="{escape(name)}, {escape(note)}">{art}'
            f'<span class="st-tile__text"><span class="st-tile__name t-body">{escape(name)}</span><span class="st-tile__note t-note">{escape(note)}</span></span></button>')


def folder(name, note, state="open", kinds=(), selected=False, cls=""):
    return tile(name, note, folder_art(name, state, kinds), selected, f"st-tile--{state} {cls}".strip())


def tiles_in(title, tiles, act=""):
    """A group of tiles with its heading. Nothing when it has no tiles."""
    return f'<section class="st-group" aria-label="{title}"><div class="st-group__head"><h3 class="t-name">{title}</h3>{act}</div><div class="st-grid">{tiles}</div></section>' if tiles else ""


def desktop(note, kinds=(), selected=False):
    return tile("Desktop", note, desk_art(kinds), selected, "st-tile--desk")


def more(label, name="chevron.down"):
    return f'<button type="button" class="st-more" aria-label="{escape(label)}">{icon(name, 14)}</button>'


def file(name, kind, note, mark="tick", menu=True, hover=False):
    """mark: tick, off, gap (no checkbox, but its space is kept) or "" (none)."""
    lead = {"tick": f'<input class="st-file__check" type="checkbox" checked aria-label="Move {escape(name)}">',
            "off": f'<input class="st-file__check" type="checkbox" aria-label="Move {escape(name)}">',
            "gap": '<span class="st-file__gap"></span>'}.get(mark, "")
    body = (f'{lead}{pic(kind, 34, chr(99)+"lass=" + chr(34) + "st-file__pic" + chr(34))}'
            f'<span class="st-file__text"><span class="st-file__name t-body">{escape(name)}</span><span class="st-file__note t-note">{escape(note)}</span></span>')
    label = "Choose a folder for " + name
    # A click on the row selects it. The checkbox and the menu are targets of their own.
    inner = f'<div class="st-file__hit">{body}</div>{more(label) if menu else ""}'
    return f'<li class="st-file{" is-off" if mark == "off" else ""}{" is-selected" if hover else ""}">{inner}</li>'


def button(text, kind="", disabled=False):
    return f'<button type="button" class="st-btn{" st-btn--" + kind if kind else ""} t-body"{" disabled" if disabled else ""}>{text}</button>'


STEPS = ("Broad", "Balanced", "Specific")


ABOUT = ("One for each kind of file", "One for each subject", "Subjects split by file name")


def breadth(folders, value=1, thinking=False, off=False):
    """The heading of After, with the slider that changes the folders under it."""
    ticks = "".join(f'<span class="{"is-on" if i == value else ""}">{s}</span>' for i, s in enumerate(STEPS))
    return (f'<div class="st-after"><div class="st-after__text"><h3 class="t-name">After</h3><p class="t-note st-muted" role="status">{folders} folders</p>'
            f'<p class="t-note st-muted">{"Looking for more" if thinking else ABOUT[value]}</p></div>'
            f'<div class="st-breadth"><input type="range" min="0" max="2" step="1" value="{value}" aria-label="New folders" aria-valuetext="{STEPS[value]}. {ABOUT[value]}"{" disabled" if off else ""}>'
            f'<div class="st-breadth__marks" aria-hidden="true"><i></i><i></i><i></i></div><div class="st-breadth__steps t-note" aria-hidden="true">{ticks}</div></div></div>')


def before(note, folders, kinds, name="Desktop"):
    """The place as it is now: a larger pile than on the tile."""
    loose = "".join(f'<g transform="translate({x} {y}) rotate({r} 11 11)">{pic(k, 22)}</g>' for k, (x, y, r) in zip(kinds, PILE))
    return (f'<section class="st-now" aria-label="Now"><h3 class="t-name">Now</h3><div class="st-now__place"><svg class="st-now__art" aria-hidden="true" viewBox="0 0 124 96"><rect class="st-desk" width="124" height="96" rx="6"/>'
            f'<path class="st-desk-bar" d="M0 6a6 6 0 0 1 6-6h112a6 6 0 0 1 6 6v1H0z"/><rect class="st-desk-line" x=".5" y=".5" width="123" height="95" rx="5.500"/>{loose}</svg>'
            f'<div class="st-now__text"><span class="t-body">{escape(name)}</span><span class="t-note st-muted">{note}</span><span class="t-note st-muted">{folders}</span></div></div></section>')


def compare(now, heading, tiles):
    return f'<div class="st-compare">{now}<section class="st-group" aria-label="After">{heading}<div class="st-grid" role="listbox" aria-label="Folders after the sort">{tiles}</div></section></div>'


def panel(title, detail="", rows="", menu="", act="", foot=""):
    head = f'<div class="st-panel__head"><h2 class="t-name">{escape(title)}</h2>{menu}{f"<p class={chr(34)}t-note st-muted{chr(34)}>{escape(detail)}</p>" if detail else ""}</div>'
    lst = f'<ul class="st-panel__list">{rows}</ul>' if rows else '<div class="st-panel__list"></div>'
    return f'<aside class="st-panel" aria-label="{escape(title)}">{head}{f"<div class={chr(34)}st-panel__act{chr(34)}>{act}</div>" if act else ""}{lst}{foot}</aside>'


def group(name, note="", count="", ticks=""):
    """A heading in the list of all files. ticks: "" for no checkbox, or on."""
    box = f'<input class="st-file__check" type="checkbox" checked aria-label="Move all files to {escape(name)}">' if ticks else '<span class="st-file__gap"></span>'
    return f'<li class="st-panel__group">{box}<strong class="t-name">{escape(name)}</strong><span class="t-note st-muted">{count}</span><span class="t-note st-muted st-panel__why">{escape(note)}</span></li>'


def head(headline, detail="", problem=""):
    """A problem takes the place of the detail, so the tiles stay where they are."""
    second = notice(problem) if problem else f'<p class="t-body st-muted">{detail}</p>'
    return f'<header class="st-head"><h1 class="t-headline">{headline}</h1>{second}</header>'


def progress(done, total):
    return f'<progress class="st-progress" value="{done}" max="{total}" aria-label="Reading your files"></progress>'


def notice(text, act=""):
    return f'<div class="st-notice">{icon("exclamationmark.triangle", 16)}<span class="t-body">{text}</span>{act}</div>'


def check_switch():
    return '<span class="st-switch t-body" role="group" aria-label="Check"><span>Quick</span><span class="is-on">Full</span></span>'


def bar(left="", right=""):
    return f'<footer class="st-bar">{left}{"" if "st-progress" in left else "<span class=st-bar__gap></span>"}{right}</footer>'


def sidebar(places=(("Desktop", "menubar.dock.rectangle", False), ("Downloads", "arrow.down.circle", True)), current="Desktop", lights=True):
    rows = "".join(f'<li class="{"is-on" if name == current else ""}" role="option" aria-selected="{str(name == current).lower()}"{" aria-description='Auto-sort: On'" if auto else ""}>{icon(symbol)}<span>{escape(name)}</span>{icon("clock", 12) if auto else ""}</li>' for name, symbol, auto in places)
    dots = "<i></i><i></i><i></i>" if lights else ""
    return f'<nav class="st-side t-body"><div class="st-side__top">{dots}</div><p class="t-note st-muted">Tidy</p><ul role="listbox" aria-label="Folders to tidy">{rows}</ul><button type="button" class="st-side__add">{icon("plus")}Tidy Another Folder…</button></nav>'


def window(header, tiles, side, action, height=700):
    title = (f'<div class="st-title">{more("Hide Sidebar", "sidebar.left")}<b class="t-name">Desktop</b><span class="st-title__gap"></span>'
             + (f'{more("Auto-Sort", "clock")}{more("Add Folder", "folder.badge.plus")}<label class="st-search t-body">{icon("magnifyingglass", 14)}<input type="search" placeholder="Search Files" aria-label="Search Files"></label>' if tiles else "") + "</div>")
    grid = tiles if tiles.startswith('<div class="st-compare"') else f'<div class="st-groups" role="listbox" aria-label="Folders">{tiles}</div>' if tiles else ""
    split = f'<div class="st-split"><main class="st-main{"" if tiles else " st-main--alone"}">{header}{grid}</main>{side}</div>'
    return f'<div class="st-window" style="height: {height}px">{sidebar()}<div class="st-window__main">{title}{split}{action}</div></div>'
