# The xyno URI scheme

**Working draft 00 · Xynolog Protocol · Adam Pingel**

This proposal has no effect on the current [link contract](../contract/README.md)
or its [conformance cases](../definitions/tables/identifiers/link_cases.ml).
They still specify `xynolog://`. The [provisional registration request](#iana-registration-request)
below has not been submitted.

## Purpose

A Xynolog URI names a knowledge base, a resource in it, or an annotation
on that resource. A link names what it links to, and never acts.

Two researchers have copies of the same knowledge base. One pastes a
reference to an annotation into a message. The other follows it on a
different machine, with a different application and a different local
copy. They need agree only on the identity and the meaning of the link.

```text
xyno:did:web:example.org:research
xyno:did:web:example.org:research/resources/r1
xyno:did:web:example.org:research/resources/r1/annotations/a1
```

All three names contain the complete knowledge-base DID,
`did:web:example.org:research`. The first literal slash, if present,
ends the DID. Each subsequent pair of path segments selects a named
object within its parent. A link identifies no particular revision.

## Why a scheme

A DID URL can carry a path. Registering a native application for `did:`,
however, would ask the operating system to send it unrelated DIDs as well.
An HTTPS link can serve as a persistent identifier, but dispatch through
associated domains requires cooperation between sites and applications.
A common redirect service would introduce a shared intermediary.

The `xyno:` prefix lets a sender identify the applicable protocol to a
generic URI dispatcher, across independently administered domains. It
also tells a reader which rules give the suffix its meaning. This works
without a Xynolog-specific service at the DID's domain. A client can
interpret a link using the knowledge bases it already knows.

## Syntax

The key words MUST, MUST NOT, SHOULD and MAY in this draft have the
meanings in [BCP 14](https://www.rfc-editor.org/info/bcp14) when in
capitals. The grammar uses [RFC 5234](https://www.rfc-editor.org/rfc/rfc5234)
ABNF with [RFC 7405](https://www.rfc-editor.org/rfc/rfc7405) string
literals. ALPHA, DIGIT and HEXDIG are the RFC 5234 core rules.

```abnf
xyno-uri       = %i"xyno:" kb-identity [ resource-path ]
kb-identity    = %s"did:web:" did-part *( ":" did-part )
did-part       = 1*( ALPHA / DIGIT / "." / "-" / "_" / pct-encoded )
pct-encoded    = "%" HEXDIG HEXDIG
resource-path  = %s"/resources/" resource-id [ annotation-path ]
annotation-path = %s"/annotations/" annotation-id
resource-id    = object-id
annotation-id  = object-id
object-id      = 1*128( ALPHA / DIGIT / "-" / "_" )
```

A reader MUST match the whole input and apply the additional rules below.

* Only `did:web` is defined. A reader MUST reject other identity systems
  and DID methods. It MAY distinguish an unsupported method from malformed
  input. Future methods require a specification of their identity and
  comparison rules before use.
* Each DID part MUST be nonempty and MUST NOT equal `.` or `..` after
  interpreting percent escapes once. This check does not change the stored
  spelling. The grammar describes the Xynolog link profile. Matching it
  establishes neither a valid DNS registration nor control of a DID.
* The [resource ID](../definitions/schemas/components/schemas/resource_id.ml)
  `__system__` is reserved for knowledge-base events and MUST NOT name a
  resource. [Annotation IDs](../definitions/schemas/components/schemas/annotation_id.ml)
  have the same alphabet and length limit.
* The scheme uses the rootless path form of [RFC 3986 §3](https://www.rfc-editor.org/rfc/rfc3986#section-3).
  There is no URI authority. No leading slash, trailing slash, query or
  fragment belongs to a Xynolog link. Readers MUST reject extra input,
  including an empty query or fragment delimiter.

## Writing and comparing links

Writers MUST emit lowercase `xyno:`, followed by the exact knowledge-base
DID and the applicable suffix. Readers MUST accept ASCII case variations
of the outer scheme only. Compare the DID and both IDs case-sensitively.
An absent ID differs from any present ID.

The wire form is ASCII. Copy an already encoded DID as supplied. For
example, a port separator in a DID remains `%3A`. A writer MUST NOT
double-encode the percent sign. Raw non-ASCII input is outside this
grammar. Apply the [did:web method](https://w3c-ccg.github.io/did-method-web/)
rules when constructing the DID upstream.

Split on literal delimiters before examining escapes. Never decode an
escape into a new separator or turn an ID into a filesystem path.
Use the original string when parsing. A URL library may expose the entire
part after `xyno:` as an opaque path. Exchange complete links, since
relative resolution is not portable across such libraries.

**Open issue before publication.** Existing Xynolog identities preserve
escape spelling. Generic [URI normalization](https://www.rfc-editor.org/rfc/rfc3986#section-6.2.2.2)
can uppercase escape digits or decode escapes for unreserved characters.
This draft preserves existing DID spelling and requires exact matching
after outer-scheme folding. Before adoption, decide whether to require
canonical escapes at identity creation and how to handle existing aliases.
An application MUST NOT silently select a different knowledge base after
normalization.

## Processing and transport

Parsing yields a knowledge-base DID and, optionally, a resource ID and an
annotation ID. Parsing requires no network access. The scheme defines no
command, default retrieval operation, media type or required resolver.

A recipient may store a citation, compare identities, or select an
accessible copy. A client with several copies may ask the user to choose.
A client with none can report that the named knowledge base is unavailable.
Copies may have diverged. A missing object in one copy does not invalidate
the name or imply that another copy contains the same revision.

The [transport contract](../contract/TRANSPORT-CONTRACT.md) applies after
a client chooses an operation. For example, given the annotation above,
a client can use the Event Transport to request annotation `a1` on `r1`.
It can use the Content Transport to read the bytes of `r1` or the
collection of its annotations. The [Browse operations](../contract/flows/BROWSE.md)
specify these choices. Neither transport is encoded in the link.

A reader MUST NOT derive a gateway endpoint by replacing `xyno:` with
`https:`. The [token audience](../definitions/tables/kb_identity/cases.ml)
and the endpoint of a running instance are separate from the link.
The collection route `/resources/r1/annotations` in the
[HTTP binding](../contract/TRANSPORT-HTTP.md) has no corresponding
collection identifier in this scheme.

## Examples and interoperability

The following links are valid under this proposal.

```text
xyno:did:web:example.org
xyno:did:web:example.org:group:research
xyno:did:web:example.org:kb:resources:r1
xyno:did:web:example.org:kb/resources/r1
xyno:did:web:example.org:kb/resources/r1/annotations/a1
XYNO:did:web:Example.ORG:KB/resources/R_1/annotations/a-2
xyno:did:web:localhost%3A4000:demo
```

The third link names the knowledge base whose DID ends in
`:kb:resources:r1`. The fourth names resource `r1` in the knowledge base
whose DID ends in `:kb`. These are distinct even though the existing
slash-based spelling would collide. The uppercase scheme in the sixth
example is accepted on input and written back as `xyno:`.

| Rejected input | Reason |
| --- | --- |
| `xyno://example.org/kb` | Authority syntax |
| `xyno:did:key:z6MkExample` | Unsupported method |
| `xyno:did:web:example.org::kb` | Empty DID part |
| `xyno:did:web:example.org:%2e.` | Encoded dot segment |
| `xyno:did:web:example.org:%zz` | Malformed escape |
| `xyno:did:web:example.org/resources/__system__` | Reserved resource ID |
| `xyno:did:web:example.org/resources/r%31` | Escape in an object ID |
| `xyno:did:web:example.org/resources/r1/annotations` | Missing annotation ID |
| `xyno:did:web:example.org/annotations/a1` | Missing resource |
| `xyno:did:web:example.org?edit` | Query |
| `xyno:did:web:example.org#r1` | Fragment |

The existing `xynolog://` form is a different scheme. A client supporting
both can parse each with its own rules and compare the resulting identities.
Changing only the prefix cannot translate between the two. This draft
changes no token audience, gateway route, event or stored identifier.

## Security and privacy

Treat links from files, browsers, the clipboard and OS dispatch as
untrusted input. Validate the original spelling before lookup. A handler
registration proves neither the sender's identity nor the handler's
trustworthiness. A link grants no access. Enforce authentication and
authorization independently for every operation.

A client MUST NOT treat the embedded domain as permission to contact a
host, acquire credentials, clone a repository or execute a command.
Keep gateway selection under local policy. Verify that a selected
instance reports the expected knowledge-base identity before using it.
That comparison alone cannot establish the trustworthiness of the instance.

Links disclose the knowledge-base name and may reveal relationships
between resources and annotations. Avoid secrets in identifiers and
avoid sending complete links to third-party resolvers, logs or analytics
without considering that disclosure. Domain ownership can change over
time. A stable spelling alone cannot prove continuity of control.

## IANA registration request

Draft for [RFC 7595 §7.4](https://www.rfc-editor.org/rfc/rfc7595#section-7.4).
Before submission, confirm the proposed public contact and change
controller, replace the reference with a published, immutable revision
and recheck the [URI Schemes registry](https://www.iana.org/assignments/uri-schemes/).

```text
Scheme name: xyno

Status: Provisional

Applications/protocols that use this scheme name:
  The Xynolog Protocol defines references to knowledge bases,
  resources and annotations. The xyno scheme lets applications
  exchange these references through generic URI dispatch across
  independently administered domains. The identifier embeds the
  knowledge base's did:web identity. It specifies no deployment,
  transport, representation or command.

Contact:
  Adam Pingel <oss@pingel.org>

Change controller:
  Adam Pingel <oss@pingel.org>

References:
  Pingel, A., "The xyno URI scheme", Xynolog Protocol, draft 00,
  https://github.com/xynolog/protocol/blob/<revision>/drafts/xyno-uri.md
```
