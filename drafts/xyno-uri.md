# The xyno URI scheme

**Working draft 00 · Xynolog Protocol · Adam Pingel**

The [provisional registration request](#iana-registration-request) below
has not been submitted.

## Purpose

The name *xyno* comes from the Greek ξυνός, “common” (Heraclitus B2).

A Xynolog URI names a knowledge base, or something in one: a resource,
an annotation on a resource, a conversation, the vocabulary, or a person or
an agent as the knowledge base records them. A link names what it links to,
and never acts.

Two researchers have copies of the same knowledge base. One pastes a
reference to an annotation into a message. The other follows it on a
different machine, with a different application and a different local
copy. They need agree only on the identity and the meaning of the link.

```text
xyno:did:web:example.org:research
xyno:did:web:example.org:research/resources/r1
xyno:did:web:example.org:research/resources/r1/annotations/a1
xyno:did:web:example.org:research/conversations/c1
xyno:did:web:example.org:research/vocabulary
xyno:did:web:example.org:research/principals/did:web:example.org:research:users:ada
```

All six names contain the complete knowledge-base DID,
`did:web:example.org:research`. The first literal slash, if present,
ends the DID. What follows it selects a named object in the knowledge
base. A link identifies no particular revision.

A *conversation* is messages that answer one another. Each message is a
resource of the knowledge base, so a link to a message is a resource's.

A *principal* is a person or an agent. The last link names what the
knowledge base records of one. Who they are is their own DID, which the
link contains whole.

## Why a scheme

A DID identifies a subject independently of its classification. The
`xyno` scheme supplies the interpretive context of the Xynolog Protocol,
allowing a consumer to determine the kind of object referenced and its
relationship to a knowledge base without resolving the underlying
identifier.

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
literals. ALPHA and DIGIT are the RFC 5234 core rules.

```abnf
xyno-uri          = %i"xyno:" kb-identity [ object-path ]
kb-identity       = %s"did:web:" did-part *( ":" did-part )
did-part          = 1*( ALPHA / DIGIT / "." / "-" / "_" / pct-encoded )
pct-encoded       = "%" upper-hex upper-hex
upper-hex         = DIGIT / %x41-46
object-path       = resource-path / conversation-path / vocabulary-path
                  / principal-path
resource-path     = %s"/resources/" resource-id [ annotation-path ]
annotation-path   = %s"/annotations/" annotation-id
conversation-path = %s"/conversations/" conversation-id
resource-id       = object-id
annotation-id     = object-id
conversation-id   = 1*128( %x61-7A / DIGIT / "-" / "_" )
object-id         = 1*128( ALPHA / DIGIT / "-" / "_" )
vocabulary-path   = %s"/vocabulary"
principal-path    = %s"/principals/" principal-did
principal-did     = kb-identity ":" principal-kind ":" subject
principal-kind    = %s"users" / %s"agents"
subject           = 1*( ALPHA / DIGIT / "-" / "_" / "." / "!" / "~" / "*"
                  / "'" / "(" / ")" / pct-encoded )
```

A reader MUST match the whole input and apply the additional rules below.

* Only `did:web` is defined. A reader MUST reject other identity systems
  and DID methods. It MAY distinguish an unsupported method from malformed
  input. Future methods require a specification of their identity and
  comparison rules before use.
* No DID part may be empty, `.` or `..`. Escaped dots are forbidden by
  the [canonical spelling rules](#canonical-percent-encoding) below.
  Matching the grammar establishes neither a valid DNS registration nor
  control of a DID.
* [Resource IDs](../definitions/schemas/components/schemas/resource_id.ml) and
  [annotation IDs](../definitions/schemas/components/schemas/annotation_id.ml)
  have one alphabet and one length limit, and none is reserved.
* A [conversation ID](../definitions/schemas/components/schemas/conversation_id.ml)
  names a directory, so it has no capital, and it is none of `aux`, `con`,
  `nul`, `prn`, `com1` to `com9` and `lpt0` to `lpt9`, which cannot be
  checked out on Windows.
* A [principal's DID](../definitions/schemas/components/schemas/principal_did.ml)
  is the one the gateway [gives them](../definitions/tables/principals/cases.ml).
  The knowledge base in it need not be the one the link names: a record
  keeps the DID of whoever acted, and a knowledge base can change its domain.
* The scheme uses the rootless path form of [RFC 3986 §3](https://www.rfc-editor.org/rfc/rfc3986#section-3).
  There is no URI authority. No leading slash, trailing slash, query or
  fragment belongs to a Xynolog link. Readers MUST reject extra input,
  including an empty query or fragment delimiter.

## Writing and comparing links

Writers MUST emit lowercase `xyno:`, followed by the exact knowledge-base
DID and the applicable suffix. Readers MUST accept ASCII case variations
of the outer scheme only. Compare everything after it case-sensitively,
as it is spelled. An absent ID differs from any present ID.

### Canonical percent encoding

The wire form is ASCII. Apply these rules when assigning a knowledge-base
identity or a principal's, writing a link and reading a link. Writers and
readers MUST reject a noncanonical DID rather than silently changing its
identity.

1. Only DIDs can contain escapes. Each escape MUST use two uppercase
   hexadecimal digits. For example, the port separator in
   `did:web:localhost%3A4000` stays `%3A`.
2. Escapes for [RFC 3986 unreserved characters](https://www.rfc-editor.org/rfc/rfc3986#section-2.3)
   are forbidden. Write letters, digits, `-`, `.` and `_` literally.
   [DID syntax](https://www.w3.org/TR/did-core/#did-syntax) excludes
   literal `~`, so a DID part admits neither `~` nor `%7E`.
3. A subject is written as ECMAScript's
   [encodeURIComponent](https://tc39.es/ecma262/#sec-encodeuricomponent-uricomponent)
   writes it. It holds `!`, `~`, `*`, `'`, `(` and `)` literally as well,
   which DID syntax excludes, and an escape of any of them is forbidden.
4. Split only on literal delimiters. Copy valid escapes verbatim. Never
   decode an escape into a separator, recursively unescape a value or
   re-encode the percent sign. For example, `%3A` is data within one
   part, while a literal colon separates two parts. Nothing is escaped
   again because a DID is inside a link: a principal's is copied whole.

These restrictions keep valid links unchanged under [percent-encoding
normalization](https://www.rfc-editor.org/rfc/rfc3986#section-6.2.2.2).
Validate the original spelling before a URL library can normalize it.
When constructing a DID, follow the [did:web method](https://w3c-ccg.github.io/did-method-web/).
A URL library may expose the entire part after `xyno:` as an opaque
path. Exchange complete links since relative resolution is not portable
across such libraries.

## Processing and transport

Parsing yields a knowledge-base DID and what the link names: the knowledge
base itself, a resource, an annotation on a resource, a conversation, the
vocabulary or a principal, with the IDs that say which one. Parsing requires no network
access. The scheme defines no
command, default retrieval operation, media type or required resolver.

The [architectural principle](../contract/README.md#separate-identity-interaction-representation-and-application-behavior)
applies even when the operating system dispatches a link to a registered
handler. The URI identifies the object. The application decides what to
do with it. Opening a window is a local choice. Asking another participant
to open the resource is a separate [Beckon](../contract/flows/BECKON.md)
interaction. Neither action is implied by receiving the URI.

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
collection identifier in this scheme. Neither have a knowledge base's
principals together, its conversations together, one turn of a conversation,
nor one word of its vocabulary.

## Examples and interoperability

The following links are valid under this proposal.

```text
xyno:did:web:example.org
xyno:did:web:example.org:group:research
xyno:did:web:example.org:kb:resources:r1
xyno:did:web:example.org:kb/resources/r1
xyno:did:web:example.org:kb/resources/r1/annotations/a1
XYNO:did:web:Example.ORG:KB/resources/R_1/annotations/a-2
xyno:did:web:example.org:kb/conversations/c1
xyno:did:web:localhost%3A4000:demo
xyno:did:web:example.org:kb/vocabulary
xyno:did:web:example.org:kb/principals/did:web:example.org:kb:users:ada%40example.org
xyno:did:web:example.org:kb/principals/did:web:example.org:kb:agents:xynolog-worker
```

The third link names the knowledge base whose DID ends in
`:kb:resources:r1`. The fourth names resource `r1` in the knowledge base
whose DID ends in `:kb`. The uppercase scheme in the sixth
example is accepted on input and written back as `xyno:`. The tenth names
a person whose subject is an email address, its `@` escaped as it is in
their DID.

| Rejected input | Reason |
| --- | --- |
| `xyno://example.org/kb` | Authority syntax |
| `xyno:did:key:z6MkExample` | Unsupported method |
| `xyno:did:web:example.org::kb` | Empty DID part |
| `xyno:did:web:example.org:%2E.` | Escaped dot |
| `xyno:did:web:localhost%3a4000` | Lowercase escape digit |
| `xyno:did:web:example.org:%72esearch` | Escaped unreserved letter |
| `xyno:did:web:example.org:%7E` | Escaped tilde |
| `xyno:did:web:example.org:%zz` | Malformed escape |
| `xyno:did:web:example.org/resources/r%31` | Escape in an object ID |
| `xyno:did:web:example.org/resources/r1/annotations` | Missing annotation ID |
| `xyno:did:web:example.org/annotations/a1` | Missing resource |
| `xyno:did:web:example.org/conversations` | Missing conversation ID |
| `xyno:did:web:example.org/conversations/c1/turns/t1` | Something after a conversation |
| `xyno:did:web:example.org/vocabulary/Person` | Something after the vocabulary |
| `xyno:did:web:example.org/principals/ada` | A name in place of a DID |
| `xyno:did:web:example.org/principals/did:web:example.org` | A knowledge base's DID in place of a principal's |
| `xyno:did:web:example.org/principals/did:web:example.org:users:a%7Eb` | Escape of a character a subject holds literally |
| `xyno:did:web:example.org?edit` | Query |
| `xyno:did:web:example.org#r1` | Fragment |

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
between resources and annotations. A conversation's discloses that it took
place, and no word of it. A principal's discloses that they take
part in the knowledge base, and their subject may be an email address or
an account's name. Avoid secrets in identifiers and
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
  The Xynolog Protocol defines references to knowledge bases, and
  to the resources, annotations, conversations, vocabulary,
  people and agents they record. The xyno scheme lets applications exchange these
  references through generic URI dispatch across independently
  administered domains. The identifier embeds the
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
