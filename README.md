# LifeSaver nightly uploader (Windows)

A scheduled task for the frame shop's PC that uploads the 9 LifeSaver data files to
a shared Google Drive folder every night, for the shop's reporting.

| File | What it is |
|---|---|
| `upload.bat` | The nightly job: copies the data files to `staging\`, then uploads with rclone. Edit `SRC` and `DEST` at the top. |
| `get-test-data.bat` | Test machines only: downloads a sample of the shop's data from the shared folder into `C:\LifeSaver`. |
| `SETUP.md` | Step by step install, plus how to test it on a spare machine first. |

Clone (or unzip) this repo as `C:\LifeSaverUpload`, then follow [SETUP.md](SETUP.md).

Not in git, made on the Windows box: `rclone.exe` (downloaded), `rclone.conf` (holds
the Google sign-in token), `upload.log`, `staging\`. Customer data never goes in this
repo, and neither do the Drive folder ID or the Google account: those are sent
separately.
