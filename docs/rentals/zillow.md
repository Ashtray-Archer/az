# Zillow rental data and Bridge MLS

Reviewed November 29, 2026. The implementation baseline is [Ashtray-Archer/az at 249c02b](https://github.com/Ashtray-Archer/az/tree/249c02b5669c1f6c9682fa5848b1b946e147a7ce). At inspection, `main` matched that revision. The branches `zillow-cli`, `zillow-cli-next` and `zillow-research-download` carry earlier work. The working source path is [`bin/zillow`](https://github.com/Ashtray-Archer/az/blob/249c02b5669c1f6c9682fa5848b1b946e147a7ce/bin/zillow).

| Interface | What it supplies | Access and status |
|---|---|---|
| Zillow Research ZORI | A monthly dollar-denominated repeat-rent index, weighted to the surrounding rental stock. The current client exposes the metro all-homes-and-multifamily series. | Public CSV. Verify the market geography and month before adding the value to a campus profile. |
| Zillow Research ZORF | Expected rent-index percentage change at forecast horizons. The current client exposes the national single-family series. | Public CSV. Retain the series and forecast vintage. |
| Zillow Research ZORDI | Smoothed engagement on Zillow rentals, for the US and metros. The product page names all homes, single-family, condo and multifamily categories. | Public research. This review found the product documentation. Exact download selections need qualification before adding catalog entries. |
| Zillow Rent Zestimate | A model-based rent estimate for a particular U.S. property. The broader Zestimate API includes property valuations and foreclosure estimates. | Prior approval and access token. Zillow describes this as a commercial product, with Research data available under looser research terms. |
| Zillow rental syndication | Property managers and their software supply their listings to Zillow, with photos, virtual tours, prices and availability. | Integration enrollment. This operation sends records to the Zillow Rental Network. |
| Zillow rental lead webhook | Zillow sends URL-encoded rental-lead data via HTTP POST to an approved CRM or management system. | Existing integration or discussion with Zillow Rentals Support. Only an authorized property's leads are in scope. |
| Zillow Group Bridge Listing Output | Licensed MLS property records in a U.S. or Canadian dataset, exposed as RESO OData. Use the approved dataset's metadata to establish whether leases, statuses, and media are available. | Invite only. The MLS decides geographic scope, records, permissions and display rights. |

Supported Zillow Research dataset identifiers are `zori-metro-all-homes-and-multifamily-smoothed-monthly` and `zorf-growth-national-single-family-smoothed-monthly`. Use the existing `grease bin/zillow research list`, `research url DATASET`, and `research download DATASET` from the verified checkout. The download path invokes ICU. Clear attribution to Zillow is required under the published data terms.

- [Zillow Research data](https://www.zillow.com/research/data/) and [ZORI methodology](https://www.zillow.com/research/methodology-zori-repeat-rent/).
- [Zillow public-use and attribution terms](https://www.zillowgroup.com/developers/api/public-data/real-estate-metrics/).
- [Zillow rental syndication](https://www.zillowgroup.com/developers/api/rentals/rentals-feed-integrations/) and [rental lead API](https://www.zillowgroup.com/developers/api/rentals/lead-api/).
- [Rent Zestimate access and terms](https://www.zillowgroup.com/developers/api/zestimate/zestimates-api/).
- [Bridge listing access](https://www.zillowgroup.com/developers/api/mls-broker-data/mls-listings/) and [Bridge RESO API](https://bridgedataoutput.com/docs/usage/auth/).

## Zillow Research acquisition

The two default links on Zillow's data page point to these exact public downloads.

- ZORI metro all homes and multifamily. <https://files.zillowstatic.com/research/public_csvs/zori/Metro_zori_uc_sfrcondomfr_sm_month.csv>
- ZORF growth national single-family. <https://files.zillowstatic.com/research/public_csvs/zorf_growth/National_zorf_growth_uc_sfr_sm_month.csv>

City and ZIP ZORI could be more meaningful for some campus comparisons, particularly where metro geography reaches far beyond town or the town has no metro series. The following reported URLs are specific leads. Verify their exact first-party chart selections, CSV header and covered date/regions before adding them to the shell catalog. Preserve ZIPs as text and join by a suitable regional identifier and state.

- ZIP. <https://files.zillowstatic.com/research/public_csvs/zori/Zip_zori_uc_sfrcondomfr_sm_month.csv> · [November 18 third-party download receipt](https://github.com/pkw99113/RentWestwood/blob/c8305540241e2b7f12ee94dcbfe03d7c34f9430d/data/README.md)
- City. <https://files.zillowstatic.com/research/public_csvs/zori/City_zori_uc_sfrcondomfr_sm_month.csv> · [Third-party source description](https://github.com/mirajshah05/real_estate_trend/blob/4b5a9cf46bfe9e60fa0f8a1311930db79796ff0f/docs/historical-rentals.md)

Zillow's [September 2026 rent report](https://www.zillow.com/research/september-2026-rent-report/) reports concession shares for Zillow listings. Treat these reports as dated market context unless an official stable download or query is established.

This review inspected provider documents, the current client and its fixture tests. An ICU executable built at revision `468355b780d17f9b0838c8ac975962596811c484` was run against the Research page and the existing metro ZORI URL. Both requests returned a 16-byte `Upgrade Required` body and exit zero. Neither body qualifies as source HTML or a CSV observation. The web reader surfaced the two official base download locations. The client and its mock-transport tests currently expect ten catalog rows. Any qualified additions must update both `research_dataset_count` in `bin/zillow` and the list and doctor count assertions in `test/zillow-test.sh`. Add exact-URL coverage for new catalog rows.

## Bridge dataset qualification

Bridge documents `GET https://api.bridgedataoutput.com/api/v2/OData/{dataset_id}/Property`. Supply an approved `Authorization: Bearer` token through the shared HTTP transport. Use the dataset metadata to verify filter fields and exact names. Request an explicit `$top` within the documented cap of 200. Use the continuation supplied by Bridge and check endpoint, host and dataset identity before forwarding a credential. If used incrementally, Bridge documents the replication endpoint and recommends `BridgeModificationTimestamp`. For an approved feed, record dataset ID, permitted local geography, included lease classes and active statuses, available media and publication conditions. Retain gaps in asking-rent basis, fees and coordinates. The approved rental feed is one source in the campus inventory.

Limit the first adapter to read access to housing advertisements for qualifying campuses. Zillow's publicly documented Zillow-branded feeds cover incoming syndication and property leads. For a photographed, individually priced rental offer today, the college-town dossier can link to the original property manager or an authorized listing service. Preserve the observed lease basis and source date.
