"""The voices of the fighters of Ringside II.

    python tools/sound/speak.py MODEL OUT PART PARTS

MODEL is the unpacked folder of kokoro-en-v0_19 for sherpa-onnx (Kokoro-82M,
Apache 2.0). Synthetic voices: every fighter is a blend of the voices that come
with the model, at a pitch and pace of their own. Nobody was recorded. Needs
sherpa_onnx, numpy, soundfile and ffmpeg.

Per fighter: t0 hands down, t1 waving them in, t2 arms wide, k after putting
somebody down, w after winning.
"""
import os, subprocess, sys, tempfile
import numpy as np, sherpa_onnx, soundfile as sf

model, out, part, parts = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
AF, BELLA, NICOLE, SARAH, SKY, ADAM, MICHAEL, EMMA, ISABELLA, GEORGE, LEWIS = range(11)

# name: (blend, pace, pitch, words t0 t1 t2 k w)
CAST = {
    0: ({MICHAEL: .6, ADAM: .4}, 1.05, 1.03, ["Right here.", "Come on, come on.", "Is that it?", "Stay down.", "That one was for Ward Nine."]),
    1: ({ADAM: 1}, 1.15, 1.06, ["Hit me! Go on!", "Come here!", "I ain't going nowhere!", "I told you!", "I told you. No steps back."]),
    2: ({MICHAEL: .7, GEORGE: .3}, 1.1, 1.1, ["You're too slow.", "Catch me.", "Where you looking?", "Too late.", "You were always one second late."]),
    3: ({ADAM: .5, LEWIS: .5}, .86, .84, ["Go ahead.", "Step in.", "That don't hurt.", "Shift's over.", "Clocking out."]),
    4: ({GEORGE: 1}, .92, .98, ["I'm open. Aren't I?", "Do try.", "Go on, then.", "I saw that coming.", "Thank you for the opening."]),
    5: ({MICHAEL: .8, SKY: .2}, 1.25, 1.1, ["Too fast for you.", "Again! Again!", "Keep up!", "Count that!", "Count them again."]),
    6: ({LEWIS: .7, ADAM: .3}, .88, .9, ["This is my city.", "Come and take it.", "Look at your champion.", "Know your place.", "Still the champion."]),
    7: ({MICHAEL: .8, LEWIS: .2}, .95, .97, ["You can't touch me.", "Try again, baby.", "All shoulder.", "Smooth, right?", "You hit a lot of shoulder."]),
    8: ({ADAM: .5, MICHAEL: .5}, 1.28, 1.15, ["Let's go! Let's go!", "Bring it!", "Storm's coming!", "Lights out!", "Storm's over."]),
    9: ({LEWIS: 1}, .88, .88, ["I'll wait.", "Come inside.", "I'm not moving.", "Wrong way, friend.", "Come inside any time."]),
    10: ({GEORGE: .5, MICHAEL: .5}, .9, 1.0, ["Over here.", "Closer.", "Now you see me.", "Didn't see that one.", "Were you looking for me?"]),
    11: ({MICHAEL: .6, GEORGE: .4}, 1.15, 1.06, ["I can do this all night.", "You tired yet?", "Come on, keep going!", "Get up. I'm not done.", "I could go another ten."]),
    12: ({ADAM: .7, GEORGE: .3}, 1.0, 1.01, ["Free shot. Take it.", "Bite. You know you want to.", "Oh no. I'm wide open.", "Gotcha.", "You bit. They always bite."]),
    13: ({LEWIS: .6, ADAM: .4}, .8, .8, ["Swing.", "Closer.", "Tickles.", "Down you go.", "Timber."]),
    14: ({GEORGE: .7, LEWIS: .3}, .95, .94, ["Let me show you something.", "Come and learn.", "This is my ring.", "Class dismissed.", "My ring. My rules."]),
    15: ({ADAM: 1}, .95, .9, ["Target is slow.", "Approach.", "Damage. Minimal.", "Opponent, offline.", "Task complete. Good fight."]),
    16: ({ADAM: .75, MICHAEL: .25}, .97, .95, ["Go ahead. I'll wait.", "Come on. I got all night.", "Nobody touches me.", "Easy.", "Easy work. Not even breathing hard."]),
    17: ({BELLA: .7, SKY: .3}, 1.12, 1.0, ["Hit me. I dare you.", "Come get some, sweetheart.", "Y'all seeing this?", "Night night!", "Somebody get that on camera? Good."]),
    100: ({SARAH: .5, SKY: .5}, 1.02, 1.0, ["Still out of range.", "One more step.", "You done yet?", "That was the long one.", "You were in my range the whole time."]),
    101: ({MICHAEL: 1}, 1.12, 1.03, ["Watch the feet.", "Dance with me.", "And one, and two.", "Off beat.", "Try to keep up next time."]),
    102: ({LEWIS: .5, GEORGE: .5}, .82, .82, ["I've carried heavier.", "Bring it here.", "That all you got?", "Heavy, huh.", "Heavy day. Heavy hands."]),
    103: ({BELLA: .4, SARAH: .6}, 1.0, .95, ["I'm right here.", "Don't be shy.", "Hit harder.", "Who's next?", "I did not come here to box pretty."]),
    "m": ({MICHAEL: .5, ADAM: .5}, 1.03, .99, ["Right here.", "Come on!", "Is that all?", "Stay down.", "Remember the name."]),
    "n": ({SARAH: .7, BELLA: .3}, 1.05, 1.0, ["Right here.", "Come on!", "Is that all?", "Stay down.", "Remember the name."]),
}

voices = np.fromfile(model + "/voices.bin", np.float32).reshape(11, -1)
mine = list(CAST)[part::parts]
os.makedirs(out, exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    for start in range(0, len(mine), 11):
        some = mine[start:start + 11]
        bank = voices.copy()
        for k, who in enumerate(some): bank[k] = sum(voices[v] * w for v, w in CAST[who][0].items())
        bank.tofile(tmp + "/v.bin")
        t = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(kokoro=sherpa_onnx.OfflineTtsKokoroModelConfig(
            model=model + "/model.onnx", voices=tmp + "/v.bin", tokens=model + "/tokens.txt", data_dir=model + "/espeak-ng-data"), num_threads=1)))
        for k, who in enumerate(some):
            _, pace, pitch, words = CAST[who]
            for key, text in zip(["t0", "t1", "t2", "k", "w"], words):
                a = t.generate(text, sid=k, speed=pace / pitch)
                s = np.array(a.samples, np.float32)
                loud = np.where(np.abs(s) > 0.012)[0]
                s = s[max(0, loud[0] - 300):loud[-1] + 1500]
                sf.write(tmp + "/a.wav", s, a.sample_rate)
                # Pitch by playing faster or slower: a bigger chest, not just a lower note.
                chain = "asetrate=%d,aresample=24000" % int(a.sample_rate * pitch)
                if who == 15: chain += ",aphaser=type=t:speed=2:decay=0.6,chorus=0.6:0.9:12|17:0.5|0.45:0.3|0.4:0.4|0.7,tremolo=f=38:d=0.3"
                # Said across a ring, not into a microphone.
                chain += ",highpass=f=110,acompressor=threshold=-20dB:ratio=4:attack=4:release=90,aecho=0.9:0.35:23|41|67:0.22|0.15|0.1,loudnorm=I=-17:TP=-1.5"
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp + "/a.wav", "-af", chain, "-ar", "24000", "-ac", "1", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2", "%s/%s_%s.ogg" % (out, who, key)], check=True)
            print(who, flush=True)
