# W3C Web Annotation Data Model

Xynolog implements the [W3C Web Annotation Data Model](https://www.w3.org/TR/annotation-model/), a standard specification for creating, sharing, and managing annotations across the web.

**Related Documentation:**
- [W3C Selectors](./W3C-SELECTORS.md) - Which selectors apply to text, PDFs and images
- [Knowledge System](https://github.com/xynolog/docs/blob/main/architecture/KNOWLEDGE-SYSTEM.md) - How annotations flow through the event store, materialized views, and graph
- [Xynolog Protocol](./README.md) - The eight verbs and the bus these annotations travel on
- [OpenAPI Specification](../definitions/gateway/openapi.ml) - Machine-readable API contract

## Table of Contents

1. [W3C Annotation Structure](#w3c-annotation-structure)
2. [Annotation Types](#annotation-types)
3. [Multiple Bodies Pattern](#multiple-bodies-pattern)
4. [Target Structures](#target-structures)
5. [Selectors](#selectors)
6. [JSON-LD Export](#json-ld-export)

---

## W3C Annotation Structure

Every W3C annotation has these required fields:

```json
{
  "@context": "http://www.w3.org/ns/anno.jsonld",
  "type": "Annotation",
  "id": "anno-123",
  "creator": {
    "@type": "Person",
    "@id": "did:web:example.org:users:alice",
    "name": "Alice"
  },
  "created": "2025-10-24T10:30:00Z",
  "motivation": "linking",
  "target": {
    "source": "doc-123",
    "selector": [...]
  },
  "body": [...]
}
```

### Core Fields

- **`@context`**: JSON-LD context (always `"http://www.w3.org/ns/anno.jsonld"`)
- **`type`**: Always `"Annotation"`
- **`id`**: The annotation's id, an `AnnotationId`: a name of 1 to 128 letters, digits, `_` and `-`, never a URI
- **`creator`**: W3C Agent naming who *requested* the annotation — derived by the knowledge base from the verified emitter of the write, or of the job the write cites; never set by the emitter
- **`created`**: ISO 8601 timestamp
- **`motivation`**: Why the annotation was created
- **`target`**: What is being annotated
- **`body`**: The annotation content (can be array or single object)

### Optional Fields

- **`modified`**: ISO 8601 timestamp of last modification
- **`wasAttributedTo`**: PROV-O — every party responsible: `[creator, generator]`, collapsed to the one agent when requester and maker are the same. Derived, like `creator`.
- **`generator`**: Who made the annotation (W3C §3.3.1), a person or software alike. Derived, like `creator`, and on every annotation the knowledge base records.
- **`instrument`**: What it was made with, each thing by its name ([`Instrument`](../definitions/schemas/components/schemas/instrument.ml)), when its maker said. Xynolog's own member: the Web Annotation model has none for it.

```json
{
  "creator": {
    "@type": "Person",
    "@id": "did:web:example.org:users:alice",
    "name": "Alice"
  },
  "generator": {
    "@type": "Software",
    "@id": "did:web:example.org:agents:xynolog-worker",
    "name": "Xynolog Worker"
  },
  "instrument": [
    {
      "name": "gemma3:27b",
      "provider": "ollama",
      "settings": { "temperature": 0 }
    }
  ]
}
```

`creator` is who requested the annotation; `generator` is who made it; `wasAttributedTo` is every party responsible. All three are **derived by the knowledge base** at write time from identities the gateway verified: the write's emitter (`_userId`), and — when the write cites a job (`jobId`) — the emitter of the `job:create` that produced it, joined through the dispatcher's own `job:assigned` record. Nothing an emitter says about identity in a payload is honoured: an annotation that arrives with any of the three is refused. A person's act and a software agent's act are described the same way: on an annotation somebody makes for themselves, all three are that one agent.

**`instrument` is what the maker says, and nothing checks it.** A write states it beside the annotation, never on it, so the verified and the claimed are never mixed. It says how the annotation came to be. What a later edit was made with is on that edit's own event, in the annotation's history.

**An agent's `name` is not stored on the annotation — it is resolved when the annotation is read.** What is written is the `@id`: provenance joins on the DID and only the DID. What a person or a software agent is called is a separate fact about that identity: the issuer's verified `name` claim, where its token carries one, and otherwise, for a software agent, what it says of itself in a `principal:profile` ([EVENT-BUS.md](./EVENT-BUS.md)), a name nobody verified. It is recorded on the knowledge base's own log once per *change* rather than once per act, and filled in by the Archivist on the way out. Two consequences worth knowing: a correction or a change of name reaches **every** annotation its subject ever wrote, because none of them froze a copy; and a DID the knowledge base has no name for comes back with no `name` at all, which is the honest shape — never a placeholder, and never the DID's own subject, which is an opaque identifier and not a name. A model is no part of who a software agent is: the DID says who it is and nothing it runs, and what it ran is in `instrument`.

## Annotation Types

Xynolog uses five W3C motivations. Each decides what the annotation's body holds:

| Motivation | Records | Body |
|---|---|---|
| `highlighting` | This passage matters | none |
| `commenting` | A note on the passage | a `TextualBody` with `purpose: "commenting"` |
| `assessing` | A judgement of the passage | a `TextualBody` with `purpose: "assessing"`, or none: the assessment's text is optional |
| `tagging` | The passage's role in a structure | a category (`purpose: "tagging"`) and the id of its tag schema (`purpose: "classifying"`) |
| `linking` | The passage refers to something | entity types (`purpose: "tagging"`), and once resolved, a `SpecificResource` |

How each is created is in the [Mark](./flows/MARK.md) contract.

### 1. Highlighting (`motivation: "highlighting"`)

A highlight is a motivation and a target. It carries no body:

```json
{
  "@context": "http://www.w3.org/ns/anno.jsonld",
  "type": "Annotation",
  "id": "anno-highlight-456",
  "motivation": "highlighting",
  "target": {
    "source": "doc-123",
    "selector": [
      {
        "type": "TextPositionSelector",
        "start": 500,
        "end": 505
      },
      {
        "type": "TextQuoteSelector",
        "exact": "E=mc²"
      }
    ]
  },
  "creator": {
    "@type": "Person",
    "@id": "did:web:example.org:users:alice",
    "name": "Alice"
  },
  "created": "2025-10-24T14:30:00Z"
}
```

### 2. Linking (`motivation: "linking"`)

Link text to another document with entity type tags:

```json
{
  "@context": "http://www.w3.org/ns/anno.jsonld",
  "type": "Annotation",
  "id": "anno-link-123",
  "motivation": "linking",
  "target": {
    "source": "doc-123",
    "selector": [
      {
        "type": "TextPositionSelector",
        "start": 100,
        "end": 115
      },
      {
        "type": "TextQuoteSelector",
        "exact": "Albert Einstein"
      }
    ]
  },
  "body": [
    {
      "type": "TextualBody",
      "value": "Person",
      "purpose": "tagging"
    },
    {
      "type": "TextualBody",
      "value": "Scientist",
      "purpose": "tagging"
    },
    {
      "type": "SpecificResource",
      "source": "doc-einstein-bio",
      "purpose": "linking"
    }
  ],
  "creator": {
    "@type": "Person",
    "@id": "did:web:example.org:users:alice",
    "name": "Alice"
  },
  "created": "2025-10-24T10:30:00Z"
}
```

### 3. Stub References (Unresolved Links)

A `linking` annotation with no body is a planned link not yet resolved:

```json
{
  "@context": "http://www.w3.org/ns/anno.jsonld",
  "type": "Annotation",
  "id": "anno-stub-789",
  "motivation": "linking",
  "target": {
    "source": "doc-123",
    "selector": [
      {
        "type": "TextPositionSelector",
        "start": 200,
        "end": 220
      },
      {
        "type": "TextQuoteSelector",
        "exact": "quantum entanglement"
      }
    ]
  },
  "creator": {
    "@type": "Person",
    "@id": "did:web:example.org:users:alice",
    "name": "Alice"
  },
  "created": "2025-10-24T11:00:00Z"
}
```

**Stub references** enable progressive knowledge graph building - users mark locations for linking before determining the target document.

## Multiple Bodies Pattern

W3C allows annotations to have **multiple bodies**, each serving a different purpose.

### Example: Entity Type Tags + Document Link

```json
{
  "@context": "http://www.w3.org/ns/anno.jsonld",
  "type": "Annotation",
  "id": "anno-multi-body",
  "motivation": "linking",
  "target": {
    "source": "doc-source",
    "selector": [...]
  },
  "body": [
    {
      "type": "TextualBody",
      "value": "Person",
      "purpose": "tagging"
    },
    {
      "type": "TextualBody",
      "value": "Physicist",
      "purpose": "tagging"
    },
    {
      "type": "SpecificResource",
      "source": "doc-einstein-bio",
      "purpose": "linking"
    }
  ],
  "creator": {...},
  "created": "2025-10-24T10:30:00Z"
}
```

### Body Item Types

**TextualBody** - Text content with purpose:

```json
{
  "type": "TextualBody",
  "value": "Person",
  "purpose": "tagging",
  "format": "text/plain",
  "language": "en"
}
```

**SpecificResource** - Link to another resource:

```json
{
  "type": "SpecificResource",
  "source": "doc-target-id",
  "purpose": "linking"
}
```

Where it leads to a passage and not to the whole resource, it has a `selector` too, in the forms a
[target's](#target-structures) has. A generated text's citations name the passages they cite so
([WORKER-SERVICE.md](./WORKER-SERVICE.md#generation), Y7):

```json
{
  "type": "SpecificResource",
  "source": "doc-target-id",
  "purpose": "linking",
  "selector": [
    { "type": "TextPositionSelector", "start": 7, "end": 22 },
    { "type": "TextQuoteSelector", "exact": "Charles Babbage" }
  ]
}
```

## Target Structures

The `target` field describes what is being annotated. The resource is named by its id, a `ResourceId`, in every form: as the whole target, as a target's `source`, and as the `source` of a `SpecificResource` body. An id is a name of 1 to 128 letters, digits, `_` and `-`, never a URI; a payload naming a resource any other way is refused.

### Form 1: Simple String (entire resource)

```json
"target": "doc-123"
```

### Form 2: Object with source only

```json
"target": {
  "source": "doc-123"
}
```

### Form 3: Object with source + selector (specific fragment)

```json
"target": {
  "source": "doc-123",
  "selector": [
    {
      "type": "TextPositionSelector",
      "start": 100,
      "end": 113
    },
    {
      "type": "TextQuoteSelector",
      "exact": "selected text"
    }
  ]
}
```

## Selectors

A text annotation carries a selector array that combines a position and a quote. A PDF or an image is anchored by geometry instead: [W3C-SELECTORS.md](./W3C-SELECTORS.md) says which selectors apply to which media.

### TextPositionSelector

Two offsets from the start of the resource's decoded text, counted in Unicode code points:

```json
{
  "type": "TextPositionSelector",
  "start": 100,
  "end": 120
}
```

### TextQuoteSelector

Exact text with optional context:

```json
{
  "type": "TextQuoteSelector",
  "exact": "selected text",
  "prefix": "the ",
  "suffix": " is"
}
```

### Selector Arrays

Every text annotation includes both for robustness:

```json
"selector": [
  {
    "type": "TextPositionSelector",
    "start": 100,
    "end": 120
  },
  {
    "type": "TextQuoteSelector",
    "exact": "selected text here"
  }
]
```

**Benefits:**

- TextPositionSelector: Fast lookup when document unchanged
- TextQuoteSelector: Recovery when document content shifts
- Prefix/suffix: Additional context for matching

See [W3C-SELECTORS.md](./W3C-SELECTORS.md) for complete selector documentation.

## JSON-LD Export

Xynolog annotations are fully W3C-compliant and can be exported as standard JSON-LD:

```json
{
  "@context": "http://www.w3.org/ns/anno.jsonld",
  "type": "Annotation",
  "id": "anno-123",
  "motivation": "linking",
  "target": {
    "source": "doc-123",
    "selector": [
      {
        "type": "TextPositionSelector",
        "start": 100,
        "end": 115
      },
      {
        "type": "TextQuoteSelector",
        "exact": "Albert Einstein"
      }
    ]
  },
  "body": [
    {
      "type": "TextualBody",
      "value": "Person",
      "purpose": "tagging"
    },
    {
      "type": "SpecificResource",
      "source": "doc-einstein-bio",
      "purpose": "linking"
    }
  ],
  "creator": {
    "@type": "Person",
    "@id": "did:web:xynolog.app:users:alice",
    "name": "Alice"
  },
  "created": "2025-10-24T10:30:00Z"
}
```

### Standards Compliance

- The W3C Web Annotation Data Model, with the JSON-LD context `http://www.w3.org/ns/anno.jsonld`
- Decentralized identifiers (`did:web`) for every agent: people and software under one authority
- `generator` on every annotation, whoever made it (W3C §3.3.1)
- `creator`, `generator` and `wasAttributedTo` derived from verified identities, never asserted
- Two members beside the model's: `wasAttributedTo`, which is PROV-O's, and `instrument`, which is Xynolog's

## References

- [W3C Web Annotation Data Model](https://www.w3.org/TR/annotation-model/)
- [W3C Web Annotation Vocabulary](https://www.w3.org/TR/annotation-vocab/)
- [JSON-LD 1.1](https://www.w3.org/TR/json-ld11/)
- [W3C Annotation Context](https://www.w3.org/ns/anno.jsonld)
- [DID:WEB Specification](https://w3c-ccg.github.io/did-method-web/)
