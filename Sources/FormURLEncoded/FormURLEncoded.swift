// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// One name/value pair of an `application/x-www-form-urlencoded` body or
/// query string.
public struct FormPair: Sendable, Hashable {
    /// The decoded name.
    public var name: String
    /// The decoded value. Empty when the pair had no `=`.
    public var value: String

    public init(_ name: String, _ value: String) {
        self.name = name
        self.value = value
    }
}

/// The WHATWG URL Standard `application/x-www-form-urlencoded` parser and
/// serializers, translated from the Rust `form_urlencoded` crate.
public enum FormURLEncoded {
    // MARK: Parsing

    /// Parses `application/x-www-form-urlencoded` bytes into name/value pairs
    /// (WHATWG URL § 5.1).
    ///
    /// Sequences are split on `&` and empty sequences are skipped. Each
    /// sequence is split on its first `=`. `+` becomes a space, `%XX` is
    /// percent-decoded, and the result is decoded as UTF-8 with invalid
    /// sequences replaced by U+FFFD. Parsing never fails.
    ///
    /// ```swift
    /// FormURLEncoded.parse("%23first=%25try%25")  // [FormPair("#first", "%try%")]
    /// ```
    public static func parse<Bytes: Collection<UInt8>>(_ input: Bytes) -> [FormPair] {
        var pairs: [FormPair] = []
        for sequence in input.split(separator: UInt8(ascii: "&"), omittingEmptySubsequences: true) {
            if let eq = sequence.firstIndex(of: UInt8(ascii: "=")) {
                pairs.append(FormPair(
                    decode(sequence[sequence.startIndex..<eq]),
                    decode(sequence[sequence.index(after: eq)...])
                ))
            } else {
                pairs.append(FormPair(decode(sequence), ""))
            }
        }
        return pairs
    }

    /// Parses an `application/x-www-form-urlencoded` string. See the byte-collection overload of `parse(_:)`.
    public static func parse(_ input: String) -> [FormPair] {
        parse(Array(input.utf8))
    }

    /// Replaces `+` with a space, percent-decodes, then decodes UTF-8 lossily.
    static func decode<Bytes: Collection<UInt8>>(_ input: Bytes) -> String {
        var out: [UInt8] = []
        out.reserveCapacity(input.count)
        var i = input.startIndex
        while i != input.endIndex {
            let b = input[i]
            if b == UInt8(ascii: "+") {
                out.append(UInt8(ascii: " "))
            } else if b == UInt8(ascii: "%") {
                let h = input.index(after: i)
                if h != input.endIndex {
                    let l = input.index(after: h)
                    if l != input.endIndex, let hi = hexValue(input[h]), let lo = hexValue(input[l]) {
                        out.append(hi << 4 | lo)
                        i = input.index(after: l)
                        continue
                    }
                }
                out.append(b) // A `%` not followed by two hex digits is kept.
            } else {
                out.append(b)
            }
            i = input.index(after: i)
        }
        return String(decoding: out, as: UTF8.self)
    }

    // MARK: Serializing

    /// The WHATWG `application/x-www-form-urlencoded` byte serializer
    /// (URL § 5.2): `*-._`, ASCII letters and digits pass through, a space
    /// becomes `+`, and every other byte becomes `%XX` (uppercase hex).
    public static func byteSerialize<Bytes: Sequence<UInt8>>(_ input: Bytes) -> String {
        var out: [UInt8] = []
        out.reserveCapacity(input.underestimatedCount)
        appendByteSerialized(input, to: &out)
        return String(decoding: out, as: UTF8.self)
    }

    /// Serializes `string` as UTF-8 with the byte serializer.
    public static func byteSerialize(_ string: String) -> String {
        byteSerialize(string.utf8)
    }

    /// Serializes `pairs` as `name=value&name=value`.
    ///
    /// ```swift
    /// FormURLEncoded.serialize([FormPair("foo", "bar & baz"), FormPair("saison", "Été+hiver")])
    /// // "foo=bar+%26+baz&saison=%C3%89t%C3%A9%2Bhiver"
    /// ```
    public static func serialize(_ pairs: some Sequence<FormPair>) -> String {
        var serializer = FormSerializer()
        serializer.extendPairs(pairs)
        return serializer.finish()
    }

    static func appendByteSerialized<Bytes: Sequence<UInt8>>(_ input: Bytes, to out: inout [UInt8]) {
        for b in input {
            if isUnchanged(b) {
                out.append(b)
            } else if b == UInt8(ascii: " ") {
                out.append(UInt8(ascii: "+"))
            } else {
                out.append(UInt8(ascii: "%"))
                out.append(hexDigits[Int(b >> 4)])
                out.append(hexDigits[Int(b & 0x0F)])
            }
        }
    }
}

/// The WHATWG `application/x-www-form-urlencoded` serializer (URL § 5.2),
/// mirroring `form_urlencoded::Serializer`.
///
/// ```swift
/// var s = FormSerializer()
/// s.appendPair("foo", "é&")
/// s.appendKeyOnly("json")
/// s.finish()  // "foo=%C3%A9%26&json"
/// ```
public struct FormSerializer: Sendable {
    /// Turns a name or value into the bytes to serialize. The default is
    /// the string's UTF-8 bytes; legacy encodings can be plugged in here.
    public typealias EncodingOverride = @Sendable (String) -> [UInt8]

    private var output: [UInt8]
    /// Offset in the target where this serializer's pairs start. Content
    /// before it is left untouched, and `&` is only added after it.
    public let startPosition: Int
    /// Optional encoder used instead of UTF-8.
    public var encodingOverride: EncodingOverride?

    /// Creates a serializer that appends to `target`.
    ///
    /// Any existing content of `target` is assumed to already be serialized
    /// and is kept; the first pair is not preceded by `&`.
    public init(_ target: String = "") {
        self.output = Array(target.utf8)
        self.startPosition = output.count
    }

    /// Creates a serializer for the suffix of `target` starting at the UTF-8
    /// offset `startPosition`, as when editing a URL's query in place. Pairs
    /// already after `startPosition` are kept and new pairs are joined to
    /// them with `&`.
    ///
    /// - Precondition: `startPosition` is at most `target.utf8.count`.
    public init(forSuffix target: String, startPosition: Int) {
        let bytes = Array(target.utf8)
        precondition(startPosition >= 0 && startPosition <= bytes.count, "startPosition out of bounds")
        self.output = bytes
        self.startPosition = startPosition
    }

    /// Removes every pair added after ``startPosition``.
    public mutating func clear() {
        output.removeSubrange(startPosition...)
    }

    /// Appends `name=value`.
    public mutating func appendPair(_ name: String, _ value: String) {
        appendSeparatorIfNeeded()
        appendEncoded(name)
        output.append(UInt8(ascii: "="))
        appendEncoded(value)
    }

    /// Appends a name with no `=` or value.
    public mutating func appendKeyOnly(_ name: String) {
        appendSeparatorIfNeeded()
        appendEncoded(name)
    }

    /// Appends every pair in order.
    public mutating func extendPairs(_ pairs: some Sequence<FormPair>) {
        for pair in pairs { appendPair(pair.name, pair.value) }
    }

    /// Appends every name with no value.
    public mutating func extendKeysOnly(_ names: some Sequence<String>) {
        for name in names { appendKeyOnly(name) }
    }

    /// The serialized string, including any content the target started with.
    public func finish() -> String {
        String(decoding: output, as: UTF8.self)
    }

    private mutating func appendSeparatorIfNeeded() {
        if output.count > startPosition { output.append(UInt8(ascii: "&")) }
    }

    private mutating func appendEncoded(_ s: String) {
        if let encodingOverride {
            FormURLEncoded.appendByteSerialized(encodingOverride(s), to: &output)
        } else {
            FormURLEncoded.appendByteSerialized(s.utf8, to: &output)
        }
    }
}

private let hexDigits: [UInt8] = Array("0123456789ABCDEF".utf8)

@inline(__always)
private func isUnchanged(_ b: UInt8) -> Bool {
    switch b {
    case UInt8(ascii: "*"), UInt8(ascii: "-"), UInt8(ascii: "."), UInt8(ascii: "_"),
         UInt8(ascii: "0")...UInt8(ascii: "9"),
         UInt8(ascii: "A")...UInt8(ascii: "Z"),
         UInt8(ascii: "a")...UInt8(ascii: "z"):
        return true
    default:
        return false
    }
}

@inline(__always)
private func hexValue(_ b: UInt8) -> UInt8? {
    switch b {
    case UInt8(ascii: "0")...UInt8(ascii: "9"): b - UInt8(ascii: "0")
    case UInt8(ascii: "a")...UInt8(ascii: "f"): b - UInt8(ascii: "a") + 10
    case UInt8(ascii: "A")...UInt8(ascii: "F"): b - UInt8(ascii: "A") + 10
    default: nil
    }
}
