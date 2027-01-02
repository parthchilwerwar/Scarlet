# The finished programs

Scarlet fetches one of these when somebody switches speech on, from one fixed commit, and keeps it only when its SHA-256 is the one that is written in `app/ear.blood`.
They are made from this folder by `voice/build.sh`. After a change: build, pack with `gzip -9n`, commit, then put the new commit, size and SHA-256 into `app/ear.blood`.
The one for the Mac is made by `.github/workflows/voice.yml` on a Mac, which prints it into its log as text, with the SHA-256 behind it. Its commit stands by itself in `app/ear.blood`.
