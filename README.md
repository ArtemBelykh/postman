# Postman Workspace Export

Export all **collections**, **environments**, and **globals** from one (or all) Postman workspaces to plain JSON files. Handy for versioning your Postman assets in Git.

---

## Features

- 🔄 Export a **single workspace** (`-w <workspace_id>`) or **all workspaces** (no `-w`)
- 📁 Saves each workspace into its own folder with `collections/` and `environments/`
- 🌐 Includes **globals** (`globals.json`)
- 🧾 Safe filenames; collection/env name + UID in each file
- 🧰 Plain Bash + `curl` + `jq` (no Node required)

---

## Requirements

- Bash (macOS/Linux)
- `curl`
- `jq`  
  - Fedora: `sudo dnf install -y jq`  
  - Ubuntu/Debian: `sudo apt-get install -y jq`  
  - macOS (Homebrew): `brew install jq`

---

## Installation

```bash
# clone your repo or drop the script in any folder
chmod +x postman-export.sh
```

---

## Getting a Postman API Key & Workspace ID

1. **API Key**
   - Postman app → **Settings → API Keys** → **Create API Key**.
   - Copy the value (treat it like a password).

2. **Workspace ID**
   - Option A (API):  
     ```bash
     curl -H "X-Api-Key: <YOUR_KEY>" https://api.getpostman.com/workspaces | jq
     ```
     Grab the `"id"` of the workspace you want.
   - Option B (App/URL): open the workspace in Postman; the URL usually contains its ID.

---

## Usage

### Quick Start (export one workspace)

```bash
API_KEY="YOUR_POSTMAN_API_KEY" ./postman-export.sh -w <workspace_id> -o ~/Downloads/postman_backup
```

### Explicit key flag

```bash
./postman-export.sh -k "YOUR_POSTMAN_API_KEY"   -w <workspace_id>   -o ~/Downloads/postman_backup
```

### Export **all** workspaces

```bash
API_KEY="YOUR_POSTMAN_API_KEY" ./postman-export.sh -o ./postman_export
```

### Help

```bash
./postman-export.sh -h
```

---

## Output Layout

```
postman_backup/
├── globals.json
├── <workspace-name>_<workspace-id>/
│   ├── collections/
│   │   ├── My_Collection_<uid>.json
│   │   └── Another_Collection_<uid>.json
│   └── environments/
│       ├── Dev_<uid>.json
│       └── Prod_<uid>.json
```

- **Collections** are saved in `collections/` (format: full JSON payload from Postman API).
- **Environments** are saved in `environments/`.
- **Globals** are saved once at the root as `globals.json`.

> Tip: Commit these JSON files to Git to track changes over time.

---

## Importing Back to Postman

- **Collections**: Postman → **Collections** → **Import** → choose the JSON file.  
- **Environments**: Postman → **Environments** → **Import**.  
- **Globals**: Postman API or Postman app (depending on version) — you can POST the `globals.json` to the `/globals` endpoint if needed.

---

## Common Issues & Troubleshooting

- **401 Unauthorized**  
  The API key is missing/invalid. Re-run with `-k` or `API_KEY="..."`.

- **`instanceNotFoundError` when fetching a collection**  
  You might be passing a **workspace ID** to a **collection** endpoint. Use the script; it first lists collections for the workspace and then downloads each by **UID**.

- **Empty output folders**  
  The chosen workspace has no collections/environments, or your assets are still in **Scratch Pad**. Move them into a workspace in the app and re-run.

- **Corporate proxy / SSL MITM**  
  Configure `https_proxy`/`http_proxy` environment variables for `curl`.

---

## Security Notes

- Treat your API key like a password. **Do not commit it** to Git.
- Prefer setting the key via an environment variable (`API_KEY="..."`) rather than hardcoding.
- Revoke/regenerate the key immediately if it was ever exposed.

---

## Example: Full Command

```bash
API_KEY="YOUR_POSTMAN_API_KEY" ./postman-export.sh   -w c26df2b8-12b3-48c7-997e-5b906984232b   -o ~/Downloads/postman_backup
```

---

## Script Options

- `-k <key>` – Postman API key (or use `API_KEY` env var)
- `-w <workspace_id>` – target workspace (omit to export all)
- `-o <path>` – output directory (default: `postman_export`)
- `-h` – help/usage

---

## FAQ

**Q: Does it export History?**  
A: No. Save requests to a collection first, then export the collection.

**Q: What collection format is used?**  
A: Raw Postman API JSON (`/collections/:uid`). You can import it directly.

**Q: Can I run it in CI?**  
A: Yes. It exits non-zero on failures. Store the API key as a secret.

---

## License

MIT (or your preferred license).
