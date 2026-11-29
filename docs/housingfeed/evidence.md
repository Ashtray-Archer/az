# HousingFeed keyless sample

Observed November 29, 2026. One sample request used the provider’s [documented public preview](https://housingfeed.com/docs), without a key or a paid licence.

`GET https://housingfeed.com/api/v1/sample?city=Tallahassee&state=FL`

| UTC start | Executed frontend | Exit and output |
|---|---|---|
| 14:12:21 | Default ICU HTTP/1.0 at `468355b780d17f9b0838c8ac975962596811c484`, with Idric-Net `2f6ea92c25c9b5a7286d1ca226fa3d1e12fe303e` | Exit 0, empty stderr, 16-byte body `Upgrade Required`. SHA-256 `16487236d4ed74edfb51ebe50be675d723c9a26cb8cde749a5e9e62405fad183`. |
| 14:12:58 | ICU HTTP/1.1 frontend at `ab264e10820478437b850413c388f91e6e4b47b2`, with Idric-Net `b21801b72acb8ab835c297bbe298af8599550134` and public `Accept: application/json` | Exit 0, empty stderr, 43,565 bytes retaining transfer chunk framing. SHA-256 `6fed9dab4335a568bd9789afc7325fc3cee948dfaf99d2e4cc1f9c3c237baf5e`. |

Both runs loaded the native ICU library from the default revision, SHA-256 `fdc04ff9eea04eff54b2b5cd0ae7145a066ee55eccaa6462b0ed206a82fadabc`. Compiler revision `2bce7677f513d711875e978bd6f5ad28b9e54d58`. The command frontends did not expose HTTP status. CLI exit 0 alone was insufficient to accept a result.

Offline, the existing Blackball chunk decoder recovered a 43,536-byte JSON entity, SHA-256 `d57d287c1767fadbe330938dc25e32559fac6f2262ade5d4c4eb85e2a0a11616`. The JSON parsed as an object with `status=complete`, `complete=true`, and `count=10`. Its `sample` array had ten entries, all reporting Tallahassee. The provider defines completeness relative to its attempted sample sources and caps the preview at ten. The inspected schema includes original listing identifiers and URLs, price basis, currency, rent bounds, property granularity, photos and dates. This file preserves output metadata only. The captured listings are outside this directory.

End-to-end acceptance of the current default did not pass. The HTTP/1.1 result required an older native library and a separate offline transfer decode. The native chunk decoder and version-preserving request work are in [dilapidated-shed/icu PR #35, “Reconcile HTTP capture/framing and maintain one Android JNI boundary”](https://github.com/dilapidated-shed/icu/pull/35). Paid Data API and licensed Display Feed workflows were outside this sample.

The adapter fixture test passed with Grease 0.37.0 at
`5651cf97a1b5042f24f14112a7ade9a1518eb0bc` on Linux x86-64. Its direct
production probes used that Grease runtime and the default ICU:

- `GET https://housingfeed.com/api/v1/sample?country=US&state=FL&city=Tallahassee&tier=display`
- `GET https://housingfeed.com/api/v1/sample?country=US&state=IA&city=Grinnell&tier=display`

Each adapter probe rejected the non-JSON body, exited 2 and left stdout empty.
The runtime reported no HTTP status.

The matched native rebuild is blocked on a local ICK stage. The [historical ai-ci build](https://github.com/isomorphisms/ai-ci/actions/runs/41573122647) passed the native and command checks at implementation revision `4f36574be653eba6a603c4d0d79b02a7250d5154`. Its verified artifact records the native library digest `597ced10448b057e468be2be62339100fc28637500d4b6baecbbe12a25dce246` and ICK driver digest `45805e3295f2709737fcc87985a8a2341aa8663ff8e4e398d2a9d78dc1283e10`. The artifact contains check executables and historical acquisition records. The reusable ICU command, ICU native library, and ICK driver are absent from the archive. No local pinned ICK driver was available for a matching native rebuild.
