# HousingFeed API

The [Grease and ICU command](command-line.md) renders and runs a bounded
anonymous sample request.

The keyless `GET /api/v1/sample` endpoint returns at most ten listings. Searches combine location, rent, bedrooms, bounding box, observed age, and photo/geocoding filters. The default search is US. The API documents Canada as another country value in the broader source, and US only for `tier=display`. City uses substring matching. Cross-check the returned municipality and original listing before adding an observation.

The JSON envelope carries source completeness metadata and listings. The ten-result cap still applies with a complete response. Treat ranking, photo selection and the provider's source coverage as properties of this sample. A valid zero-row sample has no bearing on whether a town has other rentals.

- [Anonymous endpoint, parameters, envelope and limits](https://housingfeed.com/docs/rental-listings-search)
- [Published listing fields](https://housingfeed.com/docs/listing-object)
- [Display Feed license](https://housingfeed.com/display-feed-terms) and [plain-language display rights](https://housingfeed.com/display-rights)
- [Distinct analytics Data API](https://housingfeed.com/docs)

The listing object can expose a source URL, a price and currency where known, bedroom count, unit details, photos and freshness date. Follow the source to determine what the amount buys, which fees apply and whether tenancy and unit pictures still match.

The versioned Display Feed requires an issued bearer token and a license. Read status for version and page counts, fetch pages against an explicit version, then apply additions, changes and removal tombstones. Validate aggregate counts and version consistency before swapping a local snapshot. A free sample can support local evaluation. Use the publisher's sources and terms to determine public display permissions. The separate analytics Data API is intended for internal research. It does not confer display rights.

- [Subscription status](https://housingfeed.com/docs/feed-status)
- [Versioned listings](https://housingfeed.com/docs/feed-listings)
- [Weekly changes](https://housingfeed.com/docs/feed-changes)
