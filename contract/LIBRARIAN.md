# Librarian

What the Librarian does: the process a librarian image runs. It answers the
questions that need the graph, the vector index or a model: what a reference
could refer to, which resources a text finds, what surrounds an annotation or
a resource, and what refers to a resource. It reads what the Archivist's
views say of a resource, and the people they name, from the Archivist on the
bus; the graph the Weaver writes and the index the Smelter writes; and it
records nothing. The client's side of what it answers is
[flows/MATCH.md](./flows/MATCH.md) and [flows/GATHER.md](./flows/GATHER.md);
what the record is, and what the Archivist answers, is
[ARCHIVIST.md](./ARCHIVIST.md); what the bus carries is
[EVENT-BUS.md](./EVENT-BUS.md).

A Librarian written in another language does what is written here. If the code
deviates from it, the code is wrong, or this document is wrong and is
corrected deliberately. There is no third option.

**How this document is held.** Each rule ends with *Held by* and what fails
when a Librarian breaks it. `librarian/<case>` is the file `<case>.ml` of
the librarian conformance suite
([`conformance/ocaml/librarian`](../conformance/ocaml/librarian/README.md)),
which starts a Librarian as a process behind a real gateway and a real
Archivist, beside a Weaver and a Smelter that write the graph and the index it
reads, and plays its models and its embedding provider: the same cases judge
every implementation. A path names a test. Eight are runners of a case table,
which every implementation runs through its own code:
[`definitions/tables/librarian/score_cases.ml`](../definitions/tables/librarian/score_cases.ml), what a
reference search answers;
[`definitions/tables/librarian/search_cases.ml`](../definitions/tables/librarian/search_cases.ml), what a
search by text answers;
[`definitions/tables/librarian/knowledge_graph_cases.ml`](../definitions/tables/librarian/knowledge_graph_cases.ml),
the graph built around a resource;
[`definitions/tables/librarian/derive_views_cases.ml`](../definitions/tables/librarian/derive_views_cases.ml),
the lists read off that graph;
[`definitions/tables/librarian/window_cases.ml`](../definitions/tables/librarian/window_cases.ml), the text
cut around a selection;
[`definitions/tables/librarian/prompt_cases.ml`](../definitions/tables/librarian/prompt_cases.ml), the five
prompts;
[`definitions/tables/librarian/reply_cases.ml`](../definitions/tables/librarian/reply_cases.ml), what is read
from a model's reply; and
[`definitions/tables/principals/naming_cases.ml`](../definitions/tables/principals/naming_cases.ml), how
principals are named, which the Archivist runs too. The runner of each is the file named for it in
`librarian/answers/tests/answers`, such as `score_cases.rs`. The others are tests of
Xynolog's own Librarian and of the packages it is built on. A rule marked
"Held by no case" is one nothing checks.

**It owns no store, and it reads only.** Everything a Librarian answers is
read from a store another service writes, or made by a model from what was
read. A Librarian that is stopped and started again has lost nothing. It
writes nothing anywhere: no file, no node and no edge of the graph, and in
the vector index no collection, no payload index and no point.
*Held by `librarian/answers/tests/census.rs`, for code that names nothing that writes, and by `librarian/barriers`, for a Librarian that answers a gather and a text search as it did before it was stopped.*

**What it logs.** Where a rule says a line is logged by a name, such as
`view-unread`, the line is the row of that name under `logged` in
[`definitions/tables/librarian/messages.ml`](../definitions/tables/librarian/messages.ml):
its level, its words and the facts beside them.
*Held by `librarian/answers/tests/answers/messages.rs`.*

## Settings

A Librarian reads its settings from a configuration document, the protocol's
[`LibrarianConfig`](../definitions/schemas/librarian/librarian_config.ml),
at the path its `--config` flag names. The document is resolved: every address
in it is literal, every credential is named by the variable that holds it, and
the Librarian defaults nothing it leaves out. It states
the knowledge base it serves ([`KbIdentity`](../definitions/schemas/components/schemas/kb_identity.ml): its name and domain, which its telemetry names it by, and which the knowledge base at its gateway must say it is before the Librarian reaches its stores: [Boot](#boot)); the gateway's URL; the issuer the Librarian's service account signs in at;
the Archivist's host and port, for a resource's bytes; the graph database
([`GraphConfig`](../definitions/schemas/graph/graph_config.ml): its
kind, and what that kind needs to be reached, with the name of the
environment variable that holds its password); the vector index
([`VectorsConfig`](../definitions/schemas/vectors/vectors_config.ml): its
kind, and what that kind needs to be reached, with the name of the variable
that holds the token the Librarian presents to it); the embedding provider
([`EmbeddingConfig`](../definitions/schemas/embedding/embedding_config.ml):
its kind, its model and where it is reached, with the name of the variable
that holds its key, for a provider that takes one); a model for each of its
two actors, the Matcher and the Gatherer
([`LibrarianEngineConfig`](../definitions/schemas/librarian/librarian_engine_config.ml):
its engine, a provider and a model; the address the provider is reached at, and the name
of the variable that holds its key, for a provider that takes one); the
settle bound, which is how long a request waits for the Smelter,
in milliseconds; the semantic floor, a number from 0 to 1, which is the least
score a resource needs to be found by meaning; the port its health answers
on; and how it logs.

Whoever starts a Librarian writes the document: the launcher for the
Librarian it starts, and anyone else to the same schema. The launcher writes
the settle bound and the semantic floor the knowledge base's KnowledgeIndex
document states, which `xynolog init` writes as 15,000 milliseconds and 0.6.
The Librarian supplies no value.

Each refusal to start is written in the line of
[`definitions/tables/service_environment/boot_refusals.ml`](../definitions/tables/service_environment/boot_refusals.ml),
once, to stderr, in the words
[`definitions/tables/librarian/messages.ml`](../definitions/tables/librarian/messages.ml) states under `boot`, by
the name each clause gives it.

- **Started with no `--config`, with a path it cannot read, or with a document
  that is not the schema's, it refuses to start,** and says which: `unnamed`,
  `unreadable`, `not-json` or `invalid`. A document that is not the schema's is
  refused for its first fault, by the way to the member at fault and why it is
  one, and never by a value found there. *Held by `librarian/tests/boot.rs`.*
- **Without any one member of the document it refuses to start, and names the
  member that is missing:** the gateway's URL, the issuer, the Archivist's
  address, a graph database, a vector index, an embedding provider, a model for either actor, the settle
  bound, the semantic floor, its port, or how it logs: `invalid`.
  *Held by `librarian/tests/boot.rs` and `librarian/boot`.*
- **A graph that lives in one process's memory is refused, and so is a vector
  index that does.** Neither is the store another service writes:
  `graph-in-memory` and `vectors-in-memory`.
  *Held by `librarian/tests/boot.rs` and `librarian/boot`.*
- **A settle bound that is not a whole number above 0 is refused, and so is
  one that, with the 875 milliseconds a gather can wait for the graph
  ([The knowledge graph](#the-knowledge-graph)), is not less than the time
  after which a held job is called stalled**
  ([`heldJobStallMs`](../definitions/tables/client/timing.ml)). The refusal names
  `gather.settleTimeoutMs`: `invalid` for the first, `settle-too-long` for the
  second. *Held by `librarian/tests/boot.rs` and `librarian/boot`.*
- **Its service account is `XYNOLOG_OIDC_CLIENT_ID` and
  `XYNOLOG_OIDC_CLIENT_SECRET` in its environment** ([Environment](#environment)).
  With either missing or empty it refuses to start, and names the one that is
  missing: `service-account-unset`. *Held by `librarian/tests/boot.rs` and `librarian/boot`.*
- **A secret is read from the variable the document names for it:** the graph
  database's password, the embedding provider's key, the vector index's
  token, and the key of each actor's model. With that variable unset or empty
  it refuses to start, and names the member of the document that names the
  variable, and never the variable: `secret-unset`. A secret written where its
  variable's name belongs is a value found in the document, and nothing the
  Librarian writes carries it. Which providers take a key, and what each is
  called, is
  [`definitions/tables/inference/provider_keys.ml`](../definitions/tables/inference/provider_keys.ml)'s
  to say. A provider that takes none names no variable. An actor whose
  provider always takes one, in a document that names no variable for it, is
  refused by the member, `matcher.apiKeyEnv` or `gatherer.apiKeyEnv`:
  `api-key-unnamed`, which carries the `factory` row `key-required` of
  [`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml).
  *Held by `librarian/tests/boot.rs`, and by `librarian/boot`, for the graph database's password and the vector index's token.*
- **A model of `google`, `openai` or `together` is asked with what a model
  catalogue says of it,** which those providers' APIs do not say. The
  document's `modelCatalogue` is the catalogue file's path, which every
  document states. A Librarian whose matcher or gatherer is of one of those
  providers refuses to start, by that member, where the file cannot be read,
  where it states nothing of the model, and where the least reasoning effort
  it names of the model is one the provider has no level for ([WORKER-SERVICE
  D26](./WORKER-SERVICE.md#the-request)): `catalogue-refused`, which carries
  the `factory` row `catalogue-unreadable`, `catalogue-lacks-model` or
  `effort-unsendable`. A Librarian with no such model does not read the file.
  *Held by `images/packages/rust/inference-drivers/tests/factory.rs`, by `images/packages/rust/inference-drivers/tests/google/catalogue.rs`, for an effort a provider has no level for, and by `librarian/tests/boot.rs`, for a model the catalogue states nothing of.*
- **An implementation that makes no client of an actor's provider, or that can
  make none, refuses to start, by `matcher.engine.provider` or
  `gatherer.engine.provider`:** `provider-unmade`, which carries the `factory`
  row `not-made` or `unready`. It serves only a document whose every actor it
  can make. *Held by `librarian/tests/boot.rs`, for a provider no client is made of.*

## What it answers

A Librarian signs in as its service account, and is that one agent, whatever
engines its two actors ask. It reaches the bus
through the gateway. It reads the graph database and the vector index
directly, each through a reader that can write nothing; what the Archivist's
views say of a resource, and the people a reply names, from the Archivist on
the bus, each read bounded by what it asks (`browse:resource-requested` for a
resource's description and the sequence number of its last event,
`browse:annotation-requested` for one annotation, `browse:profiles-requested`
for the people a reply names, `browse:conversations-requested` for what the
conversations a reply names are called); a resource's bytes from the Archivist's own
`GET /resources/{id}/content`, as its service account; and a resource's
anchored text as an SDK reads it
([W3C-SELECTORS.md](W3C-SELECTORS.md#the-anchored-text-of-a-resource)), its
bytes from the gateway's `GET /resources/{id}`.

- **It answers eight operations,** each on its result channel, or on its
  failure channel with a message, under the correlation id of the request:

  | Request | Result | Failure | What it is |
  |---|---|---|---|
  | `match:search-requested` | `match:search-results` | `match:search-failed` | [Reference search](#reference-search) |
  | `match:resources-requested` | `match:resources-result` | `match:resources-failed` | [Text search](#text-search) |
  | `match:limits-requested` | `match:limits-result` | `match:limits-failed` | [Limits](#limits) of the Matcher's engine |
  | `gather:requested` | `gather:complete` | `gather:failed` | [Gathering around an annotation](#gathering-around-an-annotation) |
  | `gather:resource-requested` | `gather:resource-complete` | `gather:resource-failed` | [Gathering around a resource](#gathering-around-a-resource) |
  | `gather:summary-requested` | `gather:summary-result` | `gather:summary-failed` | [An annotation's summary](#an-annotations-summary) |
  | `gather:referenced-by-requested` | `gather:referenced-by-result` | `gather:referenced-by-failed` | [What refers to a resource](#what-refers-to-a-resource) |
  | `gather:limits-requested` | `gather:limits-result` | `gather:limits-failed` | [Limits](#limits) of the Gatherer's engine |

  *Held by `librarian/answers/tests/answers/librarian.rs`, and by `librarian/search` and `librarian/gather`, for a result of each of the eight.*
- **A failure of `match:search-requested` carries the request's
  `referenceId`, one of `gather:requested` its `annotationId`, and one of
  `gather:resource-requested` its `resourceId`.**
  *Held by `librarian/answers/tests/answers/librarian.rs`, `librarian/search` and `librarian/gather`.*
- **A request whose payload is not what its channel carries is logged
  (`request-malformed`), and is answered on its failure channel where it has a
  correlation id and states what that failure names.** The failure says the
  request's first fault, as the wire's `answer` says it
  ([EVENT-BUS.md](./EVENT-BUS.md#correlation-requestresponse-over-a-fan-out-bus)),
  and nothing of what the faulty member held.
  *Held by `librarian/answers/tests/answers/librarian.rs` and `librarian/answers/tests/answers/messages.rs`.*
- **It follows the signals
  [`definitions/tables/librarian/followed.ml`](../definitions/tables/librarian/followed.ml) lists,** by which
  it knows how far the Weaver has applied a resource's events and what the
  Smelter decided of a resource's bytes
  ([The waits](#the-waits)). It follows no recorded event. A signal
  whose payload is not its channel's is logged and passed by
  (`signal-malformed`).
  *Held by `librarian/answers/tests/answers/librarian.rs` and `librarian/answers/tests/answers/messages.rs`.*
- **Its stream names the requests it answers, the signals it follows and
  the replies of the four reads it asks the Archivist, and no other.** It
  asks the bus only `browse:resource-requested`, `browse:annotation-requested`,
  `browse:profiles-requested` and `browse:conversations-requested`; what else it needs of another service it
  reads over HTTP, or from a store.
  *Held by `librarian/answers/tests/answers/librarian.rs`.*
- **It records nothing, and puts no node and no edge in the graph, no point
  in the index and nothing in a view.** Connecting to the graph database
  makes no constraint and no index there, and connecting to the vector index
  makes no collection and no payload index.
  *Held by `librarian/answers/tests/census.rs`, and by `images/packages/rust/graph-drivers/examples/neo4j_live.rs` and `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`, for the two readers against a database.*
- **It reads the index of the knowledge base it serves, and no other's:** the
  collections named from that knowledge base's DID, as
  [SMELTER.md](./SMELTER.md#the-index) states. A Qdrant that holds other
  knowledge bases' indexes answers it none of their points.
  *Held by `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`, against a Qdrant.*
- **It presents its token on every request to the index,** in Qdrant's
  `api-key` header: the value of the variable its document's
  `vectors.tokenEnv` names. The token reads the three collections of the
  knowledge base it serves and nothing else: its claims are a read of each,
  as [`definitions/tables/vectors/token_cases.ml`](../definitions/tables/vectors/token_cases.ml) states.
  Qdrant refuses it a write, and every request of another knowledge base's
  collections, and asked which collections there are, answers those of the
  three it holds. So one knowledge base's Librarian reads nothing of
  another's index, and a Librarian given another knowledge base's token
  reads none of its own: the index refuses each search of it, which is an
  index that fails, as each operation's own rules say, and not an index
  with no such collection.
  *Held by `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`, against a Qdrant that asks for a token, and by `librarian/search`, for a text search by a Librarian given another knowledge base's token.*
- **A search of a collection the Smelter has not made yet fails,** and makes
  none. An index nobody has started is no index that found nothing: a
  reference search, a text search and both gathers each answer on their
  failure channel, saying the index has no such collection. Every other
  failure of the index is as each operation's own rules say.
  *Held by `images/packages/rust/vectors-drivers/examples/qdrant_live.rs`, and by `librarian/answers/tests/answers/reference_search.rs`, `librarian/answers/tests/answers/text_search.rs`, `librarian/answers/tests/answers/annotation_gather.rs` and `librarian/answers/tests/answers/resource_gather.rs`.*
- **A resource the Archivist answers `not-found` for has no view; any other
  failure of the read is a failure,** and is never taken for a resource with
  no view. Of a resource the record holds, an annotation the Archivist answers
  `not-found` for is one its view does not hold, and any other failure of that
  read is a failure too. It mounts no state volume and opens no file of the
  record.
  *Held by `librarian/answers/tests/answers/record.rs`.*

## Reference search

`match:search-requested` asks what a reference could refer to. The request
carries the reference's resource, the reference, and the gathered context
around it ([Gathering around an annotation](#gathering-around-an-annotation)).
[`definitions/tables/librarian/score_cases.ml`](../definitions/tables/librarian/score_cases.ml) states each
search as what every source answers and the candidates that follow, and is the
rule; this section says it in prose.

- **The search term is the focus's selected text and its hint, each left out
  when it is absent or empty, joined by one space.**
  *Held by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/search`, for a reference with no hint.*
- **A context whose focus is not an annotation is answered on the failure
  channel, and no source is asked.**
  *Held by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/search`, for the failure and for no embedding and no model being asked.*
- **Four sources are read.** The graph's listing by name, for at most 20
  resources by the term. The graph's listing by entity type, for at most 50
  resources of the context's entity types, and only when the context has any.
  The neighbours: the resources the context's graph connects the request's
  resource to ([The lists read off a graph](#the-lists-read-off-a-graph)).
  The vector index, for at most 40 chunks that score 0.4 or more against
  the embedding of the term, of any resource but the request's own, and
  only when the term is not blank: nothing, or nothing but what Unicode
  gives the White_Space property. The two listings and the index are asked
  together.
  *Held by `librarian/answers/tests/answers/reference_search.rs`, for what a blank term is, by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/search`, for a candidate from each of the four and one embedding of the term.*
- **A neighbour and a vector hit are each read back as a resource from the
  graph, and from the views when the graph has none or its read fails.** One
  neither holds is no candidate, and neither is one whose view cannot be
  read: the search is answered with the others. A resource the graph
  describes has one representation, the display it was created with
  ([WEAVER.md](./WEAVER.md#not-specified-here)); one its view describes has
  all of them as they are. How many were described from
  their views is logged, the neighbours (`neighbours-from-views`) apart from
  the hits (`vector-hits-from-views`), and not where none was.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, `librarian/answers/tests/answers/grace.rs` and `librarian/answers/tests/answers/reference_search.rs`, by `librarian/answers/tests/answers/messages.rs`, for the two lines, and by `librarian/barriers`, for a vector hit the graph does not hold yet.*
- **A listing by name that fails fails the search,** with the failure's
  message. *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **A listing by entity type that fails fails the search too.**
  *Held by `librarian/answers/tests/answers/reference_search.rs`.*
- **An embedding or an index that fails has answered no hits,** and the
  search goes on with the other sources.
  *Held by `librarian/answers/tests/answers/score_cases.rs` and `librarian/answers/tests/answers/reference_search.rs`, and by `librarian/search`, for an embedding that fails.*
- **A resource is one candidate however many sources found it,** and is
  counted as found by each source that answered it.
  *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **The request's own resource is no candidate,** whichever source answers
  it. A reference does not refer to the resource it is on.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/search`, for a resource that holds the quoted text.*
- **The answer is the candidates ordered by score, the highest first.**
  Candidates of one score stay in the order they were found: the listing by
  name, the listing by entity type, the neighbours in the order of the
  graph's edges, the vector index's hits. Each candidate is its resource's
  description with `score` and `matchReason` added.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/search`, for the highest score first and what each candidate carries.*
- **When the request states a `limit`, the answer is at most that many of
  the first candidates.**
  *Held by `librarian/answers/tests/answers/score_cases.rs` and `librarian/search`.*
- **A `limit` is 1 to 200.** The schema of the request states the bounds, so
  a gateway refuses a request outside them before a Librarian is asked. A
  Librarian asked by another way fails a `limit` less than 1, in the words
  `limit must be at least 1`, and asks no source.
  *Held by `librarian/answers/tests/answers/reference_search.rs`, and by `gateway/emit`, for the bounds of a text search's.*

### The score

A candidate's score is the sum of these terms, added in this order.

- **The sum is rounded to two decimals, a half going up.**
  *Held by `librarian/answers/tests/answers/reference_search.rs`.*
- **Entity types,** only when the context and the candidate each have any:
  30 times the types they share divided by the distinct types of both
  together; and, for each shared type, 5 divided by the base-2 logarithm of
  one more than the type's frequency in the context's
  `metadata.entityTypeFrequencies`. A type with no stated frequency, or with
  one below 1, counts as seen once.
  *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **Connection:** 20 when the context's graph connects the request's
  resource to the candidate both ways, 10 when it connects it one way.
  *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **What cites the request's resource adds nothing to any candidate.** It
  says nothing of the candidate.
  *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **Name,** the candidate's name and the term compared without regard to the
  case of letters: 25 when they are equal, else 15 when the name begins with
  the term, else 10 when the name has the term in it. A blank term matches
  no name. *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **Recency,** for a candidate that states `dateCreated`: 5 times one less
  the candidate's age in days divided by 30, and nothing from thirty days
  on. Nothing for a date after the moment of the search, and nothing for a
  `dateCreated` that cannot be read as a date.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/answers/tests/answers/reference_search.rs`, for what is no date.*
- **Vector index:** 25 times the hit's score, and of several hits of one
  resource the highest of their scores. Such a resource is read back once.
  *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **Several sources:** 3 for each source that found the candidate, when more
  than one did. *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **The reason is what the score was made of, in this order, joined by `; `:**
  `entity types: ` and the shared types, joined by `, `; `bidirectional
  connection` or `connected`; `exact name match`, `prefix name match` or
  `contains name match`; `semantic similarity` for a vector hit; and the
  count of sources followed by ` retrieval sources`, when more than one found
  it. A candidate with none of these has the reason `candidate`.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/search`, for the entity types, a connection, a name match and a vector hit.*

### The model's score

- **The Matcher's model is asked once, with the score prompt
  ([The prompts](#the-prompts)), for at most twenty candidates,** unless the
  request states `useSemanticScoring` as false or there is no candidate.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/search`, for the one prompt and for none where the request asks for no scoring by a model.*
- **It is shown the twenty candidates of the highest scores,** numbered from
  1 with the highest first, and those of one score in the order they were
  found. *Held by `librarian/answers/tests/answers/score_cases.rs`.*
- **What a comment or an assessment says is a line of the prompt:** the text
  of the first item of the annotation's body whose purpose is `commenting`
  or `assessing`. An item that is there for another purpose, or states none,
  is not shown. *Held by `librarian/answers/tests/answers/reference_search.rs`.*
- **Each score it gives a candidate it was shown adds 25 times that score,**
  and the sum is rounded to two decimals again. A score above 0.5 adds
  `semantic match` to the reason, and is the whole reason of a candidate
  whose reason was `candidate`.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, and by `librarian/search`, for a higher score and the reason.*
- **The scores are asked for as elements:** an array whose every element
  the model's provider holds to a schema, a candidate's number as
  `candidate` and its score as `score`
  ([`definitions/tables/librarian/prompt_cases.ml`](../definitions/tables/librarian/prompt_cases.ml) states
  the schema). No text of a reply is read.
  *Held by `librarian/answers/tests/answers/prompt_cases.rs` and `librarian/answers/tests/answers/reference_search.rs`, and by `librarian/search`, for a request that states a schema.*
- **An element gives a score, as
  [`definitions/tables/librarian/reply_cases.ml`](../definitions/tables/librarian/reply_cases.ml) states,**
  when its `candidate` is the whole number of a candidate that was shown and
  its `score` is a number from 0 to 1. Every other element gives nothing,
  and is no error: a provider holds a reply to a shape, and not to these.
  Where two elements score one candidate, the later is read.
  *Held by `librarian/answers/tests/answers/reply_cases.rs`.*
- **A model that fails, or whose reply gives no score, leaves the scores as
  they were,** and the search is answered. A reply that is no array, one cut
  off at the token limit, and a model whose provider cannot hold a reply to
  a schema are each a model that fails.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, `librarian/answers/tests/answers/reference_search.rs` and `librarian/answers/tests/answers/reply_cases.rs`, and by `librarian/search`, for a model that fails.*

## Text search

`match:resources-requested` asks which resources a text finds. The request
carries the text, and may carry `archived`, one `entityType`, an `offset` and
a `limit`.
[`definitions/tables/librarian/search_cases.ml`](../definitions/tables/librarian/search_cases.ml) states each
search as what each store answers and the page that follows, and is the rule.

- **The text is searched without the white space before and after it, which
  is what Unicode gives the White_Space property. A text that is then empty
  finds nothing, and no store is asked:** the page has no resources, a total
  of 0, and is `lexical`.
  *Held by `librarian/answers/tests/answers/search_cases.rs` and `librarian/answers/tests/answers/text_search.rs`, and by `librarian/search`.*
- **A `limit` is 1 to 200, and an `offset` is 0 or more.** The schema of the
  request states the bounds, so a gateway refuses a request outside them
  before a Librarian is asked. A Librarian asked by another way fails a
  `limit` less than 1, in the words `limit must be at least 1`, and asks no
  store. *Held by `librarian/answers/tests/answers/text_search.rs` and `gateway/emit`.*
- **Otherwise the graph's listing is asked,** with the text, with `archived`
  and the entity type where they are given, with the offset, which is 0 where
  none is given, and with the limit, which is 50 where none is given. The
  graph applies every filter before it cuts the page, and answers the page
  and the total of all that match. A resource matches when every word of the
  text is in its name, in where its bytes are stored or in one of its entity
  types, whatever the case of letters. The matches are ordered by how the
  name answers the text: a name that is the text, then one that begins with
  it, then one that has every word of it, then the rest; within each, the
  newest first, and by id where two were made at one moment.
  *Held by `librarian/answers/tests/answers/search_cases.rs` and `librarian/search`, and by `images/packages/rust/graph-drivers/tests/store_cases/mod.rs`, for what matches and the order.*
- **A graph that fails fails the search,** on the failure channel.
  *Held by `librarian/answers/tests/answers/search_cases.rs`.*
- **Where the graph's total is more than 0, or the offset is more than 0,
  the page is the graph's and is `lexical`,** and nothing else is asked. Only
  a first page that found nothing is answered by meaning.
  *Held by `librarian/answers/tests/answers/search_cases.rs` and `librarian/search`.*
- **A search for archived resources is answered by the graph alone:** where
  `archived` is true and nothing matched, the page is the graph's, empty and
  `lexical`, and nothing is embedded. The index holds no chunk of an archived
  resource ([SMELTER.md](./SMELTER.md#what-each-event-does)).
  *Held by `librarian/answers/tests/answers/search_cases.rs` and `librarian/search`.*
- **Otherwise the text is embedded once, and the vector index is asked for
  four times the page's limit of chunks.** Its hits are folded to one for
  each resource: the hit with the highest score, with that chunk's text.
  *Held by `librarian/answers/tests/answers/search_cases.rs`, and by `librarian/search`, for the one embedding and one hit for each resource.*
- **A search kept to an entity type asks the index for chunks of resources
  of that type alone.** A search that states `archived` as false is asked of
  it as one that states no `archived` is.
  *Held by `librarian/answers/tests/answers/search_cases.rs` and `librarian/search`.*
- **A resource is kept when its score is the semantic floor or more.** The
  kept are ordered by score, the highest first, and by nothing else. `total`
  is how many are kept. How the scores fell about the floor is logged, for
  whoever sets it (`text-scores`). *Held by `librarian/answers/tests/answers/search_cases.rs` and `librarian/search`, and by `librarian/answers/tests/answers/messages.rs`, for the line.*
- **The first `limit` of the kept are read back, each in turn, from the
  graph, and from the views where the graph has no such resource or fails.**
  One neither has, and one whose view cannot be read, is left out of the
  page, and the others are read. How many were read from their views is
  logged (`text-hits-from-views`). Each resource of the page carries
  its chunk's text as `content`, and the page is `semantic`, also where
  nothing is kept. *Held by `librarian/answers/tests/answers/search_cases.rs`, by `librarian/answers/tests/answers/messages.rs`, for the line, and by `librarian/search`, for the page and each chunk's text, and `librarian/barriers`, for a resource read from its view.*
- **Where the embedding or the index fails, the answer is the page with no
  resources, a total of 0, and `lexical`.** A search that found nothing does
  not become a failure: what failed is logged as a warning
  (`text-unanswered-by-meaning`). An index with no such collection fails the
  search.
  *Held by `librarian/answers/tests/answers/search_cases.rs` and `librarian/answers/tests/answers/text_search.rs`, by `librarian/answers/tests/answers/messages.rs`, for the line, and by `librarian/search`, for an embedding that fails and for an index that refuses the Librarian's token.*
- **Each resource of a lexical page is given a preview as `content`; a
  semantic page's `content` is left as it is.**
  *Held by `librarian/answers/tests/answers/search_cases.rs` and `librarian/answers/tests/answers/text_search.rs`, and by `librarian/search`.*
- **A preview is the first 200 code points of the resource's text, for a
  resource whose bytes are its text;** the bytes are read once, by the
  resource's id. A resource with no stored bytes, one whose text is derived,
  and one that has no text preview as the empty string, and no bytes are
  read. A resource whose bytes cannot be read, or are not the text they are
  served as, is given no `content`: that its text could not be read is not
  that it has none. It is logged as a warning (`preview-unread`), and the
  other resources keep theirs.
  *Held by `librarian/answers/tests/answers/search_cases.rs`, `librarian/answers/tests/answers/text_search.rs` and `librarian/answers/tests/answers/resource_text.rs`, by `librarian/answers/tests/answers/messages.rs`, for the line, and by `librarian/search`, for a text shorter than 200 code points and for a PDF.*
- **The reply carries the page's resources, `total`, the `offset` and the
  `limit` the search was made with, and `matchKind`,** and its principals
  are named ([Names](#names)). A resource made for a conversation is found as
  any other is, and its description says what it was made as (`madeAs`), from
  the graph and from its view alike, so that a reader tells a message from a
  document.
  *Held by `librarian/answers/tests/answers/text_search.rs` and `librarian/search`.*

## The knowledge graph

Both gathers build the graph around one resource, from the graph database and
the views, to a depth.
[`definitions/tables/librarian/knowledge_graph_cases.ml`](../definitions/tables/librarian/knowledge_graph_cases.ml)
states each build as what the stores answer and the graph that follows, or the
failure, and is the rule.

- **The first node is the resource. Then each of its connections is a node
  and an edge from the resource to it,** the edge's `type` `link`, with the
  connection's `bidirectional` flag.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`, and by `librarian/gather`, for the resource first and a resource a reference links to.*
- **Then each annotation elsewhere that refers to the resource:** its citing
  resource is a node, named and typed by its view, or named by its id and
  with no entity types where it has no view that can be read; the annotation
  is a node; an
  `annotation-of` edge runs from the annotation to its citing resource, and a
  `cites` edge from the annotation to the resource. An annotation that is on
  the resource itself is not a citation. A citing resource that is a node
  already, as one the resource links to is, keeps the name it has, and its
  view is not read for it.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`, and by `librarian/answers/tests/answers/resource_gather.rs`, for which views are read and for one that cannot be.*
- **Then each annotation on the resource is a node, with an `annotation-of`
  edge to the resource.**
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs` and `librarian/gather`.*
- **An annotation's node carries the whole annotation** as the graph holds it
  ([WEAVER.md](WEAVER.md#what-the-graph-holds)), with its motivation as its
  label and the entity types its tagging bodies state.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **What cites a resource is the annotations elsewhere that link to it, and no
  conversation.** A gather of a resource is the same whether or not a
  conversation refers to it, and one of a message does not reach the message
  before it. *Held by `librarian/gather`.*
- **A thing is a node once,** and keeps the name it was first given. Each
  connection has its edge all the same.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **A graph is built to a depth, 1 to 3: how many links out from the
  resource it reaches.** The rules above are the graph one link out, a depth
  of 1, and it comes first in the graph whatever the depth. A gather around
  an annotation builds to 1, and a gather around a resource to the `depth`
  it states.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`, `librarian/answers/tests/answers/annotation_gather.rs` and `librarian/answers/tests/answers/resource_gather.rs`, and by `librarian/gather`, for a chain of three resources at a depth of 1 and of 2.*
- **Each further link out starts from the resources the step before added,
  in the order they were added.** Each is asked for what it links to, and
  then for what cites it. What it links to is a resource node, named and
  typed by the description the graph database answers with the connection,
  and a `link` edge runs to it, with the connection's `bidirectional` flag.
  What cites it is a resource node, named and typed by its view, or named by
  its id where it has no view, and a `link` edge runs from it, with no
  `bidirectional` flag. So the graph's resource nodes are nearest first.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`, and by `librarian/gather`, for the edge from the second resource of a chain to the third.*
- **Only the resource the graph is built around has annotations as nodes.**
  The annotations on a resource further out, and those that cite it, are not
  read as nodes.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **Beyond the first link out, a link found twice is one edge, the first
  found.** Two resources that each link to the other have an edge each way,
  unless the first found says it goes both ways: that edge then stands for
  both. A link back to the resource the graph is built around adds no node
  and has its edge.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **A resource is asked once, and the resource the graph is built around is
  not asked again.** Nothing waits for a resource further out.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **A graph holds at most 500 nodes, resources and annotations together, and
  at most 1,000 edges.** Its schema states both
  ([`knowledge_graph.ml`](../definitions/schemas/components/schemas/knowledge_graph.ml)).
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **What is kept is what comes first in the order the rules above give:** the
  resource, its connections, the citations of it, the annotations on it, and
  then each link further out. The graph database answers annotations newest
  first
  ([`definitions/tables/graph/store_cases.ml`](../definitions/tables/graph/store_cases.ml)),
  so of the citations, and of the annotations on the resource, the newest are
  kept.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **Each thing is taken whole or not at all.** A connection is its edge, and
  the node of the resource at its other end. A citation is its annotation's
  node, its two edges and its citing resource's node. An annotation on the
  resource is its node and its edge. A link further out is its edge and the
  node of the resource it reached. A node the graph has already takes no
  room. One there is no room for, of nodes or of edges, is left out, and the
  next is taken where there is room for it.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **From the second link out on, a graph that holds 200 resource nodes or
  more takes no further one,** and a link to or from a resource it does not
  take is left out. The graph one link out has the first two bounds alone.
  *Held by `librarian/answers/tests/answers/graph_bounds.rs`, `librarian/answers/tests/answers/knowledge_graph_cases.rs` and `librarian/answers/tests/answers/resource_gather.rs`.*
- **A resource that is left out is asked nothing, and its view is not read.**
  *Held by `librarian/answers/tests/answers/graph_bounds.rs`, for its view, and `librarian/answers/tests/answers/knowledge_graph_cases.rs`, for what is asked.*
- **A graph that left anything out for want of room, under any of the three
  bounds, states `truncated` as true, and no other graph states it.** What the
  graph has already, as a link found twice is, is not left out for want of
  room.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs` and `librarian/answers/tests/answers/graph_bounds.rs`, and by `librarian/gather`, for a graph that is not.*
- **A resource neither the graph database nor the views hold is unknown:**
  the build fails at once, and nothing waits.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **A resource the views hold and the graph database does not is waited
  for** ([The waits](#the-waits)).
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs` and `librarian/barriers`.*

### The lists read off a graph

[`definitions/tables/librarian/derive_views_cases.ml`](../definitions/tables/librarian/derive_views_cases.ml)
states what is read off a knowledge graph for a main resource: what it is
connected to, what cites it, and the entity types of the other annotations on
it. The reference search reads the first two from the context it is given,
and the relationship prompt is made from all three. The Worker's generation
prompt reads all three through a reader of its own, held to the same table
but for a connection's `bidirectional` flag, which that prompt does not state.
The three are `KnowledgeGraphViews`, written in
[`knowledge_graph_views.ml`](../definitions/schemas/components/schemas/knowledge_graph_views.ml),
which no message carries: each reader derives them from the graph. Every SDK
reads them through its own code, and its runner of the table is
`sdk/typescript/core/src/__tests__/derive-views-cases.test.ts`, `sdk/ocaml/sdk/test/derive_views_cases.ml`, `sdk/swift/sdk/Tests/XynologTests/DeriveViewsCasesTests.swift`, `sdk/rust/sdk/tests/derive_views_cases.rs`, `sdk/kotlin/sdk/src/test/kotlin/xynolog/librarian/DeriveViewsTest.kt`, `sdk/haskell/sdk/test/DeriveViewsCases.hs`, `sdk/csharp/sdk/tests/Xynolog.Tests/DeriveViewsCasesTests.cs`, `sdk/go/api/knowledge_graph_views_test.go` and `sdk/python/sdk/tests/test_derive_views.py`.

- **A citation is a `cites` edge to the main resource from an annotation that
  an `annotation-of` edge places on a resource.** That resource cites the
  main resource, once however many of its annotations do.
  *Held by `librarian/answers/tests/answers/derive_views_cases.rs` and each SDK's runner of the table.*
- **A connection is any other edge whose source is the main resource,**
  whatever its type, with the name and entity types of its target's node and
  the edge's `bidirectional` flag, which is false where the edge states none.
  *Held by `librarian/answers/tests/answers/derive_views_cases.rs` and each SDK's runner of the table.*
- **The sibling entity types are those of the annotation nodes on the main
  resource, but for the focal annotation,** each once.
  *Held by `librarian/answers/tests/answers/derive_views_cases.rs` and each SDK's runner of the table.*

## The waits

A gather reads stores that are written after the record, and texts that are
added after the content they are read from. It waits for each, within a
bound, and nothing else it does waits.

- **It keeps, for each resource, the highest sequence number `weave:applied`
  has signalled, and the last decision `smelt:settled` has signalled.** What
  it keeps is forgotten when it stops. An entry more than five minutes old
  may be forgotten before that, as another signal is noted, and every signal
  of a resource makes its entry new, one that states nothing new among them.
  A Librarian that hears no signal forgets nothing: it holds no more than it
  did, and what it holds still answers a wait.
  *Held by `librarian/answers/tests/answers/progress.rs`.*
- **The wait for the graph.** When the views hold a resource and the graph
  database does not, the build waits at most 500 milliseconds for
  `weave:applied` to reach the sequence number the resource's view states,
  and reads the graph again when it does. If the graph still does not hold
  the resource, or the signal did not come, it reads again after 25 more
  milliseconds, then after 50, 100 and 200 more, and the first read that
  holds the resource ends the wait: 875 milliseconds at most.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`.*
- **A graph that never comes to hold the resource fails the gather,** with a
  message that says the graph is behind the views and that the resource is
  not missing. It is logged as a warning (`graph-behind`) and counted
  (`xynolog.gather.degraded`, `projection` `graph`).
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`, by `librarian/answers/tests/answers/messages.rs`, for the line, and by `librarian/barriers`, for the failure and its message.*
- **The wait for a text that is derived.** Where a resource whose text is
  derived has no text read from its display's bytes yet (`not-yet`), whoever
  reads it, a gather or an annotation's summary, waits for `smelt:settled` to
  state a decision of exactly those bytes, and then reads the text again,
  once: the Smelter says so when the text is there, whoever added it
  ([SMELTER.md](./SMELTER.md#the-anchored-text)). A decision the Librarian
  already keeps ends the wait at once. Nothing waits for a resource that is
  archived, or for one whose description states no checksum: the Smelter
  decides nothing of them. A text that does not come in time is a text that is
  not there.
  *Held by `librarian/answers/tests/answers/resource_text.rs`, and by `librarian/barriers`, for a PDF that was just added and for an archived one.*
- **All that one request waits for the Smelter, for its texts and for the
  index together, is the settle bound at most.** So a gather of many resources
  whose texts are not there waits no longer than a gather of one.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`.*
- **The wait for the index, which only a gather of a resource makes, and
  only for bytes the Smelter has decided nothing of yet.** When the index
  answers no match for the resource, nothing waits for a resource whose
  description states no checksum, for one of a media type that has no text,
  or for one that is archived: the Smelter keeps none of them in the index.
  Otherwise the index is asked what it holds of the resource. Points of the
  bytes the description states are a resource that is indexed and that
  nothing is like: nothing waits. Where it holds no point of the resource, it
  is asked what it remembers of a skip of it
  ([SMELTER.md](./SMELTER.md#what-it-decides)): a skip of the bytes the
  description states is a resource that will have none, and nothing waits.
  Otherwise the gather waits, for the settle bound at most, for
  `smelt:settled` to state a decision of exactly that checksum. A decision it
  already keeps ends the wait at once. On `indexed` it asks the index again;
  on `skipped` it does not. So whether a gather waits does not depend on what
  the Librarian has heard: one that has just started waits for no bytes that
  were decided before it did.
  *Held by `librarian/answers/tests/answers/resource_gather.rs` and `librarian/answers/tests/answers/progress.rs`, and by `librarian/barriers`, for a resource the Smelter then indexes, for one it skips, and, asked of a Librarian that has heard no decision, for an indexed resource, an image, a text of white space alone and an archived text.*
- **An index that does not settle within the bound leaves the context
  without `semanticContext`, and the gather is answered.** It is logged as a
  warning (`index-unsettled`) and counted (`xynolog.gather.degraded`,
  `projection` `vectors`).
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, by `librarian/answers/tests/answers/messages.rs`, for the line, and by `librarian/barriers`, for the answer and the warning.*
- **The counter has five values of `projection`:** `graph`, a graph that
  did not come to hold the resource; `vectors`, an index that failed or did
  not settle in time; and three for what a model failed to give:
  `suggestions`, the summary and suggestions of a resource; `summary`, the
  summary of the resource an annotation links to; and `relationship`, the
  relationship sentence
  ([What a failed read does](#what-a-failed-read-does)). A gather is counted
  once for each it went without.
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs`, for a graph that stayed behind, `librarian/answers/tests/answers/resource_gather.rs` and `librarian/answers/tests/answers/annotation_gather.rs`, for the others, `librarian/answers/tests/answers/projections.rs`, for how each is counted, and by `librarian/telemetry`, for each value arriving.*
- **A wait that fails in any way but running out fails the gather.**
  *Held by `librarian/answers/tests/answers/knowledge_graph_cases.rs` and `librarian/answers/tests/answers/resource_gather.rs`.*

## Gathering around an annotation

`gather:requested` names an annotation and its resource, and may state
`includeSourceContext` and `includeTargetContext`, each true where it is not
stated, and `contextWindow`, 1,000 where it is not stated. The answer is a
`GatheredContext` whose focus is the annotation. The reads are made in the
order of the rules below.

- **A `contextWindow` less than 100 or more than 5,000 fails the gather,**
  and nothing is read. The schema of the request states the same bounds, so
  a gateway refuses such a request before a Librarian is asked.
  *Held by `librarian/answers/tests/answers/window_cases.rs` and `librarian/answers/tests/answers/annotation_gather.rs`, by `gateway/emit`, and by `librarian/gather`, for a window of 99 and one of 5,001, and no model asked.*
- **The resource's view is read, and the annotation is found in it by its
  id.** A resource with no view, an annotation the view does not hold, and an
  annotation whose target names another resource each fail the gather.
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, and by `librarian/gather`, for an annotation the view does not hold and for one on another resource.*
- **Where the annotation's body links to a resource, that resource's view is
  read,** and its description is the focus's `targetResource`. A link to a
  resource with no view, or with one that cannot be read, gives none.
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, and by `librarian/gather`, for a link to a resource that has a view.*
- **The selected text is cut from the resource's text,** when
  `includeSourceContext` is true. A resource with no stored bytes fails the
  gather. A resource whose text is not there, a PDF that has no anchored text
  once the wait for one is over ([The waits](#the-waits)), one whose anchored
  text says why there is none, or a media type with none, gives no selected
  text, and the gather goes on.
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, and by `librarian/gather`, for a text that is there, with and without the option.*
- **A resource's text is its bytes decoded, read from the Archivist, where
  its media type says its bytes are its text; its anchored text, where its
  text is derived; and nothing where the media type has no text**
  ([`definitions/tables/media_types/registry.ml`](../definitions/tables/media_types/registry.ml)).
  A read of either that fails fails the gather.
  *Held by `librarian/answers/tests/answers/resource_text.rs`, and by `librarian/gather`, for a text and for a PDF.*
- **The cut is the selection, and `contextWindow` of text before it and after
  it, counted in Unicode code points,** as
  [`definitions/tables/librarian/window_cases.ml`](../definitions/tables/librarian/window_cases.ml) states.
  The selection is where the target's first position selector says, wherever
  among its selectors that is: from its `start` to its `end`. A target with
  none is placed by its first quote selector, whose `exact` words are found
  in the text as every SDK finds a quote
  ([`definitions/tables/annotations/reconcile_cases.ml`](../definitions/tables/annotations/reconcile_cases.ml)):
  where the text has them more than once, at the place the selector's
  `prefix` and `suffix` fit; and where it does not have them as written,
  where a looser search finds them. Words the text has nowhere, a target
  with no selector, and a selector of another kind give no selected text,
  and the gather goes on. An annotation's summary places an annotation by
  the same rule.
  *Held by `librarian/answers/tests/answers/window_cases.rs`, and by `librarian/gather`, for a window of 100 and for none stated.*
- **The linked resource's text is read, when `includeTargetContext` is true
  and it has stored bytes,** and, where the text has anything in it, the
  focus's `targetContext` is the start of
  that text, twice `contextWindow` code points long, with a summary of the resource from
  the Gatherer's model (the resource-summary prompt). A model that fails
  leaves `targetContext` with the text and no summary, and the gather goes
  on, counted (`projection` `summary`).
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, and by `librarian/gather`, for the option, a text shorter than that, a PDF's text, the summary, and a model that fails on it.*
- **The knowledge graph of the resource is built, one link out**
  ([The knowledge graph](#the-knowledge-graph)), and is the context's
  `graph`. A build that fails fails the gather.
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, and by `librarian/gather`, for the graph.*
- **`metadata.entityTypes` are those the annotation's tagging bodies state,
  in their order, and the first 100 of them where they state more.**
  `metadata.language` is the resource's, and `metadata.resourceType` is
  `document`.
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, and by `librarian/gather`, for the entity types.*
- **The graph database is asked how many resources carry each entity type,
  and `metadata.entityTypeFrequencies` is its answer for each of
  `metadata.entityTypes`, and for no other.** One that no resource carries is
  not named. A read that fails fails the gather.
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, and by `librarian/gather`, for the frequencies.*
- **Where a selection was cut, the Gatherer's model is asked for the
  relationship sentence** (the relationship prompt), made from the passage
  and the lists read off the graph. A model that fails leaves the context
  without `inferredRelationshipSummary`, and the gather goes on, counted
  (`projection` `relationship`).
  *Held by `librarian/answers/tests/answers/annotation_gather.rs` and `librarian/gather`.*
- **Where the selected text is not empty, it is embedded, and the vector
  index is asked for at most 10 annotations that score 0.5 or more and are
  on another resource.** Each is named by its resource's view, and one whose
  resource has no view, a view that cannot be read, or a view that states an
  empty name, is left out. The matches are `semanticContext`, which is
  absent where there are none, and states no `excludedEntityTypes`: this
  gather excludes none. An embedding or an index that fails here
  leaves the context without it, and the gather goes on, counted
  (`projection` `vectors`). An index with no such collection fails the
  gather.
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, and by `librarian/gather`, for the one embedding, a match on another resource with its name, and none from the annotation's own.*

## Gathering around a resource

`gather:resource-requested` names a resource and states `depth`,
`maxResources`, which is 1 to 200 by the request's schema, `includeContent`
and `includeSummary`, and may state `excludeEntityTypes`. The answer is a
`GatheredContext` whose focus is the resource. The reads are made in the
order of the rules below.

- **A `depth` less than 1 or more than 3 fails the gather,** and nothing is
  read. The schema of the request states the same bounds, so a gateway
  refuses such a request before a Librarian is asked.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, and by `librarian/gather`, for a depth of 4.*
- **The resource's view is read.** A resource with no view fails the gather.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, `librarian/gather` and `librarian/barriers`.*
- **The resource's text is read when `includeContent` or `includeSummary`
  is true.** It is the focus's `content.main` where it is not empty and
  `includeContent` is true. The focus states `content` whenever
  `includeContent` is true, and not otherwise.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, and by `librarian/gather`, for a text, for a PDF, and for a summary asked for without the texts.*
- **The knowledge graph of the resource is built, `depth` links out**
  ([The knowledge graph](#the-knowledge-graph)), and is the context's
  `graph`. A build that fails fails the gather.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, and by `librarian/gather`, for the graph at a depth of 1 and of 2, and `librarian/barriers`, for a build that fails.*
- **The related resources are the first `maxResources` less one of the
  graph's resource nodes, but for the resource itself,** which are the
  nearest to it. The view of each is
  read, and one with no view, or with one that cannot be read, is passed by.
  When `includeContent` is true the
  text of each is read, and `content.related` holds each text that is not
  empty, by resource id. A read of bytes that fails fails the gather.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, and by `librarian/gather`, for how many are read and what is held of each.*
- **When `includeSummary` is true and the resource's text is not empty, the
  Gatherer's model is asked:** first for a
  summary (the resource-summary prompt), then for suggestions (the
  reference-suggestions prompt, with the resource's name and its first
  entity type). They are the focus's `summary` and `suggestedReferences`.
  Where `includeSummary` is false the model is asked nothing.
  *Held by `librarian/answers/tests/answers/resource_gather.rs` and `librarian/gather`.*
- **The suggestions are asked for as elements, and read as
  [`definitions/tables/librarian/reply_cases.ml`](../definitions/tables/librarian/reply_cases.ml) states:**
  an array whose every element the provider holds to a schema, one
  suggestion as `suggestion`. The first three that have anything in them
  are read, each without the white space at its two ends. A reply that gives
  none leaves the focus with no `suggestedReferences`, and with its summary:
  an empty list is never answered. A reply that is no array, or is cut off
  at the token limit, is a model that fails.
  *Held by `librarian/answers/tests/answers/reply_cases.rs` and `librarian/answers/tests/answers/resource_gather.rs`, and by `librarian/gather`, for a reply of two suggestions.*
- **A model that fails at either leaves the context with neither, and the
  gather is answered.** It is logged as a warning and counted
  (`xynolog.gather.degraded`, `projection` `suggestions`).
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, and by `librarian/gather`, for the answer.*
- **The vector index is asked for what is like the resource:** at most
  `maxResources` passages of other resources that score 0.5 or more against
  the resource's own stored vectors, without those of the entity types the
  request excludes. Nothing is embedded. Where the index answers no match
  and does not hold the resource's bytes yet, the gather waits for the index
  ([The waits](#the-waits)).
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, `librarian/gather` and `librarian/barriers`.*
- **Each match is named by its resource's view, and one whose resource has
  no view, a view that cannot be read, or a view that states an empty name,
  is left out.** The matches
  are `semanticContext`, with the entity types that were excluded where any
  were; it is absent where there are no matches.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`, by `librarian/answers/tests/answers/annotation_gather.rs`, for each that is left out, and by `librarian/gather`, for the names and the excluded entity types, and `librarian/barriers`, for none.*
- **An index that fails leaves the context without `semanticContext`, and
  the gather is answered.** It is logged as a warning and counted
  (`xynolog.gather.degraded`, `projection` `vectors`), and nothing waits. An
  index with no such collection fails the gather.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`.*
- **`metadata` states the resource's language and `resourceType`
  `document`,** and no entity types. The language is the one the resource's
  display states, and `metadata` states none where that states none.
  *Held by `librarian/answers/tests/answers/resource_gather.rs`.*

## An annotation's summary

`gather:summary-requested` names an annotation and its resource.

- **The resource's view is read, once, and the annotation found in it. Then
  the resource's text is read.** A resource with no view, an annotation the
  view does not hold, an annotation whose target names another resource, a
  text that is not there, and a target that nothing places in the text each
  fail the request.
  *Held by `librarian/answers/tests/answers/summary.rs` and `librarian/answers/tests/answers/window_cases.rs`, and by `librarian/gather`, for an annotation the view does not hold.*
- **The text is cut around what the annotation selects, 200 code points on
  each side,** by the rule a gather places an annotation by
  ([Gathering around an annotation](#gathering-around-an-annotation)), as
  [`definitions/tables/librarian/window_cases.ml`](../definitions/tables/librarian/window_cases.ml) states.
  *Held by `librarian/answers/tests/answers/window_cases.rs`.*
- **The Gatherer's model is asked for the summary** (the annotation-summary
  prompt). A model that fails fails the request.
  *Held by `librarian/answers/tests/answers/summary.rs`, and by `librarian/gather`, for the one prompt and the model it is sent to.*
- **The answer is the `summary`; `relevantFields`, with the resource's id,
  its name and the annotation's entity types; and `context`:** the last 200 code
  points of the text before the selection, the selection, and the first 200
  of the text after it.
  *Held by `librarian/answers/tests/answers/summary.rs` and `librarian/gather`.*

## What refers to a resource

`gather:referenced-by-requested` names a resource, and may carry an `offset`
and a `limit`. It may name a `motivation`, which is one an annotation can
have: the schema of the request states which those are, and a gateway refuses
any other word, the empty text among them.

- **A `limit` is 1 to 100, and an `offset` is 0 or more.** The schema of the
  request states the bounds, so a gateway refuses a request outside them
  before a Librarian is asked.
  *Held by `gateway/emit`.*
- **The resource's view is read first, and a resource with no view fails
  the request.** A resource nobody made is no resource nothing refers to.
  *Held by `librarian/answers/tests/answers/referenced_by.rs` and `librarian/search`.*
- **The graph database is asked for what refers to the resource from
  elsewhere:** the annotations of that motivation where one is named, and,
  where none is, every annotation that links to it and every conversation it
  is a message of or a text given in. A conversation has no motivation, so a
  request that names one is answered with annotations alone. What is asked for is logged, for whoever reads the log
  closely (`citations-sought`). A graph that fails fails the request.
  *Held by `librarian/answers/tests/answers/referenced_by.rs`, by `librarian/answers/tests/answers/messages.rs`, for the line, and by `librarian/search`, for the annotations, the conversations and the motivation, and `gateway/emit`, for a word that is no motivation.*
- **The page is the `limit` of them, 50 where none is given, that follow the
  first `offset`, 0 where none is given, in the graph's order:** both kinds
  in one, newest first, an annotation by when it was made and a conversation
  by when it began, and by id where two are of one moment
  ([`definitions/tables/graph/store_cases.ml`](../definitions/tables/graph/store_cases.ml)),
  so that pages neither repeat nor drop an entry while none is added or
  taken away.
  *Held by `librarian/answers/tests/answers/referenced_by.rs` and `librarian/search`.*
- **Each resource the page's annotations are on is read once, from the
  graph, and from the views where the graph has none or its read fails.** A
  resource whose view cannot be read is one nobody holds. One described from
  its view is logged (`citing-from-view`), and so, as a warning, is one nobody
  holds (`citing-undescribed`).
  *Held by `librarian/answers/tests/answers/referenced_by.rs`, `librarian/answers/tests/answers/grace.rs` and `librarian/answers/tests/answers/messages.rs`.*
- **What the page's conversations are called is asked of the Archivist, once
  for the page** (`browse:conversations-requested`, naming them), and nothing
  is asked where it has none. One the Archivist does not answer has an entry
  that states no `title`, and so has each where the read fails, which is
  logged as a warning (`conversations-untitled`).
  *Held by `librarian/answers/tests/answers/referenced_by.rs`, by `librarian/answers/tests/answers/messages.rs`, for the line, and by `librarian/search`, for a title.*
- **The reply carries the page as `referencedBy`; `total`, how many
  annotations and conversations the graph answered in all; and the `offset` and the `limit` the
  page was made with.**
  *Held by `librarian/answers/tests/answers/referenced_by.rs` and `librarian/search`.*
- **The page has one entry for each annotation and each conversation, in the
  graph's order, and `kind` says which it is.** A conversation's states its
  `conversationId` and its `title`; it is one entry, however many of its turns
  and runs refer to the resource. An annotation's states its
  `id`; `resourceName`, the name of the resource it is on; and `target`, with
  that resource as `source` and, as `selector.exact`, the words its quote
  selector states, or the empty string where it has none. An entry states no
  `resourceName` where nobody holds a description of its resource, and where
  the name is empty: no name is made up for it.
  *Held by `librarian/answers/tests/answers/referenced_by.rs`, and by `librarian/search`, for an entry.*

## Limits

- **`match:limits-requested` is answered with the limits of the Matcher's
  engine, and `gather:limits-requested` with those of the Gatherer's:** a list
  of one item, the `engine` and its `limits`: `contextTokens`,
  `maxOutputTokens` and, where it is known, `acceptsTemperature`.
  *Held by `librarian/answers/tests/answers/librarian.rs`, `images/packages/rust/inference/tests/limits_report.rs` and `librarian/search`.*
- **A provider that has not said within `inferenceLimitsTimeoutMs`
  ([`definitions/tables/client/timing.ml`](../definitions/tables/client/timing.ml)),
  or that fails, leaves the list empty, and the request is still answered on
  its result channel.** A later request states the limits once the provider has
  said them. It logs each engine it leaves out, and an answer it cannot send,
  as a Worker service does: `limits-late`, `limits-unlearned`, `limits-missed`
  and `limits-unsent` of
  [`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml)'s
  `logged`.
  *Held by `images/packages/rust/inference/tests/limits_report.rs`, and by `librarian/search`, for an answer within 5 seconds.*

## Names

No stored thing carries a principal's name. The Archivist keeps what the
knowledge base calls each principal, a person or an agent, in the profiles
projection, and answers the profiles of the principals a reader names
(`browse:profiles-requested`).

- **The replies to a reference search and to a text search have their
  principals named:** every object whose `@type` is `Person` or `Software`,
  wherever in the reply it is, and whose `@id` the projection holds, has its
  `name` set to the name stated there, in place of any it carried. A
  principal whose `@id` the projection does not hold is left as it is,
  whatever text the `@id` is. Nothing else of the reply changes, as
  [`definitions/tables/principals/naming_cases.ml`](../definitions/tables/principals/naming_cases.ml) states.
  *Held by `librarian/answers/tests/answers/naming.rs`, `librarian/answers/tests/answers/reference_search.rs` and `librarian/answers/tests/answers/text_search.rs`, and by `librarian/search`, for a text search's lexical page, its semantic one, and a candidate of a reference.*
- **The principals are asked for once for each reply, by the DIDs it
  mentions,** and a reply that mentions no one asks nothing. A principal the
  projection holds no profile of is not named.
  *Held by `librarian/answers/tests/answers/naming.rs` and `librarian/answers/tests/answers/record.rs`.*
- **A projection that cannot be read is logged as a warning
  (`profiles-unread`), and the reply is sent with no one named.**
  *Held by `librarian/answers/tests/answers/naming.rs`, `librarian/answers/tests/answers/text_search.rs` and `librarian/answers/tests/answers/messages.rs`.*
- **The replies to the two gathers, to a summary, to what refers to a
  resource and to the two limits requests are not named here:** what refers
  to a resource names no principal. The annotation and the resources of a
  gather's focus are as the Archivist answers them, which has named their
  principals already, and the annotations among its graph's nodes are as the
  graph holds them ([WEAVER.md](WEAVER.md#what-the-graph-holds)), with no
  person named.
  *Held by `librarian/gather`, for the annotation and the resources of a gather's focus.*

## What a failed read does

Each operation makes several reads, and each read can fail. One rule decides
what a failure does: **a read the answer cannot be made without fails the
request; a read that only adds to the answer leaves the answer without that
part, and says so.** The sections above state each case where it arises.
This one states them together.

- **A request fails, on its failure channel, with what failed, when it
  cannot read what the answer is about or is made of:** the view of the
  resource it names; the bytes of a text it was asked for; the graph, in a
  listing, in the build of a knowledge graph, in a count of entity types and
  in a list of what refers to a resource; and the model, in an annotation's
  summary, which is nothing but what the model says.
  *Held by `librarian/answers/tests/answers/annotation_gather.rs`, `librarian/answers/tests/answers/resource_gather.rs`, `librarian/answers/tests/answers/summary.rs`, `librarian/answers/tests/answers/referenced_by.rs`, `librarian/answers/tests/answers/score_cases.rs`, `librarian/answers/tests/answers/reference_search.rs` and `librarian/answers/tests/answers/search_cases.rs`.*
- **A gather that goes without a part is answered, logged as a warning and
  counted** on `xynolog.gather.degraded`, by what it went without
  ([The waits](#the-waits)).
  *Held by `librarian/answers/tests/answers/annotation_gather.rs` and `librarian/answers/tests/answers/resource_gather.rs`.*
- **A search that goes without a source is answered, logged as a warning and
  counted** on `xynolog.search.degraded`, by the `source` it went without:
  `vectors`, where the embedding or the index failed, and `scores`, where the
  model of a reference search did. A search is counted once for each.
  *Held by `librarian/answers/tests/answers/score_cases.rs`, `librarian/answers/tests/answers/reference_search.rs` and `librarian/answers/tests/answers/search_cases.rs`, by `librarian/answers/tests/answers/messages.rs`, for the three lines, and by `librarian/telemetry`, for each value arriving.*
- **A view that only adds to an answer, and cannot be read, is passed over
  with a warning that names its resource (`view-unread`):** one candidate of
  a search, one hit of a page, one related resource, one similar passage, the
  name of a citing resource, the resource an annotation links to. A view that is not
  there is no failure, and nothing is logged of it.
  *Held by `librarian/answers/tests/answers/grace.rs`, `librarian/answers/tests/answers/reference_search.rs`, `librarian/answers/tests/answers/annotation_gather.rs`, `librarian/answers/tests/answers/resource_gather.rs` and `librarian/answers/tests/answers/referenced_by.rs`, and by `librarian/answers/tests/answers/messages.rs`, for the line.*
- **A file that is there and is no view is never taken for a view that is
  not there.** It is a failure that names the file: of the request, for the
  view the answer is about, and a warning, for one that only adds.
  *Held by `librarian/answers/tests/answers/record.rs` and `librarian/answers/tests/answers/grace.rs`.*
- **An index with no such collection fails every request that asks it,**
  where an index that fails in any other way does not: nobody has started
  the index, and that is no empty answer.
  *Held by `librarian/answers/tests/answers/reference_search.rs`, `librarian/answers/tests/answers/text_search.rs`, `librarian/answers/tests/answers/annotation_gather.rs` and `librarian/answers/tests/answers/resource_gather.rs`.*

| Operation | Read | When it fails |
|---|---|---|
| reference search | the listing by name, the listing by entity type | the search fails |
| | the embedding of the term, the vector index | answered from the other sources; logged (`search-without-vectors`), counted `vectors` |
| | a candidate's description: the graph | read from its view |
| | a candidate's description: its view | that candidate is left out; logged |
| | the model | answered with the scores as they were; logged (`search-without-scores`), counted `scores` |
| text search | the listing | the search fails |
| | the embedding, the vector index | the empty `lexical` page; logged, counted `vectors` |
| | a hit's description: the graph | read from its view |
| | a hit's description: its view | that hit is left out; logged |
| | a preview's bytes | that resource has no `content`; logged |
| | the people the reply names | no one is named; logged |
| gather around an annotation | the resource's view | the gather fails |
| | the linked resource's view | no `targetResource`; logged |
| | the resource's text, the linked resource's text | the gather fails |
| | the model, for the linked resource's summary | `targetContext` without `summary`; counted `summary` |
| | the graph: the build, the counts of entity types | the gather fails; a graph behind its view is counted `graph` |
| | a citing resource's view | the node is named by its id; logged |
| | the model, for the relationship sentence | no `inferredRelationshipSummary`; counted `relationship` |
| | the embedding of the selection, the vector index | no `semanticContext`; counted `vectors` |
| | a similar annotation's view | that match is left out; logged |
| gather around a resource | the resource's view | the gather fails |
| | the resource's text, a related resource's text | the gather fails |
| | the graph | as around an annotation |
| | a related resource's view | that resource is left out; logged |
| | the model, for the summary and the suggestions | neither; counted `suggestions` |
| | the vector index, and the Smelter's decision when it does not come in time | no `semanticContext`; counted `vectors` |
| | a similar passage's view | that match is left out; logged |
| an annotation's summary | a view, the text, the model | the request fails |
| what refers to a resource | the resource's view, the graph's list | the request fails |
| | a citing resource's description: the graph | read from its view; logged |
| | a citing resource's description: its view | its entry states no name; logged |
| | what its conversations are called | no conversation's entry states a title; logged |
| limits | the provider | left out of the list |

In every row, a vector index with no such collection fails the request.

## The prompts

A Librarian sends a model five prompts.
[`definitions/tables/librarian/prompt_cases.ml`](../definitions/tables/librarian/prompt_cases.ml) states what
each is made from and its text to the last character, and is the rule. Two
of them, `score` and `reference-suggestions`, are asked for elements, an
array a provider holds to a schema the table states; the other three are
asked for text.

- **Each prompt's text is the table's,** made from what the table says it is
  made from. *Held by `librarian/answers/tests/answers/prompt_cases.rs`.*
- **The schema a provider holds each element to is sent as
  [`definitions/tables/librarian/answer_formats.ml`](../definitions/tables/librarian/answer_formats.ml) states
  it,** in the row named by its prompt: the schema `definitions/tables/librarian/prompt_cases.ml`'s
  `elements` names for it, without its `$schema` and `$id`. A provider is
  handed the schema's body and nothing that names it. *Held by
  `librarian/answers/tests/answers/prompt_cases.rs`.*
- **Each is sent with a token limit and a temperature of its own:**

  | Prompt | Asked by | Token limit | Temperature |
  |---|---|---|---|
  | `score` | the Matcher's model, in a reference search | 400 | 0.1 |
  | `relationship` | the Gatherer's model, in a gather around an annotation | 150 | 0.3 |
  | `resource-summary` | the Gatherer's model, in either gather | 150 | 0.5 |
  | `reference-suggestions` | the Gatherer's model, in a gather around a resource | 200 | 0.8 |
  | `annotation-summary` | the Gatherer's model, for an annotation's summary | 500 | 0.5 |

  *Held by `librarian/answers/tests/answers/prompt_cases.rs`.*
- **A model whose `acceptsTemperature` is `false`, as every Anthropic model's
  is, is sent no temperature,** and neither is a model of `google`, `openai`
  or `together` whose `acceptsTemperature` is not stated. *Held by the
  inference drivers' own tests, in `images/packages/rust/inference-drivers/tests/`,
  and by the `requests` of
  [`definitions/tables/inference/driver_cases.ml`](../definitions/tables/inference/driver_cases.ml).*
- **What a provider is asked, what is made of its answer, and when it is asked
  again, are a Worker service's:** [WORKER-SERVICE M5 to
  M8](./WORKER-SERVICE.md#limits), [D20 and D23 to
  D27](./WORKER-SERVICE.md#the-request), [F10 to F12 and
  F15](./WORKER-SERVICE.md#failures), and the lines it logs,
  [O2](./WORKER-SERVICE.md#output). *Held as each is there.*
- **What a prompt may be given is bounded:** the score prompt lists at most
  twenty candidates and names at most five connected resources; the
  relationship prompt names at most ten connected resources, five citing
  resources and ten sibling entity types; the resource-summary prompt has at
  most the first 2,000 of the resource's text; the reference-suggestions
  prompt at most the first 500 of a stub; and the annotation-summary prompt
  the last 200 before the passage and the first 200 after it. A cut of a
  text counts Unicode code points, and splits no character.
  *Held by `librarian/answers/tests/answers/prompt_cases.rs`.*
- **A prompt and token limit an Ollama model's `contextTokens` cannot hold
  together is not sent:** the driver refuses it as it refuses a yield job's
  ([WORKER-SERVICE.md Y2](./WORKER-SERVICE.md#generation)), in the words of the
  row `over-window` of
  [`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml),
  and the model is read as failed ([What a failed read does](#what-a-failed-read-does)).
  *Held by `images/packages/rust/inference-drivers/tests/ollama/requests.rs`, for the refusal.*

## Order

A Librarian takes every frame of its stream as it is delivered, in the order
of delivery. It begins each request at once, gives it a place to wait, or
says it is busy, and takes the next.

- **Each of the six requests that read a store has places of its own:** as
  many are answered at once, and as many more wait, as
  [`definitions/tables/librarian/places.ml`](../definitions/tables/librarian/places.ml)
  states. One that waits is begun when one before it ends, in the order they
  arrived. So one slow request holds up no other while there is a place, and
  requests of one kind hold up none of another.
  *Held by `librarian/answers/tests/answers/places.rs`, and by `librarian/search`, for a reference search answered while another waits for its model.*
- **A request that arrives when no more may wait is refused at once,** on its
  failure channel, in the words `failures` states as `busy` in
  [`definitions/tables/librarian/messages.ml`](../definitions/tables/librarian/messages.ml).
  No store and no model is asked for it, and whoever asked may ask again.
  *Held by `librarian/answers/tests/answers/places.rs`, `librarian/answers/tests/answers/librarian.rs` and `librarian/gather`.*
- **Gathers around the annotations of one resource are handled one at a time,
  in the order they arrive, and so are gathers around one resource.** One
  that waits for an earlier one of its resource is one of those that wait,
  and one behind it that waits for none is begun before it. Gathers of
  different resources are handled together, and a gather around a resource
  and one around an annotation on it are too.
  *Held by `librarian/answers/tests/answers/places.rs` and `librarian/answers/tests/answers/librarian.rs`, and by `librarian/gather`, for gathers around annotations, of one resource and of two.*
- **Each actor asks its model for no more at once than the client of its
  provider says to ask:** one generation at a time of an Ollama model, whose
  speed is its hardware's, so that more at once only wait there. A generation
  that waits is begun in the order it was asked for, whatever request it is
  for. Two actors of one model each keep to it on their own.
  *Held by `librarian/answers/tests/answers/asked.rs` and `librarian/gather`.*
- **A request for limits has no place and waits for none.** It reads no store
  and makes no generation, and is answered while every place is taken.
  *Held by `librarian/answers/tests/answers/librarian.rs`.*
- **A signal is noted the moment it is delivered, and waits behind no
  request,** so a gather that is waiting for one is woken while it is in
  hand. *Held by `librarian/answers/tests/answers/librarian.rs`.*
- **A request that fails is answered on its failure channel, and the
  requests after it are handled.**
  *Held by `librarian/answers/tests/answers/librarian.rs`.*
- **A reply that cannot be sent is told to whoever asked, on the failure
  channel,** in the words `unsent` states as `not-sent` in
  [`definitions/tables/archivist/messages.ml`](../definitions/tables/archivist/messages.ml),
  and is logged (`reply-unsent`). A failure that cannot be sent either is
  logged (`failure-unsent`), and whoever asked is left to the end of its own
  wait. Neither ends anything else the Librarian does.
  *Held by `librarian/answers/tests/answers/librarian.rs`, and by `librarian/answers/tests/answers/messages.rs`, for the two lines.*

## Boot

A Librarian starts in this order: it reads its document, its service account
and each secret its document names; asks whether each actor's model holds a
reply to a schema; signs in; asks the knowledge base which
it is, on a stream that names no request; reaches the graph database, then
the vector index; opens its stream on the bus and begins to take requests;
opens its health port.

- **Everything it is started with is read before anything is dialled:** the
  document first, then the service account, then the graph database's
  password, the embedding provider's key, the vector index's token, the
  Matcher's key and the Gatherer's. A Librarian that cannot start on one of
  them says so in one line on its standard error, which begins `[fatal] `,
  and writes nothing else. *Held by `librarian/tests/boot.rs`.*
- **It refuses to start on a model that holds no reply to a schema.** Each
  actor asks its model for elements a provider holds to a schema
  ([The prompts](#the-prompts)), and no request of a model that cannot would
  ever be answered. So before it signs in it asks of both models at once, and
  makes no generation to do it. Where a provider says that its model does not,
  or does not say that it does, it refuses to start (`schema-unheld`). Where a
  provider fails to say, or has not said within
  [`inferenceSchemaTimeoutMs`](../definitions/tables/client/timing.ml), it
  logs a warning (`schema-unanswered`) and starts: a provider that is down is
  no reason to answer nothing. What each provider says, and which are sent no
  request for it, is the driver's
  ([WORKER-SERVICE.md](./WORKER-SERVICE.md#the-request)).
  *Held by `librarian/answers/tests/answers/schemas.rs`, `librarian/tests/boot.rs`, for a refusal before it signs in, and `librarian/boot`.*
- **It signs in once, and gives up when the gateway does not answer.** It
  exits with a status other than 0, having said which address did not
  answer. Starting it again is left to whatever supervises it.
  *Held by `librarian/boot`; that it signs in once is held by no case.*
- **It serves the knowledge base its document names, and no other.** Before
  it reaches the graph database it asks the knowledge base which it is
  (`browse:kb-requested`, which the Archivist answers from the committed
  `.xynolog/config.yaml`), and asks again while nothing answers there
  (`bus.peer-unavailable`). It asks on a stream of its own, which names that
  request's replies and no request it answers, and closes it before it
  reaches the graph database. A request reaches every stream that names its
  channel, and fails at once only where it reaches none
  ([TRANSPORT-HTTP.md § POST /bus/emit](./TRANSPORT-HTTP.md#post-busemit)):
  no request reaches a Librarian before it can answer one. Where the answer
  names another domain than its document does, it refuses to start, naming
  both knowledge bases by their DIDs; where it is a failure, it refuses to
  start saying what failed. Either way it exits with a status other than 0
  having reached neither the graph database nor the vector index. Told to
  stop while it asks, it exits with status 0.
  *Held by `images/packages/rust/service/tests/knowledge_base.rs`, `librarian/tests/boot.rs`, for the stream it asks on, the order and its being told to stop while it asks, and `librarian/boot`.*
- **A knowledge base that answers with the domain its document names is
  confirmed, and it says so in its log,** as
  [`definitions/tables/service_telemetry/messages.ml`](../definitions/tables/service_telemetry/messages.ml)
  states `confirmed`: with that domain, and the DID the knowledge base names
  its agent by. *Held by no case.*
- **It gives up when the graph database or the vector index does not answer
  within sixty seconds,** says which, and exits with a status other than 0.
  *Held by `images/packages/rust/service/tests/connect.rs`.*
- **It makes no embedding and no generation at start.** It makes no
  collection, so it has no width of a vector to learn.
  *Held by no case.*
- **Every refusal to start ends the process with a status other than 0.**
  *Held by `librarian/tests/boot.rs` and `librarian/boot`.*
- **It loads nothing and makes nothing at start:** no view, no graph and no
  index is read into it, nothing is made in a store
  ([What it answers](#what-it-answers)), and it runs no repair.
  *Held by no case.*

## Health

The answer is a [`LibrarianHealth`](../definitions/schemas/librarian/librarian_health.ml).

A Librarian's health answers for the Librarian alone, and from what it holds:
to answer, it asks nothing of the gateway, its stores or its models. Whether
each of those is up is its own to say, and whoever runs the stack watches
each for that. What only the Librarian knows is here: which knowledge base it
serves, whether requests reach it, and how the last thing it asked of each
store and each model ended.

- **`GET /health`, on the port its document states, answers `200` with a JSON
  object of six members:** `status`, `kb`, `actors`, `stream`, `stores` and
  `models`. Any other path answers `404`.
  *Held by `librarian/tests/boot.rs`, `images/packages/rust/service/tests/health.rs` and `librarian/boot`.*
- **`status` is `ok` whenever the Librarian answers.** It says that the
  process is up and answering, and nothing else: a Librarian whose stream is
  down, or whose stores and models all fail it, answers `ok`, and says what
  is so in the members beside it.
  *Held by `librarian/boot`, for a Librarian whose index or whose model failed it.*
- **`kb` is the DID of the knowledge base it serves:** the one its document
  names, which that knowledge base said it is before the Librarian reached
  its stores ([Boot](#boot)).
  *Held by `librarian/tests/boot.rs` and `librarian/boot`.*
- **`actors` is the two it runs,** `matcher` and `gatherer`.
  *Held by `librarian/tests/boot.rs` and `librarian/boot`.*
- **`stream` is the state of the Librarian's own stream of the bus,** one of
  the seven of
  [TRANSPORT-HTTP.md § Connection lifecycle](./TRANSPORT-HTTP.md#connection-lifecycle).
  Requests reach it while it is `open`. It is the Librarian's stream, and no
  report on the gateway.
  *Held by `librarian/boot`, for a stream that is open.*
- **`stores` is how the last thing it asked of each store ended,** `graph`
  and `vectors`: `answered` or `failed`. Reaching a store at its start is the
  first such thing. An index that says it has no such collection answered.
  *Held by `librarian/boot`, for both at its start and for an index that refuses it.*
- **`models` is how the last thing it asked of each model ended,**
  `embedding`, `matcher` and `gatherer`: `answered`, `failed`, or `unasked`
  of a model it has asked nothing since it started. Of the two actors' models
  it is the last generation, and a question about the model itself, of its
  limits, is none. A model fails where it cannot be reached, where it
  refuses, and where what it wrote is not what it was asked for. A generation
  that was not asked for, as one the model's window cannot hold is not, and
  one that was given up before it ended, change nothing.
  *Held by `librarian/boot`, for a model not asked yet, one that fails and one that then answers.*
- **The health port opens last,** after the Librarian has begun to take
  requests from the bus. So a Librarian whose health answers has begun to
  answer. A port it cannot take ends it as a refusal to start does.
  *Held by `librarian/tests/boot.rs`, and by `images/packages/rust/service/tests/health.rs`, for a port that is held and answers nothing until it is told to.*

## Stopping

- **On SIGTERM a Librarian takes no more frames, gives up what it has in
  hand, leaves the bus, closes its health port and its connections to the
  vector index and the graph database, and exits with status 0.** It does
  the same on SIGINT.
  *Held by `librarian/answers/tests/answers/librarian.rs`, for what is given up, and by `librarian/boot`, for the exit and its status.*
- **A gather that is waiting when it stops is let go:** a wait for the graph
  ends as if the signal had come, and a wait for the index ends with no
  decision, uncounted.
  *Held by `librarian/answers/tests/answers/progress.rs`, `librarian/answers/tests/answers/resource_gather.rs` and `librarian/answers/tests/answers/librarian.rs`.*

## Telemetry

- **A Librarian started with `OTEL_EXPORTER_OTLP_ENDPOINT` exports, as
  `xynolog-librarian`, exactly what
  [`definitions/tables/service_telemetry/telemetry.ml`](../definitions/tables/service_telemetry/telemetry.ml)
  lists for the librarian, and the rows of
  [`definitions/tables/sdk_telemetry/telemetry.ml`](../definitions/tables/sdk_telemetry/telemetry.ml)
  the first names for it under `sdk`.** Those are what every service says of
  its own process (when it started, how late its loop runs, its memory); a
  span for each frame it sends and each it receives on the bus, and a count
  of the frames it sent; a span for each read of an anchored text's bytes;
  a count, the tokens and the duration of each request of a model; and the
  counts of gathers and of searches that went without something,
  `xynolog.gather.degraded` ([The waits](#the-waits)) and
  `xynolog.search.degraded`
  ([What a failed read does](#what-a-failed-read-does)). Every span and
  metric it exports is one of those rows, of the row's kind, carrying only
  the row's attributes; and every one of those rows that its work can make
  arrives, with every attribute the row does not mark as conditional. All of it is exported under
  the resource the table's `resource` rows list for the librarian: its name,
  its version, and `xynolog.kb`, the DID of the knowledge base its document's
  `kb` names.
  *Held by `librarian/telemetry`.*
- **What is counted of a request of a model is the driver's to count,** the
  same whichever service asks.
  *Held by `images/packages/rust/inference/tests/telemetry.rs`.*
- **What is logged of a request of a model is the driver's to log,** the
  same whichever service asks: what
  [`definitions/tables/worker/messages.ml`](../definitions/tables/worker/messages.ml)
  states under `logged` for the engine's provider
  ([WORKER-SERVICE.md O2](./WORKER-SERVICE.md#output)).
  *Held by `images/packages/rust/inference-drivers/tests/ollama/logged.rs` and `images/packages/rust/inference-drivers/tests/anthropic_logged/main.rs`.*
- **A request is handled in the trace its frame was sent under,** so the
  frames it sends in reply, and the lines it logs, are of that trace.
  *Held by `librarian/answers/tests/answers/librarian.rs`, for the frames it sends.*
- **An event it logs while a span is current carries that span's trace and
  its own id** (`trace_id` and `span_id`), in either form of its log. One
  logged in no span carries neither.
  *Held by `images/packages/rust/logging/src/tests.rs`.*

## Environment

[`definitions/tables/service_environment/variables.ml`](../definitions/tables/service_environment/variables.ml) lists these for the Librarian, but the variables its document names.

A Librarian's own code reads these from its environment, beside its document,
and no others:

| Variable | What it is |
|---|---|
| `XYNOLOG_OIDC_CLIENT_ID`, `XYNOLOG_OIDC_CLIENT_SECRET` | Its service account at the knowledge base's issuer. Required |
| the variables its document names | The graph database's password, required; its token for the vector index, required; its embedding provider's key and the key of each actor's model, each for a provider that takes one, and required then. A stack the launcher starts names `NEO4J_PASSWORD` for the first, and gives it the password the launcher keeps; where the launcher runs the Qdrant, it names `QDRANT_TOKEN` for the second, and gives it a token the launcher mints. Which model providers take a key is [`definitions/tables/inference/provider_keys.ml`](../definitions/tables/inference/provider_keys.ml)'s to say |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | The OTLP/HTTP collector its spans and metrics are exported to ([Telemetry](#telemetry)). Without it, and without the console exporter, it exports nothing and writes no span or metric anywhere |
| `OTEL_SERVICE_NAME` | The `service.name` its spans and metrics carry; `xynolog-librarian` when unset or empty |
| `OTEL_SDK_DISABLED` | Set to `true`, it exports nothing, whatever else is set |
| `OTEL_CONSOLE_EXPORTER` | Set to `true`, with no endpoint, it writes spans and metrics to its output instead of exporting them |
| `OTEL_METRICS_EXPORTER` | Set to `console`, it writes metrics to its output, while spans still go to the endpoint |
| `OTEL_METRIC_EXPORT_INTERVAL` | The milliseconds between metric exports; 30000 when unset |
| `SUPERVISE_EVENTS`, `SUPERVISE_NAME` | The supervisor's events log, one `starting <name>` line for each life of the process, and that name. With both, it reports `xynolog.process.restarts`: the lives the log records, less one. Without either, the metric does not exist |

The libraries it is built on read some unasked. Its OpenTelemetry SDK and
exporter read the standard variables they read on their own, such as how long
a finished span waits to be exported (`OTEL_BSP_SCHEDULE_DELAY`), but none
that would say where its telemetry goes or the name it goes under. Xynolog's
SDK reads `XYNOLOG_BUS_LOG`, and with any value that is not empty writes a
line to the service's output for each frame it sends and receives. The
librarian image sets `SUPERVISE_NAME` and `SUPERVISE_PROBE`; the image's
supervisor reads those two and `XYNOLOG_SUPERVISE`, and sets
`SUPERVISE_EVENTS`.

What each telemetry variable does is what the Worker service's does
([WORKER-SERVICE.md](./WORKER-SERVICE.md#environment)).

*Held by `librarian/boot`, `librarian/telemetry` and `librarian/environment`; that it reads no others is held by `images/scripts/check-service-environment.mjs`, which reads the source it is built from.*

## Not specified here

- **What a store answers when it lags.** A listing, a count of entity types
  and a list of what refers to a resource are each answered as the store
  holds them then. Only a gather and an annotation's summary wait, and only
  for what [The waits](#the-waits) names.
- **Requests that are being handled when it stops.** A Librarian that is
  told to stop does not wait for them, and whoever asked is left to the end
  of its own wait.
- **A model that is slow.** No request of a model has a bound of the
  Librarian's own, but for a limits request.
- **Telemetry of each request.** No span and no metric says how long a
  search or a gather took to answer, nor how many were answered or failed:
  its log says the failures, and what a model cost is the `xynolog.inference.*`
  rows.
