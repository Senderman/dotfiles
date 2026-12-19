#!/bin/sh

# Simple rewrite of https://github.com/sentriz/cliphist in sqlite3. Images are not supported (not sure if I want to implement it)

dbpath="${XDG_RUNTIME_DIR}/cliphist.db"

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
    sqlite3 "$dbpath" "INSERT OR REPLACE INTO clipboard VALUES(readfile('$tmpfile'), unixepoch())"
}

list() {
    # replace tabs and newlines with spaces in preview to not to break tools such as fuzzel. Also we cast blob content to text before substr to substr by chars, not bytes
    sqlite3 -list "$dbpath" "SELECT concat(rowid, char(9), ltrim(replace(replace(substr(cast(content as text), 1, 300), char(10), ' '), char(9), ' '))) FROM clipboard ORDER BY date DESC"
}

decode(){
    rowid="$(cut -f1 < /dev/stdin)"
    # sqlite3 adds a newline in the output. So we convert the output to hex (and \n would be AFTER the hex value), and then ignore it by decoding the hex value back (basenc will skip the trailing \n)
    sqlite3 "$dbpath" "SELECT hex(content) FROM clipboard WHERE rowid = ${rowid}" | basenc --base16 -d
}

delete(){
    rowid="$(cut -f1 < /dev/stdin)"
    sqlite3 "$dbpath" "DELETE from clipboard WHERE rowid = ${rowid}"
}

wipe() {
    sqlite3 "$dbpath" 'DELETE from clipboard'
}

help() {
cat << EOF
cliphist-sqlite3 - rewrite of https://github.com/sentriz/cliphist in sqlite3

TL;DR

  Run as a background process:

  wl-paste --type text --watch cliphist-sqlite3 store

  To select a clipboard history entry, run:

  cliphist-sqlite3 list | fuzzel -d --with-nth 2 --accept-nth 1 --width 60 --no-sort --mesg "Clipboard history" | cliphist-sqlite3 decode | wl-copy


Usage: cliphist-sqlite3 [command]
  Commands are:

  store - meant to be launched as follows:

    wl-paste --type text --watch cliphist-sqlite3 store

    This will listen for changes on your primary clipboard and write them to the database.
    Duplicates are not saved, instead their "date" field is updated so they become the most recent.
    WARNING: The script does not support images, so please make sure to run wl-paste with --type text !!!

  list - list history entries, ordered by the most recent. The output format is ENTRY_ID + TAB + content.
    Tabs and newlines are replaced with spaces. Only first 300 characters of each entry are shown.

  decode - will read stdin, split it by TAB, take the first field as entry ID, and output the content of this entry unmodified.
    Meant to be used as follows:

    cliphist-sqlite3 list | fuzzel -d --with-nth 2 --accept-nth 1 --width 60 --no-sort --mesg "Clipboard history" | cliphist-sqlite3 decode | wl-copy

  delete - same as decode, but will silently delete the entry with the given entry ID

  wipe - delete all entries


Files
  The SQLite3 database is stored at: \${XDG_RUNTIME_DIR}/cliphist.db (will likely be lost after logout or reboot)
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
