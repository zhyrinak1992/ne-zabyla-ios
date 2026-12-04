#!/bin/bash
# Keep the exact approved MP3 recordings, converting only to iOS-compatible WAV.
# Run from repository root before building in Xcode. Missing inputs are fetched
# from the fixed, user-approved CC0 URLs; no fallback or generated replacement.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p SoundSources Sources/Sounds
echo '2f9e55afa0c155e5e0ccf174b3e70b9aeea02a5fd03f8d1aca2e5ac81c9cc1ff  SoundSources/air.mp3' | shasum -a 256 -c -
fetch() {
  local name="$1" id="$2" src="SoundSources/$1.mp3"
  if [[ ! -s "$src" ]]; then
    curl --fail --location --retry 3 --connect-timeout 15 --max-time 90 --silent --show-error \
      "https://sfxmint.com/dl/ui-chime-$id.mp3" -o "$src.download"
    mv "$src.download" "$src"
  fi
}
fetch calm 86
fetch phone 89
fetch lockscreen 88
fetch reminder 92
fetch message 107
for name in air calm phone lockscreen reminder message; do
  src="SoundSources/$name.mp3"
  dst="Sources/Sounds/$name.wav"
  /usr/bin/afinfo "$src"
  rm -f "$dst"
  /usr/bin/afconvert -f WAVE -d LEI16@22050 -c 1 "$src" "$dst"
  /usr/bin/afinfo "$dst"
done
python3 - <<'PY'
import hashlib, pathlib, struct, wave
names = ("air", "calm", "phone", "lockscreen", "reminder", "message")
originals, outputs = set(), set()
for n in names:
    src = pathlib.Path("SoundSources") / (n + ".mp3")
    dst = pathlib.Path("Sources/Sounds") / (n + ".wav")
    originals.add(hashlib.sha256(src.read_bytes()).hexdigest())
    outputs.add(hashlib.sha256(dst.read_bytes()).hexdigest())
    with wave.open(str(dst)) as w:
        assert w.getnchannels() == 1 and w.getsampwidth() == 2 and w.getframerate() == 22050, n
        assert .1 < w.getnframes() / w.getframerate() < 3, n
        samples = struct.unpack('<' + 'h' * w.getnframes(), w.readframes(w.getnframes()))
        assert max(abs(x) for x in samples) > 1000, n
    print(n, "source SHA256", hashlib.sha256(src.read_bytes()).hexdigest())
assert len(originals) == len(outputs) == 6, "Approved sounds must all be distinct"
PY
shasum -a 256 SoundSources/*.mp3 Sources/Sounds/*.wav > SoundSources/SHA256SUMS.txt
