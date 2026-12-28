# video-tools

Video production tooling for Andreas's projects (TrailerJo, AI YouTube channels, AI influencers, Etsy, Jobseekers).

- **Bloodshot renderer** — `.github/workflows/bloodshot-render.yml` renders a Bloodshot film on a GitHub Actions ubuntu-24.04 runner (x86-64-v3 + software Vulkan), checks the mp4 decodes, uploads it as an artifact and publishes it as a release asset `render-<run_id>`.
- **Free TTS narration** — `.github/workflows/tts-render.yml` runs `tts/make_audio.py` on pushes to `tts/**`: edge-tts renders `tts/lines.json` to `out/NN_<id>.mp3` plus `NN_<id>.words.json` (word-level timings from WordBoundary events — requires `boundary="WordBoundary"` in `edge_tts.Communicate`, the default SentenceBoundary yields no word events) and `out/meta.json` with durations. Uploads `out/` as the `tts-audio` artifact (30 days).
- **Combined pipeline doc** — [`tools/video/PIPELINE.md`](tools/video/PIPELINE.md): when to use Bloodshot vs Pally's AI generator, and how to combine them.
- **Helpers** — `tools/video/render-bloodshot.sh` (dispatch + wait + download) and `tools/video/compose.sh` (ffmpeg overlay / chroma key / concat / audio mux).
- **Custom films** — commit `films/<name>.blood` (or `films/<name>/main.blood` plus helpers) to `main`, then dispatch the workflow with `film=<name>`.

Why GitHub Actions: the Blood 0.0.23 compiler needs x86-64-v3 (AVX2/BMI2). u3 (Celeron 2957U) and the Fedora desktop (i7-3770) are older, so Bloodshot cannot run there.
