# ``FormURLEncoded``

Parse and serialize `application/x-www-form-urlencoded` data (HTML form bodies and URL query strings), following the WHATWG URL Standard. It's Sendable and Foundation-free.

## Overview

This is a translation of the Rust `form_urlencoded` crate.

```swift
import FormURLEncoded

FormURLEncoded.parse("name=J%C3%BCrgen+M&lang=swift")
// [FormPair("name", "Jürgen M"), FormPair("lang", "swift")]

var form = FormSerializer()
form.appendPair("q", "a & b")
form.appendKeyOnly("debug")
form.finish()   // "q=a+%26+b&debug"
```

Parsing never fails. Malformed percent escapes are kept as they are, and invalid UTF-8 becomes U+FFFD, as the standard specifies.

## Topics

### Parsing

- ``FormURLEncoded``
- ``FormPair``

### Serializing

- ``FormSerializer``
