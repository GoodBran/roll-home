import { env } from "cloudflare:workers";

// Runs only for /media/*. Static assets always answer with the whole file, and
// Safari refuses to play a video from a server that ignores byte ranges.
export default {
  async fetch(request) {
    const range = request.headers.get("range")?.match(/^bytes=(\d*)-(\d*)$/);
    const asset = await env.ASSETS.fetch(new Request(request.url, { method: request.method }));
    if (asset.status !== 200) return asset;

    const headers = new Headers(asset.headers);
    headers.set("Accept-Ranges", "bytes");
    if (request.method !== "GET" || !range || (!range[1] && !range[2])) {
      return new Response(asset.body, { headers });
    }

    const file = await asset.arrayBuffer();
    const size = file.byteLength;
    const start = range[1] ? Number(range[1]) : Math.max(0, size - Number(range[2]));
    const end = range[1] && range[2] ? Math.min(Number(range[2]), size - 1) : size - 1;
    if (start > end) {
      return new Response(null, { status: 416, headers: { "Content-Range": `bytes */${size}` } });
    }
    headers.delete("Content-Length");
    headers.set("Content-Range", `bytes ${start}-${end}/${size}`);
    return new Response(file.slice(start, end + 1), { status: 206, headers });
  },
};
