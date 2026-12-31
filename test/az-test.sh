#!/bin/bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
AZ="$ROOT/bin/az"
AZ_SHELL=${AZ_SHELL:-bash}
unset AZ_AMAZON_CREDENTIAL_ID AZ_AMAZON_CREDENTIAL_SECRET AZ_AMAZON_CREDENTIAL_VERSION AZ_SEARCH_STATUS_FILE AZ_TOKEN_FILE
unset AZ_SEARCH_PROVIDER AZ_PARTNER_TAG AZ_MARKETPLACE AZ_PRICE_CACHE_DIR AZ_PRICE_FILE
unset AZ_FAKE_EXIT AZ_FAKE_STATUS AZ_FAKE_TOKEN_FAIL AZ_FAKE_CREATOR_ASIN
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

export HOME="$TMP/home"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_STATE_HOME="$TMP/state"
export XDG_CACHE_HOME="$TMP/cache"
export AZ_STATE_DIR="$TMP/state-override"
export AZ_CACHE_DIR="$TMP/cache-override"
export AZ_SECRET_FILE="$TMP/config-override/amazon-secret"
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME"

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

expect_eq() {
  local expected=$1
  local actual=$2
  local label=$3
  [[ "$actual" == "$expected" ]] || fail "$label: expected [$expected], got [$actual]"
}

# Public affiliate-link primitive.
expect_eq \
  'https://www.amazon.com/dp/B012345678?tag=macguyver03-20' \
  "$("$AZ_SHELL" "$AZ" link B012345678)" \
  'ASIN link'

expect_eq \
  'https://www.amazon.com/dp/B012345678?tag=macguyver03-20' \
  "$("$AZ_SHELL" "$AZ" link 'https://www.amazon.com/dp/b012345678?th=1')" \
  'URL ASIN extraction'

doctor=$("$AZ_SHELL" "$AZ" doctor)
printf '%s\n' "$doctor" | grep -F "$(printf 'marketplace\twww.amazon.com')" >/dev/null ||
  fail 'doctor did not report the configured marketplace'
printf '%s\n' "$doctor" | grep -F "$(printf 'ok\tawk')" >/dev/null ||
  fail 'doctor did not complete dependency checks'
printf '%s\n' "$doctor" | grep -F "$(printf 'price_file\t%s' "$AZ_STATE_DIR/prices.tsv")" >/dev/null ||
  fail 'doctor did not preserve AZ_STATE_DIR'
printf '%s\n' "$doctor" | grep -F "$(printf 'price_cache_dir\t%s' "$AZ_CACHE_DIR/amazon")" >/dev/null ||
  fail 'doctor did not report the filesystem price cache'
printf '%s\n' "$doctor" | grep -F "$(printf 'price_fresh_minutes\t60')" >/dev/null ||
  fail 'doctor did not report the one-hour filesystem freshness window'
printf '%s\n' "$doctor" | grep -F "$(printf 'secret_file\t%s' "$AZ_SECRET_FILE")" >/dev/null ||
  fail 'doctor did not preserve AZ_SECRET_FILE'

# Manual observation is immediately useful before Creators credentials exist.
"$AZ_SHELL" "$AZ" observe B012345678 19.99 >/dev/null
PRICE_FILE="$AZ_STATE_DIR/prices.tsv"
[[ -f "$PRICE_FILE" ]] || fail 'price ledger was not created'
[[ $(wc -l < "$PRICE_FILE") -eq 2 ]] || fail 'manual observation should add one row'
grep -F $'www.amazon.com\tmanual\tB012345678\t19.99\tUSD\thttps://www.amazon.com/dp/B012345678?tag=macguyver03-20' "$PRICE_FILE" >/dev/null ||
  fail 'manual observation row is wrong'

# Provider-neutral records use the same ledger and history lookup.
"$AZ_SHELL" "$AZ" record example.test isbn:9780000000000 8.50 USD \
  https://example.test/book html >/dev/null
history=$("$AZ_SHELL" "$AZ" history isbn:9780000000000)
[[ "$history" == *$'example.test\thtml\tisbn:9780000000000\t8.50\tUSD\thttps://example.test/book'* ]] ||
  fail 'provider-neutral history lookup failed'

# Mock curl lets the complete Creators flow run without live credentials or network.
mkdir -p "$TMP/bin"
export AZ_FAKE_CALLS="$TMP/curl-calls"
cat > "$TMP/bin/curl" <<'EOF'
#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$AZ_FAKE_CALLS"
previous=
for arg in "$@"; do
  if test "$previous" = -o; then output=$arg; fi
  if test "$previous" = -w; then format=$arg; fi
  if test "$previous" = -H && test "${arg#@}" != "$arg"; then
    grep -Fx 'Authorization: Bearer test-token' "${arg#@}" >/dev/null || exit 90
    auth=verified
  fi
  previous=$arg
done
for arg in "$@"; do
  case "$arg" in
    https://mock/token)
      jq -e '.client_id == "test-id" and .client_secret == "test-secret" and
        .grant_type == "client_credentials" and .scope == "creatorsapi::default"' >/dev/null || exit 91
      case "${AZ_FAKE_TOKEN_FAIL:-}" in
        yes) exit 7 ;;
        invalid) printf '{"error":"private-body"}'; exit 0 ;;
      esac
      printf '%s\n' '{"access_token":"test-token","expires_in":3600}'
      exit 0
      ;;
    https://mock/catalog/v1/getItems)
      cat <<'JSON' | sed "s/B012345678/${AZ_FAKE_CREATOR_ASIN:-B012345678}/g"
{"itemsResult":{"items":[{"asin":"B012345678","detailPageURL":"https://www.amazon.com/dp/B012345678?tag=macguyver03-20&linkCode=ogi","offersV2":{"listings":[{"isBuyBoxWinner":true,"price":{"money":{"amount":23.45,"currency":"USD","displayAmount":"$23.45"}}}]}}]}}
JSON
      exit 0
      ;;
    'https://www.amazon.com/s?k=fixture'|'https://www.amazon.com/s?k=porta%20power'|\
    'https://www.amazon.com/s?k=porta%20power%20hydraulic%20kit%20spreader'|https://mock/catalog/v1/searchItems)
      case "$arg" in
        https://mock/*) test "$auth" = verified || exit 92 ;;
      esac
      test "$format" = '%{http_code}' || exit 93
      case " $* " in *' --fail-with-body '*) ;; *) exit 94 ;; esac
      case " $* " in *' Agent/AZ '*) ;; *) exit 95 ;; esac
      code=${AZ_FAKE_STATUS:-200}
      printf '%s' "$code"
      if test "$code" != 000; then cat "$AZ_FAKE_SEARCH_HTML" > "$output"; fi
      if test -n "${AZ_FAKE_EXIT:-}"; then exit "$AZ_FAKE_EXIT"; fi
      if test "$code" -ge 400; then exit 22; fi
      exit 0
      ;;

    'https://www.amazon.com/s?k=small%20useful%20book')
      printf 200
      cat > "$output" <<'HTML'
<html><body>
<div data-asin="B098765432" data-component-type="s-search-result"></div>
<div data-asin="B011111111" data-component-type="s-search-result"></div>
<div data-asin="B098765432" data-component-type="s-search-result"></div>
</body></html>
HTML
      exit 0
      ;;
  esac
done
printf 'fake curl: unexpected request\n' >&2
exit 22
EOF
chmod +x "$TMP/bin/curl"

export PATH="$TMP/bin:$PATH"

# Search works before any Creators API credential exists. Amazon's ordinary
# search page supplies ASINs; AZ constructs the tagged product links itself.
search=$("$AZ_SHELL" "$AZ" search small useful book)
search_header=$(printf '%s\n' "$search" | sed -n '1p')
expected_search_header=$(printf 'asin\tamount\tcurrency\tbuy_url\ttitle')
expect_eq "$expected_search_header" "$search_header" \
  'search TSV header consumed by the Android frontend'
first_row=$(printf 'B098765432\t\t\thttps://www.amazon.com/dp/B098765432?tag=macguyver03-20\t')
second_row=$(printf 'B011111111\t\t\thttps://www.amazon.com/dp/B011111111?tag=macguyver03-20\t')
printf '%s\n' "$search" | grep -F "$first_row" >/dev/null ||
  fail 'ordinary Amazon search did not produce the first tagged product link'
printf '%s\n' "$search" | grep -F "$second_row" >/dev/null ||
  fail 'ordinary Amazon search did not produce the second tagged product link'
[[ $(printf '%s\n' "$search" | grep -c '^B098765432') -eq 1 ]] ||
  fail 'ordinary Amazon search did not de-duplicate ASINs'
if grep -F 'https://mock/token' "$AZ_FAKE_CALLS" >/dev/null; then
  fail 'search tried to obtain a Creators API token'
fi

export AZ_AMAZON_CREDENTIAL_ID='test-id'
export AZ_AMAZON_CREDENTIAL_SECRET='test-secret'
export AZ_AMAZON_CREDENTIAL_VERSION='3.1'
export AZ_AMAZON_TOKEN_ENDPOINT='https://mock/token'
export AZ_CREATORS_API_BASE='https://mock'

api_price=$("$AZ_SHELL" "$AZ" price B012345678)
[[ "$api_price" == *$'B012345678\t23.45\tUSD\thttps://www.amazon.com/dp/B012345678?tag=macguyver03-20&linkCode=ogi'* ]] ||
  fail 'Creators price output is wrong'

[[ -f "$AZ_CACHE_DIR/amazon-token.tsv" ]] || fail 'AZ_CACHE_DIR token cache override was not preserved'

PRICE_CACHE="$AZ_CACHE_DIR/amazon/B012345678/price"
[[ -f "$PRICE_CACHE" ]] || fail 'price was not cached as an ordinary file'
IFS=$'\t' read -r cached_at cached_amount cached_currency cached_url < "$PRICE_CACHE"
expect_eq '23.45' "$cached_amount" 'cached amount'
expect_eq 'USD' "$cached_currency" 'cached currency'
[[ "$cached_at" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}$ ]] ||
  fail 'cached observation time is not whole-second local text'
[[ "$cached_at" != *Z ]] || fail 'cached observation time was forced to UTC'
cache_fields=$(awk -F '\t' 'NR == 1 { print NF }' "$PRICE_CACHE")
[[ "$cache_fields" -eq 4 ]] ||
  fail 'price cache duplicated expiry metadata instead of using file freshness'

grep -F $'www.amazon.com\tcreators-api\tB012345678\t23.45\tUSD\thttps://www.amazon.com/dp/B012345678?tag=macguyver03-20&linkCode=ogi' "$PRICE_FILE" >/dev/null ||
  fail 'Creators price was not recorded'

# A second lookup is purely a filesystem read. It must not touch either the
# token endpoint or GetItems, and it returns the original observation time.
cached_price=$("$AZ_SHELL" "$AZ" price B012345678)
expect_eq "$api_price" "$cached_price" 'fresh filesystem-cached price'
catalog_calls=$(grep -c 'https://mock/catalog/v1/getItems' "$AZ_FAKE_CALLS")
[[ "$catalog_calls" -eq 1 ]] || fail "fresh price cache still called GetItems ($catalog_calls calls)"

# Make the ordinary cache file stale through its filesystem timestamp. The next
# lookup deletes/ignores it, performs exactly one price-only request, and
# atomically replaces it. No POSIX expiry value lives inside the cache object.
touch -t 200001010000 "$PRICE_CACHE"
refreshed_price=$("$AZ_SHELL" "$AZ" price B012345678)
[[ "$refreshed_price" == *$'B012345678\t23.45\tUSD\thttps://www.amazon.com/dp/B012345678?tag=macguyver03-20&linkCode=ogi'* ]] ||
  fail 'stale price cache was not refreshed'
catalog_calls=$(grep -c 'https://mock/catalog/v1/getItems' "$AZ_FAKE_CALLS")
[[ "$catalog_calls" -eq 2 ]] || fail "stale price cache did not cause exactly one refetch ($catalog_calls calls)"

# Search did not use the token endpoint. The token itself is cached too, so
# both API price fetches still require only one OAuth token request.
token_calls=$(grep -c 'https://mock/token' "$AZ_FAKE_CALLS")
[[ "$token_calls" -eq 1 ]] || fail "expected one token request, got $token_calls"

grep -F 'macguyver03-20' "$AZ_FAKE_CALLS" >/dev/null ||
  fail 'partner tag did not reach Creators request payload'
grep -F 'offersV2.listings.price' "$AZ_FAKE_CALLS" >/dev/null ||
  fail 'price resource did not reach Creators request payload'
if grep -F 'offersV2.listings.isBuyBoxWinner' "$AZ_FAKE_CALLS" >/dev/null; then
  fail 'price lookup requested unnecessary BuyBox metadata'
fi


# Search result status is an independently readable, atomic TSV beside the
# legacy five-column output. A header-only result is never successful.
export AZ_SEARCH_STATUS_FILE="$TMP/search-status.tsv"
export AZ_FAKE_SEARCH_HTML="$TMP/amazon-fixture.html"
cat > "$AZ_FAKE_SEARCH_HTML" <<'HTML'
<html><body><div id="search"><div data-component-type="s-search-result" data-asin="B000PEZ1L4"></div>
<div data-component-type="s-search-result" data-asin="B000CCFXYY"></div>
<div data-component-type="s-search-result" data-asin="B000CCFXYY"></div></div></body></html>
HTML
# Configuring price credentials alone must not change the search provider.
fixture=$("$AZ_SHELL" "$AZ" search fixture)
[[ "$fixture" == *B000PEZ1L4* && "$fixture" == *B000CCFXYY* ]] ||
  fail 'known candidate ASINs not extracted'
[[ $(printf '%s\n' "$fixture" | grep -c '^B000CCFXYY') -eq 1 ]] ||
  fail 'candidate duplicates not removed'
grep -Fx "$(printf 'status\tEXTRACTED_UNVERIFIED')" "$AZ_SEARCH_STATUS_FILE" >/dev/null ||
  fail 'candidate search status was elevated or not recorded'
grep -Fx "$(printf 'price\tUNKNOWN')" "$AZ_SEARCH_STATUS_FILE" >/dev/null ||
  fail 'scraped search price was invented'

if "$AZ_SHELL" "$AZ" link BAD >"$TMP/link.out" 2>"$TMP/link.err"; then
  fail 'malformed ASIN accepted'
fi
if "$AZ_SHELL" "$AZ" link 'https://unrelated.example/dp/B000CCFXYY' >"$TMP/link.out" 2>"$TMP/link.err"; then
  fail 'non-Amazon URL was accepted as merchant product evidence'
fi
if AZ_PARTNER_TAG='bad?tag' "$AZ_SHELL" "$AZ" link B000CCFXYY >"$TMP/link.out" 2>"$TMP/link.err"; then
  fail 'invalid Associates tag accepted'
fi
expect_eq 'https://www.amazon.com/dp/B000PEZ1L4?tag=macguyver03-20' \
  "$("$AZ_SHELL" "$AZ" link B000PEZ1L4)" 'moisture barrier exact link'
expect_eq 'https://www.amazon.com/dp/B000CCFXYY?tag=macguyver03-20' \
  "$("$AZ_SHELL" "$AZ" link B000CCFXYY)" 'weatherstrip exact link'
expect_eq 'https://www.amazon.com/dp/B000CCFXYY?tag=test-other-20' \
  "$(AZ_PARTNER_TAG=test-other-20 "$AZ_SHELL" "$AZ" link B000CCFXYY)" 'explicit partner tag override'

# A response for a different ASIN must not be recorded or cached under
# the requested product identity. This exercises actual AZ price handling,
# not just a comparison between two hard-coded link strings.
export AZ_FAKE_CREATOR_ASIN=B000CCFXYY
if "$AZ_SHELL" "$AZ" price B099999999 >"$TMP/mismatch.out" 2>"$TMP/mismatch.err"; then
  fail 'Creators price accepted a mismatched returned ASIN'
else
  [[ $? -eq 4 ]] || fail 'mismatched Creators response returned the wrong failure code'
fi
[[ ! -e "$AZ_CACHE_DIR/amazon/B099999999/price" ]] ||
  fail 'mismatched ASIN populated a price cache'
if grep -F B099999999 "$PRICE_FILE" >/dev/null; then
  fail 'mismatched ASIN contaminated the durable price history'
fi
unset AZ_FAKE_CREATOR_ASIN

check_status() {
  local status=$1 count=$2 http=$3
  for row in "status $status" "asin_count $count" "http_status $http" \
      "provider ${AZ_SEARCH_PROVIDER:-html}" 'product_identity UNVERIFIED' \
      'price UNKNOWN' 'availability UNKNOWN'; do
    grep -Fx "${row/ /$'\t'}" "$AZ_SEARCH_STATUS_FILE" >/dev/null || fail "$status receipt: $row"
  done
  if grep -Eq 'private-body|test-token|test-secret|private-cookie' "$TMP/err" "$AZ_SEARCH_STATUS_FILE"; then
    fail 'leaked private data'
  fi
}

check_failure() {
  local expected=$1 status=$2 http=$3 query=${4:-fixture}
  printf 'stale\n' > "$AZ_SEARCH_STATUS_FILE"
  if "$AZ_SHELL" "$AZ" search "$query" >"$TMP/out" 2>"$TMP/err"; then
    fail "accepted $status"
  else
    expect_eq "$expected" "$?" "$status exit"
  fi
  case "$status" in
    CONFIRMED_EMPTY|HTML_UNVERIFIED)
      [[ ! -s "$TMP/out" || $(cat "$TMP/out") == "$expected_search_header" ]] ||
        fail "leaked product rows for $status" ;;
    *) [[ ! -s "$TMP/out" ]] || fail "leaked rows for $status" ;;
  esac
  check_status "$status" 0 "$http"
  grep -F "az: search_status=$status asin_count=0 provider=${AZ_SEARCH_PROVIDER:-html} http_status=$http" \
    "$TMP/err" >/dev/null || fail "$status stderr"
  printf 'checked %s %s HTTP %s exit %s\n' "${AZ_SEARCH_PROVIDER:-html}" "$status" "$http" "$expected"
}

: > "$TMP/err"
check_status EXTRACTED_UNVERIFIED 2 200
mkdir "$TMP/responses"
export TMPDIR="$TMP/responses"
export AZ_SEARCH_PROVIDER=html
# #33, December 24. Reproduce the documented title/status mismatch and
# sentence, with synthetic markers to catch disclosure or premature parsing.
export AZ_FAKE_STATUS=503
cat > "$AZ_FAKE_SEARCH_HTML" <<'HTML'
<html><head><title>500</title></head><body>We do not support your session or client.
private-body private-cookie <div data-asin="B000CCFXYY"></div></body></html>
HTML
check_failure 22 SESSION_REJECTED 503 'porta power hydraulic kit spreader'
grep -F 'rejected this session or client (HTTP 503)' "$TMP/err" >/dev/null || fail 'session reason'
grep -Fx $'source_url\thttps://www.amazon.com/s?k=porta%20power%20hydraulic%20kit%20spreader' \
  "$AZ_SEARCH_STATUS_FILE" >/dev/null || fail 'wrong source URL'
check_failure 22 SESSION_REJECTED 503 'porta power'
printf '<body>We do not support your\n session or client.</body>' > "$AZ_FAKE_SEARCH_HTML"
check_failure 22 SESSION_REJECTED 503
# A partial transfer is not evidence of a completed rejection.
export AZ_FAKE_EXIT=18
check_failure 18 TRANSPORT_ERROR 503
export AZ_FAKE_EXIT=7 AZ_FAKE_STATUS=000
check_failure 7 TRANSPORT_ERROR 000
unset AZ_FAKE_EXIT
export AZ_FAKE_STATUS=503
printf '<title>500</title>Service unavailable private-body <div data-asin="B000CCFXYY">' > "$AZ_FAKE_SEARCH_HTML"
check_failure 22 HTTP_ERROR 503
printf '<div id="search">No results for fixture</div>' > "$AZ_FAKE_SEARCH_HTML"
check_failure 22 HTTP_ERROR 503
printf '<title>Robot Check</title><form action="/errors/validateCaptcha"></form><div data-asin="B000CCFXYY">' > "$AZ_FAKE_SEARCH_HTML"
check_failure 22 CHALLENGE 503
unset AZ_FAKE_STATUS
check_failure 5 CHALLENGE 200
printf '<div id="search">No results for fixture</div><aside data-asin="B000CCFXYY"></aside>' > "$AZ_FAKE_SEARCH_HTML"
check_failure 3 CONFIRMED_EMPTY 200
printf '<main id="search"><span>0 results for fixture</span></main>' > "$AZ_FAKE_SEARCH_HTML"
check_failure 3 CONFIRMED_EMPTY 200
printf '<div id="search">10 results for fixture</div><footer>No results for something else</footer>' > "$AZ_FAKE_SEARCH_HTML"
check_failure 4 HTML_UNVERIFIED 200
printf '<html><body>changed renderer</body></html>\n' > "$AZ_FAKE_SEARCH_HTML"
check_failure 4 HTML_UNVERIFIED 200
printf '<div id="search"><span>We do not support your session or client.</span><div data-asin="B000PEZ1L4"></div></div>' > "$AZ_FAKE_SEARCH_HTML"
result=$(AZ_PARTNER_TAG=test-other-20 "$AZ_SHELL" "$AZ" search fixture)
expect_eq "$expected_search_header"$'\nB000PEZ1L4\t\t\thttps://www.amazon.com/dp/B000PEZ1L4?tag=test-other-20\t' "$result" 'HTML tag and unknown fields'
check_status EXTRACTED_UNVERIFIED 1 200

export AZ_SEARCH_PROVIDER=creators
: > "$AZ_FAKE_CALLS"
export AZ_FAKE_STATUS=503
check_failure 22 HTTP_ERROR 503
export AZ_FAKE_STATUS=404
printf '{"type":"ResourceNotFoundException","resourceType":"Item"}' > "$AZ_FAKE_SEARCH_HTML"
check_failure 22 HTTP_ERROR 404
printf '{"__type":"com.amazon.creators#ResourceNotFoundException","resourceType":"SearchResult"}' > "$AZ_FAKE_SEARCH_HTML"
check_failure 3 CONFIRMED_EMPTY 404
unset AZ_FAKE_STATUS
printf '{"searchResult":{"items":[],"totalResultCount":0}}' > "$AZ_FAKE_SEARCH_HTML"
check_failure 3 CONFIRMED_EMPTY 200
printf '{"searchResult":{"items":[]}}' > "$AZ_FAKE_SEARCH_HTML"
check_failure 4 API_UNVERIFIED 200
item='{"asin":"B000CCFXYY","detailPageURL":"https://www.amazon.com/dp/B000CCFXYY?linkCode=osi&tag=macguyver03-20&th=1"}'
printf '{"searchResult":{"items":[%s,{"asin":"bad"}]}}' "$item" > "$AZ_FAKE_SEARCH_HTML"
check_failure 4 API_UNVERIFIED 200
printf '{"errors":[{"message":"private-body"}],"searchResult":{"items":[%s]}}' "$item" > "$AZ_FAKE_SEARCH_HTML"
check_failure 4 API_UNVERIFIED 200
for wrong in "${item/macguyver03-20/other-20}" "${item/th=1/%74ag=other-20}" "${item/www.amazon.com/unrelated.test}" "${item/dp\/B000CCFXYY/dp\/B000PEZ1L4}"; do
  printf '{"searchResult":{"items":[%s]}}' "$wrong" > "$AZ_FAKE_SEARCH_HTML"
  check_failure 4 API_UNVERIFIED 200
done
printf '{"searchResult":{"items":[%s,%s]}}' "$item" "$item" > "$AZ_FAKE_SEARCH_HTML"
result=$("$AZ_SHELL" "$AZ" search fixture)
expect_eq "$expected_search_header"$'\nB000CCFXYY\t\t\thttps://www.amazon.com/dp/B000CCFXYY?linkCode=osi&tag=macguyver03-20&th=1\t' "$result" 'deduplicated API candidates, missing title'
check_status EXTRACTED_UNVERIFIED 1 200
cat > "$AZ_FAKE_SEARCH_HTML" <<'JSON'
{"searchResult":{"items":[{"asin":"B012345678","detailPageURL":"https://www.amazon.com/dp/B012345678?tag=test-other-20&linkCode=osi","itemInfo":{"title":{"displayValue":"Test kit"}}}]}}
JSON
result=$(AZ_PARTNER_TAG=test-other-20 "$AZ_SHELL" "$AZ" search 'porta power hydraulic kit spreader')
expect_eq "$expected_search_header"$'\nB012345678\t\t\thttps://www.amazon.com/dp/B012345678?tag=test-other-20&linkCode=osi\tTest kit' "$result" 'Creators candidate'
check_status EXTRACTED_UNVERIFIED 1 200
tail -1 "$AZ_FAKE_CALLS" | grep -F 'https://mock/catalog/v1/searchItems' | grep -F 'x-marketplace: www.amazon.com' | grep -F '"keywords":"porta power hydraulic kit spreader"' | grep -F '"partnerTag":"test-other-20"' | grep -F '"resources":["itemInfo.title"]' >/dev/null || fail 'SearchItems request'
export AZ_FAKE_TOKEN_FAIL=yes AZ_TOKEN_FILE="$TMP/absent-token"
check_failure 7 TOKEN_ERROR 000
export AZ_FAKE_TOKEN_FAIL=invalid
check_failure 1 TOKEN_ERROR 000
unset AZ_AMAZON_CREDENTIAL_SECRET
check_failure 2 CREDENTIALS_REQUIRED 000
if grep -Eq 'https://www.amazon.com/s\?|test-secret|test-token' "$AZ_FAKE_CALLS"; then
  fail 'Creators search retried against HTML or placed credentials in curl arguments'
fi
[[ -z $(ls -A "$TMPDIR") ]] || fail 'left temporary response or authorization data behind'
printf 'ok\n'
