# Video pipeline: Bloodshot + the AI generator

Two video engines, one pipeline. Bloodshot is a code-first film studio for exact motion graphics, 3D and timing; Pally's AI generator makes photoreal and character footage. Most finished videos use both.

## The two engines

**AI generator (Pally's `generate` tool: image, video, music).**
Photoreal footage, characters in motion, B-roll, illustrations, voice-over and music beds. Fast. No exact typography, no frame-exact timing, not deterministic.

**Bloodshot** (github.com/anomalyco/bloodshot, MIT, v0.1.1, films written in Blood).
3D modelling and path tracing, 2D motion graphics, kinetic typography, simulations (cloth, fire, water, fracture, particles), masks and tracking, a multi-track timeline (`project` CLI), synthesised score and foley mastered to BS.1770-4, H.264/HEVC/ProRes/EXR export. A film is a function `t_ns -> Frame`; every frame renders independently and deterministically, so any frame can be re-rendered byte-identically. A film compiles to a native binary.

## Where it runs (our hardware, tested 27 Dec 2026)

- u3 (Intel Celeron 2957U) and the Fedora desktop (i7-3770) are pre-AVX2 (x86-64-v2). The Blood 0.0.23 compiler needs x86-64-v3 (AVX2/BMI2); even the standalone Linux bloodshot CLI dies with "Illegal instruction" on u3. **Bloodshot cannot render on any of Andreas's machines.**
- Render on GitHub Actions: repo `patinas/video-tools`, workflow `bloodshot-render.yml` (ubuntu-24.04, x86-64-v3, software Vulkan via Mesa lavapipe). It checks out Bloodshot v0.1.1, installs the pinned Blood 0.0.23 toolchain, builds, runs the CPU verifier, renders the film, confirms the mp4 with ffprobe and a full decode, uploads the artifact and publishes the mp4 as a GitHub Release asset.
- Dispatch: `workflow_dispatch` on `main` with inputs `film`, optional `from_frame`, `to_frame`, `preset`. Release asset URL: `https://github.com/patinas/video-tools/releases/download/render-<run_id>/<film>.mp4`.
- Custom films live in `films/` in `patinas/video-tools`; the workflow copies them into Bloodshot's `src/examples/flagship/` before building. One file per film: `films/<name>.blood` with `namespace bloodshot.<name>`; larger films use `films/<name>/main.blood` plus helpers. Use a unique short name, a leading `///` sentence, and distinct `target/` output names. Build from `copper_relay` (2D + audio, 2.5 s) or `celadon` (3D path trace, 2 s).

## Choosing the engine

| Job | Engine |
|---|---|
| Title cards, lower thirds, kinetic typography, counters | Bloodshot |
| Launch film, logo sting, 3D product hero shot | Bloodshot |
| Charts, diagrams, UI mockups with exact timing | Bloodshot |
| Beat-synced cuts (a moment lands on a specific frame or beat) | Bloodshot (`BeatGrid`) |
| Procedural backgrounds, simulations, particles | Bloodshot |
| Synthesised score, foley, mastered loudness | Bloodshot |
| Photoreal people, talking heads, characters acting, live-action B-roll | AI generator |
| Illustrations, product stills used as textures/plates | AI generator, then Bloodshot |
| Voice-over | TTS / AI generator |
| Quick social clip with no exact type or beat timing | AI generator + ffmpeg |

Rule of thumb: if text must be spelled correctly or a moment must land on an exact frame, use Bloodshot. If it has to look photographed, use the AI generator.

## Combining the two

1. **Bloodshot over AI footage.** Render the Bloodshot scene (title card, lower third, end card, diagram) and overlay it on the AI clip at the right times with ffmpeg: `bash tools/video/compose.sh overlay base.mp4 title.mp4 out.mp4 <start_s> <end_s> [x] [y]`. If the Bloodshot scene sits on a flat colour, key it out with `compose.sh chromakey`. Composite once, encode once.
2. **AI stills as Bloodshot textures.** Generate a still (product photo, illustration, texture) with the AI generator, commit it under `films/assets/`, and load it in the Bloodshot film (`Stage.image`, `ImageSpec`, `Tex2D`). The camera move and type stay exact.
3. **One soundtrack.** Either Bloodshot synthesises the mix and drives the cut (export with `--audio-out target/sound.wav`), or an AI/music bed is laid under Bloodshot hit points (`compose.sh mixaudio`).
4. **Bloodshot project timeline.** For multi-clip edits, `./scripts/bloodshot project init clip.mp4 -o edit.json --rate 60 --size 1920x1080` builds an edit from existing footage; add Bloodshot clips, then `project render edit.json -o cut.mp4`.
5. **Aspect formats.** Bloodshot renders 1920x1080 (16:9) by default; for 9:16 pass `--size 1080x1920` or render 16:9 and pad/crop in ffmpeg. Match the AI footage to the same aspect before overlaying.

## The workflow Pally follows

1. Write the treatment: which beats are AI footage, which are Bloodshot.
2. AI parts: `generate` (image/video/music) and save into the project folder.
3. Bloodshot parts: write the film, commit it to `patinas/video-tools` under `films/`, dispatch `bloodshot-render.yml`, wait for the run, take the release asset mp4 (or the artifact).
4. Composite with `bash tools/video/compose.sh`.
5. QC before posting: ffprobe, full decode, contact sheet (`ffmpeg -i out.mp4 -vf fps=1 sheet_%02d.jpg`), watch the key frames.

## Helper scripts

- `tools/video/render-bloodshot.sh <film> [--from fN] [--to fN] [--preset NAME] [--download DIR]` — dispatches the workflow with `gh`, waits, prints the release asset URL (and downloads the mp4 with `--download`).
- `tools/video/compose.sh overlay|chromakey|concat|audio|mixaudio …` — the ffmpeg recipes above.
