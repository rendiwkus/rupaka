// Edge Function U08: validasi magic bytes unggahan pratinjau/file asli di `rupaka-media`.
// shortcut: burn-in watermark diagonal permanen ke file pratinjau & bucket `rupaka-previews`
// memerlukan codec raster (PNG/JPEG) tambahan dan di-defer ke Fase 2b; fungsi ini mengembalikan
// `watermark_applied: false` secara eksplisit.

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const PREVIEW_PATH_RE =
  /^previews\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\/[A-Za-z0-9_.-]+\.(jpg|jpeg|png)$/i;
const ASSET_PATH_RE =
  /^assets\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\/[A-Za-z0-9_.-]+\.(png|jpg|jpeg|pdf|zip)$/i;

type DetectedFormat = { kind: "png" | "jpeg" | "pdf" | "zip"; mime: string };

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}

function startsWithBytes(bytes: Uint8Array, sig: number[]): boolean {
  if (bytes.length < sig.length) return false;
  for (let i = 0; i < sig.length; i++) {
    if (bytes[i] !== sig[i]) return false;
  }
  return true;
}

function detectMagicBytes(bytes: Uint8Array): DetectedFormat | null {
  if (startsWithBytes(bytes, [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) {
    return { kind: "png", mime: "image/png" };
  }
  if (startsWithBytes(bytes, [0xff, 0xd8, 0xff])) {
    return { kind: "jpeg", mime: "image/jpeg" };
  }
  if (startsWithBytes(bytes, [0x25, 0x50, 0x44, 0x46, 0x2d])) {
    return { kind: "pdf", mime: "application/pdf" };
  }
  if (startsWithBytes(bytes, [0x50, 0x4b, 0x03, 0x04])) {
    return { kind: "zip", mime: "application/zip" };
  }
  return null;
}

function encodeStoragePath(path: string): string {
  return path.split("/").map((seg) => encodeURIComponent(seg)).join("/");
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }
  if (req.method !== "POST") {
    return json({ error: "Metode tidak diizinkan." }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")?.trim() ?? "";
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")?.trim() ?? "";
  if (!supabaseUrl || !supabaseAnonKey) {
    return json({ error: "Konfigurasi SUPABASE_URL/SUPABASE_ANON_KEY belum lengkap." }, 503);
  }

  const authHeader = req.headers.get("authorization") ?? "";
  if (!authHeader.toLowerCase().startsWith("bearer ")) {
    return json({ error: "Token otorisasi wajib disertakan." }, 401);
  }

  let payload: { bucket?: string; path?: string; kind?: string };
  try {
    payload = await req.json();
  } catch {
    return json({ error: "Body JSON tidak valid." }, 400);
  }

  const bucket = (payload.bucket ?? "rupaka-media").trim();
  const path = (payload.path ?? "").trim();
  const kind = (payload.kind ?? "").trim();

  if (bucket !== "rupaka-media") {
    return json({ error: "Bucket tidak diizinkan." }, 400);
  }
  if (kind !== "preview" && kind !== "asset") {
    return json({ error: "Field kind wajib bernilai 'preview' atau 'asset'." }, 400);
  }
  if (!path || path.includes("..") || path.includes("\\")) {
    return json({ error: "Path berkas tidak valid." }, 400);
  }

  const pattern = kind === "preview" ? PREVIEW_PATH_RE : ASSET_PATH_RE;
  const match = pattern.exec(path);
  if (!match) {
    return json({ error: "Format atau lokasi berkas tidak diizinkan." }, 422);
  }
  const ext = match[1].toLowerCase();
  const expectedKind = ext === "jpg" ? "jpeg" : ext;

  // Gunakan JWT pemanggil agar RLS Storage otomatis memverifikasi kepemilikan/izin akses.
  const objectUrl = `${supabaseUrl}/storage/v1/object/authenticated/${bucket}/${encodeStoragePath(path)}`;
  const storageRes = await fetch(objectUrl, {
    method: "GET",
    headers: {
      Authorization: authHeader,
      apikey: supabaseAnonKey,
      Range: "bytes=0-15",
    },
  });

  if (storageRes.status === 401 || storageRes.status === 403) {
    return json({ error: "Akses ke berkas ditolak." }, storageRes.status);
  }
  if (storageRes.status === 404) {
    return json({ error: "Berkas tidak ditemukan di penyimpanan." }, 404);
  }
  if (!storageRes.ok && storageRes.status !== 206) {
    return json({ error: "Gagal membaca header berkas dari penyimpanan." }, 502);
  }

  const headerBytes = new Uint8Array(await storageRes.arrayBuffer());
  const detected = detectMagicBytes(headerBytes);
  if (!detected || detected.kind !== expectedKind) {
    return json(
      { error: "Isi biner berkas tidak cocok dengan ekstensi yang diizinkan (potensi ekstensi palsu)." },
      422,
    );
  }
  if (kind === "preview" && detected.kind !== "png" && detected.kind !== "jpeg") {
    return json({ error: "Pratinjau hanya mengizinkan gambar PNG atau JPG." }, 422);
  }

  return json({
    ok: true,
    path,
    kind,
    detected_mime: detected.mime,
    watermark_applied: false,
  });
});
