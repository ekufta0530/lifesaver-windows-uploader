# Nightly LifeSaver upload (Windows)

Every night a scheduled task runs `upload.bat`. It copies the 9 LifeSaver data files
to a staging folder, then uses [rclone](https://rclone.org) to upload them to a
subfolder of a shared Google Drive folder, where the reporting side picks them up.
Nothing gets installed: it's one folder holding two programs and a config file.

**You'll be sent two things separately** (they are not in this repo): the **folder ID**
of the shared Drive folder, and the **Google account** to sign rclone in with. Wherever
these steps say `<FOLDER_ID>`, use that ID.

These steps are for the shop PC. To try it on a spare machine first, follow the same
steps with the changes in [Testing on a spare machine](#testing-on-a-spare-machine).

---

## Setup

**1. Check Windows.** Run `winver`. Note the version, and whether Windows is 32- or
64-bit (*Settings → System → About → System type*). You need both in step 3.

**2. Get this folder onto the PC as `C:\LifeSaverUpload`.** With Git for Windows:

```
git clone <this repo's URL> C:\LifeSaverUpload
```

Without Git: on GitHub, choose *Code → Download ZIP*, unzip it, and rename the
folder to `C:\LifeSaverUpload`.

**3. Get rclone.** Go to https://rclone.org/downloads/ and download
"Windows, Intel/AMD 64 Bit". From the zip, copy **only `rclone.exe`** into
`C:\LifeSaverUpload`.
- On Windows 7 / 8 / 8.1, use the last version that runs there:
  https://downloads.rclone.org/v1.63.1/ (`rclone-v1.63.1-windows-amd64.zip`, or
  `-386` on 32-bit Windows).

**4. Connect rclone to Google Drive.** Open Command Prompt:

```
cd C:\LifeSaverUpload
rclone config --config rclone.conf
```

Answer the prompts:

| Prompt | Answer |
|---|---|
| New remote / quit | `n` |
| name | `gdrive` |
| Storage | `drive` (Google Drive) |
| client_id, client_secret | press Enter (blank) |
| scope | `1` (full access) |
| service_account_file | Enter |
| Edit advanced config? | `n` |
| Use web browser to automatically authenticate? | `y`. A browser opens: sign in with the Google account you were given (it must be able to **edit** the shared folder) and click Allow. If no browser opens, copy the URL rclone prints into one. |
| Configure as Shared Drive? | `n` |
| Keep this remote? | `y`, then `q` |

Then point it at the shared folder and confirm it can see it:

```
rclone config update gdrive root_folder_id <FOLDER_ID> --config rclone.conf
rclone lsf gdrive: --config rclone.conf
```

The second command should list the folder's contents (a few `LifeSaver` zip files). If it does, the sign-in and folder are right.

`rclone.conf` now holds a Google sign-in token. It is in `.gitignore`: never commit it.

**5. Find the LifeSaver data folder.** It's the folder that contains `ticket.dbf`.
Right-click the LifeSaver shortcut → Properties → *Start in*, or search the drives for
`ticket.dbf`. It may be on another PC or a network drive. In that case, use the path
as this PC sees it, for example `\\SERVER\LifeSaver`. **Don't use the shortcut
target**: that's the program (`lifesaver.exe`), not the data.

Open `upload.bat` in Notepad and put that path in `SRC=`. Leave `DEST=gdrive:nightly`.

**6. Run it.** Double-click `upload.bat`. When it's done, open
`C:\LifeSaverUpload\upload.log`. It should end with `OK: uploaded to gdrive:nightly`.
In Drive, the shared folder now has a `nightly` subfolder holding the 9 files.

Run it a second time. rclone should upload nothing, because no files changed.

**7. Schedule it.** In Command Prompt **as Administrator**:

```
schtasks /Create /TN "LifeSaver Upload" /TR "C:\LifeSaverUpload\upload.bat" /SC DAILY /ST 21:30 /RU %USERNAME% /RP
```

Run it as a Windows account that can read the LifeSaver folder. It asks for that
account's password, because the task runs whether or not anyone is logged in. 21:30
is fine as long as the shop is closed by then.

Then open **Task Scheduler**, right-click *LifeSaver Upload*, choose **Run**, and
confirm that a new `OK` block appears in `upload.log`. In the task's Properties:
- On **Settings**, tick "Run task as soon as possible after a scheduled start is missed".
- On **Conditions**, untick "Start the task only if the computer is on AC power".

**8. Hand off.** Let the shop's contact know it's running. Within a few hours of the
first upload they can confirm that the new data reached the reports.

---

## Testing on a spare machine

Follow the same steps on any Windows machine (a home PC or an AWS host), with these
changes:

- **Step 4:** any Google account with edit access to the folder works.
- **Step 5:** instead of finding a data folder, double-click `get-test-data.bat`. It
  downloads an earlier data upload from the shared folder and puts the 9 files in
  `C:\LifeSaver`, which is already the `SRC` in `upload.bat`. Then set
  `DEST=gdrive:test-aws` so the test stays out of `nightly`. Don't commit that edit.
- **Afterward, clean up.** In Drive, delete the `test-aws` subfolder. On the test
  machine, delete the task (`schtasks /Delete /TN "LifeSaver Upload" /F` as
  Administrator) and the `C:\LifeSaverUpload` and `C:\LifeSaver` folders. Revoke
  rclone's Google access at https://myaccount.google.com/permissions (it shows up as
  "rclone"). On an AWS host, just terminate it.

Never run `get-test-data.bat` on the shop PC.

---

## If it breaks later

Everything is logged in `C:\LifeSaverUpload\upload.log`, newest at the bottom.

- `FAILED: no ticket.dbf`: `SRC` is wrong, or the network drive wasn't connected.
- `FAILED: robocopy`: the files were locked or unreachable. LifeSaver was still
  open, or the server PC was off.
- `FAILED: upload` with `invalid_grant` / `token expired`: Google sign-in lapsed
  (for example, the account's password was changed). Re-run step 4 and say yes to
  editing the existing `gdrive` remote, or delete `rclone.conf` and redo step 4.
