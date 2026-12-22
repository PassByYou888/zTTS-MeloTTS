# -*- coding: utf-8 -*-
"""zTTS-MeloTTS text-file batch demo.

Reads a UTF-8 text file (paragraph mode: blank-line separated paragraphs, or
--mode line: one non-empty line per segment), synthesizes every segment via
the LingoFuse HTTP Bridge (POST /TTS/tts.synthesize), writes numbered WAV files
and a polished self-contained report.html with audio players and metadata.
"""

from __future__ import annotations

import argparse
import datetime as _dt
import html
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[2]


def _resolve_out_root(explicit: str | None) -> Path:
    if explicit:
        return Path(explicit).resolve()
    cfg_path = REPO_ROOT / "config" / "service.json"
    out_dir = "${TTS_LAB_ROOT}/out"
    try:
        cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
        out_dir = str(cfg.get("out_dir") or out_dir)
    except Exception:
        pass
    lab_root = os.environ.get("TTS_LAB_ROOT") or str(REPO_ROOT / "data")
    out_dir = out_dir.replace("${TTS_LAB_ROOT}", lab_root).replace("${REPO_ROOT}", str(REPO_ROOT))
    if not os.path.isabs(out_dir):
        out_dir = str(REPO_ROOT / out_dir)
    return Path(out_dir).resolve()


def _read_text(path: Path) -> str:
    raw = path.read_bytes()
    for enc in ("utf-8-sig", "utf-8", "gb18030"):
        try:
            return raw.decode(enc)
        except Exception:
            continue
    return raw.decode("utf-8", errors="replace")


def split_segments(text: str, mode: str, limit: int) -> list[str]:
    if mode == "line":
        parts = [ln.strip() for ln in text.splitlines() if ln.strip()]
    else:
        blocks = re.split(r"\n\s*\n+", text.replace("\r\n", "\n").replace("\r", "\n"))
        parts = []
        for block in blocks:
            s = " ".join(line.strip() for line in block.splitlines() if line.strip())
            if s:
                parts.append(s)
    if limit > 0:
        parts = parts[:limit]
    return parts


def bridge_synthesize(bridge: str, payload: dict, timeout: float = 330.0) -> dict:
    url = bridge.rstrip("/") + "/TTS/tts.synthesize"
    body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(url, data=body, method="POST", headers={"Content-Type": "application/json; charset=utf-8"})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            text = resp.read().decode("utf-8", errors="replace")
            obj = json.loads(text)
    except urllib.error.HTTPError as exc:
        text = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError("bridge HTTP %s: %s" % (exc.code, text[:600]))
    except Exception as exc:
        raise RuntimeError("LingoFuse HTTP Bridge unreachable (%s): %s" % (url, exc))
    if not isinstance(obj, dict) or not obj.get("ok"):
        err = obj.get("error") if isinstance(obj, dict) else obj
        raise RuntimeError("Synthesis failed: %s" % json.dumps(err, ensure_ascii=False)[:600])
    return obj.get("data") or {}


def fmt_bytes(n: int) -> str:
    n = int(n or 0)
    if n >= 1048576:
        return "%.2f MB" % (n / 1048576.0)
    if n >= 1024:
        return "%.1f KB" % (n / 1024.0)
    return "%d B" % n


def build_report_html(title: str, segments: list[dict], source_name: str, engine_info: dict) -> str:
    total_dur = sum(float(x.get("duration_s") or 0) for x in segments)
    total_synth = sum(float(x.get("synth_s") or 0) for x in segments)
    avg_rtf = (total_synth / total_dur) if total_dur > 0 else 0.0
    now = _dt.datetime.now().strftime("%Y-%m-%d %H:%M")
    cards = []
    for idx, seg in enumerate(segments, 1):
        wav = html.escape(Path(seg["audio_path"]).name)
        text = html.escape(seg["text"])
        dur = float(seg.get("duration_s") or 0)
        synth = float(seg.get("synth_s") or 0)
        rtf = float(seg.get("rtf") or 0)
        size = fmt_bytes(int(seg.get("file_bytes") or 0))
        cards.append(
            """
    <article class="seg">
      <div class="seg-head">
        <div class="num">%02d</div>
        <div class="seg-title">Segment %02d</div>
        <div class="badge">%.2f s · RTF %.2f · %s</div>
      </div>
      <p class="text">%s</p>
      <audio controls preload="metadata" src="%s"></audio>
      <div class="seg-foot"><span>Synthesis %.2f s</span><span>%s</span><a class="dl" href="%s" download>Download WAV</a></div>
    </article>"""
            % (idx, idx, dur, rtf, size, text, wav, synth, html.escape(os.path.basename(seg["audio_path"])), wav)
        )
    cards_html = "\n".join(cards)
    return """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>%s · zTTS-MeloTTS File Synthesis Report</title>
<style>
:root { --bg:#07101f; --panel:rgba(16,30,54,.9); --line:rgba(125,211,252,.17); --text:#f3f7ff; --muted:#94a9c7; --cyan:#38bdf8; --teal:#2dd4bf; }
* { box-sizing:border-box; }
body { margin:0; color:var(--text); font-family:"Segoe UI",system-ui,sans-serif;
  background: radial-gradient(900px 500px at 8%% -10%%, rgba(56,189,248,.25), transparent 60%%),
              radial-gradient(760px 480px at 96%% 0%%, rgba(167,139,250,.22), transparent 62%%),
              radial-gradient(700px 500px at 50%% 110%%, rgba(45,212,191,.16), transparent 62%%), var(--bg);
  -webkit-font-smoothing:antialiased; }
.wrap { width:min(1020px,100%%); margin:0 auto; padding:30px 22px 42px; }
.hero { border:1px solid var(--line); border-radius:24px; padding:24px 26px; margin-bottom:18px;
  background:linear-gradient(125deg, rgba(56,189,248,.13), rgba(167,139,250,.11) 55%%, rgba(45,212,191,.08));
  box-shadow:0 24px 70px rgba(0,0,0,.42); display:flex; justify-content:space-between; gap:18px; align-items:flex-end; }
.kicker { color:#7dd3fc; font-size:12px; letter-spacing:.14em; text-transform:uppercase; margin-bottom:8px; }
h1 { margin:0 0 8px; font-size:29px; letter-spacing:-.03em; }
.sub { margin:0; color:#b9cae3; font-size:13px; line-height:1.7; }
.summary { display:flex; gap:10px; flex-wrap:wrap; justify-content:flex-end; }
.stat { min-width:104px; padding:11px 13px; border-radius:15px; border:1px solid rgba(148,163,184,.18); background:rgba(6,15,29,.45); text-align:right; }
.stat b { display:block; font-size:20px; letter-spacing:-.02em; color:#dff4ff; font-variant-numeric:tabular-nums; }
.stat span { color:var(--muted); font-size:11px; }
.seg { border:1px solid var(--line); border-radius:20px; padding:19px 21px; margin-top:13px;
  background:linear-gradient(180deg, rgba(18,33,59,.88), rgba(10,20,38,.9)); box-shadow:0 16px 42px rgba(0,0,0,.3); }
.seg-head { display:flex; align-items:center; gap:10px; margin-bottom:10px; }
.num { width:31px; height:31px; border-radius:10px; display:grid; place-items:center; color:#03121e; font-weight:800; font-size:12px;
  background:linear-gradient(135deg,#38bdf8,#2dd4bf); box-shadow:0 8px 20px rgba(45,212,191,.25); }
.seg-title { font-weight:700; font-size:14px; }
.badge { margin-left:auto; font-size:11px; color:#bcd3ef; border:1px solid rgba(148,163,184,.2); border-radius:999px; padding:4px 9px; background:rgba(8,17,32,.5); }
.text { margin:0 0 13px; font-size:16px; line-height:1.8; color:#e8f2ff; }
audio { width:100%%; height:40px; margin-bottom:10px; }
.seg-foot { display:flex; align-items:center; gap:15px; color:var(--muted); font-size:11px; }
.seg-foot .dl { margin-left:auto; text-decoration:none; color:#d8f3ff; border:1px solid rgba(125,211,252,.3); background:rgba(56,189,248,.09); border-radius:9px; padding:6px 10px; }
.foot { margin-top:18px; color:var(--muted); font-size:11px; display:flex; justify-content:space-between; gap:10px; flex-wrap:wrap; }
@media (max-width:640px) { .hero { flex-direction:column; align-items:flex-start; } .summary { justify-content:flex-start; } .badge { display:none; } }
</style>
</head>
<body>
<div class="wrap">
  <section class="hero">
    <div>
      <div class="kicker">zTTS-MeloTTS · File Batch Demo 1513</div>
      <h1>%s</h1>
      <p class="sub">Source: %s · %d segments · Synthesized via LingoFuse HTTP Bridge POST /TTS/tts.synthesize · Voice %s</p>
    </div>
    <div class="summary">
      <div class="stat"><b>%d</b><span>Segments</span></div>
      <div class="stat"><b>%.2f s</b><span>Total duration</span></div>
      <div class="stat"><b>%.2f</b><span>Average RTF</span></div>
    </div>
  </section>
%s
  <div class="foot"><span><b>zTTS-MeloTTS</b> · MeloTTS ZH voice · 44.1 kHz WAV</span><span>Service runtime %.1f s · %s</span></div>
</div>
</body>
</html>
""" % (
        html.escape(title),
        html.escape(title),
        html.escape(source_name),
        len(segments),
        html.escape(str(engine_info.get("voice") or "ZH")),
        len(segments),
        total_dur,
        avg_rtf,
        cards_html,
        total_synth,
        now,
    )


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="zTTS-MeloTTS text-file batch demo via LingoFuse HTTP Bridge")
    ap.add_argument("--file", required=True, help="input UTF-8 text file")
    ap.add_argument("--mode", choices=["paragraph", "line"], default="paragraph", help="paragraph: blank-line separated; line: one non-empty line per WAV")
    ap.add_argument("--bridge", default="http://127.0.0.1:8081", help="LingoFuse HTTP Bridge base URL")
    ap.add_argument("--voice", default="ZH", help="MeloTTS voice id (default ZH)")
    ap.add_argument("--speed", type=float, default=1.0, help="speech speed (0.5..2.0)")
    ap.add_argument("--title", default="", help="report title (default input file stem)")
    ap.add_argument("--out-dir", default=None, help="output directory (default <out>/file_demo_<timestamp>)")
    ap.add_argument("--limit", type=int, default=0, help="max segments to synthesize (0 = all)")
    args = ap.parse_args(argv)

    src = Path(args.file).resolve()
    if not src.is_file():
        print("ERROR: input file not found: %s" % src, file=sys.stderr)
        return 2
    text = _read_text(src)
    segments = split_segments(text, args.mode, args.limit)
    if not segments:
        print("ERROR: no non-empty text segments found in %s" % src, file=sys.stderr)
        return 2

    if args.out_dir:
        out_dir = Path(args.out_dir).resolve()
    else:
        stamp = time.strftime("%Y%m%d_%H%M%S")
        out_dir = _resolve_out_root(None) / ("file_demo_%s" % stamp)
    out_dir.mkdir(parents=True, exist_ok=True)
    title = args.title.strip() or src.stem
    print("[file-demo] source=%s mode=%s segments=%d" % (src, args.mode, len(segments)), flush=True)
    print("[file-demo] bridge=%s out_dir=%s" % (args.bridge, out_dir), flush=True)

    results: list[dict] = []
    t_all = time.time()
    for idx, seg_text in enumerate(segments, 1):
        wav_name = "%02d_%s.wav" % (idx, re.sub(r"[^A-Za-z0-9_-]+", "_", src.stem)[:24] or "seg")
        wav_path = out_dir / wav_name
        payload = {"text": seg_text, "engine": "melotts", "voice": args.voice, "speed": args.speed, "out": str(wav_path)}
        t0 = time.time()
        try:
            data = bridge_synthesize(args.bridge, payload)
        except Exception as exc:
            print("[%d/%d] FAILED: %s" % (idx, len(segments), exc), file=sys.stderr)
            return 1
        item = {
            "index": idx,
            "text": seg_text,
            "audio_path": str(wav_path),
            "audio_name": wav_name,
            "duration_s": float(data.get("duration_s") or 0),
            "synth_s": float(data.get("synth_s") or 0),
            "rtf": float(data.get("rtf") or 0),
            "sample_rate": int(data.get("sample_rate") or 0),
            "file_bytes": int(data.get("file_bytes") or wav_path.stat().st_size),
            "wall_ms": float(data.get("wall_ms") or 0),
            "voice": str(data.get("voice") or args.voice),
            "speaker_id": data.get("speaker_id"),
        }
        results.append(item)
        print("[%d/%d] OK  %-18s %5.2fs audio  synth %5.2fs  RTF %.2f  %s" % (
            idx, len(segments), wav_name, item["duration_s"], item["synth_s"], item["rtf"], fmt_bytes(item["file_bytes"])), flush=True)

    elapsed = time.time() - t_all
    report_path = out_dir / "report.html"
    report_path.write_text(build_report_html(title, results, src.name, {"voice": args.voice}), encoding="utf-8")
    manifest = {
        "tool": "zTTS-MeloTTS File Batch Demo 1513",
        "source_file": str(src),
        "title": title,
        "mode": args.mode,
        "bridge": args.bridge,
        "voice": args.voice,
        "speed": args.speed,
        "segments_total": len(results),
        "total_duration_s": round(sum(x["duration_s"] for x in results), 3),
        "total_synth_s": round(sum(x["synth_s"] for x in results), 3),
        "elapsed_s": round(elapsed, 2),
        "created_at": _dt.datetime.now().isoformat(timespec="seconds"),
        "segments": results,
    }
    (out_dir / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print("[file-demo] DONE %d/%d segments, report=%s, manifest=%s, elapsed=%.1fs" % (
        len(results), len(results), report_path, out_dir / "manifest.json", elapsed), flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())