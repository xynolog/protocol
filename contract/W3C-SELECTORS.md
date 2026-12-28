# W3C Web Annotation Selectors

Which selectors a Xynolog annotation carries, and why the answer depends on the
resource it points at.

A resource's media type constrains the selectors that can apply to it. Text
offers offsets into it; a PDF offers page geometry; an image offers regions; a
recording offers spans of its time. The media-type registry records that as
`AnchoringModel` — `'text-selector'`, `'spatial'` or `'media-fragment'` — and
every producer follows it. **How** the geometry for a spatial anchor is obtained, and
how a scanned page gets one at all, is
[ANCHORING.md](https://github.com/xynolog/docs/blob/main/architecture/ANCHORING.md).

**Related Documentation:**
- [Anchoring](https://github.com/xynolog/docs/blob/main/architecture/ANCHORING.md) - How a coordinate map is derived, stored and turned into a selector
- [W3C Web Annotation Implementation](./W3C-WEB-ANNOTATION.md) - Complete annotation architecture
- [Xynolog Protocol](./README.md) - The eight verbs and the bus these annotations travel on
- [OpenAPI Specification](../definitions/gateway/openapi.ml) - Machine-readable API spec
- [Media Types](https://github.com/xynolog/docs/blob/main/architecture/MEDIA-TYPES.md) - What each media type declares, and what that changes
- [@xynolog/core Utilities](https://github.com/xynolog/sdk/tree/main/typescript/core/docs/Utilities.md) - Implementation aids: fuzzy anchoring, SVG selector parsing, position validation

## Text selectors

Xynolog implements **W3C-compliant text selectors** using a combination of TextPositionSelector and TextQuoteSelector for robustness.

### What a text annotation carries

Every text annotation includes both selector types:

```json
{
  "target": {
    "source": "doc-123",
    "selector": [
      {
        "type": "TextPositionSelector",
        "start": 100,
        "end": 120
      },
      {
        "type": "TextQuoteSelector",
        "exact": "selected text goes here",
        "prefix": "the ",
        "suffix": " is"
      }
    ]
  }
}
```

### TextPositionSelector

Specifies a span by two offsets from the start of the resource's text:

```typescript
import type { TextPositionSelector } from '@xynolog/core';

const position: TextPositionSelector = {
  type: 'TextPositionSelector',
  start: 100,   // offset of the first code point selected
  end: 120,     // offset just past the last one: an offset too, not a length
};
```

An offset counts **Unicode code points** from the start of the resource's
decoded text, exactly as it was decoded: nothing is normalized first.
[The text of a resource](#the-text-of-a-resource) says what that text is. That is
the count the Web Annotation Data Model requires, and it is the same number in
every language. A character outside the Basic Multilingual Plane (an emoji, a
mathematical letter, some CJK) is one code point, where a JavaScript string
has two UTF-16 code units for it, so an offset is a string's own position only
up to the first such character. `textOffsets` in `@xynolog/core` converts
between the two, and
[`definitions/tables/text/offset_cases.ml`](../definitions/tables/text/offset_cases.ml)
holds the count for every implementation.

**W3C Specification:** [§4.2.1 TextPositionSelector](https://www.w3.org/TR/annotation-model/#text-position-selector)

### TextQuoteSelector

Specifies the exact text with optional context:

```typescript
import type { TextQuoteSelector } from '@xynolog/core';

const quote: TextQuoteSelector = {
  type: 'TextQuoteSelector',
  exact: 'selected text goes here',   // the selected text
  prefix: 'the ',                      // text immediately before, optional
  suffix: ' is',                       // text immediately after, optional
};
```

**W3C Specification:** [§4.2.4 TextQuoteSelector](https://www.w3.org/TR/annotation-model/#text-quote-selector)

### Benefits of Dual Selectors

- **TextPositionSelector**: Fast, precise lookup when document unchanged
- **TextQuoteSelector**: Recovery when document content shifts
- **Prefix/Suffix**: Additional context for robust matching

### Dual Selectors Are Written to Agree

The two selectors are not independent guesses — they are reconciled at write time so they describe the same span. The LLM does **not** supply offsets; it supplies `exact` (a verbatim substring) plus optional prefix/suffix context. Our code computes `start`/`end` by searching the source for `exact`, and a no-overlap invariant rejects any annotation whose selectors disagree:

```
the text from start to end                              is exact
the text that ends at start, as long as prefix is       is prefix   // when prefix present
the text that starts at end, as long as suffix is       is suffix   // when suffix present
```

Every position and every length there is counted in code points.

This write-time reconciliation (`reconcile` in `@xynolog/core`, and in every SDK) is where fuzzy matching lives — verbatim, then deterministic normalization (smart quotes, whitespace), then Levenshtein within a 5% tolerance — because the source content is in hand and the output is the authoritative record. All five annotation-detection workers converge on it. When `exact` appears more than once, prefix/suffix disambiguate; an undisambiguated multi-occurrence match is flagged `first-of-many` for audit rather than silently anchored. See [@xynolog/core Utilities](https://github.com/xynolog/sdk/tree/main/typescript/core/docs/Utilities.md#reconcile-what-a-model-quoted).

### Render-Time Anchoring (Verbatim Only)

Because the stored selectors already agree, the renderer trusts them and re-anchors only on a **verbatim** quote match. The one legitimate render-time discrepancy is *positional drift*: content shifted above the span after the annotation was written, so the `TextPositionSelector` is stale but `exact` still exists byte-identical. `anchorAnnotation` (`@xynolog/core`) recovers it — uniquely, disambiguated by prefix/suffix, or (for repeated text) by closest-to-offset position — and flags anything it cannot resolve verbatim as low-confidence rather than fuzzy-matching at render time. This is the W3C-intended use of `TextQuoteSelector` for recovery; the fuzzy fallback chain stays on the write side.

### The text of a resource

An offset is counted in a text and a quote is found in one, so every reader of
a resource makes the same text of the same bytes: the viewer that renders it,
the worker that marks it, the service that gathers the context around a mark.
What that text is, is what a browser makes of the bytes: the
[MIME Sniffing Standard](https://mimesniff.spec.whatwg.org/#parsing-a-mime-type)'s
reading of the content type they come with, and the
[Encoding Standard](https://encoding.spec.whatwg.org/)'s reading of the bytes.
A reader is written from the rules below and those two standards, and from no
other reader's code. Each rule ends with *Held by* and the table whose cases
hold it, which every reader runs.

- **T1. The charset is the content type's `charset` parameter, as the MIME
  Sniffing Standard parses a MIME type.** The parameter's name is `charset`,
  whole and in any ASCII case: a name that only ends or begins with it is
  another parameter. Of several, the first is the one stated. A quoted value
  is what is between the quotation marks, where a backslash gives the
  character after it. A parameter with nothing after its equals sign is no
  parameter, and neither is one whose value has a character the standard does
  not allow there. A content type the standard does not parse, such as one
  with no subtype, has no parameters. Where no charset is stated, or the one
  stated is empty, the charset is UTF-8.
  *Held by `definitions/tables/text/decode_cases.ml`.*
- **T2. The charset is a label of the Encoding Standard**, matched as the
  standard gets an encoding: ASCII white space around it is dropped, and its
  ASCII case is not read. The label names the encoding the standard gives it:
  `latin1`, `ascii` and `iso-8859-1` are windows-1252, and `utf-16` is
  UTF-16LE. A charset that is no label of the standard is refused, and so is
  a label of the standard's `replacement` encoding or of one of its seven
  legacy multi-byte encodings (T7). The refusal names the charset, and is
  made whatever the bytes are: no mark decides for a charset that is refused.
  *Held by `definitions/tables/text/decode_cases.ml`, and for every label of the standard by `definitions/tables/text/encoding_cases.ml`.*
- **T3. A byte-order mark decides, and is not part of the text**, as in the
  standard's `decode`. Bytes that begin `EF BB BF` are UTF-8, bytes that begin
  `FE FF` are UTF-16BE, and bytes that begin `FF FE` are UTF-16LE, whatever
  charset was stated; those two or three bytes are left out. With no mark the
  encoding is the one stated, or UTF-8. A mark anywhere else is U+FEFF, a
  character of the text like any other, and so is a second mark after the
  first.
  *Held by `definitions/tables/text/decode_cases.ml`.*
- **T4. The bytes are decoded by the standard's decoder for the encoding, in
  replacement mode.** What the encoding does not have becomes U+FFFD: as many
  as the standard's decoder emits, and no more. In UTF-8 a sequence cut short
  is one, and every byte of an overlong form, of a surrogate or of a code
  point past U+10FFFF is one. In UTF-16 an unpaired surrogate is one, and so
  is an odd last byte. In a single-byte encoding every byte is one character,
  the one the standard's index gives it, and U+FFFD only where the index
  gives it none: the bytes windows-1252 leaves unassigned are the controls of
  the same number.
  *Held by `definitions/tables/text/decode_cases.ml` for UTF-8 and UTF-16, and by `definitions/tables/text/encoding_cases.ml` for every byte of every single-byte encoding, x-user-defined among them.*
- **T5. A refusal is the reader's own failure, of the kind its other failures
  are**: in an SDK, a transport's failure whose code is `error`. No reader
  fails from inside a decoder, and none reads a charset it refuses as another
  one. The bytes are still there to read, as the resource's representation.
  *Held by `definitions/tables/text/decode_cases.ml`.*
- **T6. A reader may decode fewer encodings than the standard has.** It
  refuses, as T5 says and by name, a resource whose stated charset is a label
  of an encoding it does not decode, and bytes whose mark is of one. What it
  does read, it reads as T1 to T4 say. The Rust SDK without its `charsets`
  feature decodes UTF-8 alone. The TypeScript reader decodes what the
  platform's `TextDecoder` does, but for the encodings T7 refuses: in a
  browser, and in a Node built with full ICU, as Node's own distributions
  are, that is every other encoding of the standard.
  *Held by `sdk/rust/sdk/src/resources.rs` for the Rust SDK's reader of UTF-8 alone.*
- **T7. The seven legacy multi-byte encodings are refused.** Big5, EUC-JP,
  EUC-KR, gb18030, GBK, ISO-2022-JP and Shift_JIS are encodings of the
  standard, and their labels are labels, but no reader decodes them. Each
  platform's own decoder of them reads some of their bytes otherwise than the
  standard does, and otherwise than the others do, so the same bytes would be
  two texts and an annotation would land in two places. A charset that is a
  label of one is refused as T2 and T5 say: by name, whatever the bytes are.
  *Held, for every label of each, by [`definitions/tables/text/encoding_cases.ml`](../definitions/tables/text/encoding_cases.ml).*
- **T8. Only a media type whose bytes are its text is read.** The media type
  is the content type without its parameters, in lower case. The
  [media-type registry](../definitions/tables/media_types/registry.ml) says where
  a type's text comes from: a type it lists is read where that is `decode`,
  and a type it does not list is read where it is a `text/` type. Any other
  is refused, as T5 says and by its media type, before its charset is read
  (T1) and whatever its bytes are: a PDF, whose text is derived from its
  bytes ([The anchored text of a resource](#the-anchored-text-of-a-resource)),
  and an image, which has none. No reader makes a text of bytes that were
  never one.
  *Held by `definitions/tables/text/decode_cases.ml`.*

### The anchored text of a resource

Where the [media-type registry](../definitions/tables/media_types/registry.ml)
says that a type's text is `derived`, a resource's text is its **anchored
text**: the text read out of its display, with the place of each word. It is a
representation of the resource, whose `rel` is `anchored-text`, and a resource
shows at most one, that of its present content
([ARCHIVIST.md § How each event changes the views](ARCHIVIST.md#how-each-event-changes-the-views)).
Every reader takes the same one, and makes the same text of its bytes. In an
SDK the reader is `browse.resourceAnchoredText`.

- **A1. A reader asks for it by its media type,** in one read of the resource:
  `GET /resources/{id}` with
  `Accept: application/vnd.xynolog.anchored-text+json`, and no `checksum`
  ([TRANSPORT-HTTP.md § Which representation is answered](TRANSPORT-HTTP.md#which-representation-is-answered)).
  The Smelter alone does not ([A5](#the-anchored-text-of-a-resource)).
  Which one it is given is the Archivist's to say: the one whose
  `contentChecksum` is the display's `checksum`. One read from other bytes is
  never given, since its words would be put where they are not.
  *Held by `archivist/choice`, `sdk/live/anchored-text-read`.*
- **A2. Where there is none, the answer says why,** and is an answer, not a
  failure: `not-yet`, where the display's text is derived and nobody has added a
  text read from these bytes; or `no-map`, where the display's text is not
  derived, or the resource has no display, or none with stored bytes. The first
  is a 406 whose `code` is `not-yet`. The second is a 406 whose `code` is
  `no-such-type`, or a 404 whose `code` is `representation`. A 404 whose `code`
  is `resource` is a failure, `not-found`, and a text whose file cannot be read
  is one too, as any other read's is: never a `no-map`.
  *Held by `sdk/live/anchored-text-read`.*
- **A3. Its bytes are unpacked as the table says,** each word an item with its
  page, its place and its offsets, and what they say of how the text was read
  carried as it is. Bytes that say why there is no text answer that,
  `declined`: it is an answer, as `not-yet` and `no-map` are, and no failure.
  Bytes that do not unpack fail as `error`, on the error stream too, and are
  not read again.
  *Held by `definitions/tables/text/unpack_cases.ml`, `sdk/live/anchored-text-read`.*
- **A4. A read never waits.** A reader that wants to know when a resource's
  text is there follows two events of the resource, and reads again at each:
  `yield:representation-added`, which says that a text was added, of the
  display's bytes or of bytes it had before; and `yield:updated`, which may
  bring back bytes that have one.
  *Held by `sdk/live/anchored-text-read`.*
- **A5. Which of its files it is, the resource's descriptor says too.** Whoever
  has to know that without reading the text goes by that. The Archivist lists
  one at most, and what a search answers of a resource may list the display
  alone. The Smelter indexes a text again only where it is another, and says of
  each point which text it was made from. So it reads the one the descriptor
  names, by its `checksum`
  ([SMELTER.md § The anchored text](SMELTER.md#the-anchored-text)).
  *Held by `definitions/tables/text/anchored_text_cases.ml`.*

## PDF selectors

A PDF anchors **spatially**. Its characters are drawn at positions rather than
held at offsets, and the extracted text is a derived artifact — re-extraction
could shift every offset — so offsets into it are not a durable anchor for
one. Page geometry is.

### FragmentSelector — RFC 3778

```json
{
  "type": "FragmentSelector",
  "conformsTo": "http://tools.ietf.org/rfc/rfc3778",
  "value": "page=1&viewrect=72,700,240,12"
}
```

`viewrect` is `x,y,width,height` in **PDF points, origin bottom-left**, Y
increasing upward: the rectangle's left edge, its bottom edge, and its size.
The flip to canvas pixels happens in the browser.

**This is not RFC 3778's rectangle, though `conformsTo` names that RFC.** The
two parameters' names are the RFC's, and so is the order of the four numbers.
But the RFC measures from the page's top left corner, and its second number is
the rectangle's top edge. A program that follows the RFC draws this rectangle
somewhere else.

How a value is read is Protocol's own rule too. Its parameters are separated
by `&`, in any order, each found by its whole name, which ends at the first
`=`, and the first of one given twice. (The RFC also separates them by `#`,
takes a name in capitals for the same name, and lets a later parameter
override an earlier one.) A piece with no `=` is no parameter, and nothing is
decoded. `page` is a whole number in the digits `0` to `9`, the first page 1
and the last 9007199254740991, `PdfCoordinate`'s greatest; `viewrect` is
exactly four numbers separated by commas, each a minus sign or not, digits,
and a point and digits or not, that reads as a finite double. A value without
either parameter, with page 0 or a page beyond the last, or with any other
viewrect finds no rectangle, and no other parameter is read, nor `conformsTo`.

A writer gives the whole selector, with the `conformsTo` above and the value
`page=P&viewrect=X,Y,W,H`. Each number has the fewest digits that read back as
that number, and never an exponent, however large or small it is, since a
reader takes none. A rectangle that no reader would find is refused: one on a
page below 1 or beyond the last, or with a number that is not finite. Nothing
is written of it, and the call that would write it fails. *Held by
`definitions/tables/annotations/pdf_fragment_cases.ml`.*

**One selector per line.** A span crossing three lines produces three
`FragmentSelector`s, each bounding that line's covered words — not one rectangle
swallowing the whitespace between them.

### Paired with a TextQuoteSelector

A PDF annotation carries geometry **and** the words that geometry covers:

```json
{
  "selector": [
    { "type": "FragmentSelector", "conformsTo": "http://tools.ietf.org/rfc/rfc3778",
      "value": "page=1&viewrect=72,700,240,12" },
    { "type": "TextQuoteSelector", "exact": "the passage in question" }
  ]
}
```

The quote is the annotation's only human-readable identity away from the page:
without it a panel entry is anonymous, search over annotation text misses it,
and an export has nothing to print. It is omitted — rather than stored empty —
when a rectangle covers no words, because an empty quote would assert the box
was drawn around nothing. Which words a rectangle covers is the same for every
writer. An anchored text with a word whose place lies outside the text is
broken, and is refused whole (`item-out-of-range`), wherever the rectangle is:
its other words can't be trusted to be where it says either. *Held by
`definitions/tables/annotations/text_under_cases.ml`.*

**No `TextPositionSelector`.** See the opening of this section: offsets into a
derived extraction are not durable.

## Image selectors

An image anchors spatially too, and has no text to quote, so a region is the
whole of the anchor.

### SvgSelector

```json
{
  "type": "SvgSelector",
  "value": "<svg xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"100\" y=\"200\" width=\"150\" height=\"80\"/></svg>"
}
```

Three shapes are written and read: a rectangle (`<rect>`), a circle
(`<circle>`) and a polygon (`<polygon>`). Coordinates are in the image's own
pixels, origin top-left, whatever size it was displayed at when the region was
drawn. A selector holding any other markup is not read as a region.

An image's own pixels are those it holds, after the turn its orientation tag
states, and whatever resolution it says to show them at: the whole canvas of a
GIF or a WebP and not one of its frames, the largest picture of an ICO, and the
first page of a TIFF. An SVG holds no pixels. It is counted in the CSS pixels
of the size HTML gives an image that shows it, which its root element's
`width`, `height` and `viewBox` state, or 300 by 150 where they state none; a
region's coordinates are the same on a screen of any density. *Held by
`definitions/tables/annotations/svg_size_cases.ml`.*

A reader reads the markup as SVG draws it. The first `rect`, `circle` or
`polygon` element in it is the region, found by its exact name; none within a
comment, a CDATA section or a processing instruction counts, since SVG draws
nothing of what they hold. Its start tag ends at the first `>` outside a
quoted value. Its attributes are found by their whole names (`rx` is not `x`),
in any order, between either quotes, with each character reference (`&#51;`)
replaced by its character, and `x`, `y`, `cx` and `cy` are 0 where it lacks
them. A number's digits are `0` to `9` alone, and one too large to read as a
finite double is none. A rectangle
without a width and a height above 0, a circle without a radius above 0, a
polygon of fewer than three points, and an element with a value that is no
number draw no region, and neither does markup whose first such element draws
none. A writer writes `<svg xmlns="http://www.w3.org/2000/svg">`, the region's
one element and `</svg>`, each number the shortest decimal that reads back as
that number. *Held by `definitions/tables/annotations/region_cases.ml`.*

**W3C Specification:** [§4.2.8 SvgSelector](https://www.w3.org/TR/annotation-model/#svg-selector)

## Audio and video selectors

A recording anchors in **time**. It has no text to quote, so a span of it is
the whole of the anchor.

### FragmentSelector — Media Fragments

```json
{
  "type": "FragmentSelector",
  "conformsTo": "http://www.w3.org/TR/media-frags/",
  "value": "t=12.5,17"
}
```

`t` is a start and an end, in seconds from the beginning of the resource's
display, the file a reader plays. The start is in the span and the end is not,
so no span is a single moment.

A writer always writes `conformsTo`, and writes the value as `t=S,E`: both
bounds, without `npt:`, each rounded to the millisecond, a half going up, with
no zero at the end of a fraction. Of a span that starts below 0, or whose start
is not before its end once both are rounded, it writes nothing.

A `FragmentSelector` is read by the resource's anchoring and not by its
`conformsTo`, which one may lack: on audio or video as Media Fragments URI 1.0
(basic), and on a PDF as [PDF selectors](#pdf-selectors) says. A reader splits
the value at each `&`, and each piece at its first `=`, and only then decodes
percent-encoding. Of several `t`s the **last** valid one counts, where the
rule for a PDF takes the first, and a name it does not read counts for
nothing. A time is seconds, `mm:ss` or `h:mm:ss`, each with a fraction or not,
and with `npt:` before the first or not. A start left out is 0, and an end
left out is the recording's end. An empty span, a reversed one, and a time in
SMPTE's form or a clock's find nothing.

A value may have an `xywh` too, a rectangle of a video's picture during the
span, or for the whole recording where there is no `t`. It is four whole
numbers from the picture's top left: `x`, `y`, a width and a height, in the
pixels of the picture's size in HTML (`videoWidth` by `videoHeight`), or in
percent of it after `percent:`. Every reader reads one, though no writer writes
one yet. *Held by `definitions/tables/annotations/media_fragment_cases.ml`.*

A reader that draws a span knows the recording, and holds the span to it. A
span that ends past the recording's end is drawn up to the end, and one that
starts at the end or past it is not drawn. A rectangle is cut off at the
picture's edge, and is not drawn where its top left is outside the picture.
Audio has no picture, so a rectangle on it is passed over, and its span is
drawn. A reader that draws no rectangle draws the span of a selector that has
one.

**Specifications:** [FragmentSelector, §4.2.1 of the W3C Web Annotation Data Model](https://www.w3.org/TR/annotation-model/#fragment-selector),
and [Media Fragments URI 1.0 (basic)](https://www.w3.org/TR/media-frags/)

## References

- [W3C Web Annotation Model](https://www.w3.org/TR/annotation-model/)
- [W3C Selectors Specification](https://www.w3.org/TR/annotation-model/#selectors)
- [TextPositionSelector](https://www.w3.org/TR/annotation-model/#text-position-selector)
- [TextQuoteSelector](https://www.w3.org/TR/annotation-model/#text-quote-selector)
- [FragmentSelector](https://www.w3.org/TR/annotation-model/#fragment-selector)
- [SvgSelector](https://www.w3.org/TR/annotation-model/#svg-selector)
- [RFC 3778 — PDF Fragment Identifiers](https://tools.ietf.org/rfc/rfc3778)
- [Media Fragments URI 1.0 (basic)](https://www.w3.org/TR/media-frags/)
