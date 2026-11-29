# Long-term rental APIs

College Town needs advertised rental listings with an address or bounded place, dates and a price basis. Rentals offered by the bed, bedroom or entire unit go into separate rows. A field missing from the source stays missing. University and operator pages are useful for lease terms and photos when the API supplies only a price and address.

| Source | Market | What to use | Access |
| --- | --- | --- | --- |
| [RentCast](../rentcast/README.md) | United States | Long-term listing search and lookup. Estimates and ZIP rent statistics have separate operations. | Developer key |
| [HousingFeed](../housingfeed/README.md) | United States. Broader samples may include Canada. | Small keyless samples. Paid licensed feed supports repeated synchronization. | Anonymous sample. License and bearer token for the feed. |
| [United States listing agreements and benchmarks](united-states.md) | United States and some Canadian markets | Licensed MLS and publisher feeds, purpose-built student inventory where available, rent estimates. | Source-specific agreements |
| [Zillow](zillow.md) | Mainly United States | Observed rent CSV, forecasts and demand measures. Bridge MLS and rentals integration have their own entitlement and data flow. | Public Research CSV. Separate partner programs. |
| [International providers](international.md) | Provider-specific | Marketplace search, licensed feeds, and rent benchmarks. | Varies by provider |

For each provider supply its exact published operation, API version, credential placement, geographical and property filters, price basis, pagination and quotas, stable identity and response shape. Mark terms governing analytical use and published listings or images. Keep reported coverage and a small campus pilot tied to dates, geography and actual source receipts.

Blackball's near-term profile collection covers physical campuses with existing syllabus evidence. Match provider IDs within each source, then link possible duplicate offers across sources by address, unit and lease period. Compare asking rents that share a stated lease basis. Preserve broad market series separately. A small sample or an offered price establishes an observation about what a tenant could see at collection time.

Dated source check: November 29, 2026.
