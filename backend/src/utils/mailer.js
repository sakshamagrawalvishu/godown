/**
 * Transactional email helper using Resend HTTPS API (works on Render free tier
 * where outbound SMTP ports are blocked). Zero extra npm dependencies required
 * on Node 18+/22.
 */

function isMailerConfigured() {
  return Boolean(process.env.RESEND_API_KEY && process.env.RESEND_API_KEY.trim());
}

async function sendPasswordResetOtpEmail({ to, name, otp }) {
  const apiKey = (process.env.RESEND_API_KEY || '').trim();
  const from = (process.env.EMAIL_FROM || 'Godown ERP <onboarding@resend.dev>').trim();

  if (!apiKey) {
    const err = new Error('Email service is not configured (missing RESEND_API_KEY).');
    err.statusCode = 503;
    throw err;
  }

  const html = `
    <div style="font-family:Inter,Arial,sans-serif;background:#0f1117;color:#e8eaf0;padding:24px;border-radius:10px;max-width:460px;margin:auto;">
      <h2 style="margin:0 0 12px;color:#4f7df9;">Godown ERP — Password Reset</h2>
      <p style="margin:0 0 12px;color:#c9cfdf;">Hi ${String(name || 'there').replace(/[<>&]/g, '')},</p>
      <p style="margin:0 0 16px;color:#c9cfdf;">Use this 6-digit code to reset your password. It expires in <strong>10 minutes</strong>.</p>
      <div style="font-size:28px;letter-spacing:6px;font-weight:800;background:#1e2535;border:1px solid #3a4460;border-radius:8px;padding:14px;text-align:center;color:#ffffff;">
        ${otp}
      </div>
      <p style="margin:16px 0 0;font-size:12px;color:#8b93a8;">If you didn't request this, you can safely ignore this email.</p>
    </div>
  `;

  const response = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from,
      to: [to],
      subject: `Your Godown ERP reset code: ${otp}`,
      html,
    }),
  });

  if (!response.ok) {
    const text = await response.text().catch(() => '');
    const err = new Error(`Failed to send reset email (${response.status}).`);
    err.statusCode = 502;
    err.detail = text;
    throw err;
  }
}

module.exports = { isMailerConfigured, sendPasswordResetOtpEmail };
