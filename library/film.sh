# film.sh OUT.mp4|OUT.png SCENE [WxH]   with CLIPS=… WHO=… HOLD=r:sword EYE=x,y,z EVERY=n
D=$(mktemp -d); L=$(cd "$(dirname "$0")"; pwd); W=${3:-528x336}
for f in view/scenes.gd view/stage.gd; do E=$(timeout 15 godot --headless --path $L --check-only -s res://$f 2>&1 | grep -A1 'Parse Error'); [ -z "$E" ] || { echo "$E"; exit 1; }; done
OUT=$D/ PLAY=$2 timeout ${LONG:-100} xvfb-run -a -s "-screen 0 1920x1200x24" godot --path $L --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --resolution $W -s res://view/stage.gd 2>&1 | grep -E "ERROR" -A3 | head -${ERR:-12}
case $1 in *.mp4) ffmpeg -loglevel error -y -framerate 30 -i $D/%04d.jpg -c:v libx264 -pix_fmt yuv420p -crf 20 $1;; *) ls $D/*.jpg > /dev/null && ffmpeg -loglevel error -y -i $D/%04d.jpg -vf "tile=${COLS:-6}x$(( ($(ls $D | wc -l) + ${COLS:-6} - 1) / ${COLS:-6} ))" -frames:v 1 $1;; esac
