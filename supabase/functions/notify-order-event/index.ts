// Edge Function U08: penerima Supabase DB Webhook tabel `orders` untuk push FCM & email Resend.
// Dikonfigurasi `verify_jwt = false`; otentikasi memakai header `x-webhook-secret`.
// shortcut: pengiriman FCM HTTP v1 memakai `FCM_ACCESS_TOKEN` jangka pendek; pembuatan OAuth2 JWT
// otomatis dari JSON `FCM_SERVICE_ACCOUNT` ditunda hingga proyek Firebase tersedia (Fase 2b).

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

interface OrderRecord {
  id?: string;
  artwork_id?: string;
  buyer_id?: string;
  creator_id?: string;
  amount?: number;
  status?: string;
  license_code?: string | null;
  rejection_reason?: string | null;
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") {
    return json({ error: "Metode tidak diizinkan." }, 405);
  }

  const webhookSecret = Deno.env.get("WEBHOOK_SECRET")?.trim() ?? "";
  const supabaseUrl = Deno.env.get("SUPABASE_URL")?.trim() ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")?.trim() ?? "";
  if (!webhookSecret || !supabaseUrl || !serviceRoleKey) {
    return json({ error: "Konfigurasi WEBHOOK_SECRET atau Supabase service role belum lengkap." }, 503);
  }

  const incomingSecret = req.headers.get("x-webhook-secret")?.trim() ?? "";
  if (!incomingSecret || !timingSafeEqual(incomingSecret, webhookSecret)) {
    return json({ error: "Webhook secret tidak valid." }, 401);
  }

  let payload: { type?: string; table?: string; record?: OrderRecord; old_record?: OrderRecord };
  try {
    payload = await req.json();
  } catch {
    return json({ error: "Body JSON tidak valid." }, 400);
  }

  if (payload.table !== "orders" || !payload.record) {
    return json({ ok: true, ignored: true });
  }

  const record = payload.record;
  const oldStatus = payload.old_record?.status ?? null;
  const newStatus = record.status ?? "";

  let event = "";
  let recipientId = "";
  let title = "";
  let body = "";

  if (payload.type === "INSERT" && newStatus === "pending" && record.creator_id) {
    event = "order_created";
    recipientId = record.creator_id;
    title = "Pesanan Baru Masuk";
    body = "Pembeli baru mengirimkan bukti pembayaran QRIS untuk diverifikasi.";
  } else if (payload.type === "UPDATE" && oldStatus !== "approved" && newStatus === "approved" && record.buyer_id) {
    event = "order_approved";
    recipientId = record.buyer_id;
    title = "Pesanan Disetujui";
    body = `Pembayaran diverifikasi. Kode Lisensi Anda: ${record.license_code ?? "-"}.`;
  } else if (payload.type === "UPDATE" && oldStatus !== "rejected" && newStatus === "rejected" && record.buyer_id) {
    event = "order_rejected";
    recipientId = record.buyer_id;
    title = "Pesanan Ditolak";
    body = record.rejection_reason
      ? `Pesanan ditolak: ${record.rejection_reason}`
      : "Pesanan Anda ditolak oleh kreator.";
  } else {
    return json({ ok: true, ignored: true });
  }

  const skippedChannels: string[] = [];
  let fcmSent = 0;
  let emailSent = false;

  const fcmProjectId = Deno.env.get("FCM_PROJECT_ID")?.trim() ?? "";
  const fcmAccessToken = Deno.env.get("FCM_ACCESS_TOKEN")?.trim() ?? "";
  if (fcmProjectId && fcmAccessToken) {
    const tokenRes = await fetch(
      `${supabaseUrl}/rest/v1/user_device_tokens?select=token&user_id=eq.${encodeURIComponent(recipientId)}`,
      {
        headers: {
          Authorization: `Bearer ${serviceRoleKey}`,
          apikey: serviceRoleKey,
        },
      },
    );
    if (tokenRes.ok) {
      const rows = (await tokenRes.json()) as Array<{ token?: string }>;
      for (const row of rows) {
        if (!row.token) continue;
        const sendRes = await fetch(
          `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(fcmProjectId)}/messages:send`,
          {
            method: "POST",
            headers: {
              Authorization: `Bearer ${fcmAccessToken}`,
              "Content-Type": "application/json",
            },
            body: JSON.stringify({
              message: {
                token: row.token,
                notification: { title, body },
                data: { event, order_id: record.id ?? "" },
              },
            }),
          },
        );
        if (sendRes.ok) fcmSent++;
      }
    }
  } else {
    skippedChannels.push("fcm");
  }

  const resendKey = Deno.env.get("RESEND_API_KEY")?.trim() ?? "";
  const resendFrom = Deno.env.get("RESEND_FROM_EMAIL")?.trim() ?? "";
  if (event === "order_approved" && resendKey && resendFrom) {
    const userRes = await fetch(
      `${supabaseUrl}/auth/v1/admin/users/${encodeURIComponent(recipientId)}`,
      {
        headers: {
          Authorization: `Bearer ${serviceRoleKey}`,
          apikey: serviceRoleKey,
        },
      },
    );
    if (userRes.ok) {
      const userJson = (await userRes.json()) as { email?: string };
      if (userJson.email) {
        const mailRes = await fetch("https://api.resend.com/emails", {
          method: "POST",
          headers: {
            Authorization: `Bearer ${resendKey}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            from: resendFrom,
            to: [userJson.email],
            subject: `Rupaka — Sertifikat Lisensi ${record.license_code ?? ""}`.trim(),
            text: [
              "Halo,",
              "",
              "Pesanan karya digital Anda di Rupaka telah disetujui.",
              `Kode Lisensi: ${record.license_code ?? "-"}`,
              `ID Pesanan: ${record.id ?? "-"}`,
              "",
              "Buka tab Aktivitas -> Koleksi Saya di aplikasi Rupaka untuk mengunduh file asli.",
            ].join("\n"),
          }),
        });
        emailSent = mailRes.ok;
      }
    }
  } else if (event === "order_approved") {
    skippedChannels.push("resend");
  }

  return json({ ok: true, event, fcm_sent: fcmSent, email_sent: emailSent, skipped_channels: skippedChannels });
});
