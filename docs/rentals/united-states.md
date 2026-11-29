# US rental data sources

Documentation reviewed November 29, 2026. This is an endpoint and access
inventory. No production authentication, rental coverage, or publishing rights
were verified. HousingFeed, RentCast, and Zillow Research have their own
provider documentation.

## Licensed listing reads

| Provider | Retrieval and enrollment | Relevant data and limits |
| --- | --- | --- |
| **ListHub MLS Syndication API** | Obtain licensed publisher access. OAuth client credentials go to `POST https://api.listhub.com/oauth2/token`. Use the bearer token with `GET https://api.listhub.com/odata/Property`, an individual `Property('ListingKey')`, or the low-frequency `GET /odata/Sync` resource. The docs also publish sandbox credentials. | `$filter=PropertyType eq 'Residential Lease'` is the provider's documented rental filter. Postal code and state filters are among the supported fields. Read paginated `value` via `@odata.nextLink`. Photos, videos, and tours depend on the listing source. Publishers ingest the feed and serve their local copy, including media under the license. Check listing removals, attribution, and retention in the publisher agreement. A sandbox read establishes transport and fixture semantics only. [API contract](https://www.listhub.com/mls-api-documentation/) · [Rental and media FAQ](https://www.listhub.com/publisher-faqs/) · [Publisher requirements](https://www.listhub.com/publisher-resources/) |
| **Bridge Listing Output** | Obtain an MLS invitation, a licensed dataset ID, and an application token. Use a bearer header with `GET https://api.bridgedataoutput.com/api/v2/OData/{dataset_id}/Property`. Use provider metadata to confirm fields and rental enumeration. | Supports licensed on-demand reads up to 200 rows per request. Full `Property/replication` has a different limit and requires MLS approval. The available US and Canadian MLS feeds, lease records, and media depend on local permissions. Confirm the chosen dataset and authorized display before using a campus result. [Zillow product and access](https://www.zillowgroup.com/developers/api/mls-broker-data/mls-listings/) · [Bridge OData contract](https://bridgedataoutput.com/docs/usage/auth/) |
| **MLS Grid v2** | Approved licensee and MLS subscription issue a long-lived OAuth token. Use `GET https://api.mlsgrid.com/v2/Property` and include one `OriginatingSystemName` in the filter. | Replicate licensed records into a local store. INITIAL import uses `MlgCanView`; subsequent changes carry the source timestamp and visibility/removal signals. The documented standard property type is `ResidentialLease`. Treat the provider's metadata as authoritative for filter encoding. The expansion includes `Media`, `Rooms`, and `UnitTypes`; observed fields depend on the MLS. Standard media URLs are for controlled download. Permanent display URLs, where available, follow the separately provisioned CDN rules. [Licensing and OAuth](https://docs.mlsgrid.com/) · [v2 contract and media rules](https://docs.mlsgrid.com/api-documentation/api-version-2.0) |
| **Cotality Trestle** | OAuth `client_credentials` with scope `api` at `POST https://api.cotality.com/trestle/oidc/connect/token`. Read `GET https://api.cotality.com/trestle/odata/$metadata`, `GET /trestle/odata/Property` and `GET /trestle/odata/Media` with the bearer token. | The feed agreement and returned metadata establish the available MLSs, permitted purpose, property-type enumeration, and field coverage. Follow the OData next link. The documentation joins Media's `ResourceRecordKey` to Property's `ListingKey` and returns ordered `MediaURL` values. Verify license and attribution before copying or displaying photos. [Trestle Web API](https://trestle-documentation.corelogic.com/web-api/) |

**RESO** publishes the standard and data dictionary. The service URL, listing
data, geographic scope, schema metadata, credentials, and usage rights come
from the MLS or vendor operating that feed. Start with the provider's metadata
and permission scope. Preserve the source system and listing-key pair on every
row so records from neighboring MLSs can be deduplicated without erasing
provenance. [RESO access FAQ](https://www.reso.org/ht-faq/new-faq-question-156/)

**FBS Spark** publishes RESO v3 at
`https://replication.sparkapi.com/Version/3/Reso/OData/`. Read the authorized
`Property` resource and use `$expand=Media` where metadata permits it.
Check `Lookup` for rental enumeration and use the credential and replication
role assigned to the account. [RESO v3 contract](https://dev.sparkplatform.com/docs/reso/overview)

**SimplyRETS** provides a property listing search at
`GET https://api.simplyrets.com/properties`. Its OpenAPI describes `Rental`
as a property filter, alongside location text and map points. HTTP Basic
credentials select test data or a licensed production MLS feed. Verify the
actual dataset, lease observations and photo permissions before publication.
[Developer docs](https://docs.simplyrets.com/api/) · [OpenAPI](https://docs.simplyrets.com/api/simplyrets-openapi.yaml)

For a qualified integration, record the granted MLS/market IDs, license scope
and expiration, and a primary source for the status transitions and media
rules. Exercise an empty page, a continuation, a withdrawn listing, and a
record whose media or periodic price basis is absent. Keep the original
currency, lease period, and room/unit basis required for per-person arithmetic.
Persist provider IDs and source times. Display eligibility and freshness are
fields of each observation.

## Marketplace supply and partner interfaces

| Marketplace | Verified integration direction |
| --- | --- |
| **Zillow Rentals** | A landlord or listing partner supplies the feed to Zillow Rental Network. The lead API sends leads to a partner system. For MLS reads see Bridge above and verify the appropriate local MLS license. [Rental feeds](https://www.zillowgroup.com/developers/api/rentals/rentals-feed-integrations/) · [Lead API](https://www.zillowgroup.com/developers/api/rentals/lead-api/) |
| **Apartments.com / CoStar** | Participating MLSs and property systems send listings through an agreed feed. The MLS program lists API, RETS, IDX and XML as supplier options. CoStar's RentExpress instructions identify RHP for eligible single-family and small properties and MITS for qualifying multifamily properties. [MLS integration](https://www.apartments.com/grow/mls) · [CoStar feed paths](https://propertyhelp.apartments.com/article/1310-how-do-i-connect-my-listing-to-apartments-com-using-rentexpress) |
| **Realtor.com / Avail** | Landlords or agents supply an Avail rental listing for distribution. The consumer rental portal is a source of ordinary listing links. [Realtor.com support](https://support.realtor.com/s/article/learn-how-to-create-rental-listing-for-realtor-com-from-avail) |
| **Redfin / Rent.com / ApartmentGuide** | A landlord publishes through Redfin Rental Tools and Redfin distributes the listing across its rentals network. The support reference describes syndication and listing management. [Redfin Rental Tools FAQ](https://support.redfin.com/hc/en-us/articles/25906255408923-Redfin-Rental-Tools-FAQ) |
| **Zumper** | Integrated suppliers syndicate their listings to Zumper. Its custom-feed policy states a 50-property minimum and specifies image, description, and transparent pricing requirements. [Feed partner policy](https://help.zumper.com/hc/en-us/articles/4404420570523-What-is-Zumper-s-policy-towards-feed-partners) |
| **RentHop** | A participating firm supplies listings through its advertiser feed plan. [Advertiser feed FAQ](https://www.renthop.com/agent-guide/agent-faq) |
| **Student.com** | Its Open API v4 authorizes landlords to create or update properties and rooms, terms, images, fees and deposits, and receive order/lead notifications. An account manager supplies the test token for the LIST, BOOK or CONNECT plan, with a separate production setup. A referral or partnership relationship would need its own documented inventory-access scope. No third-party marketplace search endpoint was located in the reviewed reference. [Supplier API](https://developers.student.com/docs/overview/) · [Student browsing](https://www.student.com/) |

These documented operations are supplier workflows. Their input fields
describe what landlords may submit. External search or publication requires a
separate provider contract where offered. Use ordinary source links for
selected offers when researching public campus profiles.

Student.com's separately documented v1.4 property feed and access check are
in the [international inventory](international.md#multi-country-room-and-student-adjacent-housing).

The former Realty Mole website routes to the RentCast property data product.
Use the current RentCast contract for new work; confirm coverage and license
separately before ingesting any historical Realty Mole-branded marketplace
exports. [Former site](https://www.realtymole.com/) · [RentCast API](https://www.rentcast.io/api)

## Property manager account reads

These sources could add a manager's documented terms and photos where that
manager grants the appropriate read and display access. The coverage
denominator is the enrolled property portfolio.

| Provider | Operation and boundary |
| --- | --- |
| **AppFolio Stack** | The partner inventory documents a filtered Listings read with advertised monthly rent, application fee, deposit, availability date, bedrooms, unit photos, and utilities. The deposit field can cover several kinds of charge. Resolve the exact wire contract and authentication through the partner program, then verify scope with the participating manager. [Listings attributes](https://www.appfolio.com/stack/partners/api) · [Partner program](https://www.appfolio.com/stack/become-a-partner) |
| **Buildium** | `GET https://api.buildium.com/v1/rentals/units/listings` exposes rent, deposit, lease terms, availability date, utilities and image links. Filters are `entitytype` and `entityid`, for a property or owner, with `orderby`, `offset` and `limit`. Authorization uses `x-buildium-client-id` and `x-buildium-client-secret` headers and account view rights for listings and rental properties/units. The associated unit record also has a distinct `MarketRent`. [Open API reference](https://developer.buildium.com/) |
| **RealPage / OneSite** | The documented Availability and Pricing Unit SOAP service at `https://onesite.realpage.com/WebServices/CrossFire/AvailabilityAndPricing/Unit.asmx` exposes `List`, `GetUnitsByProperty`, floor-plan queries and `GetRentMatrix`. Verify the current app-partner contract, granted property scope and authentication before building against that surface. [Partner API catalog](https://developer.realpage.com/exploreapi) · [Unit SOAP service](https://onesite.realpage.com/WebServices/CrossFire/AvailabilityAndPricing/Unit.asmx) |
| **Yardi RentCafe** | The interface program requires participating RentCafe customers, a Data Exchange Agreement for the interface and a pilot client. Confirm what the authorized interface exposes before pinning endpoints or display scope. [Interface partner contract](https://www.yardi.com/company/become-an-interface-partner/) |

## Comparable rents and estimated prices

| Service | Operation and role |
| --- | --- |
| **Rentometer** | `GET https://www.rentometer.com/api/v1/summary` with a provider key and a location/bedroom context. `GET /api/v1/nearby_comps` gives underlying comparable observations where available. Preserve sample date, search radius, housing type, and selection method. An observation in a comparables response cannot establish availability for an inbound student. Redact the query-carried `api_key` from output and receipts. [API reference](https://www.rentometer.com/developers/api_docs) · [Legacy summary specifications](https://www.rentometer.com/api-technical-specifications-and-information) |
| **Dwellsy API IQ** | Gated US address-based selection of professionally managed single-family and multifamily rental comparables. Requests generate asynchronous reports retrieved by request ID. Public product documentation does not establish endpoint paths, credential format, redistribution rights, or current availability of individual units. Obtain the contract and data dictionary before client implementation. [API IQ](https://iq.dwellsy.com/products/api-iq) |
| **ATTOM Rental AVM** | `GET /valuation/rentalavm` for a specified property with provider API credentials. Records return an estimate, likely range, and property details. Store the estimate and its valuation date together. This is a model based on nearby comparables. [Rental AVM dataset](https://cloud-help.attomdata.com/article/501-rental-avm) · [API reference](https://api.developer.attomdata.com/docs) |

## Public market benchmarks

| Source | Operations and interpretation |
| --- | --- |
| **HUD Fair Market Rents** | Register for access and send a bearer token to the documented `GET https://www.huduser.gov/hudapi/public/fmr/data/{entityid}?year={year}` or `GET /hudapi/public/fmr/statedata/{statecode}`. HUD provides fiscal-year benchmarks by bedroom count using gross rent and a recent-mover adjustment. For ZIP geography use the separately published Small Area FMR files. Treat both as housing-program benchmarks. [API reference](https://www.huduser.gov/portal/dataset/fmr-api.html) · [Methodology](https://www.huduser.gov/portal/datasets/fmr/fmr2026/FY26-Public-FMR-Methodology.pdf) · [ZIP files](https://www.huduser.gov/portal/datasets/fmr/smallarea/index.html) |
| **Census ACS** | Use `GET https://api.census.gov/data/{vintage}/acs/acs5` with identified estimate and margin-of-error variables from group `B25031`, supported geography and a registered API key. Its bedroom-specific medians are gross rents for renter-occupied housing from a multi-year survey. Preserve geography, vintage and margin of error. [2024 table metadata](https://api.census.gov/data/2024/acs/acs5/groups/B25031.html) · [API key requirements](https://content.govdelivery.com/accounts/USCENSUS/bulletins/41aaf23) |
| **Apartment List Research** | Public monthly downloads include estimated median new-lease rents, rent growth, vacancy, and time on market, with coverage differing by series. Check the methodology and whether each city or county is actually included. [Download menu and definitions](https://www.apartmentlist.com/research/category/data-rent-estimates) |

State the observation period, geography, housing type, and rent definition when
showing any benchmark beside an asking price. The campus offer still needs
its own dated source, currency, term, availability and price basis.
