"""Every card: (name, group, height, body). Files are made up."""
import json

from parts import *

# 25 files: 16 move, 9 stay.
MOVE = {
    "Money": [("December payslip.pdf", "pay", "A payslip for December with pay and deductions."), ("Phone bill.pdf", "report", "A monthly phone bill with a payment date.")],
    "Home": [("Boiler service.pdf", "report", "A report from a boiler service visit.")],
    "Work": [("Portfolio brief.rtf", "doc", "A client brief for a new portfolio website."), ("Team notes.md", "list", "Notes and actions from a team meeting."), ("Project plan.pdf", "doc", "A project plan with dates and tasks.")],
    "Legal": [],
    "Code": [("card.liquid", "code", "Sorted by file type"), ("error-log.txt", "log", "An error log from a web server.")],
    "Design": [("Homepage mockup.png", "mock", "A mockup of a shop home page."), ("Logo draft 3.png", "logo", "A logo made of two circles.")],
    "Photos": [("Beach.jpg", "beach", "A photo of a beach on a sunny day.")],
    "Videos": [("Screen recording 1.mov", "movie", "Sorted by file type")],
    "Installers and archives": [("Fonts.zip", "box", "Sorted by file type")],
}
MOVE |= {"Recipes": [("Sourdough.txt", "text", "A bread recipe with timings."), ("Lemon cake.md", "cake", "A recipe for a lemon cake.")],
         "Travel": [("Train tickets.pdf", "ticket", "Train tickets for a weekend trip.")]}
STAY = [("untitled.png", "grey", "Unsure. A grey landscape picture."), ("IMG_2041.jpg", "people", "Unsure. A photo of two people."), ("Rex.jpg", "dog", "Unsure. A photo of a dog outside."),
        ("Screenshot 1.png", "chat", "Unsure. A screenshot of a chat."), ("Screenshot 2.png", "chat", "Unsure. A screenshot of a chat."), ("notes-old.txt", "text", "Unsure. A short list of words."),
        ("Poem.txt", "text", "No folder fits. A short poem."), ("Export.mp4", "film", "Still changing"), ("blank.txt", "text", "Empty file")]
ALL = [f for fs in MOVE.values() for f in fs] + STAY
FOLDERS = ["Money", "Home", "Work", "Legal", "Code", "Design", "Photos"]


def n(count, word="file"):
    return f"{count} {word}" if count == 1 else f"{count} {word}s"


def kinds(fs):
    return [f[1] for f in fs][:3]


def rows(fs, mark="tick", menu=True):
    return "".join(file(a, b, c, mark, menu) for a, b, c in fs)


def folder_menu(name):
    return more(f"Options for {name}", "ellipsis")


SHOW_ALL = button("Show All")


# These are not on the disk in the examples. Stow has made the others.
NEW = ("Design", "Videos", "Installers and archives", "Recipes", "Travel")
CHOOSE = button("Choose…")


def new_folder(name, fs=(), selected=False, cls=""):
    return folder(name, f"New, {n(len(fs))}" if fs else "New, no files", "new", kinds(fs), selected, f'{"is-coming" if fs else ""} {cls}'.strip())


def after(moves, selected=""):
    """The folders that get files: the ones that are there, then the new ones."""
    there = "".join(folder(name, n(len(fs)), "open", kinds(fs), selected == name) for name, fs in moves.items() if fs and name not in NEW)
    return there + "".join(new_folder(name, fs, selected == name) for name, fs in moves.items() if fs and name in NEW)


NOW = before("25 loose files", "8 folders", [f[1] for f in ALL[::2]])


def dry_tiles(selected=""):
    return compare(NOW, breadth(10), desktop("9 stay", [f[1] for f in STAY[:6]], selected == "Desktop") + after(MOVE, selected))


ALL_PANEL = panel("All files", "", "".join(
    [group(name, "New folder" if name in NEW else "", len(fs), "on") + rows(fs) for name, fs in sorted(MOVE.items(), key=lambda m: m[0] in NEW) if fs]
    + [group("Stay on the Desktop", "", len(STAY)) + rows(STAY, "gap")]))
STAY_PANEL = panel("Stay on the Desktop", "Choose a folder for any you want to move.", rows(STAY, ""), SHOW_ALL)
WORK_PANEL = panel("Work", "", rows(MOVE["Work"]), SHOW_ALL + folder_menu("Work"))
PART_PANEL = panel("Work", "", "".join(file(a, b, c, "off" if i == 1 else "tick") for i, (a, b, c) in enumerate(MOVE["Work"])), SHOW_ALL + folder_menu("Work"))
DRY_HEAD = head("16 files would move", "Nothing has moved yet.")
QUICK_BAR = bar(button("Dry Run Again") + button("Check Contents"), button("Cancel") + button("Sort 16 Files", "primary"))
DRY_BAR = bar(button("Dry Run Again"), button("Cancel") + button("Sort 16 Files", "primary"))



def case(label, inner):
    return f'<figure class="st-case">{inner}<figcaption class="t-note">{label}</figcaption></figure>'


def row(*items):
    return f'<div class="st-row">{"".join(items)}</div>'


INSIDE = {"Money": 12, "Home": 4, "Work": 9, "Legal": 2, "Code": 7, "Design": 0, "Photos": 21}
FINDER = {"pdf": "PDF document", "rtf": "Rich text", "md": "Markdown text", "txt": "Plain text", "png": "PNG image", "jpg": "JPEG image",
          "mov": "QuickTime movie", "mp4": "MPEG-4 movie", "zip": "ZIP archive", "liquid": "Document"}


def unread(fs):
    return "".join(file(a, b, FINDER[a.rsplit(".", 1)[1]], "", False) for a, b, _ in sorted(fs, key=lambda f: f[0].lower()))


def start_tiles(note="25 files", loose=6, selected="Desktop"):
    there = "".join(folder(name, f"{INSIDE[name]} inside", "closed", (), selected == name) for name in FOLDERS if name not in NEW)
    own = "".join(folder(name, "Not used", "quiet") for name in ("Client Birch", "Invoices"))
    return tiles_in("On your Desktop", desktop(note, [f[1] for f in ALL[:loose]], selected == "Desktop") + there + own, CHOOSE)


START_BAR = bar("", check_switch() + button("Sort Now") + button("Dry Run", "primary"))
OFF_BAR = bar("", check_switch() + button("Sort Now", "", True) + button("Dry Run", "primary", True))
TIDY_PANEL = panel("On your Desktop", "No loose files.")

# Reading: Stow reads in name order, and has read 14 of 25.
BY_NAME = sorted(ALL, key=lambda f: f[0].lower())
SEEN = {f[0] for f in BY_NAME[:14]}
SO_FAR = {name: [f for f in fs if f[0] in SEEN] for name, fs in MOVE.items()}
NOTES = {a: c for a, b, c in STAY}
WAITING = [f for f in BY_NAME if not any(f in fs for fs in SO_FAR.values())]
read_tiles = compare(NOW, '<div class="st-after"><div class="st-after__text"><h3 class="t-name">After</h3><p class="t-note">&nbsp;</p><p class="t-note">&nbsp;</p></div></div>',
    desktop(n(len(WAITING)), [f[1] for f in WAITING[:6]], True) + after(SO_FAR))
READ_PANEL = panel("On your Desktop", "", "".join(
    file(a, b, NOTES[a] if a in SEEN else FINDER[a.rsplit(".", 1)[1]], "", False) for a, b, _ in WAITING))

LEFT = STAY
done_tiles = tiles_in("On your Desktop", desktop("9 left", [f[1] for f in LEFT[:6]], True)
    + "".join(folder(name, f"{len(fs)} moved", "closed") for name, fs in MOVE.items() if fs))

NEW_PANEL = panel("Recipes", "Stow makes this folder when you sort.", rows(MOVE["Recipes"]), SHOW_ALL + folder_menu("Recipes"))


def sheet(title, name, about, error="", remove=True, ok=True, images=False):
    note = f'<p class="t-note st-sheet__note st-error" id="e">{error}</p>' if error else '<p class="t-note st-sheet__note st-muted">Stow reads this to choose files, for example bills, invoices, receipts.</p>'
    return (f'<form class="st-sheet" aria-label="{title}"><h2 class="t-name">{title}</h2>'
            f'<label class="st-field"><span class="t-body">Name</span><input type="text" value="{name}"{" aria-invalid=true" if error else ""}></label>'
            f'<label class="st-field"><span class="t-body">What goes in it</span><textarea rows="2">{about}</textarea></label>'
            f'<label class="st-check"><input type="checkbox"{" checked" if images else ""}><span class="t-body">Only pictures</span></label>{note}'
            f'<div class="st-sheet__act">{button("Remove Folder…", "danger") if remove else ""}<span class="st-bar__gap"></span>{button("Cancel")}{button("Save" if remove else "Create", "primary", not ok)}</div></form>')


def your_folders(title, rows):
    items = "".join(f'<label class="st-check st-yours__row{"" if usable else " is-off"}"><input type="checkbox"{" checked" if on else ""}{"" if usable else " disabled"}><span><span class="t-body">{name}</span><span class="t-note st-muted">{line}</span></span></label>' for name, line, on, usable in rows)
    return (f'<form class="st-sheet" aria-label="{title}"><div><h2 class="t-name">{title}</h2><p class="t-body st-muted">Stow can put files into the folders you tick. It never moves, renames or deletes what is already in them.</p></div>'
            f'<div class="st-yours">{items}</div><div class="st-sheet__act"><span class="st-bar__gap"></span>{button("Cancel")}{button("Save", "primary")}</div></form>')


def folder_list(rows):
    items = "".join(f'<div class="st-yours__row"><span><span class="t-body">{name}</span><span class="t-note st-muted">{line}</span></span>{button("Edit…")}</div>' for name, line in rows)
    return (f'<div class="st-sheet" role="dialog" aria-label="Folder List"><div><h2 class="t-name">Folder List</h2><p class="t-body st-muted">Stow looks for files on these subjects, in every place. It makes a folder only when a file goes into it.</p></div>'
            f'<div class="st-yours">{items}</div><div class="st-sheet__act">{button("New Folder…")}<span class="st-bar__gap"></span>{button("Done", "primary")}</div></div>')


def put_back(title, stuck, back, count):
    def items(rows): return "".join(f'<div class="st-yours__row"><span><span class="t-body">{name}</span><span class="t-note st-muted">{line}</span></span></div>' for name, line in rows)
    lists = f'<h3 class="st-yours__row t-note st-muted">{n(len(stuck))} can’t go back</h3>{items(stuck)}<h3 class="st-yours__row t-note st-muted">{count} can go back</h3>' if stuck else ""
    return (f'<div class="st-sheet" role="dialog" aria-label="{title}"><div><h2 class="t-name">{title}</h2><p class="t-body st-muted">This undoes every sort here since you started. Files leave the folders, and the folders that Stow made go away when they are empty. Your edits and new names stay.</p></div>'
            f'<div class="st-yours">{lists}{items(back)}</div><div class="st-sheet__act"><span class="st-bar__gap"></span>{button("Cancel")}{button(f"Put {count.title()} Back", "primary")}</div></div>')


def menubar(symbol, count=""):
    return f'<span class="st-menubar t-body">{icon(symbol, 17)}{count}</span>'


def auto_form(rows, note):
    lines = "".join(f'<div class="t-body"><span>{a}</span><span class="st-muted">{b}</span></div>' for a, b in rows)
    return (f'<div class="st-form">{lines}<p class="t-note st-muted">{note}</p><hr><div class="t-body"><span>Open Stow at login is off</span><span class="st-muted">Open Settings…</span></div>'
            '<p class="t-note st-muted">Auto-sort works only while Stow is open. You can close its window.</p></div>')


def lines(pairs, note=""):
    return "".join(f'<div class="t-body"><span>{a}</span><span class="st-muted">{b}</span></div>' for a, b in pairs) + (f'<p class="t-note st-muted">{note}</p>' if note else "")


WELCOME = ('<div class="st-form" style="text-align: center"><h2 class="t-headline">Welcome to Stow</h2>'
           + "".join(f'<p style="text-align: left"><strong class="t-name">{a}</strong><br><span class="t-body st-muted">{b}</span></p>' for a, b in (
               ("Sorts loose files into folders", "Stow looks at the files on your Desktop and chooses a folder for each one."),
               ("Nothing moves until you say so", "A dry run shows the result first. You can put every file back later."),
               ("Your files stay on this Mac", "Apple's on-device model reads them. No account, no tracking, and nothing is sent anywhere.")))
           + button("Continue", "primary") + '<p class="t-note st-muted">macOS will ask if Stow may use your Desktop folder.</p></div>')
SETTINGS = ('<div class="st-form">' + lines([("Open Stow at login", "Off"), ("Notify me when auto-sort moves files", "On")], "Auto-sort works only while Stow is open. You can close its window.")
            + "<hr>" + lines([("Install the stowctl command", "Off"), ("Add the short name stow", "Off")], "Terminal, Claude and Codex can use it to ask Stow to sort.")
            + "<hr>" + lines([("Everything Stow did", "Show Log in Finder")]) + "</div>")
HELP = ('<div class="st-form">' + "<hr>".join(f'<p><strong class="t-name">{a}</strong><br><span class="t-body st-muted">{b}</span></p>' for a, b in (
    ("Sort your files", "Choose Dry Run to see where each file would go. Nothing moves."),
    ("Put files back", "Undo puts back the last sort. Recent Sorts, in the File menu, has the last 10 sorts. Put Everything Back undoes all that Stow did in a folder."))) + "</div>")

PLACE_MENU = '<ul class="st-menu t-body"><li><span>Show in Finder</span></li><li><span>Put Everything Back…</span></li><hr><li><span>Stop Tidying Downloads</span></li></ul>'
MENU = ('<ul class="st-menu t-body"><li><span>Open Stow</span></li><hr>'
        '<li class="is-on"><span>December payslip.pdf to Money</span>›</li><li><span>Team notes.md to Work</span>›</li><li><span>Poem.txt, unsure</span>›</li><hr>'
        '<li><span>Recent Sorts</span>›</li><hr><li><span>Settings…</span></li><li><span>Quit Stow</span></li></ul>')
CHOICES = '<ul class="st-menu t-body"><li class="is-on"><span>Move to Money</span></li><li><span>Leave on Desktop</span></li><hr><li><span>Show in Finder</span></li></ul>'

PLAY_FOLDER = (f'<span class="st-tile__art st-play"><svg aria-hidden="true" viewBox="0 0 96 72"><path class="st-back" d="{BACK}"/>'
               f'<g class="st-peek"><g transform="translate(13 0) rotate(-6 19 19)">{pic("pay", 38)}</g><g transform="translate(45 2) rotate(5 19 19)">{pic("report", 38)}</g></g>'
               f'<rect class="st-front" width="96" rx="5"/><g class="st-mark"><g transform="translate(38 42)">{icon("banknote", 20)}</g></g></svg></span>')
PLAY = (f'<div class="st-row" style="align-items: center"><div class="st-tile" style="width: var(--tile-min)">{PLAY_FOLDER}<span class="st-tile__text"><span class="st-tile__name t-body">Money</span>'
        '<span class="st-tile__note t-note" id="note">2 files</span></span></div><button type="button" class="st-btn t-body" id="go">Sort</button></div>'
        '<script>const f = document.querySelector(".st-play"), b = document.getElementById("go"), t = document.getElementById("note");\n'
        'b.addEventListener("click", () => { const done = f.classList.toggle("is-done"); b.textContent = done ? "Show Again" : "Sort"; t.textContent = done ? "2 moved" : "2 files"; });</script>')

USED = [("banknote", "Money"), ("house", "Home"), ("briefcase", "Work"), ("building.columns", "Legal"), ("chevron.left.forwardslash.chevron.right", "Code"),
        ("paintbrush", "Design"), ("photo", "Photos"), ("film", "Videos"), ("waveform", "Audio"), ("shippingbox", "Installers and archives"),
        ("doc.text", "Documents"), ("plus", "Tidy another folder"), ("folder.badge.plus", "Add Folder"), ("clock", "Auto-Sort"), ("magnifyingglass", "Search"), ("sidebar.left", "Show or hide the sidebar"), ("menubar.dock.rectangle", "Desktop in the sidebar"), ("arrow.down.circle", "Downloads in the sidebar"), ("folder", "Any other place"), ("chevron.down", "Choose a folder"), ("ellipsis", "Options for a folder"),
        ("exclamationmark.triangle", "A problem"), ("tray", "Menu bar, nothing waiting"), ("tray.full", "Menu bar, files waiting")]

COVER = """<!-- blocks: folder-back, folder-front, action, desk, quiet-front as folder silhouettes
     arrangement: a staggered stack that bleeds off the right edge, back to front, like folders in a drawer
     pattern: the folder silhouette itself, because Stow's one idea is a file going into a folder
     scales: the 96 by 72 folder picture times 2 to 4, corners from its 5px radius -->
<style>
  .cover { position: relative; height: 288px; overflow: hidden; }
  .cover svg { position: absolute; left: 480px; top: 0; }
  .cover div { position: absolute; left: var(--space-5); bottom: var(--space-5); max-width: 440px; }
  .cover strong { display: block; font-size: 112px; line-height: 0.95; letter-spacing: -0.04em; font-weight: 700; }
  .cover p { margin-top: var(--space-3); font-size: 14px; line-height: 20px; }
  .a { fill: var(--folder-back); } .b { fill: var(--folder-front); } .c { fill: var(--action); } .d { fill: var(--desk); } .e { fill: var(--quiet-front); }
</style>
<div class="cover"><svg width="480" height="288" viewBox="0 0 480 288" aria-hidden="true">
<g transform="translate(24 14) scale(2.500)"><path class="d" d="BACK"/></g>
<g transform="translate(250 -20) scale(3)"><path class="e" d="BACK"/></g>
<g transform="translate(120 74) scale(3)"><path class="c" d="BACK"/></g>
<g transform="translate(286 128) scale(2.500)"><path class="a" d="BACK"/></g>
<g transform="translate(44 176) scale(3.500)"><path class="b" d="BACK"/></g>
</svg><div><strong>Stow</strong><p class="st-muted">Stow keeps your Desktop tidy, on your Mac.</p></div></div>""".replace("BACK", BACK)

# The slider, live: the same 24 files in a place with no folders yet, at each step.
def _f(name, kind, note): return (name, kind, note)


_PAYSLIPS = [_f("December payslip.pdf", "pay", "A payslip for December."), _f("October payslip.pdf", "pay", "A payslip for October.")]
_BILLS = [_f("Phone bill.pdf", "report", "A monthly phone bill."), _f("Water bill.pdf", "report", "A water bill for the autumn.")]
_BRIEFS = [_f("Portfolio brief.rtf", "doc", "A brief for a portfolio website."), _f("Logo brief.rtf", "doc", "A brief for a new logo.")]
_NOTES = [_f("Team notes.md", "list", "Notes from a team meeting."), _f("Kickoff notes.md", "list", "Notes from the first meeting.")]
_PLAN = [_f("Project plan.pdf", "doc", "A project plan with dates.")]
_MOCKUPS = [_f("Homepage mockup.png", "mock", "A mockup of a home page."), _f("Cart mockup.png", "mock", "A mockup of a cart page.")]
_LOGOS = [_f("Logo draft 3.png", "logo", "A logo made of two circles."), _f("Logo draft 4.png", "logo", "A logo made of two circles.")]
_PHOTOS = [_f("Beach.jpg", "beach", "A photo of a beach."), _f("Rex.jpg", "dog", "A photo of a dog outside.")]
_RECIPES = [_f("Bread recipe.txt", "text", "A bread recipe."), _f("Lemon cake recipe.md", "cake", "A recipe for a lemon cake.")]
_SHOTS = [_f("Screenshot 1.png", "chat", "Unsure. A screenshot of a chat."), _f("Screenshot 2.png", "chat", "Unsure. A screenshot of a chat.")]
_CODE = [_f("card.liquid", "code", "Sorted by file type"), _f("theme.js", "code", "Sorted by file type")]
_VIDEOS = [_f("Screen recording 1.mov", "movie", "Sorted by file type")]
_ZIPS = [_f("Fonts.zip", "box", "Sorted by file type")]
_GREY = [_f("untitled.png", "grey", "Unsure. A grey landscape picture.")]
LIVE = [{"Code": _CODE, "Installers and archives": _ZIPS, "Documents": _PAYSLIPS + _BILLS + _BRIEFS + _NOTES + _PLAN + _RECIPES, "Pictures": _MOCKUPS + _LOGOS + _PHOTOS + _SHOTS + _GREY, "Videos and audio": _VIDEOS},
        {"Money": _PAYSLIPS + _BILLS, "Work": _BRIEFS + _NOTES + _PLAN, "Code": _CODE, "Design": _MOCKUPS + _LOGOS, "Photos": _PHOTOS, "Installers and archives": _ZIPS, "Videos": _VIDEOS, "Recipes": _RECIPES},
        {"Work": _PLAN, "Code": _CODE, "Photos": _PHOTOS, "Installers and archives": _ZIPS, "Bills": _BILLS, "Briefs": _BRIEFS, "Logos": _LOGOS, "Mockups": _MOCKUPS, "Notes": _NOTES, "Payslips": _PAYSLIPS, "Recipes": _RECIPES, "Screenshots": _SHOTS, "Videos": _VIDEOS}]
LIVE_ALL = [f for fs in LIVE[0].values() for f in fs]


def live_step(step, moves):
    placed = [f for fs in moves.values() for f in fs]
    rest = [f for f in LIVE_ALL if f not in placed]
    known = lambda f: (f[0], f[1], f[2].removeprefix("Unsure. "))
    listed = "".join(group(name, "New folder", len(fs), "on") + rows([known(f) for f in fs]) for name, fs in moves.items())
    stay = (group("Stay on the Desktop", "", len(rest)) + rows(rest, "gap")) if rest else ""
    return {"count": len(placed), "folders": f"{len(moves)} folders", "about": ABOUT[step], "desk": desktop(f"{len(rest)} stay{'s' if len(rest) == 1 else ''}" if rest else "No files", [f[1] for f in rest[:6]]),
            "tiles": {name: new_folder(name, fs) for name, fs in moves.items()}, "list": listed + stay}


LIVE_STEPS = [live_step(i, x) for i, x in enumerate(LIVE)]
LIVE_HEAD = head(f'{LIVE_STEPS[1]["count"]} files would move', "Nothing has moved yet.")
LIVE_BAR = bar(button("Dry Run Again"), button("Cancel") + button(f'Sort {LIVE_STEPS[1]["count"]} Files', "primary"))
LIVE_PANEL = panel("All files", "", " ")
LIVE_TILES = compare(before(f"{len(LIVE_ALL)} loose files", "&nbsp;", [f[1] for f in LIVE_ALL[::2]]), breadth(len(LIVE[1])), "")
LIVE_JS = """<script>
const STEPS = DATA, NAMES = ["Broad", "Balanced", "Specific"];
const grid = document.querySelector(".st-grid"), list = document.querySelector(".st-panel__list"), slider = document.querySelector(".st-breadth input");
const lines = document.querySelectorAll(".st-after__text p"), marks = document.querySelectorAll(".st-breadth__steps span");
const headline = document.querySelector(".t-headline"), sort = document.querySelector(".st-bar .st-btn--primary");
let shown = null;
const make = html => { const t = document.createElement("template"); t.innerHTML = html; return t.content.firstElementChild; };
function show(step) {
  const next = STEPS[step]; let i = 0;
  const tiles = Object.entries(next.tiles).map(([name, html]) => {
    const t = make(html);
    if (shown && !shown.has(name)) { t.classList.add("is-new"); t.style.setProperty("--i", i++); }
    return t;
  });
  grid.replaceChildren(make(next.desk), ...tiles);
  shown = new Set(Object.keys(next.tiles));
  list.innerHTML = next.list; list.scrollTop = 0;
  lines[0].textContent = next.folders; lines[1].textContent = next.about;
  headline.textContent = `${next.count} files would move`; sort.textContent = `Sort ${next.count} Files`;
  slider.setAttribute("aria-valuetext", `${NAMES[step]}. ${next.about}`);
  marks.forEach((m, k) => m.classList.toggle("is-on", k === step));
}
slider.addEventListener("input", () => show(+slider.value));
show(1);
</script>""".replace("DATA", json.dumps(LIVE_STEPS).replace("</", "<\\/"))

CARDS = [
    ("Cover", "", 288, COVER),
    # Signature
    ("FolderTile", "Signature", 700, row(
        case("Start", folder("Money", "12 inside", "closed")), case("Files go in", folder("Photos", "1 file", "open", ["beach"])),
        case("Two files", folder("Code", "2 files", "open", ["code", "log"])), case("Three or more", folder("Work", "14 files", "open", ["doc", "list", "doc"])),
        case("New, files go in", new_folder("Design", MOVE["Design"])), case("New, no symbol of its own", new_folder("Recipes", MOVE["Recipes"])), case("New, all its files taken out", new_folder("Design")), case("Selected, all its files taken out", folder("Legal", "Nothing new", "quiet", (), True)), case("Yours, not used", folder("Client Birch", "Not used", "quiet")),
        case("Pointer over it", folder("Home", "1 file", "open", ["report"], cls="is-hover")), case("Selected", folder("Design", "2 files", "open", ["mock", "logo"], True)),
        case("Keyboard focus", folder("Videos", "1 file", "open", ["movie"], True, "is-focus")), case("Long name", folder("Installers and archives", "1 file", "open", ["box"])),
        case("One file unticked", folder("Work", "2 of 3 files", "open", ["doc", "list", "doc"])), case("Your own folder", folder("Garden", "3 inside", "closed")), case("After a sort", folder("Money", "2 moved", "closed")))),
    ("DesktopTile", "Signature", 270, row(case("Before a sort, under Now", NOW), 
        case("Start", desktop("25 files", [f[1] for f in ALL[:6]])), case("Reading", desktop(n(len(WAITING)), [f[1] for f in WAITING[:6]])),
        case("Dry run, selected", desktop("9 stay", [f[1] for f in STAY[:6]], True)), case("Two left", desktop("2 left", ["grey", "people"])), case("Tidy", desktop("No files")))),
    ("SidePanel", "Signature", 1170, '<div class="st-row" style="gap: var(--space-5) var(--space-2)">' + "".join((
        case("Every file, after a dry run", f'<div style="height: 330px; display: flex">{ALL_PANEL}</div>'),
        case("A folder, one file unticked", f'<div style="height: 330px; display: flex">{PART_PANEL}</div>'),
        case("A new folder", f'<div style="height: 330px; display: flex">{NEW_PANEL}</div>'),
        case("The Desktop in a dry run", f'<div style="height: 330px; display: flex">{STAY_PANEL}</div>'),
        case("A folder at the start", '<div style="height: 330px; display: flex">' + panel("Money", "Takes bills, invoices, receipts, payslips, bank and tax papers.", menu=folder_menu("Money")) + "</div>"),
        case("After a sort", '<div style="height: 330px; display: flex">' + panel("Work", "", rows(MOVE["Work"], "", False), folder_menu("Work")) + "</div>"),
        case("A folder while Stow reads", '<div style="height: 330px; display: flex">' + panel("Code", "", rows(MOVE["Code"], "", False)) + "</div>"),
        case("After a sort, the Desktop", '<div style="height: 330px; display: flex">' + panel("Left on the Desktop", "", rows(LEFT, "", False)) + "</div>"),
        case("Nothing new", '<div style="height: 330px; display: flex">' + panel("Legal", "No files for this folder.", menu=folder_menu("Legal")) + "</div>"))) + "</div>"),
    ("FileRow", "Signature", 370, '<div class="st-panel" style="width: 300px; padding: var(--space-2) var(--space-4)"><ul>'
        + file("December payslip.pdf", "pay", "A payslip for December with pay and deductions.") + file("Team notes.md", "list", "Notes and actions from a team meeting.", "off", hover=True)
        + file("card.liquid", "code", "Sorted by file type") + file("untitled.png", "grey", "Unsure. A grey landscape picture.", "")
        + file("Portfolio brief with a very long name.docx", "doc", "A client brief for a new portfolio website that sells hand made ceramic cups, bowls and vases.") + file("Beach.jpg", "beach", "A photo of a beach on a sunny day.", "", False) + "</ul></div>"),
    # Parts
    ("Headline", "Parts", 360, '<div style="display: grid; gap: var(--space-5)">' + head("25 files on your Desktop", "Stow leaves your own folders alone.")
        + head("Reading your files", "14 of 25") + head("Reading file names", "14 of 25") + DRY_HEAD + head("16 files would move", "Checked by name. Nothing has moved yet.") + head("Moved 16 files", "They are in their folders on your Desktop.") + head("No files moved", problem="Team notes.md is no longer there, or another file has taken its place.") + "</div>"),
    ("ActionBar", "Parts", 315, "".join((START_BAR, bar(progress(14, 25), button("Cancel")), DRY_BAR, QUICK_BAR, bar(button("Show in Finder"), button("Undo") + button("Done", "primary"))))),
    ("BreadthSlider", "Parts", 270, row(*(case(t, f'<div style="width: 400px">{breadth(k, i, th)}</div>') for t, k, i, th in (("Broad", 5, 0, False), ("Balanced, the default", 8, 1, False), ("Specific", 12, 2, False), ("While the model looks for more", 7, 1, True))))),
    ("FolderList", "Parts", 480, row(folder_list((("Money", "bills, invoices, receipts, payslips, bank and tax papers"), ("Home", "tenancy, repairs, utilities, insurance, furniture"), ("Work", "client briefs, contracts, project specs, meeting notes, CVs"),
        ("Design", "mockups, logos, screenshots of an app or website design"), ("Photos", "camera photos of people, places, pets or food"))))),
    ("Notice", "Parts", 116, '<div style="display: grid; gap: var(--space-3)">' + notice("Apple Intelligence is turned off. Stow can still sort by type.")
        + notice("Team notes.md is no longer there, or another file has taken its place.") + notice("folders.json has a mistake in it. Fix it, then open this window again.") + "</div>"),
    ("FolderSheet", "Parts", 380, row(sheet("Edit Folder", "Money", "bills, invoices, receipts, payslips, bank and tax papers"),
        sheet("New Folder", "money", "invoices", "You already have a folder with this name.", False, False))),
    ("YourFolders", "Parts", 440, row(your_folders("Folders on Your Desktop", (("Client Birch", "6 inside", False, True), ("Invoices", "Takes invoices, hosting bills", True, True),
        ("Old stuff", "Empty", False, True), ("Website", "A code project", False, False), ("Work", "Looking at the names in it", True, True))))),
    ("PutBackAll", "Parts", 520, row(put_back("Put everything back on your Desktop?", (("Lease.pdf", "It is now in Documents."),),
        (("December payslip.pdf", "In Money"), ("Passport.pdf", "In Legal. It was scan0003.pdf"), ("Phone bill.pdf", "In Taxes, where you moved it")), "3 files"))),
    ("Sidebar", "Parts", 350, row('<div style="height: 280px; display: flex">' + sidebar() + "</div>", case("The menu of a place", PLACE_MENU))),
    ("AutoSort", "Parts", 300, row(auto_form([("Auto-sort Desktop", "When a file arrives")], "Stow moves a new file when nothing has changed it for 10 minutes. Files it is unsure about wait in the menu bar."),
        auto_form([("Auto-sort Downloads", "On a schedule"), ("Repeat", "Friday"), ("Time", "18:00"), ("Include older files", "Off")], "If your Mac is asleep or Stow is closed, it sorts when it can. Files it is unsure about wait in the menu bar."))),
    ("MenuBar", "Parts", 295, row(case("Files waiting", menubar("tray.full", "3")), case("Nothing waiting", menubar("tray")), case("A problem", menubar("exclamationmark.triangle")), MENU, CHOICES)),
    ("SmallWindows", "Parts", 540, row(case("Welcome, in the main window", WELCOME), case("Settings", SETTINGS), case("Help, two of eight topics", HELP))),
    ("Buttons", "Parts", 80, row(button("Dry Run", "primary"), button("Sort Now"), button("Remove Folder…", "danger"), button("Dry Run", "primary", True), more("Options", "ellipsis"), more("Choose a folder"))),
    ("Motion", "Parts", 180, PLAY),
    ("Symbols", "Parts", 420, '<ul class="st-symbols">' + "".join(f'<li>{icon(a, 22)}<span class="t-note">{b}<br><span class="st-muted">{a}</span></span></li>' for a, b in USED) + "</ul>"),
    # Screens
    ("ScreenStart", "Screens", 700, window(head("25 files on your Desktop", "Stow leaves your own folders alone."), start_tiles(), panel("On your Desktop", "", unread(ALL)), START_BAR), 1120),
    ("ScreenReading", "Screens", 700, window(head("Reading your files", "14 of 25"), read_tiles, READ_PANEL, bar(progress(14, 25), button("Cancel"))), 1120),
    ("ScreenDryRun", "Screens", 700, window(DRY_HEAD, dry_tiles(), ALL_PANEL, DRY_BAR), 1120),
    ("ScreenFolder", "Screens", 700, window(DRY_HEAD, dry_tiles("Work"), WORK_PANEL, DRY_BAR), 1120),
    ("ScreenSlider", "Screens", 700, window(LIVE_HEAD, LIVE_TILES, LIVE_PANEL, LIVE_BAR) + LIVE_JS, 1120),
    ("ScreenSorted", "Screens", 700, window(head("Moved 16 files", "They are in their folders on your Desktop."), done_tiles, panel("Left on the Desktop", "", rows(LEFT, "", False)), bar(button("Show in Finder"), button("Undo") + button("Done", "primary"))), 1120),
    ("ScreenTidy", "Screens", 700, window(head("Your Desktop is tidy", "Stow leaves your own folders alone."), start_tiles("No files", 0), TIDY_PANEL, OFF_BAR), 1120),
    ("ScreenNotice", "Screens", 700, window(head("25 files on your Desktop", problem="Apple Intelligence is turned off. Stow can still sort by type."), start_tiles(), panel("On your Desktop", "", unread(ALL)), START_BAR), 1120),
    ("ScreenNoAccess", "Screens", 700, window(desk_art() + head("Stow can’t read your Desktop", "Turn on Desktop Folder for Stow in Privacy & Security. Stow looks again when you come back.") + button("Open Privacy Settings", "primary"), "", "", ""), 1120),
    ("ScreenSmall", "Screens", 480, window(DRY_HEAD, dry_tiles(), ALL_PANEL, DRY_BAR, 480), 900),
]
