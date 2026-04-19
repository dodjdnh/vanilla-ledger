"use strict";

const http = require("http");
const fs = require("fs/promises");
const path = require("path");

const HOST = "127.0.0.1";
const PORT = Number(process.env.PORT || 3001);
const DATA_DIR = process.env.LEDGER_DATA_DIR || "/var/lib/ledger";
const DATA_FILE = path.join(DATA_DIR, "records.json");
const MAX_BODY_BYTES = 1024 * 1024;
const CATEGORIES = new Set(["吃饭", "零食", "交通", "技术", "日用", "其他"]);

async function ensureDataFile() {
  await fs.mkdir(DATA_DIR, { recursive: true });
  try {
    await fs.access(DATA_FILE);
  } catch {
    await fs.writeFile(DATA_FILE, "[]\n", "utf8");
  }
}

function isValidRecord(record) {
  return record &&
    typeof record.id === "string" &&
    /^\d+$/.test(record.id) &&
    typeof record.amount === "number" &&
    Number.isFinite(record.amount) &&
    record.amount > 0 &&
    CATEGORIES.has(record.category) &&
    typeof record.note === "string" &&
    record.note.length <= 120 &&
    /^\d{4}-\d{2}-\d{2}$/.test(record.date);
}

async function readRecords() {
  await ensureDataFile();
  const raw = await fs.readFile(DATA_FILE, "utf8");
  const parsed = JSON.parse(raw || "[]");
  return Array.isArray(parsed) ? parsed.filter(isValidRecord) : [];
}

async function writeRecords(records) {
  const safeRecords = records.filter(isValidRecord);
  const tempFile = `${DATA_FILE}.tmp`;
  await fs.writeFile(tempFile, `${JSON.stringify(safeRecords, null, 2)}\n`, "utf8");
  await fs.rename(tempFile, DATA_FILE);
  return safeRecords;
}

function sendJson(response, statusCode, payload) {
  response.writeHead(statusCode, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store"
  });
  response.end(JSON.stringify(payload));
}

function readBody(request) {
  return new Promise((resolve, reject) => {
    let size = 0;
    const chunks = [];

    request.on("data", chunk => {
      size += chunk.length;
      if (size > MAX_BODY_BYTES) {
        reject(new Error("Request body is too large"));
        request.destroy();
        return;
      }
      chunks.push(chunk);
    });

    request.on("end", () => resolve(Buffer.concat(chunks).toString("utf8")));
    request.on("error", reject);
  });
}

const server = http.createServer(async (request, response) => {
  try {
    if (request.url !== "/api/records") {
      sendJson(response, 404, { error: "Not found" });
      return;
    }

    if (request.method === "GET") {
      sendJson(response, 200, await readRecords());
      return;
    }

    if (request.method === "PUT") {
      const body = await readBody(request);
      const parsed = JSON.parse(body || "[]");
      if (!Array.isArray(parsed) || !parsed.every(isValidRecord)) {
        sendJson(response, 400, { error: "Invalid record array" });
        return;
      }
      sendJson(response, 200, await writeRecords(parsed));
      return;
    }

    response.writeHead(405, { Allow: "GET, PUT" });
    response.end();
  } catch (error) {
    sendJson(response, 500, { error: error.message || "Internal server error" });
  }
});

ensureDataFile()
  .then(() => {
    server.listen(PORT, HOST, () => {
      console.log(`Ledger API listening on http://${HOST}:${PORT}`);
      console.log(`Ledger data file: ${DATA_FILE}`);
    });
  })
  .catch(error => {
    console.error(error);
    process.exit(1);
  });
