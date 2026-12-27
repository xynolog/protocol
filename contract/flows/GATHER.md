# Gather

Gather assembles context: the passage, what surrounds it, and what the knowledge base knows about its neighborhood. The result is what a model is given to work from, and what a person is shown before deciding. It is one of the three reading verbs, with [Browse](BROWSE.md) and [Match](MATCH.md).

Gather also lists what refers to a resource: the references elsewhere that are bound to it, and the conversations it is a message of or was given in.

Gather adds no knowledge. It finds and assembles what is already there.

## Operations

| SDK method | Returns | On the wire | Answered by |
|---|---|---|---|
| `gather.annotation` | a stream that gives the context around one annotation | `gather:requested` | the librarian |
| `gather.resource` | the context around a whole resource | `gather:resource-requested` | the librarian |
| `gather.referencedBy` | a live query that gives a page of the annotations elsewhere and the conversations that refer to a resource, newest first, with the total: `limit` of them (50 when none is stated, 100 at most) after the first `offset` (none when none is stated), which the client sends only when its caller states them | `gather:referenced-by-requested` | the librarian |

The replies are `gather:complete`, `gather:resource-complete` and `gather:referenced-by-result`, or their `-failed` counterparts.

The librarian answers two more requests on the wire. `gather:summary-requested` names an annotation and its resource, and is answered with [a model's summary of the annotation](../LIBRARIAN.md#an-annotations-summary); no SDK method asks it. `gather:limits-requested` is answered with the [limits](../LIBRARIAN.md#limits) of the engine Gather uses; `browse.engines` asks it.

## The gathered context

`gather.annotation` and `gather.resource` give a `GatheredContext`:

| Part | Holds |
|---|---|
| `focus` | What the context is about. For an annotation: the annotation, its resource, and the selected text with what comes before and after it. For a resource: the resource |
| `graph` | The neighborhood as a graph: resources and annotations as nodes, typed and directed edges between them |
| `metadata` | The language and the kind of resource. For an annotation, also its entity types, 100 at most, and how many resources across the knowledge base carry each of them |
| `semanticContext` | Passages elsewhere that are semantically similar, when the vector index has them |
| `inferredRelationshipSummary` | For an annotation, a sentence or two from a model on how the passage relates to its neighborhood |

The lists a consumer usually wants (connected resources, what cites the source, sibling entity types) are derived from `graph` rather than stored beside it.

`focus.kind` says which of the two it is, and what [Yield](YIELD.md) does with a context depends on it.

## What refers to a resource

`gather.referencedBy` gives a page of what refers to the resource, read from the graph, with the `total` of it, and the `offset` and the `limit` of the page. Its filters are a `motivation`, to keep to annotations of that kind, which leaves out every conversation, an `offset` and a `limit`. The page, `referencedBy`, has one entry for each reference, and its `kind` says which of two it is.

An `annotation` is a reference bound to the resource:

| Part | Holds |
|---|---|
| `id` | The annotation |
| `resourceName` | The name of the resource the annotation is on |
| `target.source` | The resource the annotation is on |
| `target.selector.exact` | The text the annotation covers |

A `conversation` has the resource as the message of a turn, or gave it to a model. It is one entry, however often it does, in the place of when the conversation began:

| Part | Holds |
|---|---|
| `conversationId` | The conversation |
| `title` | What it is called. Absent when the librarian could not learn it |

A gathered context counts annotations alone: what a conversation refers to changes nothing in it.

It is kept current as a [live query](../CACHE-SEMANTICS.md) is.

## Rules

**Gather reads only.** It records nothing.

**Every excerpt is attributable.** Each passage in a context is tied to the resource, and where it applies the annotation, it came from. That is what lets a generation cite its sources.

**The optional parts are optional.** The relationship summary, and a resource's summary, are absent when the model fails or there is no text to give it. With no vectors for a passage there is no semantic context. A gathered context is complete without them.

**Gather waits for what was just written, briefly.** A resource that was only just written may not be in the graph or the vector index yet. Gather waits for the graph, within a bound, and fails if the graph does not catch up. It waits for the text of a PDF that has none yet, and a gather around a resource for the vector index to settle, within one bound, and gives the context without the text or without `semanticContext` if they do not come. See [The waits](../LIBRARIAN.md#the-waits).

**The context is independently useful.** [Match](MATCH.md) searches with it and [Yield](YIELD.md) generates from it, and nothing ties it to either.

## Options

`gather.annotation` takes the size of the window of surrounding text: how much on each side of the annotation, counted in Unicode code points, 1,000 when none is stated. It also takes whether to include the text of the annotation's source (`includeSourceContext`) and of the resource it links to (`includeTargetContext`). Each is sent only when stated, `false` as well as `true`: see [Gathering around an annotation](../LIBRARIAN.md#gathering-around-an-annotation).

`gather.resource` takes how many resources to take, whether to include their text, whether to ask a model for a summary, and entity types to leave out. It also takes `depth`, 1 to 3: how many links out from the resource the graph reaches, following both what a resource links to and what cites it. The SDKs send 2 when none is stated. A depth of 1 is the resource's own neighborhood; each further link out adds the resources those link to and are cited by, nearest first, as resource nodes joined by `link` edges. A graph holds at most 500 nodes, resources and annotations together, and at most 1,000 edges, and beyond the first link out it takes no more resources once it holds 200. It states `truncated` when any of the three left something out. The resources whose text is read, up to `maxResources`, are the nearest. See [The knowledge graph](../LIBRARIAN.md#the-knowledge-graph).

## Example

```typescript
// Around one annotation
xynolog.gather.annotation(resourceId, annotationId, { contextWindow: 2000 }).subscribe({
  next: (complete) => console.log('Context:', complete.response),
});

// Around a whole resource
const context = await xynolog.gather.resource(resourceId, {
  depth: 2,
  maxResources: 10,
  excludeEntityTypes: ['Draft'],
});

// What refers to a resource
const references = await xynolog.gather.referencedBy(resourceId).fresh();
console.log(`${references.total} in all`);
for (const ref of references.referencedBy) {
  if (ref.kind === 'annotation') console.log(`${ref.resourceName ?? ref.target.source}: "${ref.target.selector.exact}"`);
  else console.log(`a conversation: ${ref.title ?? ref.conversationId}`);
}
```

From the launcher: `xynolog gather <resourceId>` for a resource, and `xynolog gather <resourceId> <annotationId>` for an annotation.

## Where it is implemented

- The SDK namespace: [sdk/typescript/sdk/src/namespaces/gather.ts](https://github.com/xynolog/sdk/tree/main/typescript/sdk/src/namespaces/gather.ts)
- The Gatherer, in the Librarian: [annotation_gather.rs](https://github.com/xynolog/images/tree/main/packages/rust/librarian-answers/src/annotation_gather.rs) and [resource_gather.rs](https://github.com/xynolog/images/tree/main/packages/rust/librarian-answers/src/resource_gather.rs)
- What refers to a resource: [referenced_by.rs](https://github.com/xynolog/images/tree/main/packages/rust/librarian-answers/src/referenced_by.rs)
- The launcher verb: [cli/internal/launcher/verbs/gather.go](https://github.com/xynolog/cli/tree/main/internal/launcher/verbs/gather.go)
- The channels and their payloads: [definitions/tables/bus/registry.ml](../../definitions/tables/bus/registry.ml)
