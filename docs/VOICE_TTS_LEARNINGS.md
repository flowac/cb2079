# Offline Voice Synthesis & Wwise Audio Mastering Learnings

Reusable learnings distilled from offline **Qwen3-TTS VoiceDesign** generation and **FFmpeg** mastering for Cyberpunk 2077 Wwise `.wem` voice packs.

## 1. Offline Qwen3-TTS VoiceDesign (`Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign`)

1. **In-Context Prefix & Tail Anchoring (Speaker Consistency + Zero Upspeak):**
   - Because text-prompted `VoiceDesign` has no speaker embedding, standalone generations can drift across lines, and short vocative endings (e.g., `", Vee."`) often lift into phrase-final upspeak.
   - Prepend an approved line using the exact same `instruct` prompt + `seed` to lock speaker identity across multiple clips, and append a trailing dummy sentence (e.g., `"... Stay back."`) to force a firm downward cadence before slicing cleanly with FFmpeg `atrim=start=...:end=...`.
2. **No Phase-Vocoder Stretching or Heavy Scooped EQ:**
   - Avoid `rubberband` pitch/tempo stretching (causes metallic phase artifacts) and heavy scooped EQ (hollows natural vocal tone).
   - Steer pitch, pace, and emotion through `instruct` prompts and seed rolling; keep FFmpeg processing minimal (e.g., `highpass=85 Hz` for clean vocals, `1100 Hz +1.8 dB / 3600 Hz -5.5 dB / lowpass 5500 Hz` for respirator-mask coloration, or `300 Hz -2.0 dB / 3200 Hz +3.0 dB` for sharp presence).
3. **Prompt Hygiene for Character Archetypes:**
   - **Adult female shouting:** Avoid `"petite"`, `"punk"` (biases toward child voices), and `"screechy"` / `"strained"` (introduces vocoder buzz). Explicitly specify `"26-year-old American woman, clearly feminine adult mezzo-soprano, zero male huskiness"`, and use a single `?` on shouted questions to prevent downward pitch slams.
   - **Cold / detached delivery:** Avoid `"monotone"` (robotic), `"softly"` (slow whisper), and `"breezy/carefree"` (too warm); specify jaded/detached timbre with zero warmth or softness.
   - **Phonetic spelling for homographs & letters:** Spell ambiguous words and single-letter names phonetically in TTS input (e.g., `"led"` for the metal, `"Vee"` for `V`).
4. **Low-VRAM Execution (`~3.9 GB` peak on 6 GB VRAM):**
   - Load `Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign` in `torch.bfloat16` with `attn_implementation="sdpa"` (`3–8s` per clip on 6 GB VRAM), keeping local model caches in workspace-relative env vars (`HF_HOME`, `TORCH_HOME`).

## 2. Wwise Voice Mastering & Packaging Rules

1. **CBR MP3 Encoding (Critical LAME Flag Rule):**
   - Target **48,000 Hz, mono, 320 kbps CBR MP3** using `-b:a 320k -compression_level 0`.
   - **Never** combine `-b:a 320k` with `-q:a 0` — LAME silently switches to VBR mode when `-q:a` is passed.
2. **Loudness & Trim Discipline:**
   - Use two-pass linear EBU R128 `loudnorm` (`I=-17:TP=-1.0:LRA=9`) and conservative silence trimming (`-54 dB` leading / `-56 dB` trailing with `~90 ms` tail pad) so consonants and breaths are never clipped.
3. **Wwise `.bnk` / `.archive` Integration (`cb2079` Disjoint Ownership):**
   - Route custom dialogue `.wem` slots to the root `vo` bus (`0x5B770C24`) with `directParentId = 0` as pure-2D `AkPCM` `CAkSound` objects.
   - **Strict Multi-Mod Bank/ID Ownership:** `cb2079` owns **`base\sound\soundbanks\radio.bnk`**, `CAkSound`/`.wem` IDs **`207900001u..207999998u`**, and neuter sentinel **`207999999u`** — never touch `cp_music.bnk` / `2076*` (`cb2076`) or `sfx_container.bnk` / `2078*` (`cb2078`).
   - Respect RED4 ASCII `.archive` override priority: keep voice-pack localization keys (`onscreens_voice.json`) inside the drop-in `Edgerunners2079_Voices_<Pack>.archive` rather than a base `*_Loc.archive` that sorts earlier alphabetically.
4. **Mandatory Ear-Check:**
   - Audition every newly generated or mastered clip by ear before locking prompts, seeds, or trim timestamps, and delete temporary scratch outputs afterward.
