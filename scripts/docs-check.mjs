import { spawn } from "node:child_process";
import { createInterface } from "node:readline";

const root = process.cwd();
const server = spawn("openwiki", ["mcp", "--host", "claude"], { stdio: ["pipe", "pipe", "inherit"] });
const waiting = new Map();
let lastID = 0;

function fail(message) {
  console.log(`::error::${message}`);
  server.kill();
  process.exit(1);
}

function send(message) {
  server.stdin.write(`${JSON.stringify({ jsonrpc: "2.0", ...message })}\n`);
}

function request(method, params) {
  const id = ++lastID;
  send({ id, method, params });
  return new Promise((resolve) => waiting.set(id, resolve));
}

server.on("error", (error) => fail(`OpenWiki did not start: ${error.message}`));
server.on("exit", (code) => fail(`OpenWiki stopped early with code ${code}`));
createInterface({ input: server.stdout }).on("line", (line) => {
  if (!line.trim()) return;
  const message = JSON.parse(line);
  waiting.get(message.id)?.(message);
  waiting.delete(message.id);
});

await request("initialize", {
  protocolVersion: "2025-06-18",
  capabilities: {},
  clientInfo: { name: "docs-check", version: "1" },
});
send({ method: "notifications/initialized" });

const answer = await request("tools/call", { name: "openwiki_begin", arguments: { root, mode: "update" } });
const text = answer.result?.content?.map((part) => part.text ?? "").join("") ?? "";
if (!answer.result || answer.result.isError) fail(`OpenWiki could not check the docs: ${text || JSON.stringify(answer.error)}`);

const result = JSON.parse(text);
if (!["active", "noop"].includes(result.status)) fail(`Unexpected OpenWiki status: ${result.status}`);
const pages = result.claimIssuePages ?? [];
for (const page of pages) {
  const file = page.replace(/^\//, "");
  console.log(`::warning file=${file}::This page describes code that has changed. Update it with OpenWiki.`);
}
console.log(pages.length ? `${pages.length} page(s) out of date` : "Docs match the code they cite");
server.removeAllListeners("exit");
server.kill();
