// Edge Function U08: webhook verifikasi pembayaran Midtrans (SHA-512) & Xendit (x-callback-token).
// Dikonfigurasi `verify_jwt = false` di `supabase/config.toml`; otentikasi memakai signature gateway.

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function timingSafeEqual(a: string, b: string): boolean {
  const enc = new TextEncoder();
  const ab = enc.encode(a);
  const bb = enc.encode(b);
  if (ab.length !== bb.length) return false;
  let diff = 0;
  for (let i = 0; i < ab.length; i++) {
    diff |= ab[i] ^ bb[i];
  }
  return diff === 0;
}

async function sha512Hex(input: string): Promise<string> {
  const data = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest("SHA-512", data);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function parseRupiahInt(raw: unknown): number | null {
  if (typeof raw === "number") {
    return Number.isSafeInteger(raw) && raw > 0 ? raw : null;
  }
  if (typeof raw === "string") {
    const trimmed = raw.trim();
    const match = /^([0-9]+)(?:\.0+)?$/.exec(trimmed);
    if (!match) return null;
    const parsed = Number(match[1]);
    return Number.isSafeInteger(parsed) && parsed > 0 ? parsed : null;
  }
  return null;
}

type ParsedPayment =
  | { ignored: true; reason: string }
  | { ignored: false; orderId: string; externalPaymentId: string; paidAmount: number };

async function verifyAndParseMidtrans(
  payload: Record<string, unknown>,
  serverKey: string,
): Promise<ParsedPayment | Response> {
  const orderId = String(payload.order_id ?? "").trim();
  const statusCode = String(payload.status_code ?? "").trim();
  const grossAmount = String(payload.gross_amount ?? "").trim();
  const signatureKey = String(payload.signature_key ?? "").trim().toLowerCase();

  if (!orderId || !statusCode || !grossAmount || !signatureKey) {
    return json({ error: "Payload Midtrans tidak lengkap." }, 400);
  }

  const expected = await sha512Hex(`${orderId}${statusCode}${grossAmount}${serverKey}`);
  if (!timingSafeEqual(signatureKey, expected)) {
    return json({ error: "Signature Midtrans tidak valid." }, 401);
  }

  const txStatus = String(payload.transaction_status ?? "").toLowerCase();
  const fraudStatus = String(payload.fraud_status ?? "accept").toLowerCase();
  const isPaid = txStatus === "settlement" || (txStatus === "capture" && fraudStatus === "accept");
  if (!isPaid) {
    return { ignored: true, reason: `status_${txStatus || "unknown"}` };
  }

  const paidAmount = parseRupiahInt(grossAmount);
  const externalPaymentId = String(payload.transaction_id ?? `midtrans:${orderId}`).trim();
  if (!UUID_RE.test(orderId) || !externalPaymentId || paidAmount === null) {
    return json({ error: "Data transaksi Midtrans tidak valid." }, 400);
  }
  return { ignored: false, orderId, externalPaymentId, paidAmount };
}

function verifyAndParseXendit(
  payload: Record<string, unknown>,
  callbackTokenHeader: string,
  expectedToken: string,
): ParsedPayment | Response {
  if (!callbackTokenHeader || !timingSafeEqual(callbackTokenHeader, expectedToken)) {
    return json({ error: "Token callback Xendit tidak valid." }, 401);
  }

  const status = String(payload.status ?? "").toUpperCase();
  if (status !== "PAID" && status !== "SETTLED") {
    return { ignored: true, reason: `status_${status.toLowerCase() || "unknown"}` };
  }

  const orderId = String(payload.external_id ?? "").trim();
  const externalPaymentId = String(payload.id ?? "").trim();
  const paidAmount = parseRupiahInt(payload.paid_amount ?? payload.amount);
  if (!UUID_RE.test(orderId) || !externalPaymentId || paidAmount === null) {
    return json({ error: "Data transaksi Xendit tidak valid." }, 400);
  }
  return { ignored: false, orderId, externalPaymentId: `xendit:${externalPaymentId}`, paidAmount };
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") {
    return json({ error: "Metode tidak diizinkan." }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")?.trim() ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")?.trim() ?? "";
  if (!supabaseUrl || !serviceRoleKey) {
    return json({ error: "Konfigurasi Supabase service role belum lengkap." }, 503);
  }

  let payload: Record<string, unknown>;
  try {
    const raw = await req.json();
    if (!raw || typeof raw !== "object" || Array.isArray(raw)) {
      return json({ error: "Payload webhook harus berupa objek JSON." }, 400);
    }
    payload = raw as Record<string, unknown>;
  } catch {
    return json({ error: "Body JSON tidak valid." }, 400);
  }

  const providerParam = new URL(req.url).searchParams.get("provider")?.toLowerCase();
  const xenditHeader = req.headers.get("x-callback-token")?.trim() ?? "";
  const provider = providerParam ?? (xenditHeader ? "xendit" : "signature_key" in payload ? "midtrans" : "");

  let parsed: ParsedPayment | Response;
  if (provider === "midtrans") {
    const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY")?.trim() ?? "";
    if (!serverKey) {
      return json({ error: "MIDTRANS_SERVER_KEY belum dikonfigurasi." }, 503);
    }
    parsed = await verifyAndParseMidtrans(payload, serverKey);
  } else if (provider === "xendit") {
    const callbackToken = Deno.env.get("XENDIT_CALLBACK_TOKEN")?.trim() ?? "";
    if (!callbackToken) {
      return json({ error: "XENDIT_CALLBACK_TOKEN belum dikonfigurasi." }, 503);
    }
    parsed = verifyAndParseXendit(payload, xenditHeader, callbackToken);
  } else {
    return json({ error: "Provider pembayaran tidak dikenali (gunakan midtrans atau xendit)." }, 400);
  }

  if (parsed instanceof Response) return parsed;
  if (parsed.ignored) {
    return json({ ok: true, ignored: true, reason: parsed.reason });
  }

  const rpcRes = await fetch(`${supabaseUrl}/rest/v1/rpc/approve_order_from_webhook`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${serviceRoleKey}`,
      apikey: serviceRoleKey,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      p_order_id: parsed.orderId,
      p_external_payment_id: parsed.externalPaymentId,
      p_paid_amount: parsed.paidAmount,
    }),
  });

  if (!rpcRes.ok) {
    const errText = await rpcRes.text();
    let message = "Gagal menyetujui pesanan dari webhook.";
    try {
      const errJson = JSON.parse(errText) as { message?: string };
      if (errJson.message) message = errJson.message;
    } catch {
      // Gunakan pesan fallback agar tidak membocorkan detail internal.
    }
    return json({ error: message }, rpcRes.status === 400 ? 409 : rpcRes.status);
  }

  const updated = (await rpcRes.json()) as { id?: string; status?: string; license_code?: string };
  return json({
    ok: true,
    order_id: updated.id ?? parsed.orderId,
    status: updated.status ?? "approved",
    license_code: updated.license_code ?? null,
  });
});
