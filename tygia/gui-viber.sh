#!/usr/bin/env bash
# Gửi nội dung một file text sang kênh Viber riêng của đối chiếu tỷ giá.
# Dùng: tygia/gui-viber.sh <file>
# Cần biến môi trường VIBER_TOKEN (secret VIBER_TOKEN_TYGIA); WEBHOOK_URL tuỳ chọn.
set -euo pipefail
file="${1:?Thiếu đường dẫn file cần gửi}"
[ -n "${VIBER_TOKEN:-}" ] || { echo "Chưa có secret VIBER_TOKEN_TYGIA — không gửi."; exit 1; }
# Viber chỉ cho kênh đăng bài qua API khi đã đăng ký webhook — đăng ký lại mỗi lần cho chắc
if [ -n "${WEBHOOK_URL:-}" ]; then
  wh=$(curl -sS -X POST https://chatapi.viber.com/pa/set_webhook \
    -H "X-Viber-Auth-Token: $VIBER_TOKEN" -H "Content-Type: application/json" \
    -d "$(jq -n --arg url "$WEBHOOK_URL" '{url: $url}')")
  echo "set_webhook: $(echo "$wh" | jq -c '{status, status_message}')"
fi
text=$(head -c 6500 "$file")
info=$(curl -sS -X POST https://chatapi.viber.com/pa/get_account_info \
  -H "X-Viber-Auth-Token: $VIBER_TOKEN" -H "Content-Type: application/json" -d '{}')
echo "Kênh nhận: $(echo "$info" | jq -r '.name // "?"')"
admin_id=$(echo "$info" | jq -r '[.members[]? | select(.role == "superadmin") | .id][0] // empty')
[ -n "$admin_id" ] || { echo "Không lấy được ID superadmin: $(echo "$info" | jq -c '{status, status_message}')"; exit 1; }
payload=$(jq -n --arg from "$admin_id" --arg text "$text" \
  '{from: $from, sender: {name: "Đối chiếu tỷ giá"}, type: "text", text: $text}')
resp=$(curl -sS -X POST https://chatapi.viber.com/pa/post \
  -H "X-Viber-Auth-Token: $VIBER_TOKEN" -H "Content-Type: application/json" -d "$payload")
echo "$resp" | jq -c '{status, status_message}'
[ "$(echo "$resp" | jq -r .status)" = "0" ] || { echo "Đăng bài thất bại"; exit 1; }
