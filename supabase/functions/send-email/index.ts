// supabase/functions/send-email/index.ts
// Edge Function Supabase pour envoyer des e-mails personnalisés.
//
// ── Déploiement ──────────────────────────────────────────────────
//   1. Créer un compte gratuit sur https://resend.com (100 mails/jour)
//   2. Récupérer la clé API → Dashboard Supabase → Edge Functions → Secrets
//      → Ajouter RESEND_API_KEY = re_xxxxxxx
//   3. Déployer :
//        supabase functions deploy send-email --no-verify-jwt
//
// ── Appel depuis Flutter ─────────────────────────────────────────
//   await Supabase.instance.client.functions.invoke('send-email', body: {
//     'to': 'user@example.com',
//     'type': 'bienvenue',        // ou 'mot_de_passe_modifie'
//     'prenom': 'Frédéric',
//   });

import { serve } from "https://deno.land/std@0.177.0/http/server.ts";

const RESEND_API_KEY = Deno.env.get("RESEND_API_KEY");
const FROM_EMAIL = "GoDeliver <noreply@godeliver.bf>";

// ── Templates HTML ───────────────────────────────────────────────

function emailBienvenue(prenom: string): { subject: string; html: string } {
  return {
    subject: "🎉 Bienvenue sur GoDeliver !",
    html: `
<div style="margin:0;padding:24px 12px;background:#f4f8fd;font-family:Arial,Helvetica,sans-serif;">
  <div style="max-width:480px;margin:0 auto;background:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #e5edf7;">
    <div style="background:linear-gradient(90deg,#2196F3,#00C48C);background-color:#2196F3;padding:20px 24px;">
      <span style="color:#ffffff;font-size:22px;font-weight:bold;">GoDeliver</span>
    </div>
    <div style="padding:28px 24px;color:#1a1a2e;">
      <h1 style="margin:0 0 12px;font-size:19px;">Bienvenue ${prenom} ! 🎉</h1>
      <p style="margin:0 0 20px;font-size:14px;line-height:1.5;color:#374151;">
        Votre compte GoDeliver a été créé avec succès.<br>
        Vous pouvez dès maintenant commander, suivre vos livraisons en temps réel
        et profiter de tous nos services.
      </p>
      <div style="text-align:center;margin:0 0 20px;">
        <span style="display:inline-block;padding:12px 28px;background:linear-gradient(90deg,#2196F3,#00C48C);border-radius:10px;color:#ffffff;font-weight:bold;font-size:15px;text-decoration:none;">
          Ouvrez l'application pour commencer
        </span>
      </div>
      <p style="margin:0;font-size:13px;line-height:1.5;color:#6b7280;">
        Si vous avez des questions, n'hésitez pas à nous contacter.<br>
        L'équipe GoDeliver est là pour vous.
      </p>
    </div>
    <div style="padding:14px 24px;background:#f9fafb;font-size:11px;color:#9ca3af;text-align:center;">
      GoDeliver — La livraison rapide à portée de main · Ouagadougou, Burkina Faso
    </div>
  </div>
</div>`,
  };
}

function emailMotDePasseModifie(prenom: string): { subject: string; html: string } {
  return {
    subject: "🔐 Votre mot de passe a été modifié",
    html: `
<div style="margin:0;padding:24px 12px;background:#f4f8fd;font-family:Arial,Helvetica,sans-serif;">
  <div style="max-width:480px;margin:0 auto;background:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #e5edf7;">
    <div style="background:linear-gradient(90deg,#2196F3,#00C48C);background-color:#2196F3;padding:20px 24px;">
      <span style="color:#ffffff;font-size:22px;font-weight:bold;">GoDeliver</span>
    </div>
    <div style="padding:28px 24px;color:#1a1a2e;">
      <h1 style="margin:0 0 12px;font-size:19px;">Mot de passe modifié 🔐</h1>
      <p style="margin:0 0 20px;font-size:14px;line-height:1.5;color:#374151;">
        Bonjour ${prenom},<br><br>
        Votre mot de passe GoDeliver a été changé avec succès.<br>
        Vous pouvez maintenant vous connecter avec votre nouveau mot de passe.
      </p>
      <div style="padding:14px 18px;background:#fff3e0;border-radius:10px;border:1px solid #ffe0b2;margin:0 0 20px;">
        <p style="margin:0;font-size:13px;line-height:1.5;color:#e65100;">
          ⚠️ <strong>Si ce n'était pas vous</strong>, contactez-nous immédiatement
          ou changez votre mot de passe depuis l'application.
        </p>
      </div>
      <p style="margin:0;font-size:13px;line-height:1.5;color:#6b7280;">
        Pour votre sécurité, ne communiquez jamais votre mot de passe.
      </p>
    </div>
    <div style="padding:14px 24px;background:#f9fafb;font-size:11px;color:#9ca3af;text-align:center;">
      GoDeliver — La livraison rapide à portée de main · Ouagadougou, Burkina Faso
    </div>
  </div>
</div>`,
  };
}

// ── Handler ──────────────────────────────────────────────────────

serve(async (req: Request) => {
  // CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    if (!RESEND_API_KEY) {
      throw new Error("RESEND_API_KEY non configurée. Ajoutez-la dans les Secrets des Edge Functions.");
    }

    const { to, type, prenom } = await req.json();

    if (!to || !type) {
      return new Response(JSON.stringify({ error: "Paramètres 'to' et 'type' requis." }), {
        status: 400,
        headers: { "Content-Type": "application/json" },
      });
    }

    let email: { subject: string; html: string };
    switch (type) {
      case "bienvenue":
        email = emailBienvenue(prenom || "");
        break;
      case "mot_de_passe_modifie":
        email = emailMotDePasseModifie(prenom || "");
        break;
      default:
        return new Response(JSON.stringify({ error: `Type d'email inconnu : ${type}` }), {
          status: 400,
          headers: { "Content-Type": "application/json" },
        });
    }

    // Envoi via Resend
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${RESEND_API_KEY}`,
      },
      body: JSON.stringify({
        from: FROM_EMAIL,
        to: [to],
        subject: email.subject,
        html: email.html,
      }),
    });

    const data = await res.json();

    if (!res.ok) {
      console.error("Resend error:", data);
      return new Response(JSON.stringify({ error: "Échec de l'envoi", details: data }), {
        status: 500,
        headers: { "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ success: true, id: data.id }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });
  } catch (err) {
    console.error("Edge Function error:", err);
    return new Response(JSON.stringify({ error: err.message }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
