import asyncio, json, os, sys, time
import edge_tts
from mutagen.mp3 import MP3

lines = json.load(open('tts/lines.json'))
os.makedirs('out', exist_ok=True)

async def one(i, l, fn):
    # edge-tts defaults to SentenceBoundary; word timings need WordBoundary explicitly
    comm = edge_tts.Communicate(l['text'], l.get('voice', 'en-GB-RyanNeural'), rate='-3%', boundary='WordBoundary')
    words = []
    with open(fn, 'wb') as f:
        async for chunk in comm.stream():
            if chunk['type'] == 'audio':
                f.write(chunk['data'])
            elif chunk['type'] == 'WordBoundary':
                words.append({'t': round(chunk['offset'] / 1e7, 3), 'd': round(chunk['duration'] / 1e7, 3), 'w': chunk['text']})
    return words

async def main():
    meta = []
    for i, l in enumerate(lines):
        fn = f"out/{i:02d}_{l['id']}.mp3"
        ok = False
        for attempt in range(4):
            try:
                words = await one(i, l, fn)
                if os.path.exists(fn) and os.path.getsize(fn) > 2000 and words:
                    ok = True
                    break
                print('empty', i, os.path.getsize(fn) if os.path.exists(fn) else None, len(words), flush=True)
            except Exception as e:
                print('retry', i, repr(e), flush=True)
            await asyncio.sleep(3)
        if not ok:
            print('FAILED line', i, l['id'], flush=True)
            sys.exit(1)
        json.dump(words, open(fn.replace('.mp3', '.words.json'), 'w'))
        d = round(MP3(fn).info.length, 3)
        meta.append({'i': i, 'id': l['id'], 'file': fn, 'duration': d, 'words': len(words)})
        print(i, l['id'], d, len(words), flush=True)
    json.dump(meta, open('out/meta.json', 'w'), indent=1)

asyncio.run(main())
