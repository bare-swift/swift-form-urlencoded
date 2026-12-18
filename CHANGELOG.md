# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-12-18

### Added
- `FormURLEncoded.parse(_:)` for `String` or any byte collection. It implements the WHATWG URL § 5.1 parser: split on `&`, split on the first `=`, turn `+` into a space, percent-decode, and decode UTF-8 lossily.
- `FormURLEncoded.byteSerialize(_:)` and `FormURLEncoded.serialize(_:)`, the WHATWG § 5.2 serializers.
- `FormSerializer`, which mirrors `form_urlencoded::Serializer`. It supports `appendPair`, `appendKeyOnly`, `extendPairs`, `extendKeysOnly`, `clear` and `finish`. It also supports appending to an existing target (`init(_:)`), editing in place after an offset (`init(forSuffix:startPosition:)`), and an `encodingOverride` hook.
- `FormPair`, a `Hashable` name/value pair.
