#!/system/bin/sh
MODDIR=${0%/*}
WAIT=15

die() { echo "! $*"; exit 1; }

find_jack() {
  for pattern in "Button Jack" "Jack"; do
    for d in /sys/class/input/input*; do
      name=$(cat "$d/name" 2>/dev/null)
      case "$name" in *"$pattern"*) ;; *) continue ;; esac
      caps=$(cat "$d/capabilities/key" 2>/dev/null)
      [ -n "$caps" ] && [ "$caps" != "0" ] || continue
      for e in "$d"/event*; do
        [ -e "$e" ] && { echo "${e##*/}|$name"; return 0; }
      done
    done
  done
  return 1
}

capture_key() {
  end=$(( $(date +%s) + WAIT ))
  while :; do
    left=$(( end - $(date +%s) ))
    [ "$left" -ge 1 ] || return 1
    code=$(timeout "$left" getevent -c 2 "/dev/input/$DEV" 2>/dev/null |
      awk '{ n = NF; if (n >= 3 && $(n-2) == "0001" && $n == "00000001") { print $(n-1); exit } }')
    [ -n "$code" ] && { echo $(( 0x$code )); return 0; }
  done
}

ask() {
  echo
  echo "- Press and release $2 on the earphone remote (${WAIT}s)..."
  if c=$(capture_key); then echo "  got code $c"; else c=""; echo "  nothing received"; fi
  eval "$1=\$c"
}

[ "$(id -u)" = "0" ] || die "Run this as root (su)."
command -v getevent >/dev/null 2>&1 || die "getevent not found."

echo "*** Odin 3 wired headset button mapper ***"
echo "- Plug in the wired earphones now."
i=0
until found=$(find_jack); do
  i=$((i + 1))
  [ "$i" -le "$WAIT" ] || die "No headset input device found. Is the headset plugged in?"
  sleep 1
done
DEV=${found%%|*}
NAME=${found#*|}
echo "- Headset button device: \"$NAME\" (/dev/input/$DEV)"

ask PLAY "the MIDDLE (play/pause) button"
ask VUP "VOLUME UP"
ask VDN "VOLUME DOWN"
echo

[ -n "$VUP$VDN" ] || die "No volume button presses were detected. Nothing was changed."
[ -n "$VUP" ] && [ "$VUP" = "$VDN" ] && die "VOLUME UP and VOLUME DOWN send the same code. Nothing was changed."
for v in "$VUP" "$VDN"; do
  [ -n "$v" ] && [ "$v" = "$PLAY" ] && die "A volume button sends the same code as the middle button. Nothing was changed."
done

KL_NAME="$(echo "$NAME" | sed 's/[^a-zA-Z0-9_-]/_/g').kl"
KL="$MODDIR/system/usr/keylayout/$KL_NAME"
mkdir -p "${KL%/*}" "$MODDIR/system/vendor/usr/keylayout" || die "Could not write to $MODDIR"
used=" "
for pair in "$PLAY HEADSETHOOK" "$VUP VOLUME_UP" "$VDN VOLUME_DOWN" \
            "226 HEADSETHOOK" "114 VOLUME_DOWN" "115 VOLUME_UP" \
            "163 MEDIA_NEXT" "165 MEDIA_PREVIOUS" "582 VOICE_ASSIST"; do
  code=${pair%% *}
  [ -n "$code" ] || continue
  case "$used" in *" $code "*) continue ;; esac
  used="$used$code "
  echo "key $code   ${pair#* }"
done > "$KL" || die "Could not write $KL"
chmod 644 "$KL"
cp -f "$KL" "$MODDIR/system/vendor/usr/keylayout/$KL_NAME" || die "Could not write vendor key layout"

echo "- Wrote $KL_NAME:"
sed 's/^/    /' "$KL"
for p in /product /system_ext /odm; do
  [ -f "$p/usr/keylayout/$KL_NAME" ] && echo "! Warning: $p/usr/keylayout/$KL_NAME overrides this module's copy."
done
[ -z "$PLAY" ] && echo "- Middle button skipped; it keeps its default mapping."
[ -z "$VUP" ] && echo "! VOLUME UP was not detected."
[ -z "$VDN" ] && echo "! VOLUME DOWN was not detected."
echo
echo "*** Done. Reboot for the new key layout to take effect. ***"
