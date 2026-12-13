// Saves the backend's OpenAPI document to docs/openapi.json, the source for `npm run api:gen`.
// The API must run in Development (the document is not published in Production).
//
//   npm run api:export                              # http://localhost:8080 (Docker Compose API)
//   npm run api:export -- https://localhost:7243    # any other API URL, e.g. the host launch profile
//
// The ASP.NET Core development certificate is self-signed, so TLS verification is relaxed for
// localhost only.

import { writeFileSync } from 'node:fs';
import { request as httpRequest } from 'node:http';
import { request as httpsRequest } from 'node:https';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const base = (process.argv[2] ?? process.env.VITE_API_PROXY_TARGET ?? 'http://localhost:8080').replace(/\/+$/, '');
const url = new URL(`${base}/openapi/v1.json`);
const local = ['localhost', '127.0.0.1', '[::1]'].includes(url.hostname);
const send = url.protocol === 'https:' ? httpsRequest : httpRequest;

const body = await new Promise((resolve, reject) => {
  const request = send(url, { rejectUnauthorized: !local, headers: { Accept: 'application/json' } }, (response) => {
    const chunks = [];
    response.on('data', (chunk) => chunks.push(chunk));
    response.on('end', () => {
      const text = Buffer.concat(chunks).toString('utf8');
      if (response.statusCode !== 200) {
        reject(new Error(`GET ${url} answered ${response.statusCode}. Is the API running in Development?`));
      } else {
        resolve(text);
      }
    });
  });
  request.on('error', (error) => reject(new Error(`Could not reach ${url}: ${error.message}`)));
  request.end();
});

const document = JSON.parse(body);
// The server URL is the address the document happened to be exported from; requests use the axios
// base URL instead, so keep the committed document independent of the local port.
delete document.servers;
const target = path.join(root, 'docs', 'openapi.json');
// An API built on Windows has CRLF in its multi-line XML doc summaries. Orval copies them into the
// generated comments, and Git then stores those files with LF, so CI's regenerated client would never
// match. Store every text with LF line breaks instead.
const json = JSON.stringify(document, (_key, value) => (typeof value === 'string' ? value.replace(/\r\n?/g, '\n') : value), 2);
writeFileSync(target, `${json}\n`, 'utf8');
console.log(`Saved ${Object.keys(document.paths ?? {}).length} paths from ${url} to ${path.relative(process.cwd(), target)}.`);
console.log('Run `npm run api:gen` to regenerate src/api/generated.');
