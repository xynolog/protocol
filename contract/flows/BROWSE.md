# Browse

Browse reads the knowledge base's record: its resources, their annotations, its conversations, their history, and the vocabulary they are expressed in. It is one of the three reading verbs, with [Match](MATCH.md) and [Gather](GATHER.md). Reading changes nothing and leaves nothing behind.

## Operations

A live query is asked for once and then kept current: when something it shows changes, the client refreshes it. A one-shot read is asked and answered once. The behaviour of live queries is specified in [Cache Semantics](../CACHE-SEMANTICS.md).

| SDK method | Kind | On the wire | Gives |
|---|---|---|---|
| `browse.resource` | live query | `browse:resource-requested` | One resource's description |
| `browse.resources` | live query | `browse:resources-requested` | A page of the resources, filtered by entity type, by whether they are archived, or by whether they were made for a [conversation](YIELD.md#conversations), with the total. A page is `limit` resources (50 when none is stated) after the first `offset` (none when none is stated): the client sends neither unless its caller states it, and the Archivist applies the request schema's `default`s |
| `browse.annotations` | live query | `GET /resources/{id}/annotations`, over HTTP: the list grows with the document, and a bus message is bounded | Every annotation on a resource |
| `browse.annotation` | live query | `browse:annotation-requested` | One annotation |
| `browse.events` | live query | `browse:events-requested` | A resource's event history, each event with who did it |
| `browse.conversations` | live query | `browse:conversations-requested` | A page of the conversations, the one with the latest turn first, or of those it names: what each is called, when it began and was last added to, and who has written in it, with the total |
| `browse.conversation` | live query | `GET /conversations/{conversationId}`, over HTTP: a conversation grows without a bound | A conversation's turns, each with the turn it comes after and the resource its message is, and its runs with how each stands |
| `browse.conversationRun` | live query | `GET /conversations/{conversationId}/runs/{runId}`, over HTTP | One run: what the model was given, each tool it called, and what each call came to |
| `browse.entityTypes` | live query | `browse:entity-types-requested` | The entity-type vocabulary |
| `browse.tagSchemas` | live query | `browse:tag-schemas-requested` | The registered tag schemas |
| `browse.engines` | live query | `browse:engines-requested` | The knowledge base's engines: each engine (a provider and a model) its Inference document names. It also asks each service that runs a model for that model's limits, which for the librarian is `match:limits-requested` and `gather:limits-requested` ([Limits](../LIBRARIAN.md#limits)) |
| `browse.resourceEvents` | one-shot | `browse:events-requested` | A resource's event history, each event with who did it |
| `browse.annotationHistory` | one-shot | `browse:annotation-history-requested` | The event history of one annotation the resource holds: its creation and the changes to its body, each with who did it |
| `browse.files` | one-shot | `browse:directory-requested` | A listing of a directory in the working tree |
| `browse.kb` | one-shot | `browse:kb-requested` | What the knowledge base says of itself: its name and its domain |
| `browse.resourceContent`, `browse.resourceRepresentation`, `browse.resourceRepresentationStream` | one-shot | `GET` on the content path | A resource's bytes: its display's, or, for the last two given a `checksum`, those of another of its representations |
| `browse.resourceGraph` | one-shot | `GET` on the content path | A resource's linked-data description |
| `browse.resourceAnchoredText` | one-shot | `GET` on the content path | A resource's text with the positions that index it, for a type whose text is derived, such as a PDF; or why there is none. It is a representation of the resource, and which one, and how it is read, is [W3C Selectors](../W3C-SELECTORS.md#the-anchored-text-of-a-resource)' to say |

Every bus read is answered by the archivist, on `browse:…-result` or `browse:…-failed`. A resource's bytes, a conversation and a run are read over HTTP, never the bus.

## Signals that cross to other participants

Three `browse:` channels are not reads. They are delivered to every connected client and recorded nowhere:

| Channel | Carries | Meaning |
|---|---|---|
| `browse:resource-open` | a resource's id | **Drive**: put this resource on the participant's screen |
| `browse:click` | an annotation's id | **Drive**: open this annotation |
| `browse:resource-viewed` | a resource's id | **Report**: a viewer arrived at this resource |

Driving another participant's viewer is [Beckon](BECKON.md): `beckon.openResource` and `beckon.click` send the first two over the wire. `browse.openResource` and `browse.click` publish the same channels on the client's own bus only, for the viewer's own navigation.

## Rules

**A read is answered from what exists.** No `browse:` request appends to the log.

**The client chooses the representation.** The description `browse.resource` answers lists every representation the resource holds, each with what it is for (`rel`), its media type and its `checksum`. The one whose `rel` is `display` is its content: what a reader shows, what annotations attach to, and what a read answers unless it names another. A client that can make better use of another, as a drawing app can of a picture's `source`, asks for that one by its checksum. A program that makes the request itself, and knows what it can use and not what there is, asks by media type, in the read's `Accept`, and is given [what fits it best](../TRANSPORT-HTTP.md#which-representation-is-answered), or told that nothing does. What a search answers of a resource may list the display alone, as the resource was created with it ([Match](MATCH.md#rules)), so a client reads the resource's own description before it chooses.

**A history says who did each thing.** An event names its actor by DID and nothing else. A history reply carries each event as the log holds it and, beside it, the `agent` that DID identifies, a person or software. The agent's `name` is filled in from the knowledge base's profiles, and one with no profile carries none. The agent is made when the reply is made, and is in no log.

**Browse answers from the record.** The event log, the views made from it and the working tree are all a `browse:` read draws on. A question that needs the graph, the vector index or an embedding is retrieval, and belongs to the other two reading verbs: searching resources by text is [Match](MATCH.md), and what refers to a resource is [Gather](GATHER.md).

**A list of resources is the answer to a query, not a live collection.** It is refreshed when the client learns of a change it can see, which is not every change anywhere. See [what refreshes what](../CACHE-SEMANTICS.md#what-refreshes-what).

**A message is in the list of resources, unless it is asked to be left out.** It is a resource, and `madeForConversation: false` leaves out every one made for a conversation: its messages, and the texts its models were given. Each such resource's description says which it was made as (`madeAs`).

**A conversation is its turns, and not their words.** Each message is read as the resource it is. What a conversation answers says which content the message had when the turn was added.

**A run's calls are not announced to clients.** `browse.conversationRun` is refreshed when the run starts and when it ends. Whoever is running the model knows its calls as they happen.

**Drive and report are never one channel.** A channel that carried both would be a feedback loop: a driver listening for arrivals would hear its own commands, and one viewer's click would move another's page.

**A drive carries an id and nothing else.** An annotation's id names one annotation on one resource, so `browse:click` needs no resource id, and a viewer that does not hold that annotation does nothing. No address in the application, no route and no locale ever crosses the wire.

**There is no addressing.** A drive reaches every connected client. A driver signed in as a person reaches that person's open viewers. The count of clients a drive reached is not a confirmation that anyone saw it.

**`browse:resource-viewed` means the content reached the screen**, however the participant got there: a followed drive, a link, the back button, or a typed address.

## Example

```typescript
// A live query: emits again whenever the resource changes
xynolog.browse.resource(resourceId).subscribe((st) => {
  if (st.status === 'ready') console.log('Resource:', st.value.name);
});

// One-shot reads
const resource = await xynolog.browse.resource(resourceId).fresh();
const history = await xynolog.browse.annotationHistory(resourceId, annotationId);
const { name, domain } = await xynolog.browse.kb();
```

From the launcher: `xynolog browse` to list resources, and `xynolog browse <resourceId>` to read one.

## Channels that stay in the page

`browse:entity-type-clicked`, and the `nav:`, `panel:`, `tabs:`, `shell:` and `settings:` channels, are published on a client's own bus and never cross the wire. They belong to a viewer's interface, not to the protocol. See [react-ui's event internals](https://github.com/xynolog/sdk/tree/main/typescript/react-ui/docs/EVENTS.md).

## Where it is implemented

- The SDK namespace: [sdk/typescript/sdk/src/namespaces/browse.ts](https://github.com/xynolog/sdk/tree/main/typescript/sdk/src/namespaces/browse.ts)
- What answers the reads: [the Archivist](../ARCHIVIST.md), in [images/packages/rust/archivist-answers/src/browse.rs](https://github.com/xynolog/images/tree/main/packages/rust/archivist-answers/src/browse.rs)
- What a live query refreshes on: [definitions/tables/client/refresh.ml](../../definitions/tables/client/refresh.ml)
- The launcher verb: [cli/internal/launcher/verbs/browse.go](https://github.com/xynolog/cli/tree/main/internal/launcher/verbs/browse.go)
- The channels and their payloads: [definitions/tables/bus/registry.ml](../../definitions/tables/bus/registry.ml)
