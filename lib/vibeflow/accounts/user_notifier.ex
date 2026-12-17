defmodule Vibeflow.Accounts.UserNotifier do
  import Swoosh.Email

  alias Vibeflow.Mailer

  # Delivers the email using the application mailer.
  defp deliver(recipient, subject, text_body_content, html_body_content) do
    require Logger

    email =
      new()
      |> to(recipient)
      |> from({"VibeFlow", "vibeflowtech@gmail.com"})
      |> subject(subject)
      |> text_body(text_body_content)

    email = if html_body_content, do: html_body(email, html_body_content), else: email

    Logger.info("Sending email to #{recipient}")

    case Mailer.deliver(email) do
      {:ok, _metadata} ->
        Logger.info("Email sent successfully to #{recipient}")
        {:ok, email}

      {:error, reason} ->
        Logger.error("Failed to send email to #{recipient}: #{inspect(reason)}")
        {:error, reason}
    end
  end

  defp escape_html(nil), do: ""

  defp escape_html(value) do
    value
    |> to_string()
    |> String.replace("&", "&amp;")
    |> String.replace("<", "&lt;")
    |> String.replace(">", "&gt;")
    |> String.replace("\"", "&quot;")
    |> String.replace("'", "&#39;")
  end

  defp email_shell(opts) do
    preheader = Keyword.get(opts, :preheader, "") |> escape_html()
    eyebrow = Keyword.get(opts, :eyebrow, "VIBEFLOW") |> escape_html()
    heading = Keyword.get(opts, :heading, "VibeFlow") |> escape_html()
    subtitle = Keyword.get(opts, :subtitle)
    body_html = Keyword.fetch!(opts, :body_html)
    footer_team = Keyword.get(opts, :footer_team, "The VibeFlow Team") |> escape_html()

    subtitle_block =
      if subtitle && String.trim(to_string(subtitle)) != "" do
        """
        <p style="margin:8px 0 0 0;font-size:13px;line-height:1.45;color:#94a3b8;font-weight:500;">#{escape_html(subtitle)}</p>
        """
      else
        ""
      end

    """
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="utf-8" />
      <meta name="viewport" content="width=device-width, initial-scale=1.0" />
      <meta name="x-apple-disable-message-reformatting" />
      <meta name="color-scheme" content="light dark" />
      <meta name="supported-color-schemes" content="light dark" />
      <title>#{heading}</title>
      <style>
        body, table, td, p, a { -webkit-text-size-adjust: 100%; -ms-text-size-adjust: 100%; }
        table, td { mso-table-lspace: 0pt; mso-table-rspace: 0pt; }
        img { border: 0; outline: none; text-decoration: none; -ms-interpolation-mode: bicubic; }
        @media only screen and (max-width: 600px) {
          .vf-outer-cell { padding: 16px 10px !important; }
          .vf-header-cell { padding: 24px 20px 18px 20px !important; }
          .vf-body-cell { padding: 24px 20px 26px 20px !important; }
          .vf-footer-cell { padding: 18px 20px 22px 20px !important; }
          .vf-heading { font-size: 21px !important; line-height: 1.3 !important; }
          .vf-cta-link { display: block !important; width: 100% !important; box-sizing: border-box !important; padding: 14px 20px !important; text-align: center !important; }
        }
      </style>
    </head>
    <body style="margin:0;padding:0;background-color:#07090f;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#e2e8f0;">
      <!-- Inbox preheader -->
      <div style="display:none;max-height:0;overflow:hidden;opacity:0;mso-hide:all;">
        #{preheader}&#847;&zwnj;&nbsp;&#847;&zwnj;&nbsp;&#847;&zwnj;&nbsp;
      </div>

      <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="width:100%;margin:0;padding:0;background-color:#07090f;">
        <tr>
          <td align="center" class="vf-outer-cell" style="padding:32px 16px;">
            <!--[if mso]>
            <table role="presentation" width="560" cellspacing="0" cellpadding="0" border="0" align="center"><tr><td>
            <![endif]-->
            <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="width:100%;max-width:560px;margin:0 auto;background-color:#0f1420;border:1px solid #1e293b;border-radius:16px;overflow:hidden;">
              <!-- Top brand gradient strip -->
              <tr>
                <td style="height:4px;line-height:4px;font-size:4px;background-color:#06b6d4;background-image:linear-gradient(90deg,#06b6d4 0%,#3b82f6 50%,#9333ea 100%);">&nbsp;</td>
              </tr>

              <!-- Centered Brand Header -->
              <tr>
                <td align="center" class="vf-header-cell" style="padding:30px 36px 22px 36px;border-bottom:1px solid #1e293b;background-color:#0b101b;">
                  <table role="presentation" cellspacing="0" cellpadding="0" border="0" align="center" style="margin:0 auto 14px auto;">
                    <tr>
                      <td style="padding:5px 14px;border-radius:999px;background-color:#111c2d;border:1px solid #1e3a5f;">
                        <span style="font-size:13px;font-weight:800;letter-spacing:0.06em;color:#f8fafc;">VIBE<span style="color:#22d3ee;">FLOW</span></span>
                      </td>
                    </tr>
                  </table>
                  <p style="margin:0 0 6px 0;font-size:11px;font-weight:700;letter-spacing:0.14em;text-transform:uppercase;color:#22d3ee;">#{eyebrow}</p>
                  <h1 class="vf-heading" style="margin:0;font-size:24px;line-height:1.28;font-weight:700;color:#f8fafc;">#{heading}</h1>
                  #{subtitle_block}
                </td>
              </tr>

              <!-- Main Content -->
              <tr>
                <td align="left" class="vf-body-cell" style="padding:30px 36px 32px 36px;font-size:15px;line-height:1.65;color:#cbd5e1;">
                  #{body_html}
                </td>
              </tr>

              <!-- Symmetrical Footer -->
              <tr>
                <td align="center" class="vf-footer-cell" style="padding:20px 36px 24px 36px;border-top:1px solid #1e293b;background-color:#0b101b;">
                  <p style="margin:0 0 6px 0;font-size:13px;font-weight:600;color:#94a3b8;">&mdash; #{footer_team}</p>
                  <p style="margin:0;font-size:11px;line-height:1.5;color:#64748b;">This is an automated message from VibeFlow.</p>
                </td>
              </tr>
            </table>
            <!--[if mso]>
            </td></tr></table>
            <![endif]-->
          </td>
        </tr>
      </table>
    </body>
    </html>
    """
  end

  defp action_email_body(recipient_name, intro_text, cta_label, url, expiry_text, security_note) do
    safe_name = escape_html(recipient_name)
    safe_intro = escape_html(intro_text)
    safe_cta = escape_html(cta_label)
    safe_url = escape_html(url)
    safe_expiry = escape_html(expiry_text)
    safe_note = escape_html(security_note)

    """
    <p style="margin:0 0 14px 0;color:#e2e8f0;">Hi <strong style="color:#ffffff;">#{safe_name}</strong>,</p>
    <p style="margin:0 0 24px 0;color:#cbd5e1;">#{safe_intro}</p>

    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="margin:0 0 24px 0;">
      <tr>
        <td align="center">
          <table role="presentation" cellspacing="0" cellpadding="0" border="0" align="center">
            <tr>
              <td align="center" bgcolor="#0891b2" style="border-radius:12px;background-color:#0891b2;background-image:linear-gradient(90deg,#06b6d4 0%,#3b82f6 55%,#9333ea 100%);">
                <a href="#{safe_url}" class="vf-cta-link" style="display:inline-block;padding:14px 32px;font-size:15px;font-weight:700;color:#ffffff;text-decoration:none;border-radius:12px;">#{safe_cta}</a>
              </td>
            </tr>
          </table>
        </td>
      </tr>
    </table>

    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="margin:0 0 20px 0;background-color:#0b1120;border:1px solid #1e293b;border-radius:10px;">
      <tr>
        <td style="padding:14px 16px;">
          <p style="margin:0 0 6px 0;font-size:12px;font-weight:600;color:#94a3b8;">Having trouble with the button? Copy and paste this link:</p>
          <p style="margin:0;font-size:12px;line-height:1.5;word-break:break-all;overflow-wrap:anywhere;">
            <a href="#{safe_url}" style="color:#22d3ee;text-decoration:underline;word-break:break-all;overflow-wrap:anywhere;">#{safe_url}</a>
          </p>
        </td>
      </tr>
    </table>

    <p style="margin:0 0 10px 0;font-size:13px;color:#94a3b8;">#{safe_expiry}</p>
    <p style="margin:0;font-size:13px;color:#94a3b8;">#{safe_note}</p>
    """
  end

  @doc """
  Deliver instructions to confirm account.
  """
  def deliver_confirmation_instructions(user, url) do
    recipient_name = user.username || user.email

    html =
      email_shell(
        preheader: "Confirm your VibeFlow email address to activate your account.",
        eyebrow: "Account Verification",
        heading: "Welcome to VibeFlow",
        body_html:
          action_email_body(
            recipient_name,
            "Welcome to VibeFlow! Please confirm your email address using the button below to verify your account.",
            "Confirm Email",
            url,
            "This verification link will expire in 7 days.",
            "If you didn't create a VibeFlow account, you can safely ignore this email."
          )
      )

    deliver(
      user.email,
      "Welcome to VibeFlow - Confirm your email",
      """
      Hi #{recipient_name},

      Welcome to VibeFlow! Please confirm your email address by clicking the link below:

      #{url}

      This link will expire in 7 days.

      If you didn't create an account with us, please ignore this email.

      - The VibeFlow Team
      """,
      html
    )
  end

  @doc """
  Deliver instructions to reset a user password.
  """
  def deliver_reset_password_instructions(user, url) do
    recipient_name = user.username || user.email

    html =
      email_shell(
        preheader: "Reset your VibeFlow password. This link expires in 24 hours.",
        eyebrow: "Security Request",
        heading: "Reset Your Password",
        body_html:
          action_email_body(
            recipient_name,
            "We received a request to reset your VibeFlow password. Click the button below to choose a new password.",
            "Reset Password",
            url,
            "This reset link will expire in 24 hours.",
            "If you didn't request a password reset, please ignore this email. Your password will remain unchanged."
          )
      )

    deliver(
      user.email,
      "Reset your VibeFlow password",
      """
      Hi #{recipient_name},

      We received a request to reset your VibeFlow password. Click the link below to reset it:

      #{url}

      This link will expire in 24 hours.

      If you didn't request this, please ignore this email. Your password will remain unchanged.

      - The VibeFlow Team
      """,
      html
    )
  end

  @doc """
  Deliver instructions to update a user email.
  """
  def deliver_update_email_instructions(user, url) do
    recipient_name = user.username || user.email

    html =
      email_shell(
        preheader: "Confirm your new VibeFlow email address.",
        eyebrow: "Email Update",
        heading: "Confirm New Email",
        body_html:
          action_email_body(
            recipient_name,
            "You requested to change the email address associated with your VibeFlow account. Click the button below to confirm this change.",
            "Confirm New Email",
            url,
            "This confirmation link will expire in 7 days.",
            "If you didn't request this change, please ignore this email."
          )
      )

    deliver(
      user.email,
      "Confirm your new email address",
      """
      Hi #{recipient_name},

      You requested to change your email address on VibeFlow. Click the link below to confirm:

      #{url}

      This link will expire in 7 days.

      If you didn't request this change, please ignore this email.

      - The VibeFlow Team
      """,
      html
    )
  end

  defp normalize_sender_name(sender_name) do
    case String.trim(to_string(sender_name || "")) do
      "" -> "VibeFlow Team"
      name -> name
    end
  end

  defp team_signature(sender_name) do
    clean = normalize_sender_name(sender_name)

    if String.ends_with?(String.downcase(clean), "team") do
      clean
    else
      "The #{clean} Team"
    end
  end

  defp personalize_broadcast_tokens(text, user_name, user_email, sender_name, title, opts \\ []) do
    escape? = Keyword.get(opts, :escape?, false)
    today_label = Calendar.strftime(Date.utc_today(), "%b %-d, %Y")

    replacements = [
      {"{{username}}", user_name},
      {"{username}", user_name},
      {"{{email}}", user_email},
      {"{email}", user_email},
      {"{{date}}", today_label},
      {"{date}", today_label},
      {"{{title}}", title},
      {"{title}", title},
      {"{{sender_name}}", sender_name},
      {"{sender_name}", sender_name}
    ]

    Enum.reduce(replacements, to_string(text || ""), fn {token, val}, acc ->
      safe_val = if escape?, do: escape_html(val), else: to_string(val || "")
      String.replace(acc, token, safe_val)
    end)
  end

  defp preformatted_html?(body) do
    trimmed = String.trim(to_string(body || ""))
    Regex.match?(~r/\A\s*(?:<!doctype|<html|<table|<div|<section|<p\b)/i, trimmed)
  end

  defp full_html_document?(body) do
    trimmed = String.trim(to_string(body || ""))
    Regex.match?(~r/\A\s*(?:<!doctype|<html)/i, trimmed)
  end

  defp html_fragment_to_document(fragment_html, title) do
    safe_title = escape_html(title)

    """
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="utf-8" />
      <meta name="viewport" content="width=device-width, initial-scale=1.0" />
      <meta name="x-apple-disable-message-reformatting" />
      <title>#{safe_title}</title>
      <style>
        body, table, td, p, a { -webkit-text-size-adjust: 100%; -ms-text-size-adjust: 100%; }
        table, td { mso-table-lspace: 0pt; mso-table-rspace: 0pt; }
        img { border: 0; outline: none; text-decoration: none; max-width: 100%; }
        @media only screen and (max-width: 620px) {
          .vf-email-gutter { padding: 14px 10px !important; }
          .vf-email-header { padding: 20px 18px !important; }
          .vf-email-body { padding: 24px 18px !important; }
          .vf-email-footer { padding: 18px 18px !important; }
          .vf-email-box { padding: 16px 16px !important; }
          .vf-email-title { font-size: 20px !important; line-height: 1.3 !important; }
          .vf-email-cta { display: block !important; width: 100% !important; box-sizing: border-box !important; text-align: center !important; }
        }
      </style>
    </head>
    <body style="margin:0;padding:0;background-color:#f4f4f5;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;">
      #{fragment_html}
    </body>
    </html>
    """
  end

  defp html_to_plain_text(html) do
    html
    |> to_string()
    |> String.replace(~r/<style\b[^>]*>.*?<\/style>/is, "")
    |> String.replace(~r/<br\s*\/?>/i, "\n")
    |> String.replace(~r/<\/(?:p|div|tr|li|h[1-6]|table)>/i, "\n")
    |> String.replace(~r/<[^>]+>/, "")
    |> String.replace("&amp;", "&")
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
    |> String.replace("&nbsp;", " ")
    |> String.replace("&bull;", "•")
    |> String.replace("&rarr;", "->")
    |> String.replace(~r/\n{3,}/, "\n\n")
    |> String.trim()
  end

  @doc """
  Builds the formatted HTML document for broadcast announcements.
  Reused by both delivered emails and the Admin Communications Hub preview.
  """
  def build_broadcast_html(recipient_name, subject, body, sender_name \\ "VibeFlow Team") do
    clean_sender = normalize_sender_name(sender_name)
    safe_name = escape_html(recipient_name)

    formatted_body =
      body
      |> to_string()
      |> escape_html()
      |> String.replace("\r\n", "\n")
      |> String.replace("\n", "<br />")

    heading =
      if is_binary(subject) && String.trim(subject) != "" do
        subject
      else
        "A Message from #{clean_sender}"
      end

    preview_snippet =
      body
      |> to_string()
      |> String.trim()
      |> String.slice(0, 120)

    body_html = """
    <p style="margin:0 0 18px 0;color:#e2e8f0;">Hi <strong style="color:#ffffff;">#{safe_name}</strong>,</p>
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="margin:0;background-color:#0b1120;border:1px solid #1e293b;border-left:3px solid #06b6d4;border-radius:12px;">
      <tr>
        <td style="padding:20px 22px;font-size:15px;line-height:1.7;color:#e2e8f0;word-break:break-word;overflow-wrap:anywhere;">
          #{formatted_body}
        </td>
      </tr>
    </table>
    """

    email_shell(
      preheader: preview_snippet,
      eyebrow: "Announcement",
      heading: heading,
      subtitle: "From #{clean_sender}",
      body_html: body_html,
      footer_team: team_signature(clean_sender)
    )
  end

  @doc """
  Deliver a broadcast email to a single user.
  Used by the Communications Hub to send announcements to all users.
  """
  def deliver_broadcast_email(user, subject, body, sender_name \\ "VibeFlow Team") do
    recipient_name = user.username || user.email
    recipient_email = user.email
    clean_sender = normalize_sender_name(sender_name)

    personalized_subject =
      personalize_broadcast_tokens(subject, recipient_name, recipient_email, clean_sender, subject)

    {html, plain_text} =
      if preformatted_html?(body) do
        personalized_fragment =
          personalize_broadcast_tokens(body, recipient_name, recipient_email, clean_sender, subject,
            escape?: true
          )

        full_doc =
          if full_html_document?(personalized_fragment) do
            personalized_fragment
          else
            html_fragment_to_document(personalized_fragment, personalized_subject)
          end

        {full_doc, html_to_plain_text(personalized_fragment)}
      else
        personalized_body =
          personalize_broadcast_tokens(body, recipient_name, recipient_email, clean_sender, subject)

        doc =
          build_broadcast_html(
            recipient_name,
            personalized_subject,
            personalized_body,
            clean_sender
          )

        text = """
        Hi #{recipient_name},

        #{personalized_body}

        - #{team_signature(clean_sender)}
        """

        {doc, text}
      end

    deliver(
      user.email,
      personalized_subject,
      plain_text,
      html
    )
  end
end
