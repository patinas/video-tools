import json, os, subprocess, sys, time
from mutagen.mp3 import MP3

lines = json.load(open('tts/lines.json'))
os.makedirs('out', exist_ok=True)
meta = []
for i, l in enumerate(lines):
    fn = f"out/{i:02d}_{l['id']}.mp3"
    srt = fn.replace('.mp3', '.srt')
    ok = False
    for attempt in range(4):
        r = subprocess.run(['edge-tts', '--voice', l.get('voice', 'en-GB-RyanNeural'), '--rate=-3%', '--text', l['text'], '--write-media', fn, '--write-subtitles', srt], capture_output=True, text=True)
        if r.returncode == 0 and os.path.exists(fn) and os.path.getsize(fn) > 2000:
            ok = True
            break
        print('retry', i, r.stderr[-300:], flush=True)
        time.sleep(3)
    if not ok:
        print('FAILED line', i, l['id'], flush=True)
        sys.exit(1)
    d = round(MP3(fn).info.length, 3)
    meta.append({'i': i, 'id': l['id'], 'file': fn, 'duration': d, 'srt': os.path.exists(srt)})
    print(i, l['id'], d, os.path.exists(srt), flush=True)
json.dump(meta, open('out/meta.json', 'w'), indent=1)
