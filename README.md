# LifeSaver nightly uploader (Windows)

Every night a scheduled task copies the shop's 9 LifeSaver data files, zips them, and sends
them over HTTPS to the shop's reporting site. Nothing gets installed: it uses the `curl` and
`tar` that come with Windows 10 (1803 or later) and Windows 11. Outbound HTTPS (443) only.

**You'll be sent two things separately:** the **upload URL** and the **upload token**. The
token is a password: anyone who has it can send data for this shop.

## Setup

1. **Check Windows.** Windows 11, or Windows 10 version 1803 or later (`winver`).
   `curl --version` and `tar --version` should both work in a Command Prompt.

2. **Get the files.** Download
   [the ZIP](https://github.com/ekufta0530/lifesaver-windows-uploader/archive/refs/heads/main.zip),
   extract it, and rename the folder to `C:\LifeSaverUpload`.

3. **Find the LifeSaver folder:** the one that contains `ticket.dbf`. See
   [Finding the LifeSaver folder](#finding-the-lifesaver-folder) below.

4. **Configure.** In `C:\LifeSaverUpload`, copy `config.example.txt` to `config.txt` and set:
   ```
   DATA_DIR=<the folder from step 3>
   UPLOAD_URL=<the upload URL you were sent>
   UPLOAD_TOKEN=<the token you were sent>
   ```
   No quotes, no spaces around `=`.

5. **Test.** In an **Administrator** Command Prompt:
   ```
   cd C:\LifeSaverUpload
   upload.bat
   ```
   It takes a minute or two and should end with `OK: uploaded, HTTP 201`.

6. **Schedule it to run every night (required).** In the same Administrator Command Prompt:
   - data on this PC: `install.bat`
   - data on a network share: `install.bat DOMAIN\user`, with an account that can read the
     share (it asks for the password twice)

   This creates two tasks in Task Scheduler: **LifeSaver Upload**, every night at 02:00, and
   **LifeSaver Upload (startup)**, 15 minutes after Windows starts, which catches up on nights
   the PC was off. It also locks `config.txt` to administrators and the task's account. For a
   different time, change `AT` at the top of `install.bat` before running it.

   Confirm it: `schtasks /Run /TN "LifeSaver Upload"`, wait a minute or two, and check that
   `upload.log` ends with a new `OK: uploaded` line. Leave the PC on (not asleep) overnight
   if you can; if it's off at 02:00, the startup task uploads the next time it's turned on.

Please don't test with other data: whatever is sent becomes what the shop's reports show.

---

## Finding the LifeSaver folder

LifeSaver usually keeps its program and its data in **one folder**, often something like
`C:\LifeSaver`, though the drive and name vary. The quickest ways to find it:

- Right-click the LifeSaver shortcut → **Properties** → **Start in**, or **Open File Location**.
- Or search the drives for `ticket.dbf`.

The right folder looks like this: a few hundred files, with `LifeSaver.exe`, many `.dbf`,
`.fpt` and `.cdx` files, and some subfolders, all side by side. It must contain these 9
files, which are the only ones the uploader reads and sends (capitalisation doesn't matter):

```
ticket.dbf   ticket.fpt   lifecust.dbf   billsum.dbf   bill.dbf
payment.dbf  paydetail.dbf   moulding.dbf   mat.dbf
```

Everything else in the folder is ignored. `ticket.dbf` is usually the biggest file there
(often tens of MB) and was modified today or recently. A small or old one is probably a backup copy: use the folder
LifeSaver actually runs from.

If the shop runs LifeSaver on more than one PC, the data is normally on one of them (or a
server) and the others open it over the network. Point `DATA_DIR` at that shared folder by its
UNC path, for example `\\FRONTDESK\LifeSaver`, and use `install.bat DOMAIN\user` (step 6).

## If it breaks

Everything is logged in `C:\LifeSaverUpload\upload.log`, newest at the bottom. Each run
starts with `==== start` and ends with either `OK: uploaded` or a `FAILED:` line.

| `FAILED:` line says | What to do |
|---|---|
| `no ticket.dbf in ...` | `DATA_DIR` is wrong or unreachable: the server was off, or the task runs as SYSTEM but the data is on the network (re-run `install.bat` with an account, step 6). |
| `could not copy the tables` | The files were locked or unreachable. The robocopy lines just above say which. |
| `config.txt has no DATA_DIR, or this Windows account cannot read config.txt` | After `install.bat` only administrators and the task's account can read `config.txt`. Run `upload.bat` from an Administrator Command Prompt; edit `config.txt` with Notepad as Administrator. |
| `HTTP 401` | Wrong `UPLOAD_TOKEN` or `UPLOAD_URL`, or the token was replaced. Ask for the current one. |
| `HTTP 400` | The server rejected the data; its reason is on the next line (usually a missing table). Check `DATA_DIR`. |
| `HTTP 404` | `UPLOAD_URL` is wrong. |
| `no good answer from the upload address after 6 tries` | No internet, or a firewall/proxy blocks it; the curl error just above says which. `CRYPT_E_REVOCATION_OFFLINE` means a firewall blocks Windows' certificate checks. |
| `the zip is ... over the 30 MB upload limit` | Tell us. |
| `curl.exe not found` / `tar.exe not found` | Windows is older than Windows 10 1803. Tell us. |

Running `upload.bat` twice is harmless: the server recognises data it already has.

## Reference

| File | What it is |
|---|---|
| `upload.bat` | The nightly job: copies the 9 tables, zips them, uploads the zip (retrying 6 times, 5 minutes apart), logs to `upload.log`, and sends each run's log to the site so the shop's admins can see whether it worked. |
| `config.example.txt` | Template for `config.txt`. |
| `install.bat` | Run as Administrator: creates the two scheduled tasks and locks `config.txt`. Change `AT` at its top for a time other than 02:00. |
| `uninstall.bat` | Removes the scheduled tasks. |

Files uploaded: the 9 listed in [Finding the LifeSaver folder](#finding-the-lifesaver-folder).

Made on the Windows box and never in git: `config.txt` (holds the token), `upload.log`, `run.log` (the latest run), and
`work\` (a temporary copy, deleted after each run). Customer data, the upload URL and the
token never go in this repo.

**Removing it:** run `uninstall.bat` as Administrator, then delete `C:\LifeSaverUpload`.

**Replacing the older Google Drive (rclone) version:** `install.bat` replaces its
"LifeSaver Upload" task. Delete `rclone.exe`, `rclone.conf` and `staging\` from the folder,
and remove rclone's access at https://myaccount.google.com/permissions.
