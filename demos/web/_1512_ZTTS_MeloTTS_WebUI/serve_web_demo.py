# -*- coding: utf-8 -*-
"""zTTS-MeloTTS WebUI demo server.

Serves a mobile-friendly page and proxies synthesis requests to the LingoFuse
HTTP Bridge (POST /TTS/tts.synthesize), then exposes the generated WAV files
over HTTP so phones and browsers on the same LAN can play/download them.

Chain: browser/phone -> this server -> LingoFuse HTTP Bridge -> TTS App (ipc:tts).
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[2]


def _resolve_out_dir(explicit: str | None) -> Path:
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


def _safe_wav_name(raw: str) -> str | None:
    name = urllib.parse.unquote(raw)
    if not re.fullmatch(r"[A-Za-z0-9._-]+\.wav", name):
        return None
    if name.startswith("."):
        return None
    return name


class DemoHandler(BaseHTTPRequestHandler):
    server_version = "zTTS-MeloTTS-WebUI/1.0"
    bridge_url = "http://127.0.0.1:8081"
    out_dir = Path(".")

    def log_message(self, fmt: str, *args) -> None:
        sys.stderr.write("[web] " + (fmt % args) + "\n")

    # ---------------------------------------------------------------- helpers
    def _json(self, code: int, obj: dict) -> None:
        data = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def _read_json(self) -> dict:
        length = int(self.headers.get("Content-Length") or "0")
        if length <= 0 or length > 1024 * 1024:
            raise ValueError("Request body is empty or too large")
        raw = self.rfile.read(length)
        obj = json.loads(raw.decode("utf-8"))
        if not isinstance(obj, dict):
            raise ValueError("Request body must be a JSON object")
        return obj

    def _bridge_post(self, api: str, payload: dict, timeout: float = 330.0) -> tuple[int, dict]:
        url = self.bridge_url.rstrip("/") + "/TTS/" + api
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        req = urllib.request.Request(url, data=body, method="POST", headers={"Content-Type": "application/json; charset=utf-8"})
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                text = resp.read().decode("utf-8", errors="replace")
                try:
                    return resp.status, json.loads(text)
                except Exception:
                    return resp.status, {"ok": False, "error": {"code": "BAD_BRIDGE_RESPONSE", "message": text[:500]}}
        except urllib.error.HTTPError as exc:
            text = exc.read().decode("utf-8", errors="replace")
            try:
                obj = json.loads(text)
            except Exception:
                obj = {"ok": False, "error": {"code": "BRIDGE_HTTP_%s" % exc.code, "message": text[:500]}}
            return exc.code, obj
        except Exception as exc:
            return 502, {"ok": False, "error": {"code": "BRIDGE_UNREACHABLE", "message": "LingoFuse HTTP Bridge is not running or unreachable: %s" % exc}}

    # ------------------------------------------------------------------ routes
    def do_GET(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path in ("/", "/index.html"):
            self._serve_index()
            return
        if parsed.path == "/api/health":
            self._health()
            return
        if parsed.path.startswith("/audio/"):
            self._serve_audio(parsed.path[len("/audio/"):])
            return
        self._json(HTTPStatus.NOT_FOUND, {"ok": False, "error": {"code": "NOT_FOUND", "message": parsed.path}})

    def do_HEAD(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path.startswith("/audio/"):
            self._serve_audio(parsed.path[len("/audio/"):], head_only=True)
            return
        self.send_response(HTTPStatus.OK)
        self.end_headers()

    def do_POST(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/api/synthesize":
            self._synthesize()
            return
        self._json(HTTPStatus.NOT_FOUND, {"ok": False, "error": {"code": "NOT_FOUND", "message": parsed.path}})

    def _serve_index(self) -> None:
        index = HERE / "index.html"
        data = index.read_bytes()
        self.send_response(HTTPStatus.OK)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def _health(self) -> None:
        code, obj = self._bridge_post("tts.ping", {}, timeout=4.0)
        ok = code == 200 and bool(obj.get("ok"))
        self._json(HTTPStatus.OK, {
            "ok": ok,
            "bridge": self.bridge_url,
            "bridge_http": code,
            "bridge_response": obj,
            "out_dir": str(self.out_dir),
        })

    def _synthesize(self) -> None:
        try:
            body = self._read_json()
        except Exception as exc:
            self._json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": {"code": "BAD_REQUEST", "message": str(exc)}})
            return
        text = str(body.get("text") or "").strip()
        if not text:
            self._json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": {"code": "TEXT_EMPTY", "message": "Please enter text to synthesize"}})
            return
        voice = str(body.get("voice") or "ZH").strip() or "ZH"
        try:
            speed = max(0.5, min(2.0, float(body.get("speed") or 1.0)))
        except Exception:
            speed = 1.0
        payload = {"text": text, "engine": "melotts", "voice": voice, "speed": speed}
        code, obj = self._bridge_post("tts.synthesize", payload)
        if not (code == 200 and obj.get("ok")):
            err = obj.get("error")
            if not isinstance(err, dict):
                err = {"code": "SYNTH_FAILED", "message": str(obj)[:500]}
            self._json(HTTPStatus.BAD_GATEWAY, {"ok": False, "error": err, "raw": obj})
            return
        data = obj.get("data") or {}
        audio_path = str(data.get("audio_path") or "")
        name = _safe_wav_name(os.path.basename(audio_path)) if audio_path else None
        if not name or not (self.out_dir / name).is_file():
            self._json(HTTPStatus.BAD_GATEWAY, {"ok": False, "error": {"code": "AUDIO_NOT_FOUND", "message": "Synthesis returned but WAV was not found: %s" % audio_path}})
            return
        data = dict(data)
        data["audio_url"] = "/audio/" + urllib.parse.quote(name)
        data["audio_name"] = name
        self._json(HTTPStatus.OK, {"ok": True, "data": data})

    def _serve_audio(self, raw_name: str, head_only: bool = False) -> None:
        name = _safe_wav_name(raw_name)
        if not name:
            self._json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": {"code": "BAD_AUDIO_NAME"}})
            return
        path = (self.out_dir / name).resolve()
        try:
            if path.parent != self.out_dir or not path.is_file():
                raise FileNotFoundError(str(path))
        except Exception:
            self._json(HTTPStatus.NOT_FOUND, {"ok": False, "error": {"code": "AUDIO_NOT_FOUND", "message": name}})
            return
        size = path.stat().st_size
        start, end = 0, size - 1
        status = HTTPStatus.OK
        range_header = self.headers.get("Range")
        if range_header and range_header.startswith("bytes="):
            spec = range_header.split("=", 1)[1].split(",", 1)[0].strip()
            try:
                a, b = spec.split("-", 1)
                if a:
                    start = int(a)
                if b:
                    end = min(int(b), size - 1)
                if start > end or start >= size:
                    raise ValueError("bad range")
                status = HTTPStatus.PARTIAL_CONTENT
            except Exception:
                self.send_response(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
                self.send_header("Content-Range", "bytes */%d" % size)
                self.end_headers()
                return
        length = end - start + 1
        self.send_response(status)
        self.send_header("Content-Type", "audio/wav")
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Range", "bytes %d-%d/%d" % (start, end, size))
        self.send_header("Content-Length", str(length))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if head_only:
            return
        with open(path, "rb") as fh:
            fh.seek(start)
            remaining = length
            while remaining > 0:
                chunk = fh.read(min(65536, remaining))
                if not chunk:
                    break
                self.wfile.write(chunk)
                remaining -= len(chunk)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="zTTS-MeloTTS mobile-friendly WebUI demo (LingoFuse HTTP Bridge backend)")
    ap.add_argument("--host", default="0.0.0.0", help="listen address (default 0.0.0.0 so phones on the LAN can connect)")
    ap.add_argument("--port", type=int, default=8091)
    ap.add_argument("--bridge", default="http://127.0.0.1:8081", help="LingoFuse HTTP Bridge base URL")
    ap.add_argument("--out-dir", default=None, help="WAV output directory (default from config/service.json)")
    args = ap.parse_args(argv)

    out_dir = _resolve_out_dir(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    DemoHandler.bridge_url = args.bridge
    DemoHandler.out_dir = out_dir
    httpd = ThreadingHTTPServer((args.host, args.port), DemoHandler)
    print("[web] zTTS-MeloTTS WebUI: http://127.0.0.1:%d/" % args.port, flush=True)
    print("[web] LingoFuse HTTP Bridge: %s/TTS/tts.synthesize" % args.bridge.rstrip("/"), flush=True)
    print("[web] WAV directory: %s" % out_dir, flush=True)
    print("[web] Phone access: http://<this-PC-LAN-IP>:%d/" % args.port, flush=True)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        httpd.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())