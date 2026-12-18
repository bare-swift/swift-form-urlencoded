# Test-parity exceptions

Per [RFC-0002](https://github.com/bare-swift/bare-swift/blob/main/rfcs/0002-test-parity-policy.md), this file records where the tests come from.

## Source: `form_urlencoded` (Rust crate, servo/rust-url)

The crate has no `#[test]` functions of its own. Its tests live in the `url` crate, in `url/tests/unit.rs`, as `test_form_urlencoded`, `test_form_serialize` and `form_urlencoded_encoding_override`, and in its doc examples. All of them are ported in `UpstreamTests`.

`SpecTests` adds cases taken from WHATWG URL § 5, which the crate implements: empty sequences, missing `=`, malformed `%` escapes, lossy UTF-8, the byte-serializer pass-through set, and the suffix and clear behavior of the serializer.

Not ported:
- **`Parse::into_owned`**. Swift strings are already owned, so `parse` returns `[FormPair]` directly.
- **The `Target` trait** (`String`, or `url::UrlQuery`). `FormSerializer` always writes to a `String`. `init(forSuffix:startPosition:)` covers the query-editing use case.
- **Panics after `finish()`**. `finish()` doesn't mutate, so it can be called any number of times.
