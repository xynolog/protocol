# Frame

Frame defines the vocabulary a knowledge base is expressed in: what kinds of things exist. It is one of the four writing verbs, with [Yield](YIELD.md), [Mark](MARK.md) and [Bind](BIND.md). Those three write content. Frame writes the vocabulary that content draws on.

A knowledge base has two vocabularies:

- **Entity types**: the kinds of thing a reference can be about and a resource can be classified as, such as `Person`, `Organization` or `Concept`.
- **Tag schemas**: frameworks for a passage's role in a structure, such as IRAC for legal reasoning or IMRAD for a scientific paper. Each has an id and a list of categories.

Neither is fixed by Xynolog. The participants in a knowledge base grow them.

## Operations

| SDK method | Returns | On the wire | Answered by |
|---|---|---|---|
| `frame.addEntityType` | whether the type was new | `frame:add-entity-type` | the archivist |
| `frame.addEntityTypes` | the types that were new, in the order given | one `frame:add-entity-type` per type | the archivist |
| `frame.addTagSchema` | whether the vocabulary changed | `frame:add-tag-schema` | the archivist |

Reading the vocabularies is [Browse](BROWSE.md): `browse.entityTypes` and `browse.tagSchemas`.

## What it records

| Event | Records | Delivered to |
|---|---|---|
| `frame:entity-type-added` | An entity type joined the vocabulary | everyone |
| `frame:tag-schema-added` | A tag schema was registered, or replaced | everyone |

Both belong to the knowledge base as a whole and to no resource. They are recorded in [the vocabulary's stream](../ARCHIVIST.md#the-event-log), whose link is the knowledge base's and then `/vocabulary`: `xyno:did:web:example.org:kb/vocabulary`.

## Rules

**The vocabulary only grows.** There is no operation that removes an entity type or a tag schema.

**Adding what is there changes nothing, and the answer says so.** An entity type the vocabulary has, or a tag schema equal to the one with its id, is not recorded again: no event is written or published. So a skill or a script can add its vocabulary each time it starts, with nothing to check first. Concurrent adds need no coordination: of several callers who add the same thing at once, one is told that it was new. [ARCHIVIST.md](../ARCHIVIST.md#vocabulary-profiles-and-jobs) says when two are equal.

**A tag schema is replaced whole, by id.** Registering a schema that differs from the one with its id replaces it.

**There is no batch add on the wire.** `frame.addEntityTypes` sends one request per type. If one is refused, the ones before it have been recorded, and sending the list again is safe: it returns those that are new then.

**A tag schema must be registered before it is used.** A [`mark.delegate`](MARK.md#delegation) for `tagging` names a schema by id. The dispatcher resolves the id when it admits the job, and refuses a job that names a schema the knowledge base does not have.

**An entity type must be declared before a job names it.** A `mark.delegate` for `linking` names the entity types to look for, and a [`yield.delegate`](YIELD.md) may name the ones to stamp on what it generates. The dispatcher refuses a job that names a type the knowledge base has not declared. See [`job:create`](../JOBS.md#jobcreate).

### Tag schemas

A tag schema belongs to the knowledge base that uses it, not to Xynolog. A knowledge base registers its own, typically when a skill or script starts:

```typescript
import type { TagSchema } from '@xynolog/sdk';

const LEGAL_IRAC_SCHEMA: TagSchema = {
  id: 'legal-irac',
  name: 'Legal Analysis (IRAC)',
  description: 'Issue / Rule / Application / Conclusion framework for legal reasoning',
  domain: 'legal',
  tags: [
    { name: 'Issue',       description: 'The legal question to be resolved',  examples: ['What must the court decide?'] },
    { name: 'Rule',        description: 'The relevant law or legal principle', examples: ['What law applies?'] },
    { name: 'Application', description: 'How the rule applies to the facts',  examples: ['How does the law apply here?'] },
    { name: 'Conclusion',  description: 'The resolution',                       examples: ['What is the holding?'] },
  ],
};

await xynolog.frame.addTagSchema(LEGAL_IRAC_SCHEMA);
```

## Example

```typescript
const isNew = await xynolog.frame.addEntityType('Person');
const added = await xynolog.frame.addEntityTypes(['Location', 'Organization', 'Event']);
```

From the launcher: `xynolog frame --entity-type Person --entity-type Organization`, and `xynolog browse --entity-types` to read them back.

## Where it is implemented

- The SDK namespace: [sdk/typescript/sdk/src/namespaces/frame.ts](https://github.com/xynolog/sdk/tree/main/typescript/sdk/src/namespaces/frame.ts)
- What records the events, and how the two vocabularies are projected and read: [the Archivist](../ARCHIVIST.md), in [archivist](https://github.com/xynolog/images/tree/main/archivist/)
- Where the dispatcher resolves a schema id: [images/packages/rust/dispatcher-handlers/src/admission.rs](https://github.com/xynolog/images/tree/main/packages/rust/dispatcher-handlers/src/admission.rs)
- The entity types a new knowledge base starts with: `DEFAULT_ENTITY_TYPES`, in [archivist/src/main.rs](https://github.com/xynolog/images/tree/main/archivist/src/main.rs)
- The launcher verb: [cli/internal/launcher/verbs/frame.go](https://github.com/xynolog/cli/tree/main/internal/launcher/verbs/frame.go)
- The channels and their payloads: [definitions/tables/bus/registry.ml](../../definitions/tables/bus/registry.ml)
