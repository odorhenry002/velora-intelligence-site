import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import { spawnSync } from "node:child_process";

const root = process.cwd();
const ignored = new Set([".git", "node_modules", ".next", "dist", "build"]);
const files = [];
function walk(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.isDirectory() && ignored.has(entry.name)) continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(full);
    else if (/\.(html|js|mjs|ts|json|yml|yaml|md|sql)$/i.test(entry.name)) files.push(full);
  }
}
walk(root);
const errors = [];
const htmlFiles = files.filter(f => f.endsWith(".html"));
const idMap = new Map();
for (const file of htmlFiles) {
  const html = fs.readFileSync(file, "utf8");
  const ids = new Set();
  for (const m of html.matchAll(/\bid\s*=\s*["']([^"']+)["']/gi)) {
    if (ids.has(m[1])) errors.push(`${path.relative(root,file)}: duplicate id "${m[1]}"`);
    ids.add(m[1]);
  }
  idMap.set(file, ids);
}
for (const file of htmlFiles) {
  const html = fs.readFileSync(file, "utf8");
  const rel = path.relative(root, file);
  const markupOnly = html.replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi, "");
  for (const m of markupOnly.matchAll(/\b(?:href|src|action)\s*=\s*["']([^"']+)["']/gi)) {
    const raw = m[1].replaceAll("&amp;", "&").trim();
    if (!raw || /^(https?:|mailto:|tel:|javascript:|data:|blob:|\/\/)/i.test(raw) || raw.startsWith("#")) continue;
    let u;
    try { u = new URL(raw, "https://velora.local/" + rel.replaceAll(path.sep, "/")); }
    catch { errors.push(`${rel}: invalid local URL "${raw}"`); continue; }
    const pathname = decodeURIComponent(u.pathname).replace(/^\//, "");
    const target = path.resolve(root, pathname || "index.html");
    if (!target.startsWith(root + path.sep) && target !== path.join(root,"index.html")) {
      errors.push(`${rel}: path escapes site root "${raw}"`); continue;
    }
    if (!fs.existsSync(target) || !fs.statSync(target).isFile()) {
      errors.push(`${rel}: missing local target "${raw}"`); continue;
    }
    if (u.hash && target.endsWith(".html")) {
      const targetHtml = fs.readFileSync(target,"utf8");
      const wanted = decodeURIComponent(u.hash.slice(1));
      const hasId = new RegExp(`\\bid\\s*=\\s*["']${wanted.replace(/[.*+?^${}()|[\\]\\\\]/g,"\\\\$&")}["']`,"i").test(targetHtml);
      if (!hasId) errors.push(`${rel}: missing anchor "${raw}"`);
    }
  }
  for (const m of html.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)) {
    if (/\bsrc\s*=/.test(m[1]) || /application\/(ld\+json|json)/i.test(m[1])) continue;
    const js = m[2].trim();
    if (!js) continue;
    const extension = m[1].includes('type="module"') || m[1].includes("type='module'") ? ".mjs" : ".js";
    const tmp = path.join(os.tmpdir(), "velora-inline-" + process.pid + "-" + Math.random().toString(16).slice(2) + extension);
    fs.writeFileSync(tmp, js);
    const check = spawnSync(process.execPath, ["--check", tmp], { encoding: "utf8" });
    fs.rmSync(tmp, { force: true });
    if (check.status !== 0) errors.push(`${rel}: inline JavaScript syntax error: ${(check.stderr || check.stdout).trim().split("\n").slice(0,5).join(" | ")}`);
  }
}
const secretPatterns = [
  ["Supabase secret key", /sb_secret_[A-Za-z0-9_-]{12,}/g],
  ["Paystack secret key", /sk_(?:live|test)_[A-Za-z0-9]{12,}/g],
  ["Google API key", /AIza[0-9A-Za-z_-]{30,}/g],
  ["Paystack webhook secret", /whsec_[A-Za-z0-9_-]{12,}/g],
  ["Slack bot token", /xoxb-[0-9A-Za-z-]{20,}/g]
];
for (const file of files) {
  const content = fs.readFileSync(file,"utf8");
  for (const [label,pattern] of secretPatterns) {
    // Global regular expressions retain lastIndex between files; reset it so
    // a match in one file cannot cause the next file to be skipped.
    pattern.lastIndex = 0;
    if (pattern.test(content)) errors.push(`${path.relative(root,file)}: possible committed ${label}`);
    pattern.lastIndex = 0;
  }
}
console.log(`Checked ${files.length} source/document files and ${htmlFiles.length} HTML pages.`);
if (errors.length) {
  console.error(`Found ${errors.length} issue(s):`);
  for (const e of errors.slice(0,200)) console.error(" - " + e);
  process.exitCode = 1;
} else console.log("No duplicate HTML IDs, broken local links, inline JavaScript syntax errors, or obvious secret literals found.");
