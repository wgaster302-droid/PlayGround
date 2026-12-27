#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="${PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
cd "$PROJECT_DIR"
PORT="${PORT:-${APP_PORT:-3000}}"
BUILD_DIR="$PROJECT_DIR/dist"
METADATA_FILE="/home/runner/work/_temp/omgithub-web/deployment-output.json"

/usr/bin/time -p test -d "$PROJECT_DIR/public"
if [[ -f "$PROJECT_DIR/package.json" ]]; then
  if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
    /usr/bin/time -p npm ci --no-audit --no-fund
  else
    /usr/bin/time -p npm install --no-audit --no-fund
  fi
  if node -e "const p=require('./package.json'); process.exit(p.scripts?.build ? 0 : 1)"; then
    /usr/bin/time -p npm run build
  else
    /usr/bin/time -p rm -rf "$BUILD_DIR"
    /usr/bin/time -p mkdir -p "$BUILD_DIR"
    /usr/bin/time -p cp -a "$PROJECT_DIR/public/." "$BUILD_DIR/"
  fi
else
  /usr/bin/time -p rm -rf "$BUILD_DIR"
  /usr/bin/time -p mkdir -p "$BUILD_DIR"
  /usr/bin/time -p cp -a "$PROJECT_DIR/public/." "$BUILD_DIR/"
fi
/usr/bin/time -p test -f "$BUILD_DIR/index.html"
/usr/bin/time -p mkdir -p "$(dirname "$METADATA_FILE")"
/usr/bin/time -p node -e 'const fs=require("node:fs"); fs.writeFileSync(process.argv[1], JSON.stringify({project:process.argv[2],directory:process.argv[3]}));' "$METADATA_FILE" "$PROJECT_DIR" "$BUILD_DIR"

/usr/bin/time -p node -e '
const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const root = path.resolve(process.argv[1]);
const port = Number(process.env.PORT || 3000);
const mime = {".html":"text/html; charset=utf-8", ".js":"text/javascript; charset=utf-8", ".css":"text/css; charset=utf-8", ".json":"application/json", ".png":"image/png", ".jpg":"image/jpeg", ".svg":"image/svg+xml", ".ico":"image/x-icon"};
http.createServer((req,res) => {
  const pathname = new URL(req.url, "http://localhost").pathname;
  if (pathname === "/favicon.ico") { res.writeHead(204); return res.end(); }
  let file = path.resolve(root, "." + decodeURIComponent(pathname));
  if (!file.startsWith(root + path.sep) && file !== root) { res.writeHead(403); return res.end("Forbidden"); }
  try { if (fs.statSync(file).isDirectory()) file = path.join(file, "index.html"); }
  catch { if (!path.extname(file)) file = path.join(root, "index.html"); }
  fs.readFile(file, (err,data) => {
    if (err) { res.writeHead(err.code === "ENOENT" ? 404 : 500); return res.end("Not found"); }
    res.writeHead(200, {"Content-Type":mime[path.extname(file)] || "application/octet-stream", "Cache-Control":"no-cache"});
    res.end(data);
  });
}).listen(port, "0.0.0.0", () => console.log(`Serving ${root} on port ${port}`));
' "$BUILD_DIR"
