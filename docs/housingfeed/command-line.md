# HousingFeed

The public HousingFeed sample is a preview of up to ten rental listings. Search can filter by place or bounding box, price, bedroom count, recency and photo availability. The publisher's default ranking prefers listings with coordinates and photos. A sample and its reported completion describe this bounded request. An empty sample supplies no estimate of the number of homes on the market.

- [Public sample contract](https://housingfeed.com/docs/rental-listings-search)
- [Listing object and field definitions](https://housingfeed.com/docs/listing-object)
- [Licensed display feed](https://housingfeed.com/docs/feed-listings)
- [Display feed removals and changes](https://housingfeed.com/docs/feed-changes)

From the checkout, run `grease bin/housingfeed url country=US state=FL city=Tallahassee tier=display` to print one documented request. Use `sample` in place of `url` to send it through ICU and preserve the JSON on stdout. Use `doctor` to check that ICU and jq resolve. The sample needs no account or key.

The wrapper supports canonical query names. Boolean filters accept the affirmative documented meaning, expressed as `true`. `sort=best` pins the documented default explicitly. The response needs one JSON object containing a query object, a sample array with at most ten rows, and its corresponding count. The command does not rewrite the source JSON. It reports transport and response-shape errors before emitting output. Bare ICU get streams bytes and does not expose HTTP status on stdout. This wrapper checks response shape; an HTTP-status receipt needs the ICU response interface.

Keep the price's stated basis, address, availability, contact data and source-link policy at provider precision. Check the property page before presenting a rent per person, fee, lease term or an image as a photograph of an actual unit. The public preview's terms and the licensed feed's display rights are separate. This command does not request the bearer-authenticated feeds or grant display rights.

The Grease test uses a fake ICU command and covers percent encoding, duplicate filters, invalid arguments, no-transport URL inspection, response byte preservation, malformed/error payloads and transport failure. Run it with `grease test/housingfeed-test.grease`.

The November 29 [public acquisition receipt](evidence.md) distinguishes
the validated research sample from the default ICU transport's failed run.

### Reading preview counts

The adapter reports counts on stderr. For example, the synthetic test reports
`provider_total=157 preview=10 usable=7 unresolved=3`. A missing provider total
is unknown. The preview count is the actual array length. A usable observation
has a unique listing ID, country, state and city matching the requested geography,
coordinates inside any requested bounds, and positive rent with a currency and
an explicit weekly or monthly basis. This is a local evidence threshold.
It makes no inference about fees or rent per person.

Rows with withheld prices, unclear periods or incomplete geography remain in
the original JSON when at least one row qualifies. An entirely unresolved
nonempty response fails with counts on stderr. Invalid members and duplicate
IDs fail the whole response. A zero-row preview is still readable as an empty
response and supplies no usable listing. The fixture exercises synthetic fields
only. See the acquisition receipt for the separate transport limitations.
