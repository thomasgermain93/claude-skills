#!/usr/bin/env python3
"""Génère des signatures mail (design « carte » photo ronde + logo) en HTML table-based.

Exemple avec des données factices : adapter S3, SITE, PHONE, BRAND et PEOPLE."""

import pathlib

S3 = "https://<bucket>.s3.gra.io.cloud.ovh.net/client-b"
SITE = "example.com"
PHONE_TEL = "<phone-e164>"  # ex. +32XXXXXXXXX
PHONE_LABEL = "<phone>"
BRAND = "Example Brand"
FONT = "Helvetica,Arial,sans-serif"

TEMPLATE = """<table role="presentation" cellpadding="0" cellspacing="0" border="0" style="border-collapse:separate;mso-table-lspace:0pt;mso-table-rspace:0pt;background-color:#ffffff;border:1px solid #dddddd;border-radius:12px;">
  <tr>
    <td style="padding:15px 24px;">
      <table role="presentation" cellpadding="0" cellspacing="0" border="0" width="391" style="width:391px;border-collapse:collapse;">
        <tr>
          <td width="88" valign="middle" style="width:88px;">
            <img src="{s3}/{photo}" width="88" height="88" alt="{name}" style="display:block;border:0;outline:none;text-decoration:none;width:88px;height:88px;" />
          </td>
          <td width="16" style="width:16px;font-size:0;line-height:0;">&nbsp;</td>
          <td valign="middle" style="font-family:{font};">
            <p style="margin:0 0 3px 0;font-family:{font};font-size:14px;line-height:14px;font-weight:bold;color:#c36939;">{name}</p>
            <p style="margin:0 0 8px 0;font-family:{font};font-size:12px;line-height:12px;color:#878787;">{job}</p>
            <table role="presentation" cellpadding="0" cellspacing="0" border="0" style="border-collapse:collapse;">
              <tr>
                <td width="10" valign="middle" style="width:10px;padding-bottom:4px;">
                  <img src="{s3}/link-icon.png" width="10" height="10" alt="" style="display:block;border:0;width:10px;height:10px;" />
                </td>
                <td width="8" style="width:8px;font-size:0;line-height:0;">&nbsp;</td>
                <td valign="middle" style="padding-bottom:4px;font-family:{font};font-size:12px;line-height:12px;color:#878787;">
                  <a href="https://{site}" style="color:#878787;text-decoration:none;">{site}</a>
                </td>
              </tr>
              <tr>
                <td width="10" valign="middle" style="width:10px;">
                  <img src="{s3}/phone-icon.png" width="10" height="10" alt="" style="display:block;border:0;width:10px;height:10px;" />
                </td>
                <td width="8" style="width:8px;font-size:0;line-height:0;">&nbsp;</td>
                <td valign="middle" style="font-family:{font};font-size:12px;line-height:12px;color:#878787;">
                  <a href="tel:{phone_tel}" style="color:#878787;text-decoration:none;">{phone_label}</a>
                </td>
              </tr>
            </table>
          </td>
          <td width="103" align="right" valign="middle" style="width:103px;">
            <a href="https://{site}" style="text-decoration:none;"><img src="{s3}/logo.png" width="103" height="46" alt="{brand}" style="display:block;border:0;outline:none;text-decoration:none;width:103px;height:46px;" /></a>
          </td>
        </tr>
      </table>
    </td>
  </tr>
</table>
"""

PEOPLE = [
    {"slug": "jane-doe", "photo": "jane.png", "name": "Jane Doe", "job": "Sales"},
    {"slug": "john-doe", "photo": "john.png", "name": "John Doe", "job": "Sales"},
]

out_dir = pathlib.Path.home() / "Downloads" / "signature-client-b"
out_dir.mkdir(parents=True, exist_ok=True)

for person in PEOPLE:
    html = TEMPLATE.format(s3=S3, font=FONT, site=SITE, phone_tel=PHONE_TEL, phone_label=PHONE_LABEL, brand=BRAND, **person)
    path = out_dir / f"signature-{person['slug']}.html"
    path.write_text(html, encoding="utf-8")
    print(f"{path}  ({len(html)} octets)")

# Page de contrôle : les deux signatures côte à côte sur fond mail
preview = ["<div style=\"background:#f1f1f1;padding:40px;font-family:Helvetica,Arial,sans-serif;\">"]
for person in PEOPLE:
    preview.append(f"<p style='margin:0 0 8px 0;font-size:11px;color:#888;'>{person['name']}</p>")
    preview.append(TEMPLATE.format(s3=S3, font=FONT, site=SITE, phone_tel=PHONE_TEL, phone_label=PHONE_LABEL, brand=BRAND, **person))
    preview.append("<div style='height:32px'></div>")
preview.append("</div>")
(out_dir / "preview.html").write_text("\n".join(preview), encoding="utf-8")
print(out_dir / "preview.html")
