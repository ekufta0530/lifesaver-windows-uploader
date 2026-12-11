# Nightly LifeSaver upload (Windows)

Every night a scheduled task runs `upload.bat`. It copies the 9 LifeSaver data files,
zips them, and sends the zip over HTTPS to the shop's reporting site. Nothing gets
installed: it uses `curl` and `tar`, which come with Windows 10 (version 1803 or later)
and Windows 11. The whole thing is one folder of batch files plus a config file.

**You'll be sent two things separately** (they are not in this repo): the **upload URL**
and the **upload token**. Treat the token like a password: anyone who has it can send
data for this shop.

These steps are for the shop PC. To try it on a spare machine first, follow the same
steps with the changes in [Testing on a spare machine](#testing-on-a-spare-machine).

---

## Setup

**1. Check Windows.** Run `winver`: it must be Windows 11, or Windows 10 version 1803
or later. In a Command Prompt, `curl --version` and `tar --version` should both print a
version. If either says "not recognized", stop and tell us.

The PC must be able to reach the upload URL's site on HTTPS (port 443).

**2. Get this folder onto the PC as `C:\LifeSaverUpload`.** With Git for Windows:

```
git clone <this repo's URL> C:\LifeSaverUpload
```

Without Git: on GitHub, choose *Code → Download ZIP*, unzip it, and rename the folder
to `C:\LifeSaverUpload`.

**3. Find the LifeSaver data folder.** It's the folder that contains `ticket.dbf`.
Right-click the LifeSaver shortcut → Properties → *Start in*, or search the drives for
`ticket.dbf`. **Don't use the shortcut target**: that's the program (`lifesaver.exe`),
not the data. Note whether the folder is on this PC or on another PC / network drive;
step 6 depends on it. For a network folder, use its full path as this PC sees it, for
example `\\SERVER\LifeSaver`, not a mapped drive letter (scheduled tasks don't see
mapped drives).

**4. Fill in the settings.** In `C:\LifeSaverUpload`, copy `config.example.txt` to
`config.txt` and open it in Notepad. Set:

| Setting | Value |
|---|---|
| `DATA_DIR` | the folder from step 3 |
| `UPLOAD_URL` | the upload URL you were sent |
| `UPLOAD_TOKEN` | the token you were sent |

No spaces around `=`, no quotes. `config.txt` is in `.gitignore`: never commit it.

**5. Run it by hand.** Open Command Prompt:

```
cd C:\LifeSaverUpload
upload.bat
```

It takes a minute or two. The last lines should be `OK: uploaded, HTTP 201` followed by
the server's reply (it names the store and the tables it received). Everything is also in
`C:\LifeSaverUpload\upload.log`. If it says `FAILED`, see
[If it breaks](#if-it-breaks).

Running it twice is harmless: the server recognises data it already has.

**6. Schedule it.** In Command Prompt **as Administrator**:

```
cd C:\LifeSaverUpload
install.bat
```

That runs the upload as SYSTEM, which is right when the data is on this PC. If the data
is on another PC or a network drive, SYSTEM can't reach it: give a Windows account that
can, and enter its password when asked (twice, once per task):

```
install.bat SHOPPC\frontdesk
```

`install.bat` creates two tasks:
- **LifeSaver Upload**: every night at 02:00 (change `AT` at the top of `install.bat`
  before running it for a different time; pick one when the shop is closed).
- **LifeSaver Upload (startup)**: 15 minutes after Windows starts, so a night the PC was
  switched off is made up the next morning.

It also locks `config.txt` so only administrators and the task's account can read it.
To change a setting later, open Notepad as Administrator.

Then try the scheduled task:

```
schtasks /Run /TN "LifeSaver Upload"
```

After a minute or two, `upload.log` should end with a new `OK: uploaded` line.

**7. Hand off.** Let the shop's contact know it's running. Within a few hours of the
first upload they can confirm that the new data reached the reports.

### Replacing the older Google Drive version

If the earlier rclone-based version was set up on this PC, `install.bat` replaces its
"LifeSaver Upload" task. Then delete `rclone.exe`, `rclone.conf` and `staging\` from the
folder, and revoke rclone's Google access at https://myaccount.google.com/permissions
(it shows up as "rclone").

---

## Testing on a spare machine

Follow the same steps on any Windows 10/11 machine, with these changes:

- **Tell us first.** A test upload lands in the shop's real inbox, and the newest upload
  is what the reports show. Test only with a copy of the shop's own recent data, which
  we'll send you, and with the URL and token we give you for testing.
- **Step 3:** unzip the test data so the 9 files are in `C:\LifeSaver`, which is already
  the `DATA_DIR` in `config.example.txt`.
- **Afterward, clean up:** as Administrator run `uninstall.bat`, then delete
  `C:\LifeSaverUpload` and `C:\LifeSaver`. We'll replace the test token so it stops
  working.

---

## If it breaks

Everything is logged in `C:\LifeSaverUpload\upload.log`, newest at the bottom. Each run
starts with `==== start` and ends with either `OK: uploaded` or a `FAILED:` line.

| `FAILED:` line says | What to do |
|---|---|
| `no ticket.dbf in ...` | `DATA_DIR` is wrong, or that folder couldn't be reached: the server PC was off, or the task runs as SYSTEM but the data is on the network (re-run `install.bat` with an account, step 6). |
| `could not copy the tables` | The files were locked or unreachable. The robocopy lines just above say which. |
| `config.txt has no DATA_DIR, or this Windows account cannot read config.txt` | After `install.bat`, only administrators and the task's account can read `config.txt`. Run `upload.bat` by hand from an Administrator Command Prompt. |
| `HTTP 401` | `UPLOAD_TOKEN` or `UPLOAD_URL` is wrong, or the token was replaced. Ask us for the current one. |
| `HTTP 400` | The server rejected the data; its reason is on the next line (usually a table missing). Sending it again won't help: check `DATA_DIR`. |
| `HTTP 404` | `UPLOAD_URL` is wrong. |
| `no good answer from the upload address after 6 tries` | No internet, or a firewall/proxy is blocking it. The curl error just above says which. Test with `curl -I <the site part of UPLOAD_URL>`. An error mentioning `CRYPT_E_REVOCATION_OFFLINE` means a firewall is blocking Windows' certificate checks. |
| `the zip is ... over the 30 MB upload limit` | Tell us. |
| `curl.exe not found` / `tar.exe not found` | Windows is older than Windows 10 version 1803. Tell us. |
