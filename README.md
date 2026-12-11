# LifeSaver nightly uploader (Windows)

A scheduled task for the frame shop's PC that sends the 9 LifeSaver data files to the
shop's reporting site every night, over HTTPS. It needs Windows 10 (1803 or later) or
Windows 11 and installs nothing: it uses the `curl` and `tar` that come with Windows.

| File | What it is |
|---|---|
| `upload.bat` | The nightly job: copies the data files, zips them, uploads the zip, and logs the result to `upload.log`. |
| `config.example.txt` | Template for `config.txt`: the LifeSaver data folder, the upload URL and the upload token. |
| `install.bat` | Run as Administrator: schedules `upload.bat` nightly and at startup, and locks `config.txt`. |
| `uninstall.bat` | Removes the scheduled tasks. |
| `SETUP.md` | Step by step install, testing on a spare machine, and troubleshooting. |

Clone (or unzip) this repo as `C:\LifeSaverUpload`, then follow [SETUP.md](SETUP.md).

Not in git, made on the Windows box: `config.txt` (holds the upload token), `upload.log`,
and `work\` (a temporary copy, deleted after each run). Customer data never goes in this
repo, and neither do the upload URL or token: those are sent separately.
