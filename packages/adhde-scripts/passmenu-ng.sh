#!/usr/bin/env bash

shopt -s nullglob globstar

print_password() {
    pass show "$1"
}

print_username() {
    # I was excommunicated from the Holy Church of POSIX for this
    while read -r line; do
        if [[ "$line" =~ ^[Uu]sername:\ .* ]]; then
            printf '%s' "${line#[Uu]sername: }"
            break
        fi
    done < <(pass show "$1")
}

print_otp() {
    pass otp "$1"
}

if [ -n "$WAYLAND_DISPLAY" ]; then
  xdotool="wtype -"
  dmenu="fuzzel -d"
elif [ -n "$DISPLAY" ]; then
    xdotool="xdotool type --clearmodifiers --file -"
    dmenu="rofi -dmenu"
else
    echo "Error: No Wayland or X11 display detected" >&2
    exit 1
fi

case "$1" in
    password)
        menu_name="Get password"
        passcmd="print_password"
    ;;
    username)
        menu_name="Get username"
        passcmd="print_username"
    ;;
    otp)
        menu_name="Get OTP code"
        passcmd="print_otp"
    ;;
    *)
    cat << EOF
passmenu-ng - rewrite of https://git.zx2c4.com/password-store/tree/contrib/dmenu/passmenu

A shell script to extract data from zx2c4's pass and type it in the current window via xdotool/wtype

Usage: passmenu-ng [command]
Commands are:
  password - type password
  username - type username
  otp      - type otp result

Encrypted password format

  The first line should always be the password itself.

  The line with username should always start with 'username:' or 'Username:' followed by a space, and then by a username. For example:
  username: John Smith
  or
  Username: John Smith
  This convention is supported by different applications such as QTPass and Android Password Store, and also encouraged by pass' author himself.
  See "Data Organization" paragraph at https://www.passwordstore.org.

  The line with otp secret should start with otpauth:// as required by pass-otp extention.

  You can omit lines that you don't need (e.g. you can omit password and username and keep only otp, or keep only username).
  Other lines would be ignored, and you are allowed to add as many as needed.
  Example of a valid password file:

  MyCoolPassword123
  extra content
  username: John Smith
  also extra content
  otpauth://totp/coolsite:johnsmith?secret=xxxxxx&period=30&digits=6&issuer=coolsite&algorithm=SHA1

Requirements:
  
  For all:
    pass, pass-otp extention

  For X11:
    rofi, xdotool

  For Wayland:
    fuzzel, wtype
    
EOF
exit 0
esac

prefix=${PASSWORD_STORE_DIR-~/.password-store}
password_files=( "$prefix"/**/*.gpg )
password_files=( "${password_files[@]#"$prefix"/}" )
password_files=( "${password_files[@]%.gpg}" )

password=$(printf '%s\n' "${password_files[@]}" | $dmenu --mesg "${menu_name}")

[[ -n $password ]] || exit

$passcmd "$password" | { IFS= read -r pass; printf %s "$pass"; } | $xdotool

