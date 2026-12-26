# Roles

What a caller's role decides in Xynolog, which is very little. For how callers are authenticated, and how tokens are issued, verified and revoked, see the operator's [Authentication](https://github.com/xynolog/docs/blob/main/operator/administration/AUTHENTICATION.md).

## One decision: authenticated, or not

The gateway makes one authorization decision for every request: the caller's token verifies, or the answer is **401**. It consults a role in one place, `POST /bus/emit`, and there for what a channel is, not for what a person may do ([Who may emit a channel](#who-may-emit-a-channel)). No gateway route consults a role to decide whether a person may do something to the knowledge base.

- **Every authenticated person can read and write everything** in the knowledge base. There is no permission per resource, per annotation or per person.
- **There are no human roles.** The principal the gateway builds from a person's token carries no role, flag or group that any route reads.
- **Admission is the issuer's.** Who may sign in is decided where tokens are minted. The gateway admits every subject whose token verifies, and keeps no list of its own.

Four operations are public: `GET /`, `GET /api/health`, `GET /api/openapi.json` and `GET /.well-known/oauth-protected-resource`. The gateway's OpenAPI document is the authority, written in [`definitions/gateway/`](../definitions/gateway/): an operation declaring `security: []` is public, and the [gateway conformance suite](../conformance/ocaml/gateway/README.md) fails if any other answers an unauthenticated caller with anything but 401.

## Two roles

A role is a string in a flat `roles` array at the top level of a token. It is deliberately not Keycloak's nested `realm_access.roles`: nothing in verification carries a vendor's name, so an issuer of any kind maps its own groups into this claim.

| Role | Marks | What it permits |
|---|---|---|
| `xynolog-service` | The account of one of the knowledge base's own services | Reading and writing through the archivist; emitting the channels only a service emits, among them every event of the record, a job that a rule asks for, who a job is handed to, and the replies of every operation a service answers |
| `xynolog-worker` | A principal that may run jobs | Claiming a job: the dispatcher admits a `job:claim` only from a token that carries it; emitting a job's lifecycle; answering `job:limits-requested`, which asks for [the limits of the engines it runs](WORKER-SERVICE.md#limits) |

Every service of a knowledge base but its worker carries `xynolog-service`, so it proves a caller is one of them and nothing finer. `xynolog-worker` is a separate grant, made only to workers.

### A worker is no service

A worker's account carries `xynolog-worker` and no other role. That is so of the Worker service too. The launcher runs it beside the others, and other pages call it a service for that, but its account is a worker's.

A worker reads and writes through the gateway, in its own name, as anybody signed in does. Three things set it apart: it runs jobs, the annotations it commits and the resources and anchored texts it adds must [cite the job they are for](#what-a-workers-role-obliges), and its streams and emits have [no limit](#what-a-role-changes-about-limits).

What a holder of `xynolog-service` says is believed: that the record changed, whom a job is for and who has it, and in whose name an upload is stored. That is for the services that keep the record and the queue, and nothing a worker does needs it. A worker may be somebody else's, on another machine: to let one in is to trust it as anybody who can sign in is trusted, and with the jobs of the queue.

**A worker is authorized by the role, not by which client it is.** That is what lets a worker that is not the deployment's own take part: the operator grants its client the role at the issuer, and nothing else changes.

**The gateway stamps roles; a client never sets them.** On every emit the gateway clears whatever `_roles` the payload carried and writes the verified token's. A service that reads `_roles` reads what the gateway verified. See [identity on the bus](EVENT-BUS.md#identity-_userid-and-_roles-are-gateway-stamped).

**A role is an authorization fact, never provenance.** It is read when a request is admitted and is not recorded. What the record keeps about who did something is their DID.

## Who may emit a channel

The bus registry's `mayEmit` ([registry.ml](../definitions/tables/bus/registry.ml)) names, for each channel, who may emit it through `POST /bus/emit`: any principal, a principal whose token carries one role, or nobody. An operation's result and failure need the role it names for replies, unless another role answers the operation, and a channel that never leaves a process is emitted by nobody. The gateway refuses an emit by anyone else before it reads the payload: 403 when the principal lacks the role, 400 when no principal may emit the channel.

Each decision about an emit is made where its answer can be known:

- **What a channel requires is Protocol's,** the same in every deployment, because it follows from what the channel is. An event of the record says the record changed, and a reply answers a request, so only a service emits either, but for `job:limits-requested`, which a worker answers. A request asks, so any principal may send one, but for `job:ask`: it asks in the name of somebody who did not, so only a service may. What a principal is called is its issuer's to say, so the gateway publishes `principal:profile` from the token, and nobody emits it.
- **Who holds a role is the deployment's,** granted at its issuer.
- **Whether a request is granted is the service's that answers it,** as the dispatcher decides a `job:claim`.

A 403 holds no `Idempotency-Key`: once the principal holds the role, the same emit under the same key is carried out.

## What a role changes about limits

Every principal is limited in how many streams it holds and how fast it emits. A role changes the coefficient, not the rule: a holder of either role is unlimited where anybody else has a baseline. The numbers are declared in the spec, on the operations they apply to: see [Limits](TRANSPORT-HTTP.md#limits).

## What a worker's role obliges

A principal with the worker role acts on someone else's behalf, so its writes must say whose:

- A worker's `mark:commit`, resource creation or anchored text must cite the job it is for.
- The job must be one that worker holds. An anchored text's must be a job that yields one, or the job that made the resource.
- The knowledge base then records whoever asked for the job as the `creator` of an annotation or a resource, and the worker as its `generator`. An anchored text is recorded with the worker as its sender and the job it cites.

A write from a worker that cites no job, or a job it does not hold, is refused.

## Where it is implemented

- The role names and the claims: [roles.ml](../definitions/tables/principals/roles.ml)
- How a claim is read: the Rust SDK's [roles.rs](https://github.com/xynolog/sdk/tree/main/rust/sdk/src/roles.rs)
- The gateway's principal: [gateway/src/principal.rs](https://github.com/xynolog/images/tree/main/gateway/src/principal.rs)
- The Archivist's HTTP surface: [archivist/src/surface.rs](https://github.com/xynolog/images/tree/main/archivist/src/surface.rs)
- The dispatcher's claim check: [dispatcher/handlers/src/handlers.rs](https://github.com/xynolog/images/tree/main/dispatcher/handlers/src/handlers.rs)
