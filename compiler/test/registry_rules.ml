(* The registry's rules refuse a registry that breaks one, naming the place:
   each case is a small registry every rule holds, changed. *)

module R = Tables.Bus_registry

let docs : R.docs = { lead = []; trailing = "" }
let prose : R.event_name_item list = [ String "Words." ]

let of_a_resource : R.stream =
  { kind = Resource; named_by = Some "/resourceId" }

let carrying channel schema : R.channels_item =
  Schema { channel; schema; validate = Some schema; docs; schema_docs = docs }

(* One operation, one event, one in-process channel: a registry every rule
   holds. *)
let base : R.t =
  {
    comment = "c";
    channel_order =
      {
        event_map =
          [
            "demo:limits-requested";
            "demo:limits-result";
            "demo:limits-failed";
            "demo:happened";
            "demo:internal";
          ];
        schemas = [];
      };
    channels =
      [
        carrying "demo:limits-requested" "DemoRequest";
        carrying "demo:limits-result" "DemoResult";
        carrying "demo:limits-failed" "CommandError";
        carrying "demo:happened" "DemoEvent";
        carrying "demo:internal" "DemoInternal";
      ];
    operations =
      [
        {
          request = "demo:limits-requested";
          result = "demo:limits-result";
          failure = "demo:limits-failed";
          answered_by = Librarian;
          docs;
        };
      ];
    docs =
      {
        event_name = prose;
        enriched_events = prose;
        channel_schemas = prose;
        emittable_channel = prose;
      };
    in_process = { doc = prose; channels = [ "demo:internal" ] };
    kind = { doc = prose; command = []; event = [ "demo:happened" ] };
    audience =
      {
        doc = prose;
        everyone = [ "demo:happened" ];
        scoped = [];
        declared = [];
      };
    effect_ = { doc = prose; writes = [ "demo:limits-requested" ]; reads = [] };
    may_emit =
      {
        doc = prose;
        anyone = [ "demo:limits-requested" ];
        roles = [ { role = "demo-service"; channels = [ "demo:happened" ] } ];
        nobody = [];
        replies = "demo-service";
      };
    instrument =
      {
        doc = prose;
        field = "tools";
        takes = [ "demo:limits-requested" ];
        takes_none = [ { why = "Words."; channels = [ "demo:happened" ] } ];
      };
    trace =
      {
        meaning = "Where a relayed frame carries its trace.";
        field = "_carried";
      };
    stamps =
      {
        meaning = "Who emitted a payload.";
        emitter = "_emitter";
        roles = "_held";
      };
  }

(* A registry with one of its parts changed. *)
let order f (r : R.t) = { r with channel_order = f r.channel_order }
let channels f (r : R.t) = { r with channels = f r.channels }
let operations f (r : R.t) = { r with operations = f r.operations }
let named_docs f (r : R.t) = { r with docs = f r.docs }
let in_process f (r : R.t) = { r with in_process = f r.in_process }
let kind f (r : R.t) = { r with kind = f r.kind }
let audience f (r : R.t) = { r with audience = f r.audience }
let effect_ f (r : R.t) = { r with effect_ = f r.effect_ }
let may_emit f (r : R.t) = { r with may_emit = f r.may_emit }
let instrument f (r : R.t) = { r with instrument = f r.instrument }

(* [items] with the one at [index] changed. *)
let nth index f items =
  List.mapi (fun i item -> if i = index then f item else item) items

(* A channel with its docs changed. *)
let channel_docs f : R.channels_item -> R.channels_item = function
  | Schema c -> Schema { c with docs = f c.docs }
  | Envelope c -> Envelope { c with docs = f c.docs }
  | Stored_event c -> Stored_event { c with docs = f c.docs }
  | Void c -> Void { c with docs = f c.docs }
  | Empty c -> Empty { c with docs = f c.docs }

let component name =
  `Assoc
    [ ("$ref", `String ("https://xynolog.org/protocol/" ^ name ^ ".json")) ]

let emitter = ("_emitter", `Assoc [ ("type", `String "string") ])

(* The member that says what an act was done with. *)
let tools =
  ( "tools",
    `Assoc
      [
        ("type", `String "array");
        ("items", component "Instrument");
        ("minItems", `Int 1);
      ] )

(* A payload's schema, by the members it has. *)
let payload members =
  `Assoc [ ("type", `String "object"); ("properties", `Assoc members) ]

(* A payload that is each of [parts] together. *)
let together parts = `Assoc [ ("allOf", `List parts) ]

(* The components a registry here names: the request's payload, which names its
   emitter and what they used; the event's, which names its emitter alone; a
   failure that composes CommandError with allOf; and any other, which has no
   member. *)
let read_json file =
  let command_error = component "CommandError" in
  match file with
  | "components/schemas/DemoRequest.json" -> Some (payload [ emitter; tools ])
  | "components/schemas/DemoEvent.json" -> Some (payload [ emitter ])
  | "components/schemas/DemoFailed.json" ->
      Some
        (`Assoc
           [
             ( "allOf",
               `List
                 [
                   command_error;
                   `Assoc [ ("type", `String "object"); ("required", `List []) ];
                 ] );
           ])
  | _ -> Some (`Assoc [ ("type", `String "object") ])

(* The roles principals/roles.json declares, here. *)
let roles = [ "demo-service"; "demo-worker" ]

(* [read_json], with some components another schema. *)
let reading changed file =
  match
    List.find_opt
      (fun (name, _) -> "components/schemas/" ^ name ^ ".json" = file)
      changed
  with
  | Some (_, schema) -> Some schema
  | None -> read_json file

let refusals ?(schemas = []) registry =
  List.map Decode.error_to_string
    (Registry_rules.refusals ~read_json:(reading schemas) ~roles registry)

let refuses ?schemas registry expected () =
  let found = refusals ?schemas registry in
  if not (List.mem ("bus/registry.json: " ^ expected) found) then
    Alcotest.failf "expected the refusal\n  %s\nfound\n  %s" expected
      (String.concat "\n  " found)

let accepts registry () =
  Alcotest.(check (list string)) "refusals" [] (refusals registry)

let case name test = Alcotest.test_case name `Quick test

(* [demo:happened] held to the schema [validate] names. *)
let validated validate =
  channels
    (nth 3 (function R.Schema c -> R.Schema { c with validate } | c -> c))

(* The base with [demo:happened] nobody's to emit, and so no one's act. *)
let emitted_by_nobody =
  base
  |> may_emit (fun m ->
      {
        m with
        roles = [ { role = "demo-service"; channels = [] } ];
        nobody = [ "demo:happened" ];
      })
  |> validated None
  |> instrument (fun i -> { i with takes_none = [] })

let axes =
  [
    case "the base registry holds every rule" (accepts base);
    case "a crossing channel with no audience"
      (refuses
         (audience (fun a -> { a with everyone = [] }) base)
         "/channels/3: channel \"demo:happened\" declares no audience: add it \
          to audience.everyone, audience.scoped or audience.declared. There is \
          no default.");
    case "a crossing channel with no kind"
      (refuses
         (kind (fun k -> { k with event = [] }) base)
         "/channels/3: channel \"demo:happened\" declares no kind: add it to \
          kind.command or kind.event, or to inProcess if it never crosses. \
          There is no default.");
    case "a channel in two audiences"
      (refuses
         (audience (fun a -> { a with scoped = [ "demo:happened" ] }) base)
         "/audience/scoped/0: \"demo:happened\" is declared both \
          audience.everyone and audience.scoped: a channel crosses exactly one \
          way");
    case "a channel listed twice in one audience"
      (refuses
         (audience
            (fun a ->
              { a with everyone = [ "demo:happened"; "demo:happened" ] })
            base)
         "/audience/everyone/1: audience.everyone lists \"demo:happened\" more \
          than once");
    case "an in-process channel given an audience"
      (refuses
         (audience (fun a -> { a with declared = [ "demo:internal" ] }) base)
         "/inProcess/channels: \"demo:internal\" is declared inProcess and \
          given audience.declared: inProcess means it never crosses");
    case "an in-process channel given a kind"
      (refuses
         (kind (fun k -> { k with event = k.event @ [ "demo:internal" ] }) base)
         "/inProcess/channels: \"demo:internal\" is declared inProcess and \
          given kind.event: inProcess means it never crosses");
    case "an operation's channel given a kind"
      (refuses
         (kind
            (fun k -> { k with event = k.event @ [ "demo:limits-result" ] })
            base)
         "/kind: \"demo:limits-result\" belongs to an operation, so its kind \
          is derived: remove it from kind.event");
    case "an operation's channel given an audience"
      (refuses
         (audience
            (fun a ->
              { a with everyone = a.everyone @ [ "demo:limits-result" ] })
            base)
         "/audience: \"demo:limits-result\" belongs to an operation, so its \
          audience is derived: remove it from audience.everyone");
    case "a command sent to everyone"
      (refuses
         (base
         |> channels (fun cs -> cs @ [ carrying "demo:do-it" "DemoCommand" ])
         |> order (fun o ->
             { o with event_map = o.event_map @ [ "demo:do-it" ] })
         |> kind (fun k -> { k with command = [ "demo:do-it" ] })
         |> audience (fun a ->
             { a with everyone = a.everyone @ [ "demo:do-it" ] })
         |> effect_ (fun e -> { e with writes = e.writes @ [ "demo:do-it" ] }))
         "/kind/command: \"demo:do-it\" is kind command with audience \
          everyone: a directive is not a broadcast");
    case "an axis naming an undeclared channel"
      (refuses
         (audience (fun a -> { a with declared = [ "demo:typo" ] }) base)
         "/audience/declared/0: names \"demo:typo\", which is not declared in \
          channels[]");
    case "the channel order naming an undeclared channel"
      (refuses
         (order
            (fun o -> { o with schemas = o.schemas @ [ "demo:typo" ] })
            base)
         "/channelOrder/schemas/0: names \"demo:typo\", which is not declared \
          in channels[]");
    case "a declaration of a channel the EventMap lacks"
      (refuses
         (order
            (fun o ->
              {
                o with
                event_map =
                  [
                    "demo:limits-requested";
                    "demo:limits-result";
                    "demo:limits-failed";
                    "demo:happened";
                  ];
              })
            base)
         "/inProcess/channels: \"demo:internal\" is classified but not in \
          channelOrder.eventMap");
    case "a request with no effect"
      (refuses
         (effect_ (fun e -> { e with writes = [] }) base)
         "/effect: \"demo:limits-requested\" declares no effect: add it to \
          effect.writes or effect.reads. There is no default.");
    case "a channel both written and read"
      (refuses
         (effect_
            (fun e -> { e with reads = [ "demo:limits-requested" ] })
            base)
         "/effect/reads/0: \"demo:limits-requested\" is declared both \
          effect.writes and effect.reads: an emit either changes the knowledge \
          base or it does not");
    case "an effect listing a channel twice"
      (refuses
         (effect_
            (fun e ->
              {
                e with
                writes = [ "demo:limits-requested"; "demo:limits-requested" ];
              })
            base)
         "/effect/writes/1: effect.writes lists \"demo:limits-requested\" more \
          than once");
    case "an effect of a channel that asks for no act"
      (refuses
         (effect_ (fun e -> { e with reads = [ "demo:happened" ] }) base)
         "/effect/reads/0: effect.reads names \"demo:happened\", which is \
          neither an operation's request nor a kind.command: only those ask \
          the knowledge base to act");
    case "a request that names no validate schema"
      (refuses
         (channels
            (nth 0 (function
              | R.Schema c -> R.Schema { c with validate = None }
              | c -> c))
            base)
         "/operations/0/request: \"demo:limits-requested\" is an operation's \
          request and names no validate schema: /bus/emit could never accept \
          it, so Bus.request could never send it");
    case "a channel declared twice"
      (refuses
         (channels
            (fun cs -> cs @ [ carrying "demo:happened" "DemoEvent" ])
            base)
         "/channels/5: channel \"demo:happened\" is declared more than once");
    case "an operation naming an undeclared channel"
      (refuses
         (operations
            (nth 0 (fun (o : R.operations_item) ->
                 { o with failure = "demo:typo" }))
            base)
         "/operations/0/failure: names \"demo:typo\", which is not declared in \
          channels[]");
    case "a reply two operations share"
      (refuses
         (base
         |> channels (fun cs -> cs @ [ carrying "demo:again" "DemoRequest" ])
         |> operations (fun os ->
             os
             @ [
                 {
                   request = "demo:again";
                   result = "demo:limits-result";
                   failure = "demo:limits-failed";
                   answered_by = Librarian;
                   docs;
                 };
               ]))
         "/operations/1/result: \"demo:limits-result\" is the result of both \
          demo:limits-requested and demo:again: a reply channel is one \
          operation's");
    case "a request that is a reply"
      (refuses
         (operations
            (fun os ->
              os
              @ [
                  {
                    request = "demo:limits-result";
                    result = "demo:happened";
                    failure = "demo:internal";
                    answered_by = Librarian;
                    docs;
                  };
                ])
            base)
         "/operations/1/request: \"demo:limits-result\" is both a request and \
          a reply");
  ]

(* The base registry with one more channel, in-process and in the EventMap. *)
let with_channel channel =
  base
  |> channels (fun cs -> cs @ [ channel ])
  |> order (fun o -> { o with event_map = o.event_map @ [ "demo:extra" ] })
  |> in_process (fun p -> { p with channels = p.channels @ [ "demo:extra" ] })

let payloads =
  [
    case "a channel of each shape" (fun () ->
        List.iter
          (fun channel -> accepts (with_channel channel) ())
          [
            R.Schema
              {
                channel = "demo:extra";
                schema = "DemoExtra";
                validate = None;
                docs;
                schema_docs = docs;
              };
            Envelope
              {
                channel = "demo:extra";
                schema = "DemoExtra";
                validate = None;
                docs;
                schema_docs = docs;
              };
            Void
              {
                channel = "demo:extra";
                validate = None;
                docs;
                schema_docs = docs;
              };
            Empty
              {
                channel = "demo:extra";
                validate = None;
                docs;
                schema_docs = docs;
              };
            Stored_event
              {
                channel = "demo:extra";
                event = "demo:extra";
                payload = "DemoPayload";
                enriched = Some ();
                stream = { kind = Vocabulary; named_by = None };
                validate = None;
                docs;
                schema_docs = docs;
              };
          ]);
    case "a channel that carries one schema and validates against another"
      (refuses
         (with_channel
            (Schema
               {
                 channel = "demo:extra";
                 schema = "DemoExtra";
                 validate = Some "DemoOther";
                 docs;
                 schema_docs = docs;
               }))
         "/channels/5: \"demo:extra\" carries DemoExtra and validates against \
          DemoOther: one channel, one schema");
    case "a validate schema on a channel that carries none"
      (refuses
         (with_channel
            (Empty
               {
                 channel = "demo:extra";
                 validate = Some "DemoExtra";
                 docs;
                 schema_docs = docs;
               }))
         "/channels/5: \"demo:extra\" validates against DemoExtra and carries \
          no schema: only a channel that carries one is validated against it");
    case "a stored event on a channel not its own type"
      (refuses
         (with_channel
            (Stored_event
               {
                 channel = "demo:extra";
                 event = "demo:other";
                 payload = "DemoPayload";
                 enriched = None;
                 stream = of_a_resource;
                 validate = None;
                 docs;
                 schema_docs = docs;
               }))
         "/channels/5: \"demo:extra\" is a stored event named \"demo:other\": \
          a persisted event is published on the channel of its own type");
    case "a scoped channel that is no stored event"
      (let scoped channel =
         base
         |> channels (fun cs -> cs @ [ channel ])
         |> kind (fun k -> { k with event = k.event @ [ "demo:scoped" ] })
         |> audience (fun a -> { a with scoped = [ "demo:scoped" ] })
         |> may_emit (fun m ->
             {
               m with
               roles =
                 [
                   {
                     role = "demo-service";
                     channels = [ "demo:happened"; "demo:scoped" ];
                   };
                 ];
             })
       in
       fun () ->
         accepts
           (scoped
              (Stored_event
                 {
                   channel = "demo:scoped";
                   event = "demo:scoped";
                   payload = "DemoScopedPayload";
                   enriched = None;
                   stream = of_a_resource;
                   validate = None;
                   docs;
                   schema_docs = docs;
                 }))
           ();
         refuses
           (scoped
              (Schema
                 {
                   channel = "demo:scoped";
                   schema = "DemoScoped";
                   validate = None;
                   docs;
                   schema_docs = docs;
                 }))
           "/channels/5: \"demo:scoped\" has audience scoped and is no stored \
            event: a resource's scope carries the events of its record"
           ();
         refuses
           (scoped
              (Stored_event
                 {
                   channel = "demo:scoped";
                   event = "demo:scoped";
                   payload = "DemoScopedPayload";
                   enriched = None;
                   stream = { kind = Vocabulary; named_by = None };
                   validate = None;
                   docs;
                   schema_docs = docs;
                 }))
           "/channels/5: \"demo:scoped\" has audience scoped and is in no \
            resource's stream: a resource's scope carries the events of its \
            record"
           ());
  ]

let trace =
  [
    case "a field whose name does not begin with _"
      (refuses
         { base with trace = { base.trace with field = "carried" } }
         "/trace/field: is \"carried\": it is a payload field the bus writes, \
          so a name that begins with \"_\" and a letter");
    case "a stamp whose name does not begin with _"
      (refuses
         { base with stamps = { base.stamps with roles = "held" } }
         "/stamps/roles: is \"held\": it is a payload field the bus writes, so \
          a name that begins with \"_\" and a letter");
  ]

(* The base registry with its operation's docs led by [blocks]. *)
let lead blocks =
  operations
    (nth 0 (fun (o : R.operations_item) ->
         { o with docs = { o.docs with lead = blocks } }))
    base

let text =
  let layout =
    "has a space at an end or two together: an indent or an alignment"
  in
  let markup = "holds comment or list markup; a writer writes its own" in
  [
    case "prose of paragraphs and items, and a lead of every block"
      (accepts
         (lead
            [
              Section { section = "Part" };
              String;
              Comment { comment = prose };
              Doc { doc = prose };
            ]
         |> kind (fun k ->
             {
               k with
               doc = [ String "Words."; Object { items = [ "a"; "b" ] } ];
             })));
    case "a text that breaks a line"
      (refuses
         (kind (fun k -> { k with doc = [ String "One.\nTwo." ] }) base)
         "/kind/doc/0: breaks a line or holds a tab; a writer lays the text out");
    case "a text that holds a tab"
      (refuses
         (effect_ (fun e -> { e with doc = [ String "One.\tTwo." ] }) base)
         "/effect/doc/0: breaks a line or holds a tab; a writer lays the text \
          out");
    case "an indented item"
      (refuses
         (audience
            (fun a -> { a with doc = [ Object { items = [ " indented" ] } ] })
            base)
         ("/audience/doc/0/items/0: " ^ layout));
    case "an aligned text"
      (refuses
         (named_docs (fun d -> { d with event_name = [ String "a  b" ] }) base)
         ("/docs/eventName/0: " ^ layout));
    case "an aligned text among the enriched events' docs"
      (refuses
         (named_docs
            (fun d -> { d with enriched_events = [ String "a  b" ] })
            base)
         ("/docs/enrichedEvents/0: " ^ layout));
    case "a numbered item among the emittable channel's docs"
      (refuses
         (named_docs
            (fun d -> { d with emittable_channel = [ String "1. first" ] })
            base)
         ("/docs/emittableChannel/0: " ^ markup));
    case "a trailing note with a space at its end"
      (refuses
         (operations
            (nth 0 (fun (o : R.operations_item) ->
                 { o with docs = { o.docs with trailing = "Note. " } }))
            base)
         ("/operations/0/docs/trailing: " ^ layout));
    case "a section in a comment's markup"
      (refuses
         (lead [ Section { section = "// Part" } ])
         ("/operations/0/docs/lead/0/section: " ^ markup));
    case "a comment's text as a list item"
      (refuses
         (lead [ Comment { comment = [ String "- one" ] } ])
         ("/operations/0/docs/lead/0/comment/0: " ^ markup));
    case "a numbered item"
      (refuses
         (lead [ Doc { doc = [ String "1. first" ] } ])
         ("/operations/0/docs/lead/0/doc/0: " ^ markup));
    case "a text that closes a block comment"
      (refuses
         (in_process (fun p -> { p with doc = [ String "Ends here */" ] }) base)
         ("/inProcess/doc/0: " ^ markup));
    case "a text that links as one language does"
      (refuses
         (named_docs
            (fun d ->
              { d with channel_schemas = [ String "See {@link Bus}." ] })
            base)
         ("/docs/channelSchemas/0: " ^ markup));
    case "a break that leads the operations"
      (refuses (lead [ String ])
         "/operations/0/docs/lead/0: breaks the listing before its first entry");
    case "a break that leads the EventMap"
      (refuses
         (channels
            (nth 0 (channel_docs (fun d -> { d with lead = [ String ] })))
            base)
         "/channels/0/docs/lead/0: breaks the listing before its first entry");
    case "a break that follows a break"
      (refuses
         (channels
            (nth 1
               (channel_docs (fun d -> { d with lead = [ String; String ] })))
            base)
         "/channels/1/docs/lead/1: breaks the listing where it is already \
          broken");
  ]

let failure schema =
  channels (nth 2 (fun _ -> carrying "demo:limits-failed" schema)) base

let failures =
  [
    case "a failure that composes CommandError with allOf"
      (accepts (failure "DemoFailed"));
    case "a failure that is no CommandError"
      (refuses (failure "DemoResult")
         "/operations/0/failure: \"demo:limits-failed\", the failure of \
          demo:limits-requested, carries DemoResult, which neither is \
          CommandError nor composes it with allOf: a client reads every \
          failure as a CommandError");
  ]

(* [listed] for demo-worker to emit, where a worker answers the operation. *)
let a_worker_answers listed =
  base
  |> operations
       (nth 0 (fun (o : R.operations_item) -> { o with answered_by = Worker }))
  |> may_emit (fun m ->
      {
        m with
        roles = m.roles @ [ { role = "demo-worker"; channels = listed } ];
      })

(* Who may emit: each channel that crosses and is no reply names one member,
   naming only declared channels and roles. *)
let emitters =
  [
    case "a request no one is said to emit"
      (refuses
         (may_emit (fun m -> { m with anyone = [] }) base)
         "/channels/0: channel \"demo:limits-requested\" names no emitter: add \
          it to mayEmit.anyone, to the channels of a role in mayEmit.roles, or \
          to mayEmit.nobody. There is no default.");
    case "an event no one is said to emit"
      (refuses
         (may_emit (fun m -> { m with roles = [] }) base)
         "/channels/3: channel \"demo:happened\" names no emitter: add it to \
          mayEmit.anyone, to the channels of a role in mayEmit.roles, or to \
          mayEmit.nobody. There is no default.");
    case "a channel with two emitters"
      (refuses
         (may_emit (fun m -> { m with nobody = [ "demo:happened" ] }) base)
         "/mayEmit/nobody/0: \"demo:happened\" is declared both \
          mayEmit.roles.demo-service and mayEmit.nobody: a channel has one \
          emitter");
    case "a member listing a channel twice"
      (refuses
         (may_emit
            (fun m ->
              {
                m with
                anyone = [ "demo:limits-requested"; "demo:limits-requested" ];
              })
            base)
         "/mayEmit/anyone/1: mayEmit.anyone lists \"demo:limits-requested\" \
          more than once");
    case "a reply given an emitter"
      (refuses
         (may_emit
            (fun m -> { m with anyone = m.anyone @ [ "demo:limits-result" ] })
            base)
         "/mayEmit/anyone/1: \"demo:limits-result\" is an operation's reply, \
          so who may emit it is derived from mayEmit.replies: remove it from \
          mayEmit.anyone");
    case "the replies of an operation a worker answers" (fun () ->
        let answered =
          a_worker_answers [ "demo:limits-result"; "demo:limits-failed" ]
        in
        accepts answered ();
        List.iter
          (fun channel ->
            if May_emit.of_channel answered channel <> Role "demo-worker" then
              Alcotest.failf "%s is not demo-worker's to emit" channel;
            if May_emit.of_channel base channel <> Role "demo-service" then
              Alcotest.failf "%s is not the role's mayEmit.replies names"
                channel)
          [ "demo:limits-result"; "demo:limits-failed" ]);
    case "a worker's operation with one of its replies listed"
      (refuses
         (a_worker_answers [ "demo:limits-result" ])
         "/operations/0: a worker answers \"demo:limits-requested\", and holds \
          no service's role: one role in mayEmit.roles lists both \
          \"demo:limits-result\" and \"demo:limits-failed\"");
    case "a worker's operation with neither reply listed"
      (refuses (a_worker_answers [])
         "/operations/0: a worker answers \"demo:limits-requested\", and holds \
          no service's role: one role in mayEmit.roles lists both \
          \"demo:limits-result\" and \"demo:limits-failed\"");
    case "a service's operation with a reply listed for a worker"
      (refuses
         (may_emit
            (fun m ->
              {
                m with
                roles =
                  m.roles
                  @ [
                      {
                        role = "demo-worker";
                        channels = [ "demo:limits-failed" ];
                      };
                    ];
              })
            base)
         "/operations/0: a service answers \"demo:limits-requested\", so who \
          may send \"demo:limits-result\" and \"demo:limits-failed\" is \
          derived from mayEmit.replies: remove them from \
          mayEmit.roles.demo-worker");
    case "a reply listed by the role every reply needs"
      (refuses
         (may_emit
            (fun m ->
              {
                m with
                roles =
                  [
                    {
                      role = "demo-service";
                      channels =
                        [
                          "demo:happened";
                          "demo:limits-result";
                          "demo:limits-failed";
                        ];
                    };
                  ];
              })
            base)
         "/mayEmit/roles/0/channels/1: \"demo:limits-result\" is an \
          operation's reply, so who may emit it is derived from \
          mayEmit.replies: remove it from mayEmit.roles.demo-service");
    case "a channel nobody may emit" (fun () ->
        accepts emitted_by_nobody ();
        refuses
          (validated (Some "DemoEvent") emitted_by_nobody)
          "/mayEmit/nobody/0: \"demo:happened\" validates against DemoEvent, \
           and nobody may emit it: /bus/emit holds no payload of it to a \
           schema"
          ());
    case "an in-process channel given an emitter"
      (refuses
         (may_emit (fun m -> { m with nobody = [ "demo:internal" ] }) base)
         "/mayEmit/nobody/0: \"demo:internal\" is declared inProcess, so \
          nobody emits it at the gateway: remove it from mayEmit.nobody");
    case "a request nobody may emit"
      (refuses
         (may_emit
            (fun m ->
              { m with anyone = []; nobody = [ "demo:limits-requested" ] })
            base)
         "/mayEmit/nobody/0: \"demo:limits-requested\" is an operation's \
          request: an operation nobody may ask is never answered");
    case "an emitter naming an undeclared channel"
      (refuses
         (may_emit (fun m -> { m with nobody = [ "demo:typo" ] }) base)
         "/mayEmit/nobody/0: names \"demo:typo\", which is not declared in \
          channels[]");
    case "a role principals/roles.json does not declare"
      (refuses
         (may_emit
            (fun m ->
              {
                m with
                roles =
                  [ { role = "demo-admin"; channels = [ "demo:happened" ] } ];
              })
            base)
         "/mayEmit/roles/0/role: principals/roles.json declares no role \
          \"demo-admin\"");
    case "a reply role principals/roles.json does not declare"
      (refuses
         (may_emit (fun m -> { m with replies = "demo-admin" }) base)
         "/mayEmit/replies: principals/roles.json declares no role \
          \"demo-admin\"");
    case "a role named twice"
      (refuses
         (may_emit
            (fun m ->
              {
                m with
                roles = m.roles @ [ { role = "demo-service"; channels = [] } ];
              })
            base)
         "/mayEmit/roles/1/role: mayEmit.roles names \"demo-service\" more \
          than once");
  ]

(* What an act was done with: each channel that writes, and each whose payload
   names its emitter, takes an instrument or is given a reason it takes none,
   and its schema says the same. *)
let instruments =
  let not_a_list =
    "/instrument/takes/0: \"demo:limits-requested\" takes an instrument, and \
     the member \"tools\" of DemoRequest is no list of Instrument that is \
     never empty"
  in
  [
    case "a request that writes and says nothing of an instrument"
      (refuses
         (instrument (fun i -> { i with takes = [] }) base)
         "/instrument: \"demo:limits-requested\" says nothing of an \
          instrument: add it to instrument.takes, or to the channels of a \
          reason in instrument.takesNone. There is no default.");
    case "a payload that names its emitter and says nothing of an instrument"
      (refuses
         (instrument (fun i -> { i with takes_none = [] }) base)
         "/instrument: \"demo:happened\" says nothing of an instrument: add it \
          to instrument.takes, or to the channels of a reason in \
          instrument.takesNone. There is no default.");
    case "an emitter named where nothing holds the payload to its schema"
      (refuses
         (instrument
            (fun i -> { i with takes_none = [] })
            (validated None base))
         "/instrument: \"demo:happened\" says nothing of an instrument: add it \
          to instrument.takes, or to the channels of a reason in \
          instrument.takesNone. There is no default.");
    case "a channel that takes one and takes none"
      (refuses
         (instrument
            (fun i -> { i with takes = i.takes @ [ "demo:happened" ] })
            base)
         "/instrument/takesNone/0/channels/0: \"demo:happened\" is declared \
          both instrument.takes and instrument.takesNone: a channel takes an \
          instrument or it takes none");
    case "a channel that takes one twice"
      (refuses
         (instrument (fun i -> { i with takes = i.takes @ i.takes }) base)
         "/instrument/takes/1: instrument.takes lists \
          \"demo:limits-requested\" more than once");
    case "a channel with two reasons to take none"
      (refuses
         (instrument
            (fun i -> { i with takes_none = i.takes_none @ i.takes_none })
            base)
         "/instrument/takesNone/1/channels/0: instrument.takesNone lists \
          \"demo:happened\" more than once");
    case "an undeclared channel that takes one"
      (refuses
         (instrument
            (fun i -> { i with takes = i.takes @ [ "demo:typo" ] })
            base)
         "/instrument/takes/1: names \"demo:typo\", which is not declared in \
          channels[]");
    case "a channel that writes nothing and names no emitter"
      (refuses
         (instrument
            (fun i -> { i with takes = i.takes @ [ "demo:limits-result" ] })
            base)
         "/instrument/takes/1: instrument.takes names \"demo:limits-result\", \
          and it neither writes nor names its emitter: it is no one's act");
    case "a channel nobody may emit, given a reason all the same"
      (refuses
         (instrument
            (fun i -> { i with takes_none = base.instrument.takes_none })
            emitted_by_nobody)
         "/instrument/takesNone/0/channels/0: instrument.takesNone names \
          \"demo:happened\", and nobody may emit it: it is no one's act");
    case "a schema without what its channel takes"
      (refuses
         ~schemas:[ ("DemoRequest", payload [ emitter ]) ]
         base
         "/instrument/takes/0: \"demo:limits-requested\" takes an instrument, \
          and DemoRequest has no member \"tools\"");
    case "a schema with what its channel does not take"
      (refuses
         ~schemas:[ ("DemoEvent", payload [ emitter; tools ]) ]
         base
         "/instrument/takesNone/0/channels/0: \"demo:happened\" takes no \
          instrument, and DemoEvent has a member \"tools\"");
    case "a schema with what no channel of its kind may take"
      (refuses
         ~schemas:[ ("DemoResult", payload [ tools ]) ]
         base
         "/channels/1/schema: \"demo:limits-result\" carries DemoResult, which \
          has a member \"tools\", and it neither writes nor names its emitter: \
          nothing would record what it was done with");
    case "a schema with what nobody can say, for nobody may emit its channel"
      (refuses
         ~schemas:[ ("DemoEvent", payload [ emitter; tools ]) ]
         emitted_by_nobody
         "/channels/3/schema: \"demo:happened\" carries DemoEvent, which has a \
          member \"tools\", and nobody may emit it: nothing would record what \
          it was done with");
    case "a member that is no list"
      (refuses
         ~schemas:
           [
             ( "DemoRequest",
               payload [ emitter; ("tools", component "Instrument") ] );
           ]
         base not_a_list);
    case "a member that may be an empty list"
      (refuses
         ~schemas:
           [
             ( "DemoRequest",
               payload
                 [
                   emitter;
                   ( "tools",
                     `Assoc
                       [
                         ("type", `String "array");
                         ("items", component "Instrument");
                       ] );
                 ] );
           ]
         base not_a_list);
    case "a member that is a list of something else"
      (refuses
         ~schemas:
           [
             ( "DemoRequest",
               payload
                 [
                   emitter;
                   ( "tools",
                     `Assoc
                       [
                         ("type", `String "array");
                         ("items", component "Agent");
                         ("minItems", `Int 1);
                       ] );
                 ] );
           ]
         base not_a_list);
    case "a channel that takes one, and whose payload nothing holds to it"
      (refuses
         (channels
            (nth 0 (function
              | R.Schema c -> R.Schema { c with validate = None }
              | c -> c))
            base)
         "/instrument/takes/0: instrument.takes names \
          \"demo:limits-requested\", which has no validate schema: nothing \
          holds its payload to that");
    case "a channel that takes none, and whose payload nothing holds to it"
      (refuses (validated None base)
         "/instrument/takesNone/0/channels/0: instrument.takesNone names \
          \"demo:happened\", which has no validate schema: nothing holds its \
          payload to that");
    case "an emitter named by a part alone"
      (refuses
         ~schemas:
           [
             ("DemoEvent", together [ component "DemoSent"; payload [] ]);
             ("DemoSent", payload [ emitter ]);
           ]
         (instrument (fun i -> { i with takes_none = [] }) base)
         "/instrument: \"demo:happened\" says nothing of an instrument: add it \
          to instrument.takes, or to the channels of a reason in \
          instrument.takesNone. There is no default.");
    case "a part with what its channel does not take"
      (refuses
         ~schemas:
           [
             ("DemoEvent", together [ component "DemoSent"; payload [ tools ] ]);
             ("DemoSent", payload [ emitter ]);
           ]
         base
         "/instrument/takesNone/0/channels/0: \"demo:happened\" takes no \
          instrument, and DemoEvent has a member \"tools\"");
    case "a payload whose members can't be told"
      (refuses
         ~schemas:
           [
             ("DemoEvent", together [ component "DemoSent"; payload [] ]);
             ( "DemoSent",
               `Assoc [ ("anyOf", `List [ payload [ emitter ]; payload [] ]) ]
             );
           ]
         base
         "/channels/3/schema: \"demo:happened\" carries DemoEvent, and whether \
          that names an emitter or an instrument can't be told: DemoSent is \
          neither an object stated by its members alone, nor an allOf or a \
          oneOf of such");
    case "a payload with alternatives beside its members"
      (refuses
         ~schemas:
           [
             ( "DemoEvent",
               `Assoc
                 [
                   ("type", `String "object");
                   ("properties", `Assoc [ emitter ]);
                   ("anyOf", `List [ payload [ tools ]; payload [] ]);
                 ] );
           ]
         base
         "/channels/3/schema: \"demo:happened\" carries DemoEvent, and whether \
          that names an emitter or an instrument can't be told: DemoEvent is \
          neither an object stated by its members alone, nor an allOf or a \
          oneOf of such");
    case "alternatives that add a member to an object's own"
      (refuses
         ~schemas:
           [
             ( "DemoEvent",
               `Assoc
                 [
                   ("type", `String "object");
                   ("properties", `Assoc [ emitter ]);
                   ("oneOf", `List [ payload [ tools ]; payload [] ]);
                 ] );
           ]
         base
         "/channels/3/schema: \"demo:happened\" carries DemoEvent, and whether \
          that names an emitter or an instrument can't be told: DemoEvent is \
          neither an object stated by its members alone, nor an allOf or a \
          oneOf of such");
    case
      "alternatives that narrow an object's own members, one of them what its \
       channel does not take"
      (refuses
         ~schemas:
           [
             ( "DemoEvent",
               `Assoc
                 [
                   ("type", `String "object");
                   ("properties", `Assoc [ emitter; tools ]);
                   ( "oneOf",
                     `List
                       [
                         `Assoc [ ("required", `List [ `String "tools" ]) ];
                         `Assoc
                           [
                             ("properties", `Assoc [ emitter ]);
                             ( "not",
                               `Assoc
                                 [ ("required", `List [ `String "tools" ]) ] );
                           ];
                       ] );
                 ] );
           ]
         base
         "/instrument/takesNone/0/channels/0: \"demo:happened\" takes no \
          instrument, and DemoEvent has a member \"tools\"");
    case "an alternative without what its channel takes"
      (refuses
         ~schemas:
           [
             ( "DemoRequest",
               `Assoc
                 [
                   ( "oneOf",
                     `List [ component "DemoWith"; component "DemoWithout" ] );
                 ] );
             ("DemoWith", payload [ emitter; tools ]);
             ("DemoWithout", payload [ emitter ]);
           ]
         base
         "/instrument/takes/0: \"demo:limits-requested\" takes an instrument, \
          and DemoWithout has no member \"tools\"");
    case "an emitter named by an alternative alone"
      (refuses
         ~schemas:
           [
             ("DemoEvent", `Assoc [ ("oneOf", `List [ component "DemoSent" ]) ]);
             ("DemoSent", payload [ emitter ]);
           ]
         (instrument (fun i -> { i with takes_none = [] }) base)
         "/instrument: \"demo:happened\" says nothing of an instrument: add it \
          to instrument.takes, or to the channels of a reason in \
          instrument.takesNone. There is no default.");
    case "a doc that breaks a line"
      (refuses
         (instrument (fun i -> { i with doc = [ String "One.\nTwo." ] }) base)
         "/instrument/doc/0: breaks a line or holds a tab; a writer lays the \
          text out");
    case "a reason that breaks a line"
      (refuses
         (instrument
            (fun i ->
              {
                i with
                takes_none =
                  [ { why = "Two\nlines."; channels = [ "demo:happened" ] } ];
              })
            base)
         "/instrument/takesNone/0/why: breaks a line or holds a tab; a writer \
          lays the text out");
  ]

let () =
  Alcotest.run "registry_rules"
    [
      ("axes", axes);
      ("emitters", emitters);
      ("instruments", instruments);
      ("payloads", payloads);
      ("trace", trace);
      ("text", text);
      ("failures", failures);
    ]
