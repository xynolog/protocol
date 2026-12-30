# Roles

What a caller's role decides in Xynolog, which is very little. How the gateway authenticates a caller is in [TRANSPORT-HTTP.md § Authentication and authorization](./TRANSPORT-HTTP.md#authentication-and-authorization), and how a person or a program signs in is in docs' [Signing in](https://github.com/xynolog/docs/blob/main/builder/SIGN-IN.md).

## One decision: authenticated, or not

The gateway makes one authorization decision for every request: the caller's token verifies, or the answer is **401**. It consults a role in one place, `POST /bus/emit`, and there for what a channel is, not for what a person may do ([Who may emit a channel](#who-may-emit-a-channel)). No gateway route consults a role to decide whether a person may do something to the knowledge base.

- **Every authenticated person can read and write everything** in the knowledge base. There is no permission per resource, per annotation or per person.
- **There are no human roles.** The principal the gateway builds from a person's token carries no role, flag or group that any route reads.
- **Admission is the issuer's.** Who may sign in is decided where tokens are minted. The gateway admits every subject whose token verifies, and keeps no list of its own.

Four operations are public: `GET /`, `GET /api/health`, `GET /api/openapi.json` and `GET /.well-known/oauth-protected-resource`. The gateway's OpenAPI document is the authority, written in [`definitions/gateway/`](../definitions/gateway/): an operation declaring `security: []` is public, and the [gateway conformance suite](../conformance/ocaml/gateway/README.md) fails if any other answers an unauthenticated caller with anything but 401.

## One role

A role is a string in a flat `roles` array at the top level of a token. It is deliberately not Keycloak's nested `realm_access.roles`: nothing in verification carries a vendor's name, so an issuer of any kind maps its own groups into this claim.

| Role | Marks | What it permits |
|---|---|---|
| `xynolog-service` | The account of one of the knowledge base's own services | Reading and writing through the archivist; emitting the channels only a service emits, among them every event of the record, a job that a rule asks for, who a job is handed to, and the replies of every operation a service answers |

Every service of a knowledge base but its worker carries `xynolog-service`, so it proves a caller is one of them and nothing finer.

What a holder of `xynolog-service` says is believed: that the record changed, whom a job is for and who has it, and in whose name an upload is stored. That is for the services that keep the record and the queue.

### A worker is no service

A worker is whoever does a job, and its account carries no role. That is so of the Worker service too. The launcher runs it beside the others, and other pages call it a service for that, but its account is an agent's like any other: it reads and writes through the gateway, in its own name, with [the limits](#what-a-role-changes-about-limits) anybody has.

A worker may be somebody else's, on another machine: to let one in is to trust it as anybody who can sign in is trusted.

**A role is an authorization fact, never provenance.** It is read when a request is admitted and is not recorded. What the record keeps about who did something is their DID.

## Who may emit a channel

The bus registry's `mayEmit` ([registry.ml](../definitions/tables/bus/registry.ml)) names, for each channel, who may emit it through `POST /bus/emit`: any principal, a principal whose token carries one role, or nobody. An operation's result and failure need the role it names for replies, and a channel that never leaves a process is emitted by nobody. The gateway refuses an emit by anyone else before it reads the payload: 403 when the principal lacks the role, 400 when no principal may emit the channel.

Each decision about an emit is made where its answer can be known:

- **What a channel requires is Protocol's,** the same in every deployment, because it follows from what the channel is. An event of the record says the record changed, and a reply answers a request, so only a service emits either. A request asks, so any principal may send one, but for two that only a service may: `job:ask` asks in the name of somebody who did not, and `job:append` has an event of a job recorded. What a principal is called is its issuer's to say, so the gateway publishes `principal:profile` from the token, and nobody emits it.
- **Who holds a role is the deployment's,** granted at its issuer.
- **Whether a request is granted is the service's that answers it,** as the dispatcher decides who is given a job.

A 403 holds no `Idempotency-Key`: once the principal holds the role, the same emit under the same key is carried out.

## What a role changes about limits

Every principal is limited in how many streams it holds and how fast it emits. A role changes the coefficient, not the rule: a holder of `xynolog-service` is unlimited where anybody else has a baseline. The numbers are declared in the spec, on the operations they apply to: see [Limits](TRANSPORT-HTTP.md#limits).

## Who may do a job

Any principal who can sign in may take any job that was not asked of somebody by name, and may hold it for as long as they like. A person takes one, and so does a program that claims jobs as they come ([JOBS.md](JOBS.md)). The dispatcher says who holds a job. Only its holder can report on it, write what was made for it, or end it.

What is written for a job is recorded as made for whoever asked: they are the `creator` of the annotation or the resource, and whoever did the job is its `generator`. The `generator` is who to trust for what it says. A write that cites a job [is held to it](ARCHIVIST.md#attribution): the job must be one its writer holds, and the write must be what the job is for. A write need not cite a job. One that does not is its writer's own.

## Where it is implemented

- The role names and the claims: [roles.ml](../definitions/tables/principals/roles.ml)
- How a claim is read: the Rust SDK's [roles.rs](https://github.com/xynolog/sdk/tree/main/rust/sdk/src/roles.rs)
- The gateway's principal: [images/packages/rust/gateway-routes/src/principal.rs](https://github.com/xynolog/images/tree/main/packages/rust/gateway-routes/src/principal.rs)
- The Archivist's HTTP surface: [images/packages/rust/archivist-answers/src/surface.rs](https://github.com/xynolog/images/tree/main/packages/rust/archivist-answers/src/surface.rs)
