"""The one source of every value. build.py writes project/tokens.json from it."""


def c(name, light, dark, usage):
    return {"name": name, "value": {"light": light, "dark": dark}, "usage": usage}


# For Increase Contrast in System Settings: light, dark. The other colours stay.
MORE_CONTRAST = {
    "muted": ("#3c3c43", "#dcdce2"),
    "warn-ink": ("#5c3600", "#ffdfa3"),
    "danger-ink": ("#8a1009", "#ffc4be"),
    "folder-back": ("#1f5fae", "#3f86d9"),
    "folder-ink": ("#03162e", "#020a14"),
    "quiet-back": ("#6f879f", "#7e93aa"),
    "quiet-ink": ("#1b2835", "#ffffff"),
    "desk-line": ("#2f5680", "#c5daf0"),
}


def v(name, value, usage):
    return {"name": name, "value": value, "usage": usage}


def style(name, size, line, weight, usage, spacing="0"):
    return {"name": name, "fontSize": size, "lineHeight": line, "fontWeight": weight, "letterSpacing": spacing, "usage": usage}


TOKENS = {
    "name": "Stow",
    "version": 1,
    "color": {
        "themes": [{"id": "light", "name": "Light"}, {"id": "dark", "name": "Dark"}],
        "tokens": [
            c("ground", "#f4f4f6", "#1b1b1d", "The window behind the tiles, the title bar and the action bar."),
            c("surface", "#ffffff", "#29292c", "The side panel, sheets, menus and standard buttons."),
            c("line", "#dcdce1", "#404045", "Dividers: the panel edge, the action bar, menu groups. Never carries meaning."),
            c("control-line", "#8a8a93", "#8a8a93", "The edge of a field, a checkbox or a standard button. 3:1 on ground and surface."),
            c("ink", "#1c1c1f", "#f4f4f6", "Headlines, names and button labels."),
            c("muted", "#5f5f67", "#ababb3", "Captions, descriptions, notes, and the dashed edge of a new folder with no files."),
            c("action", "#0a64d0", "#1f6fd6", "Fill of the one primary button, a ticked checkbox, the slider and the selected name. In the app this is the accent colour chosen in System Settings."),
            c("on-action", "#ffffff", "#ffffff", "Text and ticks on action."),
            c("focus", "#0a64d0", "#7db5ff", "The keyboard focus ring."),
            c("hover", "#e9eaee", "#252529", "A tile, or a file row that you can click, under the pointer."),
            c("select", "#dfebfa", "#23354b", "The tile that the side panel shows."),
            c("warn-ink", "#8a5200", "#f2c678", "The warning symbol. Always beside words in ink."),
            c("danger-ink", "#b3261e", "#ff9a91", "The error under a field, and the label of Remove Folder."),
            c("folder-back", "#3f86d9", "#2c66ad", "Back of a folder, with its tab."),
            c("folder-front", "#74adee", "#5c98de", "Front of a folder."),
            c("folder-ink", "#0b3a75", "#0a2342", "The symbol on the front of a folder."),
            c("quiet-back", "#a9bdd3", "#3d4b5c", "Back of a folder that gets nothing in this run."),
            c("quiet-front", "#c6d5e5", "#4f6075", "Front of a folder that gets nothing in this run."),
            c("quiet-ink", "#3f5368", "#d3deea", "The symbol on a quiet folder."),
            c("desk", "#c5daf0", "#30465f", "The Desktop picture on the Desktop tile."),
            c("desk-line", "#5f86b0", "#7d9cc0", "The edge of the Desktop picture, so it shows on a selected tile."),
            c("desk-bar", "#9fbcdb", "#48627f", "The bar along the top of the Desktop picture."),
        ],
    },
    "type": {
        "fonts": [],
        "families": {"system": "-apple-system, BlinkMacSystemFont, \"SF Pro Text\", system-ui, sans-serif"},
        "groups": [{
            "name": "Text", "family": "system",
            "styles": [
                style("t-headline", "22px", "28px", 700, "The one sentence at the top of the window. SwiftUI .title.bold().", "-0.01em"),
                style("t-name", "13px", "17px", 600, "Folder names, and the title of the side panel and of a sheet. SwiftUI .headline."),
                style("t-body", "13px", "17px", 400, "File names, buttons, details, menus. SwiftUI .body."),
                style("t-note", "11px", "14px", 400, "Captions, what a file is, why it stays. SwiftUI .subheadline."),
            ],
        }],
    },
    "spacing": {"tokens": [
        v("space-1", "4px", "Between a name and its caption. Between tiles."),
        v("space-2", "8px", "Inside a tile, between buttons, between a checkbox and a picture."),
        v("space-3", "12px", "Between groups in the side panel. Above and below the action bar."),
        v("space-4", "16px", "Padding of the side panel."),
        v("space-5", "20px", "Padding of the window and of sheets."),
    ]},
    "radius": {"tokens": [
        v("radius-sm", "5px", "The selected name, folder corners, a row under the pointer, fields."),
        v("radius-md", "7px", "Buttons in the previews. The app uses the native shape."),
        v("radius-lg", "12px", "Tiles, sheets, menus."),
    ]},
    "size": {"tokens": [
        v("tile-min", "124px", "Narrowest a tile can be. Columns are equal and as many as fit."),
        v("art-w", "96px", "Width of the folder and Desktop pictures."),
        v("art-h", "72px", "Height of the folder and Desktop pictures."),
        v("pile-w", "124px", "Width of the picture of the place before a sort."),
        v("pile-h", "96px", "Height of that picture."),
        v("side-by-side", "540px", "Narrower than this, Now stands above After."),
        v("slider-w", "196px", "Width of the slider beside After."),
        v("peek", "38px", "A file preview that shows above the front of a folder."),
        v("thumb", "34px", "A file preview in the side panel."),
        v("sidebar-w", "184px", "Width of the sidebar when the window opens, and the narrowest it can be. You can drag its edge, up to 280."),
        v("panel-w", "340px", "Width of the side panel when the window opens, and the narrowest it can be. You can drag its edge, up to 560."),
        v("row-h", "40px", "Height of a file row."),
        v("bar-h", "52px", "Height of the action bar. The title bar is as high, but macOS sets that."),
        v("control", "28px", "Height of a button in the previews. The app uses controlSize(.large)."),
        v("hit", "24px", "Smallest thing to click, in both directions."),
    ]},
    "duration": {"tokens": [
        v("dur-fast", "120ms", "Hover, selection and pressed looks."),
        v("dur-step", "60ms", "The wait between one new folder and the next."),
        v("dur-move", "260ms", "A file goes into a folder. A folder opens or closes."),
    ]},
    "easing": {"tokens": [
        v("ease-out", "cubic-bezier(0.2, 0.8, 0.2, 1)", "Every movement. It starts fast and settles without a bounce."),
    ]},
}
