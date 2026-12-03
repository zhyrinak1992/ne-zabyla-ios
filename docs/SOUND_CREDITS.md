# Natural notification sounds (v0.8.4)
All 12 custom tones are new arrangements of acoustic instrument recordings, not Apple's proprietary notification sounds. Sources are CC0-1.0; redistribution and commercial use are permitted.
- VSCO 2 Community Edition, Versilian Studios (Sam Gossner and Simon Dalzell; sample cutting Elan Hickler/Soundemote), https://github.com/sgossner/VSCO-2-CE, https://versilian-studios.com/vsco-community/ — CC0 1.0.
  - Percussion/Glock/glock_medium_C5.wav — source Git blob db079c70946137f543820b6a6ac023d0afaac47c. Used in bell, spark, chime.
  - Percussion/Marimba/Marimba_hit_Outrigger_G4_loud_01.wav — source Git blob 3c6ea81532f6924112581140e8f530e6cc45739d. Used in wood, sun, morning.
- Versilian Community Sample Library, Versilian Studios, https://github.com/sgossner/VCSL — CC0 1.0.
  - Chordophones/Composite Chordophones/Folk Harp/EWHarp_Normal_C5_v2_RR1.wav — source Git blob b70f08e86b506b0f9df03a47a6ba34669e41328b. Used in drop, breeze, cloud.
  - Idiophones/Plucked Idiophones/Kalimba, Kenya/Mbira6_Normal_MainSpirit_A4_k1_vl3_rr2.wav — source Git blob 640928dd87d9daef984fdd69ece3f5fe2dca10ec. Used in pearl, piano, wink.
License: https://creativecommons.org/publicdomain/zero/1.0/
Processing: PCM decode, mono downmix, onset trim, band-limited pitch shifting and resampling, short original 2–3 note motifs with overlapping natural decays, soft end fades, peak normalization to 24500/32768. Output 22050 Hz 16-bit mono PCM WAV, 0.78–1.45 seconds. No additive synthesizer or artificial reverb. The exported WAVs are committed directly; build does not depend on fetching external samples.
