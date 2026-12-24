#!/usr/bin/env bash
# Waybar module: Tailscale + Syncthing status.
#   text   "ts sync" — ✗ marks a broken part, ⇅ marks an active transfer, ! marks out-of-sync
#   class  on | syncing | down
# Click opens the Syncthing web UI. Only meaningful parts of the tooltip are
# shown: tailnet address, online peers, and per-folder sync state.

exec python3 - <<'PYEOF'
import json, re, pathlib, subprocess, urllib.request

# ── tailscale ────────────────────────────────────────────────────────────────
ts_text, ts_tip = "ts✗", ["tailscale: down"]
try:
    s = json.loads(subprocess.run(["tailscale", "status", "--json"],
                                  capture_output=True, timeout=4).stdout)
    state = s.get("BackendState", "")
    if state == "Running":
        ip = (s.get("Self") or {}).get("TailscaleIPs", ["?"])[0]
        peers = s.get("Peer") or {}
        online = [p for p in peers.values() if p.get("Online")]
        names = ", ".join((p.get("DNSName") or "?").rstrip(".") for p in online) or "none"
        ts_text, ts_tip = "ts", [f"tailscale: up ({ip})",
                                 f"peers online: {len(online)} ({names})"]
    elif state:
        ts_text, ts_tip = "ts✗", [f"tailscale: {state.lower()}"]
except Exception:
    pass

# ── syncthing ────────────────────────────────────────────────────────────────
st_text, st_tip = "sync✗", ["syncthing: unreachable"]
try:
    key = ""
    for p in (pathlib.Path.home() / ".local/state/syncthing/config.xml",
              pathlib.Path.home() / ".config/syncthing/config.xml"):
        if p.exists():
            m = re.search(r"<apikey>([^<]+)</apikey>", p.read_text())
            key = m.group(1) if m else ""
            break

    def get(path):
        req = urllib.request.Request("http://127.0.0.1:8384" + path,
                                     headers={"X-API-Key": key})
        return json.load(urllib.request.urlopen(req, timeout=4))

    folders = get("/rest/config/folders")
    try:
        ver = get("/rest/system/version").get("version", "?").lstrip("v")
    except Exception:
        ver = "?"
    st_text, st_tip = "sync", [f"syncthing v{ver}"]
    syncing = out_of_sync = False
    for f in folders:
        d = get("/rest/db/status?folder=" + f["id"])
        label = f.get("label") or f["id"]
        need = d.get("needBytes", 0)
        if need > 0:
            if d.get("state") in ("syncing", "scanning"):
                syncing = True
                st_text = "sync ⇅"
                st_tip.append(f"{label}: syncing ({need / 1e6:.1f} MB left)")
            else:
                out_of_sync = True
                st_text = "sync!"
                st_tip.append(f"{label}: out of sync ({need / 1e6:.1f} MB)")
        else:
            st_tip.append(f"{label}: up to date ({d.get('globalFiles', 0)} files)")
except Exception:
    pass

text = f"{ts_text} {st_text}"
if "✗" in text or "!" in text:
    cls = "down"
elif "⇅" in text:
    cls = "syncing"
else:
    cls = "on"
tip = "\n".join(ts_tip + st_tip + ["click to open the web UI"])
print(json.dumps({"text": text, "tooltip": tip, "class": cls}))
PYEOF
