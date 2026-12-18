# swift-form-urlencoded

Parse and serialize `application/x-www-form-urlencoded` data (HTML form bodies and URL query strings) per the WHATWG URL Standard. It's a translation of the Rust [`form_urlencoded`](https://crates.io/crates/form_urlencoded) crate, and it's Sendable and Foundation-free.

Part of the [bare-swift](https://github.com/bare-swift) ecosystem.

## Install

```swift
.package(url: "https://github.com/bare-swift/swift-form-urlencoded.git", from: "0.1.0")
```

```swift
.product(name: "FormURLEncoded", package: "swift-form-urlencoded")
```

## Usage

```swift
import FormURLEncoded

// Parse a request body or query string (never throws):
for pair in FormURLEncoded.parse("name=J%C3%BCrgen+M&tags=a&tags=b") {
    print(pair.name, pair.value)   // name Jürgen M / tags a / tags b
}

// Serialize:
FormURLEncoded.serialize([FormPair("q", "a & b"), FormPair("page", "2")])
// "q=a+%26+b&page=2"

var form = FormSerializer("https://example.com/search?")
form.appendPair("q", "swift")
form.appendKeyOnly("verbose")
form.finish()   // "https://example.com/search?q=swift&verbose"
```

## Scope

- This package only handles the form-urlencoded format. For general URI parsing and RFC 3986 percent-encoding, see [swift-uri](https://github.com/bare-swift/swift-uri).
- It doesn't map pairs to types (there's no `Codable` decoder).

## License

Apache 2.0 with LLVM exception. See [LICENSE](./LICENSE) and [NOTICE](./NOTICE).
