# RentCast API

RentCast offers keyed read access to active and inactive long-term rentals for residential properties in the United States. Register with the provider to obtain an API key. The published developer plan includes up to 50 requests per month and charges for overages. A local command should never schedule unattended calls by default. Record the plan and remaining allowance before running a live batch.

- [Search listings](https://developers.rentcast.io/reference/rental-listings-long-term)
- [Lookup by ID](https://developers.rentcast.io/reference/rental-listing-long-term-by-id)
- [Property listing schema and coverage](https://developers.rentcast.io/reference/property-listings)
- [Billing](https://developers.rentcast.io/reference/billing-and-pricing) and [API terms](https://www.rentcast.io/terms-api)
- [Pinned OpenAPI document](https://github.com/RentCast/api-resources/blob/9710a9de6a7950ccb633c2e93eaac0fcaf247a2b/openapi-spec/rentcast_api_openapi_spec_v1.json)

## Listing queries

For an exact property use the full address alone. For a geographic search use state, city and state, a fixed five-digit ZIP, or a coordinate pair or address with a radius in miles. The documentation permits a radius of up to 100 miles. The listing filters are `propertyType`, `bedrooms`, `bathrooms`, `squareFootage`, `lotSize`, `yearBuilt`, `status`, `price`, and `daysOld`. Numeric filters accept values or the documented min/max/range strings. The supported multi-value filters use comma-separated entries. For a listing by ID pass the original, case-sensitive ID as a single encoded path segment. [Search query rules](https://developers.rentcast.io/reference/search-queries)

The search accepts `limit` of 1–500 and a nonnegative `offset`. Pass them explicitly. The pinned OpenAPI example uses a default of 5, and the prose describes pagination separately. `includeTotalCount=true` requests the provider's `X-Total-Count` response header. A short page describes one bounded traversal. Later snapshots can move listings across offsets as the source orders by most recent observation. Preserve query, page boundaries, timestamp, statuses and duplicate IDs. Report a stopped partial traversal explicitly. The typed ICU response API currently available to these clients provides status and body. Keep total-count support pending until a verified transport can capture that header.

## Project use

Listing search and detail supply the advertised amount, status, address and property attributes when present. Verify an actual rental's billing basis, amenities, available dates, fees, lease and photo gallery from the original property source. The listing schema does not guarantee these details. Inactive means the provider classified the listing as inactive.

The [rent estimate endpoint](https://developers.rentcast.io/reference/rent-estimate-long-term) returns an estimate and comps. The [markets endpoint](https://developers.rentcast.io/reference/market-data) returns aggregates on a ZIP-code basis, with `dataType=Rental` for rental statistics. Record these as estimate and market observations respectively.

Keep authorization in a private environment or file. The typed client should construct `X-Api-Key` as a credential header through Idric-Net and hand it to ICU, with keys absent from arguments, logs, URLs, test fixtures and output files. Write request-only output with the key omitted. Keep any provider response retained for research private unless the intended use is covered under the provider's terms and the applicable third-party rights.

No keyed provider access was used to prepare this inventory.
