#!/bin/sh

# Simple rewrite of https://github.com/sentriz/cliphist in sqlite3. Images are not supported (not sure if I want to implement it)

dbpath="${CLIPHIST_DB_PATH:-${XDG_RUNTIME_DIR}/cliphist.db}"
max_items="${CLIPHIST_MAX_ITEMS:-750}"
preview_width="${CLIPHIST_PREVIEW_WIDTH:-100}"

create_tmpfile() {
    tmpfile="$(mktemp "${XDG_RUNTIME_DIR}/cliphist.XXXXXX")"
    trap 'rm -f -- "${tmpfile}"' EXIT
}

store() {
    # See man wl-paste
    [ "${CLIPBOARD_STATE}" = "data" ] || exit 0

    create_tmpfile
    cat > "${tmpfile}"
    size="$(wc -c < "${tmpfile}")"
    [ "${size}" -gt 0 ] || exit 0

    sqlite3 "$dbpath" 'CREATE TABLE IF NOT EXISTS clipboard(content TEXT UNIQUE, date INTEGER)'
    # readfile() returns blob, we want text
    sqlite3 "$dbpath" "INSERT OR REPLACE INTO clipboard VALUES(cast(readfile('$tmpfile') AS text), unixepoch())"
    sqlite3 "$dbpath" "DELETE FROM clipboard WHERE rowid NOT IN (SELECT rowid FROM clipboard ORDER BY date DESC LIMIT $max_items)"
}

list() {
    # replace tabs and newlines with spaces in preview to not to break tools such as fuzzel or rofi
    sqlite3 -list "$dbpath" "SELECT concat(rowid, char(9), ltrim(replace(replace(substr(content, 1, $preview_width), char(10), ' '), char(9), ' '))) FROM clipboard ORDER BY date DESC"
}

decode(){
    rowid="$(cut -f1)"
    # sqlite3 adds a newline in the output. So we convert the output to hex (and \n would be AFTER the hex value), and then ignore it by decoding the hex value back (basenc will skip the trailing \n)
    sqlite3 "$dbpath" "SELECT hex(content) FROM clipboard WHERE rowid = ${rowid}" | basenc --base16 -d
}

delete(){
    rowid="$(cut -f1)"
    sqlite3 "$dbpath" "DELETE FROM clipboard WHERE rowid = ${rowid}"
}

wipe() {
    sqlite3 "$dbpath" 'DELETE FROM clipboard'
    sqlite3 "$dbpath" 'VACUUM'
}

help() {
cat << EOF
cliphist-sqlite3 - rewrite of https://github.com/sentriz/cliphist in sqlite3

TL;DR

  Run as a background process:

  wl-paste --type text --watch cliphist-sqlite3 store

  To select a clipboard history entry, run:

  cliphist-sqlite3 list | fuzzel -d --with-nth 2 --width 60 --no-sort --mesg "Clipboard history" | cliphist-sqlite3 decode | wl-copy
  OR
  cliphist-sqlite3 list | rofi -dmenu -display-columns 2 | cliphist-sqlite3 decode | wl-copy
  OR
  fzf -d $'\t' --with-nth 2
  You can use any dmenu-compatible tool you like

Usage: cliphist-sqlite3 [command]
  Commands are:

  store - meant to be launched as follows:

    wl-paste --type text --watch cliphist-sqlite3 store

    This will listen for changes on your primary clipboard and write them to the database.
    Duplicates are not saved, instead their "date" field is updated so they become the most recent.
    Also removes old entries (configurable by CLIPHIST_MAX_ITEMS variable).
    WARNING: The script does not support images, so please make sure to run wl-paste with --type text !!!

  list - list history entries, ordered by the most recent. The output format is ENTRY_ID + TAB + content.
    Tabs and newlines are replaced with spaces. Only the first CLIPHIST_PREVIEW_WIDTH characters of each entry are shown.

  decode - read stdin, split it by TAB, take the first field as entry ID, and output the content of this entry unmodified
    Meant to be used as follows:

    cliphist-sqlite3 list | YOUR_DMENU_TOOL | cliphist-sqlite3 decode | wl-copy

  delete - same as decode, but silently delete the entry with the given entry ID.

  wipe - delete all entries, run VACUUM on the database.


Environment variables

  CLIPHIST_DB_PATH       - sqlite3 database path. Default is \${XDG_RUNTIME_DIR}/cliphist.db
  CLIPHIST_MAX_ITEMS     - maximum number of items to store. Default is 750. Items are removed on the "store" operation. Set to -1 to disable the limit.
  CLIPHIST_PREVIEW_WIDTH - maximum number of characters to preview. Default is 100.

EOF
}

case "$1" in
    store)
        store;;
    list)
        list;;
    decode)
        decode;;
    delete)
        delete;;
    wipe)
        wipe;;
    *)
        help;;
esac
