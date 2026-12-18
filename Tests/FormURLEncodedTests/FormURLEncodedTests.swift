// SPDX-License-Identifier: Apache-2.0
// Upstream vectors: rust-url url/tests/unit.rs (test_form_urlencoded,
// test_form_serialize, form_urlencoded_encoding_override) and the
// form_urlencoded crate's doc examples. Spec cases follow WHATWG URL § 5.

import Testing
@testable import FormURLEncoded

@Suite("form_urlencoded upstream vectors")
struct UpstreamTests {
    @Test func formUrlencodedRoundTrip() {
        let pairs = [FormPair("foo", "é&"), FormPair("bar", ""), FormPair("foo", "#")]
        var s = FormSerializer()
        s.extendPairs(pairs)
        let encoded = s.finish()
        #expect(encoded == "foo=%C3%A9%26&bar=&foo=%23")
        #expect(FormURLEncoded.parse(encoded) == pairs)
    }

    @Test func formSerialize() {
        var s = FormSerializer()
        s.appendPair("foo", "é&")
        s.appendPair("bar", "")
        s.appendPair("foo", "#")
        s.appendKeyOnly("json")
        #expect(s.finish() == "foo=%C3%A9%26&bar=&foo=%23&json")
    }

    @Test func encodingOverride() {
        var s = FormSerializer()
        s.encodingOverride = { Array($0.uppercased().utf8) }
        s.appendPair("foo", "bar")
        s.appendKeyOnly("xml")
        #expect(s.finish() == "FOO=BAR&XML")
    }

    @Test func finishDocExample() {
        let encoded = FormURLEncoded.serialize([FormPair("foo", "bar & baz"), FormPair("saison", "Été+hiver")])
        #expect(encoded == "foo=bar+%26+baz&saison=%C3%89t%C3%A9%2Bhiver")
    }

    @Test func parseDocExample() {
        #expect(FormURLEncoded.parse("%23first=%25try%25") == [FormPair("#first", "%try%")])
    }
}

@Suite("WHATWG URL § 5 behavior")
struct SpecTests {
    static let parseCases: [(String, [FormPair])] = [
        ("", [FormPair]()),
        ("a", [FormPair("a", "")]),
        ("a=", [FormPair("a", "")]),
        ("=b", [FormPair("", "b")]),
        ("=", [FormPair("", "")]),
        ("&&a=1&&", [FormPair("a", "1")]),
        ("a=1=2", [FormPair("a", "1=2")]),
        ("a+b=c+d", [FormPair("a b", "c d")]),
        ("a%2Bb=c%2bd", [FormPair("a+b", "c+d")]),
        ("a=%", [FormPair("a", "%")]),
        ("a=%4", [FormPair("a", "%4")]),
        ("a=%zz", [FormPair("a", "%zz")]),
        ("a=%41%", [FormPair("a", "A%")]),
        ("a=%FF", [FormPair("a", "\u{FFFD}")]),
        ("a=%C3%A9", [FormPair("a", "é")]),
        ("%26=%3D", [FormPair("&", "=")]),
        ("a=1&a=2", [FormPair("a", "1"), FormPair("a", "2")]),
        (";=x", [FormPair(";", "x")]),
    ]

    @Test(arguments: SpecTests.parseCases)
    func parse(_ input: String, _ expected: [FormPair]) {
        #expect(FormURLEncoded.parse(input) == expected)
    }

    @Test func parseRawInvalidUTF8IsReplaced() {
        #expect(FormURLEncoded.parse([0x61, 0x3D, 0xFF]) == [FormPair("a", "\u{FFFD}")])
    }

    @Test func parseSlice() {
        let bytes = Array("xx&q=1".utf8)
        #expect(FormURLEncoded.parse(bytes[3...]) == [FormPair("q", "1")])
    }

    @Test func byteSerializeUnchangedSet() {
        #expect(FormURLEncoded.byteSerialize("azAZ09*-._") == "azAZ09*-._")
        #expect(FormURLEncoded.byteSerialize(" ") == "+")
        #expect(FormURLEncoded.byteSerialize("~!'()") == "%7E%21%27%28%29")
        #expect(FormURLEncoded.byteSerialize([0x00, 0x7F, 0x80, 0xFF]) == "%00%7F%80%FF")
        #expect(FormURLEncoded.byteSerialize("") == "")
    }

    @Test func everyByteRoundTrips() {
        let all = (0...255).map { UInt8($0) }
        let serialized = FormURLEncoded.byteSerialize(all)
        #expect(FormURLEncoded.decode(Array(serialized.utf8)) == String(decoding: all, as: UTF8.self))
    }

    @Test func serializerTargetAndSuffix() {
        var s = FormSerializer("http://x/?")
        s.appendPair("a", "1")
        s.appendPair("b", "2")
        #expect(s.finish() == "http://x/?a=1&b=2")

        var t = FormSerializer(forSuffix: "http://x/?k=v", startPosition: 10)
        t.appendPair("a", "1")
        #expect(t.finish() == "http://x/?k=v&a=1")
        t.clear()
        #expect(t.finish() == "http://x/?")
        t.extendKeysOnly(["x", "y"])
        #expect(t.finish() == "http://x/?x&y")
    }
}
