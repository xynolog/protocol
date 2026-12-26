open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_surface

(* What the caller did it with, which they may leave unsaid: the last argument
   of each method and member that records an act, as [command], what it sends,
   states it. *)
let instrument command : parameters_item =
  Value
    {
      parameter = "instrument";
      schema =
        Some
          (Reference
             {
               ref = Author.ref_at command "/properties/instrument";
               type_arguments = None;
             });
      required = false;
      absent = None;
      refused = None;
    }

(* What a case's caller did it with. *)
let stated : Yojson.Safe.t =
  `List
    [
      `Assoc
        [
          ("name", `String "gemma3:27b");
          ("provider", `String "ollama");
          ("settings", `Assoc [ ("temperature", `Float 0.2) ]);
        ];
      `Assoc [ ("name", `String "notes-app"); ("version", `String "3.1") ];
    ]

(* An argument whose schema is [ref]. *)
let taking ?(required = true) parameter ref : parameters_item =
  Value
    {
      parameter;
      schema = Some (Reference { ref; type_arguments = None });
      required;
      absent = None;
      refused = None;
    }

let giving ref : schema option = Some (Reference { ref; type_arguments = None })

(* A case with nothing to say of its answer. *)
let case ?why args sends : cases_item =
  {
    why;
    args = `Assoc args;
    sends = `Assoc sends;
    answers = None;
    then_ = None;
    correlation_id = None;
  }

(* A paper, and the text that was read from it: the checksum of each. *)
let paper_checksum =
  "9a51458454822acedb1b4876223373f5bd269e682b9d8353baa68aba3363535f"

let text_checksum =
  "ef0eabd592fe4a3676ebd63688b9c7fc0ed61bc64cb839126318d39b448f4404"

let paper : Yojson.Safe.t =
  `Assoc
    [
      ("mediaType", `String "application/pdf");
      ("rel", `String "display");
      ("checksum", `String paper_checksum);
    ]

let anchored_text ~checksum ~read_from : Yojson.Safe.t =
  `Assoc
    [
      ("mediaType", `String Definitions_schemas.Page_anchored_text.media_type);
      ("rel", `String Definitions_schemas.Anchored_text_fields.role);
      ("checksum", `String checksum);
      ("contentChecksum", `String read_from);
    ]

(* The record's description of a resource that has [representations]. *)
let described representations : Yojson.Safe.t =
  `Assoc
    [
      ( "resource",
        `Assoc
          [
            ("@context", `String "https://schema.org/");
            ("@id", `String "res-1");
            ("name", `String "A paper");
            ("representations", `List representations);
          ] );
      ("lastSequence", `Int 1);
    ]

(* The conversation, turn and run every case of one names. *)
let in_conversation = ("conversationId", `String "c-1")
let the_turn = ("turnId", `String "t-2")
let the_run = ("runId", `String "run-1")

(* The argument that names the conversation a method is of. *)
let the_conversation =
  taking "conversationId" (Author.ref Definitions_schemas.Conversation_id.v)

(* A method that sends a [request] of a conversation, and its cases: what it
   sends is what it is given, with what the caller did it with or without. *)
let recorded method_ request command parameters args : methods_item =
  let args = in_conversation :: args in
  let with_instrument = args @ [ ("instrument", stated) ] in
  {
    method_;
    shape = Promise;
    via = Request { request };
    parameters = (the_conversation :: parameters) @ [ instrument command ];
    returns = None;
    cases =
      [
        case args args;
        case ~why:"the caller says what they did it with" with_instrument
          with_instrument;
      ];
  }

let v =
  Author.table "client" "surface" ~stamp
    {
      comment =
        "The surface of a Xynolog client: every namespace, every method, the \
         shape of what it returns, and what calling it does first. Its \
         behaviour is run: each SDK's surface test calls every method as each \
         of its `cases` states and holds what the call did to the row. Which \
         methods an SDK has is held by its own surface test, where the test \
         keeps a census of them; what each takes and returns is held by no \
         check yet. `parameters` is what a method takes, in order: each \
         parameter by the name its cases' `args` give it, whether a caller \
         must give it, and either its `schema` (a component, a member within \
         one, or a client type of definitions/schemas/client/types, so that \
         every object is named; or a scalar where none states it) or, for a \
         callback, the schema of what each call hands it (`calls`). Protocol's \
         compiler holds each case to its method's `parameters` \
         (compiler/lib/client_surface.ml): a case gives no argument the method \
         does not take, every one it requires, and each as its parameter's \
         schema says. A null is a value, which a caller gives only where the \
         schema admits it. Every SDK takes each parameter the table states, \
         and none another: an SDK's name for one is the table's, spelled by \
         its language's convention, and how it takes one is its language's \
         (positionally, by keyword, or as a member of a record its writer \
         makes of an object whose members a caller may each leave out), as is \
         the type it holds a count of milliseconds as. A language's own means \
         of cancelling a call (Go's `context.Context`, C#'s \
         `CancellationToken`) is no parameter here. The consumer-owned \
         generator is to write each SDK's namespace types from each method's \
         `parameters` and `shape`. A method name is the table's, in camelCase; \
         an SDK spells it by its language's convention (`resourceContent` is \
         `resource_content` in Rust and `ResourceContent` in Go, whose first \
         letter is a capital), and a namespace whose name is a keyword there \
         takes a trailing underscore (`yield_`, `match_`). Swift keeps both \
         names, including its contextual `yield`. Neither is a keyword in \
         Kotlin, which keeps both names; Java reaches them through their \
         getters (`getYield()`), which Java's contextual `yield` does not \
         touch. An `events` row is a property named `<method>$` in TypeScript. \
         The table names no SDK that lacks part of the surface: which SDK \
         lacks a method, a member, a unit, a module or a clock's maker, or is \
         still to have one, and why, is each SDK repository's to record. Add a \
         row here before adding a method to any SDK. `worker` is the surface \
         of what a worker is handed: the claims `job.claim` returns, and a job \
         the worker holds. Each lists its members by name, and every SDK is to \
         match the list both ways: it lacks no member the list has, and has no \
         public member the list lacks. No check holds an SDK to the list yet. \
         A member is matched by its name alone, spelled as its language spells \
         it, and its form is its language's: what a held job states is a \
         property in TypeScript and Python and a method in Rust, and a \
         property that gives a stream of values is named `<member>$` in \
         TypeScript. What a language's own protocols give a type is no member \
         here: how a type is made, Python's names that begin with an \
         underscore, its `__aenter__` and `__anext__` among them, Rust's trait \
         implementations, and what a TypeScript class inherits from a class \
         the SDK does not declare. `named` gives the name an SDK has the \
         member under where its ecosystem has a name of its own for it, and \
         why: that SDK then has that name, and not the table's as well. \
         `takes` marks a member a held job has as its verb's: for each verb, \
         the schema of what the member takes. What a member does is not held \
         here and these rows have no cases: contract/WORKER-CONTRACT.md states \
         it, and the worker conformance suite (conformance/worker) holds each \
         SDK to it. Add a member here before adding it to any SDK. \
         `stateUnits` lists each state unit: what each SDK makes it as \
         (`made`), and its members by name. Every SDK is to match it both \
         ways, and no check holds one to it yet: it declares every unit, each \
         as a `StateUnit`; every `StateUnit` it declares among its units is \
         one a row makes; and each of its units has every member the list has \
         and no public member the list lacks. A member is matched by its name \
         alone, spelled as its language spells it, and its form is its \
         language's, as for `worker`. `dispose` is no member here: every unit \
         has it, being a `StateUnit`. How a unit is made is stated apart from \
         its members: every unit can be made from outside its SDK, by the \
         type's own public constructor (Rust's `pub fn new` in the type's own \
         `impl`, Python's class), or by the public function that `madeBy` \
         names for that SDK, spelled as that SDK spells it, where the \
         constructor is not what makes it; Go has no constructors, so every Go \
         unit names one. No unit is without a public way to make it, and a \
         `madeBy` names a function its SDK has publicly. Public is reachable \
         from outside the SDK, including what Swift declares `public` or \
         `open`: what TypeScript's entry exports, an item a module Rust's \
         crate root reaches declares or re-exports, a name in the `__all__` of \
         a Python module whose path has no private part, what Kotlin declares \
         `public`, and what Go exports from a package that is not internal. \
         What a unit does is not held here: each SDK's tests of its units hold \
         that. Add a unit or a member here before adding it to any SDK. `wire` \
         is the typed bus over a client's transport, which every client hands \
         out as `wire`: what each SDK makes it as (`made`), and its members by \
         name. Every SDK is to match it both ways, as for a state unit, and no \
         check holds one to it yet: it declares a bus, and its bus has every \
         member the list has and no public member the list lacks. A member is \
         matched by its name alone, as for `worker`; how a bus is made is no \
         member. A Go method takes no type parameters, so a member of Go's bus \
         that is generic in its channel is a function of its package that \
         takes the bus (`Emit(ctx, w, bus.MarkSubmit, payload)`). TypeScript's \
         bus is read where @xynolog/core declares it. A transport is no \
         member: a bus hands out none. Add a member here before adding it to \
         any SDK. `storage` is where a client keeps text under a key: the \
         interface an application implements (a trait in Rust, a protocol in \
         Python), what each SDK names it (`made`), and its members by name. \
         Every SDK is to match it both ways, as for `wire`, and no check holds \
         one to it yet: it declares a storage, and its storage has every \
         member the list has and no public member the list lacks. A member is \
         matched by its name alone, as for `worker`. What implements a storage \
         is not read here. Add a member here before adding it to any SDK. \
         `modules` is what each SDK has beside its namespaces: the free \
         functions, types and values of its modules, each module with its \
         members. Every SDK is to match the list both ways: it has each \
         member, but those its repository records it lacks, and it has no \
         public free function, type or value beside its namespaces that the \
         list lacks. Add a member here before adding it to any SDK. A member \
         is named as the table spells it and matched by its `kind`: a \
         `function` is spelled by each language's convention, a `reader` as a \
         function but `get` and its name in TypeScript, a `type` as the table \
         spells it, and a `constant` in capitals with underscores, but as a \
         function is in Go and C#, as the table spells it in Swift and \
         Haskell, and in lowercase with underscores in OCaml. `named` gives an \
         SDK's own name where the rule does not, and is stale once it is not \
         so. `clock` is what a caller controls of an SDK's time and chance: \
         the clock every wait keeps, and the random source every jitter draws, \
         one row each. For every SDK a row says either how a caller controls \
         the source from outside the SDK (`outside`), or which public makers \
         take it (`takes`): each maker as its SDK spells it (`Type.member`, or \
         `Type::member` in Rust, for a type's function), with the types it \
         takes the source as. Every SDK is to match it both ways, and no check \
         holds one to it yet: every public way of making a listed maker takes \
         each of its types, or is handed another maker of the row that takes \
         them already, and keeps that one's; and no parameter or field of an \
         `outside` SDK has a type the row's `typeWords` name. When a wait ends \
         under a moved clock is definitions/tables/client/clock_cases.ml's.";
      shapes =
        {
          promise =
            "Asked once, answered once: the value, or a failure with a code.";
          stream =
            "A long-running operation: what it reports as it goes, then its \
             final value. Awaited, it gives the final value.";
          delegation =
            "A job another party does: the job's events as it goes, the \
             queue's naming of it the first of them and its completion the \
             last. Awaited, it gives the completion.";
          upload =
            "An upload in flight: its progress, then what the upload is \
             answered with. Awaited, it gives the answer.";
          cache =
            "A live query. Building it touches nothing; its one-shot read asks \
             the service now.";
          signal =
            "Fire-and-forget: nothing is awaited, and no value is returned. A \
             call whose payload cannot be written (one holding a NaN or an \
             infinity, TRANSPORT-CONTRACT.md) fails in the caller's own call, \
             as every other call does, and nothing is sent or published. How a \
             call fails is its language's: an error returned, or one raised.";
          count =
            "A drive at the other participants: resolves with how many the \
             gateway reached, or with no count when it kept none.";
          events =
            "The events of one channel of the client's own bus, from now on.";
          claims =
            "A worker's claims: each job it comes to hold, one at a time, from \
             the first claim on. A held job starts, reports and settles \
             itself.";
        };
      via =
        {
          request =
            "A request of a bus operation, answered on its result or failure \
             channel.";
          emit = "A frame sent over the wire, with no reply awaited.";
          local = "A frame published on the client's own bus and nowhere else.";
          content =
            "An operation of the content transport: putBinary, \
             putRepresentation, putAnchoredText, putMessage, putGivenText, \
             getBinary, getBinaryStream, getResourceGraph, getAnnotations, \
             getConversation or getConversationRun.";
          gateway =
            "One of the gateway's own operations: getCurrentUser, \
             getMediaToken, getProtectedResourceMetadata, healthCheck or \
             getStatus.";
          observes =
            "The channel of the client's own bus whose frames an `events` row \
             gives.";
        };
      fixtures =
        {
          context =
            `Assoc
              [
                ( "focus",
                  `Assoc
                    [
                      ("kind", `String "resource");
                      ( "resource",
                        `Assoc
                          [
                            ("@context", `String "https://schema.org");
                            ("@id", `String "res-1");
                            ("name", `String "A resource");
                            ( "representations",
                              `List
                                [
                                  `Assoc
                                    [
                                      ("mediaType", `String "text/plain");
                                      ("rel", `String "display");
                                    ];
                                ] );
                          ] );
                    ] );
                ("graph", `Assoc [ ("nodes", `List []); ("edges", `List []) ]);
                ("metadata", `Assoc []);
              ];
          selector =
            `Assoc
              [
                ("type", `String "TextQuoteSelector"); ("exact", `String "hello");
              ];
        };
      namespaces =
        [
          {
            namespace = "frame";
            docs =
              "The knowledge base's vocabulary: what kinds of things exist.";
            methods =
              [
                {
                  method_ = "addEntityType";
                  shape = Promise;
                  via = Request { request = "frame:add-entity-type" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "type";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Frame_add_entity_type_command
                                       .v "/properties/tag";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument
                        Definitions_schemas.Frame_add_entity_type_command.v;
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Frame_add_ok_response.v
                               "/properties/changed";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("type", `String "Person") ];
                        sends = `Assoc [ ("tag", `String "Person") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "the caller says what they did it with";
                        args =
                          `Assoc
                            [
                              ("type", `String "Person"); ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ("tag", `String "Person"); ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "addEntityTypes";
                  shape = Promise;
                  via = Request { request = "frame:add-entity-type" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "types";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Get_entity_types_response
                                       .v "/properties/entityTypes";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument
                        Definitions_schemas.Frame_add_entity_type_command.v;
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Get_entity_types_response.v
                               "/properties/entityTypes";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some "one request per type, in order, each awaited";
                        args =
                          `Assoc
                            [
                              ( "types",
                                `List [ `String "Person"; `String "Place" ] );
                            ];
                        sends = `Assoc [ ("tag", `String "Person") ];
                        answers = Some (`Assoc [ ("changed", `Bool true) ]);
                        then_ =
                          Some
                            [
                              Request
                                {
                                  request = "frame:add-entity-type";
                                  sends = `Assoc [ ("tag", `String "Place") ];
                                };
                            ];
                        correlation_id = None;
                      };
                      {
                        why =
                          Some "each request says what the caller did it with";
                        args =
                          `Assoc
                            [
                              ( "types",
                                `List [ `String "Person"; `String "Place" ] );
                              ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ("tag", `String "Person"); ("instrument", stated);
                            ];
                        answers = Some (`Assoc [ ("changed", `Bool true) ]);
                        then_ =
                          Some
                            [
                              Request
                                {
                                  request = "frame:add-entity-type";
                                  sends =
                                    `Assoc
                                      [
                                        ("tag", `String "Place");
                                        ("instrument", stated);
                                      ];
                                };
                            ];
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "addTagSchema";
                  shape = Promise;
                  via = Request { request = "frame:add-tag-schema" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "schema";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref Definitions_schemas.Tag_schema.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument
                        Definitions_schemas.Frame_add_tag_schema_command.v;
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Frame_add_ok_response.v
                               "/properties/changed";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ( "schema",
                                `Assoc
                                  [
                                    ("id", `String "s1");
                                    ("name", `String "Structure");
                                    ( "description",
                                      `String "Parts of an argument" );
                                    ("domain", `String "legal");
                                    ("tags", `List []);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ( "schema",
                                `Assoc
                                  [
                                    ("id", `String "s1");
                                    ("name", `String "Structure");
                                    ( "description",
                                      `String "Parts of an argument" );
                                    ("domain", `String "legal");
                                    ("tags", `List []);
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "the caller says what they did it with";
                        args =
                          `Assoc
                            [
                              ( "schema",
                                `Assoc
                                  [
                                    ("id", `String "s1");
                                    ("name", `String "Structure");
                                    ( "description",
                                      `String "Parts of an argument" );
                                    ("domain", `String "legal");
                                    ("tags", `List []);
                                  ] );
                              ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ( "schema",
                                `Assoc
                                  [
                                    ("id", `String "s1");
                                    ("name", `String "Structure");
                                    ( "description",
                                      `String "Parts of an argument" );
                                    ("domain", `String "legal");
                                    ("tags", `List []);
                                  ] );
                              ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "browse";
            docs =
              "Reads: live queries, one-shot reads, and this viewer's own \
               signals.";
            methods =
              [
                {
                  method_ = "resource";
                  shape = Cache;
                  via = Request { request = "browse:resource-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Resource_descriptor.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "resources";
                  shape = Cache;
                  via = Request { request = "browse:resources-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "filters";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas
                                       .Browse_resources_request
                                       .v;
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.List_resources_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = Some "no filters: the page is the Archivist's";
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ( "filters",
                                `Assoc
                                  [
                                    ("archived", `Bool false);
                                    ("entityType", `String "Person");
                                    ("limit", `Int 5);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("archived", `Bool false);
                              ("entityType", `String "Person");
                              ("limit", `Int 5);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a page further on: the resources before it are \
                             passed over";
                        args =
                          `Assoc
                            [
                              ( "filters",
                                `Assoc
                                  [ ("limit", `Int 50); ("offset", `Int 100) ]
                              );
                            ];
                        sends =
                          `Assoc [ ("limit", `Int 50); ("offset", `Int 100) ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "annotations";
                  shape = Cache;
                  via = Content { content = "getAnnotations" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Get_annotations_response.v
                               "/properties/annotations";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "annotation";
                  shape = Cache;
                  via = Request { request = "browse:annotation-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref = Author.ref Definitions_schemas.Annotation.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "conversations";
                  shape = Cache;
                  via = Request { request = "browse:conversations-requested" };
                  parameters =
                    [
                      taking ~required:false "filters"
                        (Author.ref
                           Definitions_schemas.Browse_conversations_request.v);
                    ];
                  returns =
                    giving
                      (Author.ref
                         Definitions_schemas.List_conversations_response.v);
                  cases =
                    [
                      case ~why:"no filters: the page is the Archivist's" [] [];
                      case
                        ~why:
                          "a page further on: the conversations before it are \
                           passed over"
                        [
                          ( "filters",
                            `Assoc [ ("limit", `Int 50); ("offset", `Int 100) ]
                          );
                        ]
                        [ ("limit", `Int 50); ("offset", `Int 100) ];
                      case ~why:"the conversations it names, and no other"
                        [
                          ( "filters",
                            `Assoc
                              [
                                ( "conversationIds",
                                  `List [ `String "c-1"; `String "c-2" ] );
                              ] );
                        ]
                        [
                          ( "conversationIds",
                            `List [ `String "c-1"; `String "c-2" ] );
                        ];
                    ];
                };
                {
                  method_ = "conversation";
                  shape = Cache;
                  via = Content { content = "getConversation" };
                  parameters = [ the_conversation ];
                  returns =
                    giving (Author.ref Definitions_schemas.Conversation.v);
                  cases = [ case [ in_conversation ] [ in_conversation ] ];
                };
                {
                  method_ = "conversationRun";
                  shape = Cache;
                  via = Content { content = "getConversationRun" };
                  parameters =
                    [
                      the_conversation;
                      taking "runId" (Author.ref Definitions_schemas.Run_id.v);
                    ];
                  returns =
                    giving
                      (Author.ref Definitions_schemas.Conversation_run_detail.v);
                  cases =
                    [
                      case
                        [ in_conversation; the_run ]
                        [ in_conversation; the_run ];
                    ];
                };
                {
                  method_ = "entityTypes";
                  shape = Cache;
                  via = Request { request = "browse:entity-types-requested" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Get_entity_types_response.v
                               "/properties/entityTypes";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "tagSchemas";
                  shape = Cache;
                  via = Request { request = "browse:tag-schemas-requested" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Get_tag_schemas_response.v
                               "/properties/tagSchemas";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "engines";
                  shape = Cache;
                  via = Request { request = "browse:engines-requested" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Engines_with_limits.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "the engines are asked for first; each key \
                             holder's limits after it";
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "events";
                  shape = Cache;
                  via = Request { request = "browse:events-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Get_events_response.v
                               "/properties/events";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "resourceContent";
                  shape = Promise;
                  via = Content { content = "getBinary" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Scalar
                         {
                           type_ = String;
                           minimum = None;
                           maximum = None;
                           format = None;
                           description =
                             "The resource's text: its bytes decoded as \
                              contract/W3C-SELECTORS.md states, a byte-order \
                              mark first, then the charset the content \
                              transport answered with, then UTF-8. A media \
                              type whose text is not its bytes is refused.";
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "resourceGraph";
                  shape = Promise;
                  via = Content { content = "getResourceGraph" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Get_resource_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "resourceAnchoredText";
                  shape = Promise;
                  via = Request { request = "browse:resource-requested" };
                  parameters =
                    [
                      taking "resourceId"
                        (Author.ref Definitions_schemas.Resource_id.v);
                    ];
                  returns =
                    giving
                      (Author.ref Definitions_schemas.Anchored_text_answer.v);
                  cases =
                    [
                      {
                        (case
                           ~why:
                             "the description names a text read from the \
                              display's bytes, which is read by its checksum"
                           [ ("resourceId", `String "res-1") ]
                           [ ("resourceId", `String "res-1") ])
                        with
                        answers =
                          Some
                            (described
                               [
                                 paper;
                                 anchored_text ~checksum:text_checksum
                                   ~read_from:paper_checksum;
                               ]);
                        then_ =
                          Some
                            [
                              Content
                                {
                                  content = "getBinary";
                                  sends =
                                    `Assoc
                                      [
                                        ("resourceId", `String "res-1");
                                        ("checksum", `String text_checksum);
                                      ];
                                };
                            ];
                      };
                      {
                        (case
                           ~why:
                             "where it names none, there is nothing further to \
                              read"
                           [ ("resourceId", `String "res-1") ]
                           [ ("resourceId", `String "res-1") ])
                        with
                        answers = Some (described [ paper ]);
                      };
                    ];
                };
                {
                  method_ = "resourceRepresentation";
                  shape = Promise;
                  via = Content { content = "getBinary" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "checksum";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Representation.v
                                       "/properties/checksum";
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Resource_representation.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a representation other than the display is asked \
                             for by its checksum";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "checksum",
                                `String
                                  "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"
                              );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "checksum",
                                `String
                                  "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"
                              );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "resourceRepresentationStream";
                  shape = Promise;
                  via = Content { content = "getBinaryStream" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "checksum";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Representation.v
                                       "/properties/checksum";
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas
                               .Resource_representation_stream
                               .v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a representation other than the display is asked \
                             for by its checksum";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "checksum",
                                `String
                                  "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"
                              );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "checksum",
                                `String
                                  "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"
                              );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "resourceEvents";
                  shape = Promise;
                  via = Request { request = "browse:events-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Get_events_response.v
                               "/properties/events";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "annotationHistory";
                  shape = Promise;
                  via =
                    Request { request = "browse:annotation-history-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas
                               .Get_annotation_history_response
                               .v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "files";
                  shape = Promise;
                  via = Request { request = "browse:directory-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "dirPath";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Browse_directory_request
                                       .v "/properties/path";
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "sort";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Browse_directory_request
                                       .v "/properties/sort";
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas
                               .Browse_directory_result_response
                               .v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = Some "no arguments: the root, by name";
                        args = `Assoc [];
                        sends =
                          `Assoc
                            [ ("path", `String "."); ("sort", `String "name") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("dirPath", `String "docs");
                              ("sort", `String "mtime");
                            ];
                        sends =
                          `Assoc
                            [
                              ("path", `String "docs"); ("sort", `String "mtime");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "kb";
                  shape = Promise;
                  via = Request { request = "browse:kb-requested" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref = Author.ref Definitions_schemas.Kb_description.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "click";
                  shape = Signal;
                  via = Local { local = "browse:click" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "anchorRect";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Browse_click_event.v
                                       "/properties/anchorRect";
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("annotationId", `String "ann-1") ];
                        sends = `Assoc [ ("annotationId", `String "ann-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "A viewer that knows where the clicked annotation \
                             is on screen says so: the anchorRect rides the \
                             local frame beside the id.";
                        args =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ( "anchorRect",
                                `Assoc
                                  [
                                    ("x", `Int 10);
                                    ("y", `Int 20);
                                    ("width", `Int 30);
                                    ("height", `Int 40);
                                    ("top", `Int 20);
                                    ("right", `Int 40);
                                    ("bottom", `Int 60);
                                    ("left", `Int 10);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ( "anchorRect",
                                `Assoc
                                  [
                                    ("x", `Int 10);
                                    ("y", `Int 20);
                                    ("width", `Int 30);
                                    ("height", `Int 40);
                                    ("top", `Int 20);
                                    ("right", `Int 40);
                                    ("bottom", `Int 60);
                                    ("left", `Int 10);
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "openResource";
                  shape = Signal;
                  via = Local { local = "browse:resource-open" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "resourceViewed";
                  shape = Signal;
                  via = Emit { emit = "browse:resource-viewed" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = Some "a report, so it goes over the wire";
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "mark";
            docs =
              "Annotations: their creation and removal, a resource's own \
               metadata, and the annotating of a resource delegated as a job.";
            methods =
              [
                {
                  method_ = "annotation";
                  shape = Promise;
                  via = Request { request = "mark:create-request" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "input";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas
                                       .Create_annotation_request
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument Definitions_schemas.Mark_create_request.v;
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Mark_create_ok_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = Some "the resource is the annotation's target";
                        args =
                          `Assoc
                            [
                              ( "input",
                                `Assoc
                                  [
                                    ("motivation", `String "highlighting");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-1") ] );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "request",
                                `Assoc
                                  [
                                    ("motivation", `String "highlighting");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-1") ] );
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "the caller says what they made it with, beside \
                             the annotation and not in it";
                        args =
                          `Assoc
                            [
                              ( "input",
                                `Assoc
                                  [
                                    ("motivation", `String "highlighting");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-1") ] );
                                  ] );
                              ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "request",
                                `Assoc
                                  [
                                    ("motivation", `String "highlighting");
                                    ( "target",
                                      `Assoc [ ("source", `String "res-1") ] );
                                  ] );
                              ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "delete";
                  shape = Promise;
                  via = Request { request = "mark:delete" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument Definitions_schemas.Mark_delete_command.v;
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "the caller says what they did it with";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                              ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                              ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "archive";
                  shape = Promise;
                  via = Request { request = "mark:archive" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument Definitions_schemas.Mark_archive_command.v;
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "the caller says what they did it with";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "unarchive";
                  shape = Promise;
                  via = Request { request = "mark:unarchive" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument Definitions_schemas.Mark_unarchive_command.v;
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "the caller says what they did it with";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "updateEntityTypes";
                  shape = Promise;
                  via = Request { request = "mark:update-entity-types" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "current";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Mark_update_entity_types_command
                                       .v "/properties/currentEntityTypes";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "updated";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Mark_update_entity_types_command
                                       .v "/properties/updatedEntityTypes";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument
                        Definitions_schemas.Mark_update_entity_types_command.v;
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("current", `List [ `String "Person" ]);
                              ( "updated",
                                `List [ `String "Person"; `String "Place" ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("currentEntityTypes", `List [ `String "Person" ]);
                              ( "updatedEntityTypes",
                                `List [ `String "Person"; `String "Place" ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "the caller says what they did it with";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("current", `List [ `String "Person" ]);
                              ("updated", `List [ `String "Place" ]);
                              ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("currentEntityTypes", `List [ `String "Person" ]);
                              ("updatedEntityTypes", `List [ `String "Place" ]);
                              ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                recorded "nameConversation" "mark:name-conversation"
                  Definitions_schemas.Mark_name_conversation_command.v
                  [
                    taking "name"
                      (Author.ref_at
                         Definitions_schemas.Mark_name_conversation_command.v
                         "/properties/name");
                  ]
                  [ ("name", `String "Where the river begins") ];
                {
                  method_ = "delegate";
                  shape = Delegation;
                  via = Request { request = "job:create" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "params";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Mark_job_params.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Mark_job_complete_command.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "the namespace is the verb, so the job is a mark \
                             job; its parameters state its motivation";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [ ("motivation", `String "highlighting") ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "mark");
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [ ("motivation", `String "highlighting") ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "linking");
                                    ("entityTypes", `List [ `String "Person" ]);
                                    ("includeDescriptiveReferences", `Bool true);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "mark");
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "linking");
                                    ("entityTypes", `List [ `String "Person" ]);
                                    ("includeDescriptiveReferences", `Bool true);
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a tagging job is given what a tagging job takes, \
                             each parameter under its own name";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "tagging");
                                    ("schemaId", `String "s1");
                                    ("categories", `List [ `String "claim" ]);
                                    ("language", `String "en");
                                    ("sourceLanguage", `String "fr");
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "mark");
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "tagging");
                                    ("schemaId", `String "s1");
                                    ("categories", `List [ `String "claim" ]);
                                    ("language", `String "en");
                                    ("sourceLanguage", `String "fr");
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "an assessing job is given what an assessing job \
                             takes";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "assessing");
                                    ("instructions", `String "be brief");
                                    ("tone", `String "critical");
                                    ("density", `Float 2.5);
                                    ("language", `String "en");
                                    ("sourceLanguage", `String "fr");
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "mark");
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "assessing");
                                    ("instructions", `String "be brief");
                                    ("tone", `String "critical");
                                    ("density", `Float 2.5);
                                    ("language", `String "en");
                                    ("sourceLanguage", `String "fr");
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "commenting");
                                    ("tone", `String "scholarly");
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "mark");
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "commenting");
                                    ("tone", `String "scholarly");
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "request";
                  shape = Signal;
                  via = Local { local = "mark:requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "source";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Mark_requested_event
                                       .v "/properties/source";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "selector";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Mark_requested_event
                                       .v "/properties/selector";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "motivation";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Mark_requested_event
                                       .v "/properties/motivation";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("source", `String "res-1");
                              ( "selector",
                                `Assoc [ ("$fixture", `String "selector") ] );
                              ("motivation", `String "highlighting");
                            ];
                        sends =
                          `Assoc
                            [
                              ("source", `String "res-1");
                              ( "selector",
                                `Assoc [ ("$fixture", `String "selector") ] );
                              ("motivation", `String "highlighting");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "submit";
                  shape = Signal;
                  via = Local { local = "mark:submit" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "input";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Mark_submit_event.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ( "input",
                                `Assoc
                                  [
                                    ("source", `String "res-1");
                                    ("motivation", `String "highlighting");
                                    ( "selector",
                                      `Assoc
                                        [ ("$fixture", `String "selector") ] );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("source", `String "res-1");
                              ("motivation", `String "highlighting");
                              ( "selector",
                                `Assoc [ ("$fixture", `String "selector") ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "reportDeleteError";
                  shape = Signal;
                  via = Local { local = "mark:delete-error" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "input";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_error_event
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ( "input",
                                `Assoc
                                  [
                                    ("resourceId", `String "res-1");
                                    ("message", `String "the delete was refused");
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("message", `String "the delete was refused");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "bind";
            docs = "Linking a reference to what it refers to.";
            methods =
              [
                {
                  method_ = "body";
                  shape = Promise;
                  via = Request { request = "bind:update-body" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "operations";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Bind_update_body_command
                                       .v "/properties/operations";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      instrument Definitions_schemas.Bind_update_body_command.v;
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                              ( "operations",
                                `List [ `Assoc [ ("op", `String "remove") ] ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                              ( "operations",
                                `List [ `Assoc [ ("op", `String "remove") ] ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "the caller says what they did it with";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                              ( "operations",
                                `List [ `Assoc [ ("op", `String "remove") ] ] );
                              ("instrument", stated);
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                              ( "operations",
                                `List [ `Assoc [ ("op", `String "remove") ] ] );
                              ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "initiate";
                  shape = Signal;
                  via = Local { local = "bind:initiate" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "input";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Bind_initiate_command
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ( "input",
                                `Assoc
                                  [
                                    ("annotationId", `String "ann-1");
                                    ("resourceId", `String "res-1");
                                    ("defaultTitle", `String "A title");
                                    ("entityTypes", `List [ `String "Person" ]);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                              ("defaultTitle", `String "A title");
                              ("entityTypes", `List [ `String "Person" ]);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "reportBodyError";
                  shape = Signal;
                  via = Local { local = "bind:body-error" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "input";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_error_event
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ( "input",
                                `Assoc
                                  [
                                    ("resourceId", `String "res-1");
                                    ("message", `String "the link was refused");
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("message", `String "the link was refused");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "gather";
            docs =
              "Assembling the context a model is given, and what refers to a \
               resource.";
            methods =
              [
                {
                  method_ = "annotation";
                  shape = Stream;
                  via = Request { request = "gather:requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "options";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas
                                       .Gather_annotation_options
                                       .v;
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Gather_annotation_complete.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "no options: the window and the contexts are the \
                             Librarian's";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                              ("options", `Assoc [ ("contextWindow", `Int 500) ]);
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                              ("options", `Assoc [ ("contextWindow", `Int 500) ]);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a context asked for or left out is sent as \
                             stated, false as well as true; the window not \
                             stated is not sent";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                              ( "options",
                                `Assoc
                                  [
                                    ("includeSourceContext", `Bool false);
                                    ("includeTargetContext", `Bool true);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                              ( "options",
                                `Assoc
                                  [
                                    ("includeSourceContext", `Bool false);
                                    ("includeTargetContext", `Bool true);
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "resource";
                  shape = Promise;
                  via = Request { request = "gather:resource-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "options";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas
                                       .Gather_resource_options
                                       .v;
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref Definitions_schemas.Gathered_context.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "no options: two hops, ten resources, their \
                             content and no summary";
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "options",
                                `Assoc
                                  [
                                    ("depth", `Int 2);
                                    ("maxResources", `Int 10);
                                    ("includeContent", `Bool true);
                                    ("includeSummary", `Bool false);
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "options",
                                `Assoc
                                  [
                                    ("depth", `Int 1);
                                    ("maxResources", `Int 3);
                                    ("includeContent", `Bool false);
                                    ("includeSummary", `Bool true);
                                    ( "excludeEntityTypes",
                                      `List [ `String "Question" ] );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "options",
                                `Assoc
                                  [
                                    ("depth", `Int 1);
                                    ("maxResources", `Int 3);
                                    ("includeContent", `Bool false);
                                    ("includeSummary", `Bool true);
                                    ( "excludeEntityTypes",
                                      `List [ `String "Question" ] );
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "an empty exclusion is no exclusion, and is not \
                             sent";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "options",
                                `Assoc [ ("excludeEntityTypes", `List []) ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "options",
                                `Assoc
                                  [
                                    ("depth", `Int 2);
                                    ("maxResources", `Int 10);
                                    ("includeContent", `Bool true);
                                    ("includeSummary", `Bool false);
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "referencedBy";
                  shape = Cache;
                  via = Request { request = "gather:referenced-by-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "filters";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Referenced_by_filters
                                       .v;
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Get_referenced_by_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = Some "no filters: the page is the Librarian's";
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "filters",
                                `Assoc
                                  [
                                    ("motivation", `String "linking");
                                    ("limit", `Int 5);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("motivation", `String "linking");
                              ("limit", `Int 5);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a page further on: what comes before it is passed \
                             over";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "filters",
                                `Assoc
                                  [ ("limit", `Int 50); ("offset", `Int 100) ]
                              );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("limit", `Int 50);
                              ("offset", `Int 100);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "match";
            docs =
              "Searching: for what a reference could refer to, and for \
               resources by text.";
            methods =
              [
                {
                  method_ = "search";
                  shape = Stream;
                  via = Request { request = "match:search-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "referenceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Match_search_request
                                       .v "/properties/referenceId";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "context";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Match_search_request
                                       .v "/properties/context";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "options";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Match_search_options
                                       .v;
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Match_search_result.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "no options: ten candidates, scored as the \
                             Librarian scores unasked";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("referenceId", `String "ann-1");
                              ( "context",
                                `Assoc [ ("$fixture", `String "context") ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("referenceId", `String "ann-1");
                              ( "context",
                                `Assoc [ ("$fixture", `String "context") ] );
                              ("limit", `Int 10);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("referenceId", `String "ann-1");
                              ( "context",
                                `Assoc [ ("$fixture", `String "context") ] );
                              ( "options",
                                `Assoc
                                  [
                                    ("limit", `Int 3);
                                    ("useSemanticScoring", `Bool false);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("referenceId", `String "ann-1");
                              ( "context",
                                `Assoc [ ("$fixture", `String "context") ] );
                              ("limit", `Int 3);
                              ("useSemanticScoring", `Bool false);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "requestSearch";
                  shape = Signal;
                  via = Local { local = "match:search-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "input";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Match_search_request
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "correlationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Bus_frame.v
                                       "/properties/correlationId";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why =
                          Some
                            "the caller's key rides the envelope, never the \
                             payload";
                        args =
                          `Assoc
                            [
                              ( "input",
                                `Assoc
                                  [
                                    ("resourceId", `String "res-1");
                                    ("referenceId", `String "ann-1");
                                    ( "context",
                                      `Assoc [ ("$fixture", `String "context") ]
                                    );
                                  ] );
                              ("correlationId", `String "cid-1");
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("referenceId", `String "ann-1");
                              ( "context",
                                `Assoc [ ("$fixture", `String "context") ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = Some "cid-1";
                      };
                    ];
                };
                {
                  method_ = "resources";
                  shape = Cache;
                  via = Request { request = "match:resources-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "search";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Match_resources_request
                                       .v "/properties/search";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "filters";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas
                                       .Resource_search_filters
                                       .v;
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Match_resources_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = Some "no filters: the page is the Librarian's";
                        args = `Assoc [ ("search", `String "cat") ];
                        sends = `Assoc [ ("search", `String "cat") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("search", `String "cat");
                              ( "filters",
                                `Assoc
                                  [
                                    ("archived", `Bool false);
                                    ("entityType", `String "Person");
                                    ("limit", `Int 5);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("search", `String "cat");
                              ("archived", `Bool false);
                              ("entityType", `String "Person");
                              ("limit", `Int 5);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a page further on: the resources before it are \
                             passed over";
                        args =
                          `Assoc
                            [
                              ("search", `String "cat");
                              ( "filters",
                                `Assoc
                                  [ ("limit", `Int 50); ("offset", `Int 100) ]
                              );
                            ];
                        sends =
                          `Assoc
                            [
                              ("search", `String "cat");
                              ("limit", `Int 50);
                              ("offset", `Int 100);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "yield";
            docs =
              "Creating resources: by upload, by a generation delegated as a \
               job, by cloning; and adding to a conversation, whose messages \
               are resources.";
            methods =
              [
                {
                  method_ = "resource";
                  shape = Upload;
                  via = Content { content = "putBinary" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "data";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Put_binary_request.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Create_resource_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ( "data",
                                `Assoc
                                  [
                                    ("name", `String "Notes");
                                    ("file", `String "hello");
                                    ("format", `String "text/plain");
                                    ("storageUri", `String "file://notes.txt");
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("name", `String "Notes");
                              ("content", `String "hello");
                              ("format", `String "text/plain");
                              ("storageUri", `String "file://notes.txt");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a resource's further files are sent with it, each \
                             with what the upload states of it";
                        args =
                          `Assoc
                            [
                              ( "data",
                                `Assoc
                                  [
                                    ("name", `String "Sketch");
                                    ("file", `String "picture");
                                    ("format", `String "image/png");
                                    ("storageUri", `String "file://sketch.png");
                                    ( "representations",
                                      `List
                                        [
                                          `Assoc
                                            [
                                              ("file", `String "strokes");
                                              ( "format",
                                                `String
                                                  "application/vnd.apple.drawing"
                                              );
                                              ("rel", `String "source");
                                              ( "storageUri",
                                                `String "file://sketch.drawing"
                                              );
                                            ];
                                        ] );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("name", `String "Sketch");
                              ("content", `String "picture");
                              ("format", `String "image/png");
                              ("storageUri", `String "file://sketch.png");
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("content", `String "strokes");
                                        ( "format",
                                          `String
                                            "application/vnd.apple.drawing" );
                                        ("rel", `String "source");
                                        ( "storageUri",
                                          `String "file://sketch.drawing" );
                                      ];
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "the caller says what the content was made with, \
                             and each further file what it was";
                        args =
                          `Assoc
                            [
                              ( "data",
                                `Assoc
                                  [
                                    ("name", `String "Sketch");
                                    ("file", `String "picture");
                                    ("format", `String "image/png");
                                    ("storageUri", `String "file://sketch.png");
                                    ("instrument", stated);
                                    ( "representations",
                                      `List
                                        [
                                          `Assoc
                                            [
                                              ("file", `String "strokes");
                                              ( "format",
                                                `String
                                                  "application/vnd.apple.drawing"
                                              );
                                              ("rel", `String "source");
                                              ( "storageUri",
                                                `String "file://sketch.drawing"
                                              );
                                              ( "instrument",
                                                `List
                                                  [
                                                    `Assoc
                                                      [
                                                        ( "name",
                                                          `String "Apple Pencil"
                                                        );
                                                      ];
                                                  ] );
                                            ];
                                        ] );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("name", `String "Sketch");
                              ("content", `String "picture");
                              ("format", `String "image/png");
                              ("storageUri", `String "file://sketch.png");
                              ("instrument", stated);
                              ( "representations",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("content", `String "strokes");
                                        ( "format",
                                          `String
                                            "application/vnd.apple.drawing" );
                                        ("rel", `String "source");
                                        ( "storageUri",
                                          `String "file://sketch.drawing" );
                                        ( "instrument",
                                          `List
                                            [
                                              `Assoc
                                                [
                                                  ( "name",
                                                    `String "Apple Pencil" );
                                                ];
                                            ] );
                                      ];
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "representation";
                  shape = Upload;
                  via = Content { content = "putRepresentation" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "data";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas
                                       .Put_representation_request
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Add_representation_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "data",
                                `Assoc
                                  [
                                    ("file", `String "strokes");
                                    ( "format",
                                      `String "application/vnd.apple.drawing" );
                                    ("rel", `String "source");
                                    ( "storageUri",
                                      `String "file://sketch.drawing" );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("content", `String "strokes");
                              ("format", `String "application/vnd.apple.drawing");
                              ("rel", `String "source");
                              ("storageUri", `String "file://sketch.drawing");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "the caller says what the file was made with";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "data",
                                `Assoc
                                  [
                                    ("file", `String "strokes");
                                    ( "format",
                                      `String "application/vnd.apple.drawing" );
                                    ("rel", `String "source");
                                    ( "storageUri",
                                      `String "file://sketch.drawing" );
                                    ("instrument", stated);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("content", `String "strokes");
                              ("format", `String "application/vnd.apple.drawing");
                              ("rel", `String "source");
                              ("storageUri", `String "file://sketch.drawing");
                              ("instrument", stated);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "anchoredText";
                  shape = Upload;
                  via = Content { content = "putAnchoredText" };
                  parameters =
                    [
                      taking "resourceId"
                        (Author.ref Definitions_schemas.Resource_id.v);
                      taking "data"
                        (Author.ref
                           Definitions_schemas.Put_anchored_text_request.v);
                    ];
                  returns =
                    giving
                      (Author.ref
                         Definitions_schemas.Add_representation_response.v);
                  cases =
                    [
                      case ~why:"the content it was read from has none"
                        [
                          ("resourceId", `String "res-1");
                          ( "data",
                            `Assoc
                              [
                                ("file", `String "the text");
                                ("contentChecksum", `String paper_checksum);
                              ] );
                        ]
                        [
                          ("resourceId", `String "res-1");
                          ("content", `String "the text");
                          ("contentChecksum", `String paper_checksum);
                        ];
                      case
                        ~why:
                          "it is in place of the one that content has, and the \
                           caller says what language it is in and what it was \
                           made with"
                        [
                          ("resourceId", `String "res-1");
                          ( "data",
                            `Assoc
                              [
                                ("file", `String "the text");
                                ("contentChecksum", `String paper_checksum);
                                ("replaces", `String text_checksum);
                                ("language", `String "en");
                                ("instrument", stated);
                              ] );
                        ]
                        [
                          ("resourceId", `String "res-1");
                          ("content", `String "the text");
                          ("contentChecksum", `String paper_checksum);
                          ("replaces", `String text_checksum);
                          ("language", `String "en");
                          ("instrument", stated);
                        ];
                    ];
                };
                {
                  method_ = "message";
                  shape = Upload;
                  via = Content { content = "putMessage" };
                  parameters =
                    [
                      the_conversation;
                      taking "turnId" (Author.ref Definitions_schemas.Turn_id.v);
                      taking "data"
                        (Author.ref Definitions_schemas.Put_message_request.v);
                    ];
                  returns =
                    giving
                      (Author.ref Definitions_schemas.Create_resource_response.v);
                  cases =
                    [
                      case ~why:"a turn that comes after none"
                        [
                          in_conversation;
                          the_turn;
                          ( "data",
                            `Assoc
                              [
                                ("name", `String "Where does it begin?");
                                ("file", `String "Where does the river begin?");
                                ("format", `String "text/markdown");
                              ] );
                        ]
                        [
                          in_conversation;
                          the_turn;
                          ("name", `String "Where does it begin?");
                          ("content", `String "Where does the river begin?");
                          ("format", `String "text/markdown");
                        ];
                      case
                        ~why:
                          "an answer: the turn it comes after, the run that \
                           made it, and what wrote it"
                        [
                          in_conversation;
                          the_turn;
                          ( "data",
                            `Assoc
                              [
                                ("name", `String "In the hills");
                                ("file", `String "It begins in the hills.");
                                ("format", `String "text/markdown");
                                ("priorTurnId", `String "t-1");
                                the_run;
                                ("instrument", stated);
                              ] );
                        ]
                        [
                          in_conversation;
                          the_turn;
                          ("name", `String "In the hills");
                          ("content", `String "It begins in the hills.");
                          ("format", `String "text/markdown");
                          ("priorTurnId", `String "t-1");
                          the_run;
                          ("instrument", stated);
                        ];
                    ];
                };
                recorded "turn" "yield:add-turn"
                  Definitions_schemas.Yield_add_turn_command.v
                  [
                    taking "turnId" (Author.ref Definitions_schemas.Turn_id.v);
                    taking "resourceId"
                      (Author.ref Definitions_schemas.Resource_id.v);
                    taking ~required:false "priorTurnId"
                      (Author.ref Definitions_schemas.Turn_id.v);
                    taking ~required:false "runId"
                      (Author.ref Definitions_schemas.Run_id.v);
                  ]
                  [
                    the_turn;
                    ("resourceId", `String "res-1");
                    ("priorTurnId", `String "t-1");
                    the_run;
                  ];
                {
                  method_ = "givenText";
                  shape = Upload;
                  via = Content { content = "putGivenText" };
                  parameters =
                    [
                      taking "data"
                        (Author.ref Definitions_schemas.Put_given_text_request.v);
                    ];
                  returns =
                    giving
                      (Author.ref Definitions_schemas.Create_resource_response.v);
                  cases =
                    [
                      case
                        [
                          ( "data",
                            `Assoc
                              [
                                ("madeAs", `String "instructions");
                                ("file", `String "Answer in one sentence.");
                              ] );
                        ]
                        [
                          ("madeAs", `String "instructions");
                          ("content", `String "Answer in one sentence.");
                        ];
                    ];
                };
                {
                  method_ = "delegate";
                  shape = Delegation;
                  via = Request { request = "job:create" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "params";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Generation_job_params
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "stallDeadlineMs";
                          schema =
                            Some
                              (Scalar
                                 {
                                   type_ = Integer;
                                   minimum = Some 0;
                                   maximum = Some 9007199254740991;
                                   format = None;
                                   description =
                                     "How long the followed generation may say \
                                      nothing, in milliseconds, before it is \
                                      given up on. The follower's own, never \
                                      sent: left out, it grows with the \
                                      generation's `maxTokens` as \
                                      definitions/tables/client/timing.ml's \
                                      generationStall timings say.";
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Yield_job_complete_command.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "the namespace is the verb, so the job is a yield \
                             job; it names no resource: its context's focus \
                             does";
                        args =
                          `Assoc
                            [
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "resource");
                                    ("title", `String "A summary");
                                    ("storageUri", `String "file://a-summary.md");
                                    ( "context",
                                      `Assoc [ ("$fixture", `String "context") ]
                                    );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "yield");
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "resource");
                                    ("title", `String "A summary");
                                    ("storageUri", `String "file://a-summary.md");
                                    ( "context",
                                      `Assoc [ ("$fixture", `String "context") ]
                                    );
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "how long the follower waits is the client's own: \
                             it is given beside the job's parameters, and is \
                             not sent";
                        args =
                          `Assoc
                            [
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "resource");
                                    ("title", `String "A summary");
                                    ("storageUri", `String "file://a-summary.md");
                                    ("prompt", `String "in one line");
                                    ("maxTokens", `Int 200);
                                    ( "context",
                                      `Assoc [ ("$fixture", `String "context") ]
                                    );
                                  ] );
                              ("stallDeadlineMs", `Int 5000);
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "yield");
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "resource");
                                    ("title", `String "A summary");
                                    ("storageUri", `String "file://a-summary.md");
                                    ("prompt", `String "in one line");
                                    ("maxTokens", `Int 200);
                                    ( "context",
                                      `Assoc [ ("$fixture", `String "context") ]
                                    );
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "delegateAnchoredText";
                  shape = Delegation;
                  via = Request { request = "job:create" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "params";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas
                                       .Anchored_text_job_params
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Yield_job_complete_command.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "a yield job too, and its resource is named: it \
                             has no context to be read from";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "anchored-text");
                                    ("mediaType", `String "application/pdf");
                                    ( "contentChecksum",
                                      `String (String.make 64 'c') );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "yield");
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "anchored-text");
                                    ("mediaType", `String "application/pdf");
                                    ( "contentChecksum",
                                      `String (String.make 64 'c') );
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "the text it is to take the place of is one of its \
                             parameters";
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "anchored-text");
                                    ("mediaType", `String "application/pdf");
                                    ( "contentChecksum",
                                      `String (String.make 64 'c') );
                                    ( "replaces",
                                      `String
                                        "5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e"
                                    );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("jobType", `String "yield");
                              ("resourceId", `String "res-1");
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "anchored-text");
                                    ("mediaType", `String "application/pdf");
                                    ( "contentChecksum",
                                      `String (String.make 64 'c') );
                                    ( "replaces",
                                      `String
                                        "5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e5e"
                                    );
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "cloneToken";
                  shape = Promise;
                  via = Request { request = "yield:clone-token-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas
                               .Clone_resource_with_token_response
                               .v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "fromToken";
                  shape = Promise;
                  via = Request { request = "yield:clone-resource-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "token";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas
                                       .Yield_clone_resource_request
                                       .v "/properties/token";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Resource_descriptor.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("token", `String "tok-1") ];
                        sends = `Assoc [ ("token", `String "tok-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "createFromToken";
                  shape = Promise;
                  via = Request { request = "yield:clone-resource-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "options";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas
                                       .Create_from_token_options
                                       .v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Create_resource_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "the source is read first; the clone is uploaded \
                             in a format its source's allows, to the place the \
                             caller names";
                        args =
                          `Assoc
                            [
                              ( "options",
                                `Assoc
                                  [
                                    ("token", `String "tok-1");
                                    ("name", `String "A Copy");
                                    ("content", `String "hello");
                                    ( "storageUri",
                                      `String "file://drafts/second.md" );
                                  ] );
                            ];
                        sends = `Assoc [ ("token", `String "tok-1") ];
                        answers =
                          Some
                            (`Assoc
                               [
                                 ( "sourceResource",
                                   `Assoc
                                     [
                                       ("@context", `String "https://schema.org");
                                       ("@id", `String "res-1");
                                       ("name", `String "A resource");
                                       ( "representations",
                                         `List
                                           [
                                             `Assoc
                                               [
                                                 ( "mediaType",
                                                   `String "text/markdown" );
                                                 ("rel", `String "display");
                                               ];
                                           ] );
                                     ] );
                                 ( "expiresAt",
                                   `String "2030-01-01T00:00:00.000Z" );
                               ]);
                        then_ =
                          Some
                            [
                              Content
                                {
                                  content = "putBinary";
                                  sends =
                                    `Assoc
                                      [
                                        ("name", `String "A Copy");
                                        ("content", `String "hello");
                                        ("format", `String "text/markdown");
                                        ( "storageUri",
                                          `String "file://drafts/second.md" );
                                        ("cloneToken", `String "tok-1");
                                      ];
                                };
                            ];
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "a source in a format nobody authors is cloned as \
                             plain text, and the clone's place is sent as \
                             given, whatever its extension";
                        args =
                          `Assoc
                            [
                              ( "options",
                                `Assoc
                                  [
                                    ("token", `String "tok-1");
                                    ("name", `String "A Copy");
                                    ("content", `String "hello");
                                    ( "storageUri",
                                      `String "file://drafts/second.md" );
                                  ] );
                            ];
                        sends = `Assoc [ ("token", `String "tok-1") ];
                        answers =
                          Some
                            (`Assoc
                               [
                                 ( "sourceResource",
                                   `Assoc
                                     [
                                       ("@context", `String "https://schema.org");
                                       ("@id", `String "res-1");
                                       ("name", `String "A resource");
                                       ( "representations",
                                         `List
                                           [
                                             `Assoc
                                               [
                                                 ( "mediaType",
                                                   `String "application/pdf" );
                                                 ("rel", `String "display");
                                               ];
                                           ] );
                                     ] );
                                 ( "expiresAt",
                                   `String "2030-01-01T00:00:00.000Z" );
                               ]);
                        then_ =
                          Some
                            [
                              Content
                                {
                                  content = "putBinary";
                                  sends =
                                    `Assoc
                                      [
                                        ("name", `String "A Copy");
                                        ("content", `String "hello");
                                        ("format", `String "text/plain");
                                        ( "storageUri",
                                          `String "file://drafts/second.md" );
                                        ("cloneToken", `String "tok-1");
                                      ];
                                };
                            ];
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "what the clone was made with is said of the \
                             clone, in its upload";
                        args =
                          `Assoc
                            [
                              ( "options",
                                `Assoc
                                  [
                                    ("token", `String "tok-1");
                                    ("name", `String "A Copy");
                                    ("content", `String "hello");
                                    ( "storageUri",
                                      `String "file://drafts/second.md" );
                                    ("instrument", stated);
                                  ] );
                            ];
                        sends = `Assoc [ ("token", `String "tok-1") ];
                        answers =
                          Some
                            (`Assoc
                               [
                                 ( "sourceResource",
                                   `Assoc
                                     [
                                       ("@context", `String "https://schema.org");
                                       ("@id", `String "res-1");
                                       ("name", `String "A resource");
                                       ( "representations",
                                         `List
                                           [
                                             `Assoc
                                               [
                                                 ( "mediaType",
                                                   `String "text/markdown" );
                                                 ("rel", `String "display");
                                               ];
                                           ] );
                                     ] );
                                 ( "expiresAt",
                                   `String "2030-01-01T00:00:00.000Z" );
                               ]);
                        then_ =
                          Some
                            [
                              Content
                                {
                                  content = "putBinary";
                                  sends =
                                    `Assoc
                                      [
                                        ("name", `String "A Copy");
                                        ("content", `String "hello");
                                        ("format", `String "text/markdown");
                                        ( "storageUri",
                                          `String "file://drafts/second.md" );
                                        ("cloneToken", `String "tok-1");
                                        ("instrument", stated);
                                      ];
                                };
                            ];
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "no place is made from the title, so one with no \
                             letter a to z and no digit is as good as any";
                        args =
                          `Assoc
                            [
                              ( "options",
                                `Assoc
                                  [
                                    ("token", `String "tok-1");
                                    ("name", `String "第二稿");
                                    ("content", `String "hello");
                                    ("storageUri", `String "file://草稿/第二稿.md");
                                  ] );
                            ];
                        sends = `Assoc [ ("token", `String "tok-1") ];
                        answers =
                          Some
                            (`Assoc
                               [
                                 ( "sourceResource",
                                   `Assoc
                                     [
                                       ("@context", `String "https://schema.org");
                                       ("@id", `String "res-1");
                                       ("name", `String "A resource");
                                       ( "representations",
                                         `List
                                           [
                                             `Assoc
                                               [
                                                 ( "mediaType",
                                                   `String "text/markdown" );
                                                 ("rel", `String "display");
                                               ];
                                           ] );
                                     ] );
                                 ( "expiresAt",
                                   `String "2030-01-01T00:00:00.000Z" );
                               ]);
                        then_ =
                          Some
                            [
                              Content
                                {
                                  content = "putBinary";
                                  sends =
                                    `Assoc
                                      [
                                        ("name", `String "第二稿");
                                        ("content", `String "hello");
                                        ("format", `String "text/markdown");
                                        ( "storageUri",
                                          `String "file://草稿/第二稿.md" );
                                        ("cloneToken", `String "tok-1");
                                      ];
                                };
                            ];
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "clone";
                  shape = Signal;
                  via = Local { local = "yield:clone" };
                  parameters = [];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "beckon";
            docs =
              "Attention: driving the other participants' viewers, and this \
               viewer's own signals.";
            methods =
              [
                {
                  method_ = "attention";
                  shape = Count;
                  via = Emit { emit = "beckon:focus" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Beckon_focus_event.v
                                       "/properties/annotationId";
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("annotationId", `String "ann-1");
                            ];
                        sends =
                          `Assoc
                            [
                              ("annotationId", `String "ann-1");
                              ("resourceId", `String "res-1");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "no annotation: the focus is on the resource as a \
                             whole, and names none";
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "click";
                  shape = Count;
                  via = Emit { emit = "browse:click" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("annotationId", `String "ann-1") ];
                        sends = `Assoc [ ("annotationId", `String "ann-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "openResource";
                  shape = Count;
                  via = Emit { emit = "browse:resource-open" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "sparkleAll";
                  shape = Count;
                  via = Emit { emit = "beckon:sparkle" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("annotationId", `String "ann-1") ];
                        sends = `Assoc [ ("annotationId", `String "ann-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "hover";
                  shape = Signal;
                  via = Local { local = "beckon:hover" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref_at
                                       Definitions_schemas.Beckon_hover_event.v
                                       "/properties/annotationId";
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("annotationId", `String "ann-1") ];
                        sends = `Assoc [ ("annotationId", `String "ann-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "nothing is hovered: the field says so";
                        args = `Assoc [ ("annotationId", `Null) ];
                        sends = `Assoc [ ("annotationId", `Null) ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "sparkle";
                  shape = Signal;
                  via = Local { local = "beckon:sparkle" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "annotationId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Annotation_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns = None;
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("annotationId", `String "ann-1") ];
                        sends = `Assoc [ ("annotationId", `String "ann-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "job";
            docs =
              "Jobs: their lifecycle as it is announced, their status, the \
               list of those the queue has, their cancellation, and, for a \
               worker, the claiming of them.";
            methods =
              [
                {
                  method_ = "queued";
                  shape = Events;
                  via = Observes { observes = "job:queued" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref Definitions_schemas.Job_queued_event.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "workers are woken for a yield job with what it is \
                             asked to make, and without its context";
                        args = `Assoc [];
                        sends =
                          `Assoc
                            [
                              ("jobId", `String "job-1");
                              ("jobType", `String "yield");
                              ("resourceId", `String "res-1");
                              ( "userId",
                                `String "did:web:example.org:users:alice" );
                              ( "params",
                                `Assoc
                                  [
                                    ("yields", `String "resource");
                                    ("title", `String "A summary");
                                    ("storageUri", `String "file://a-summary.md");
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why =
                          Some
                            "workers are woken for a mark job with its \
                             parameters, its motivation among them";
                        args = `Assoc [];
                        sends =
                          `Assoc
                            [
                              ("jobId", `String "job-2");
                              ("jobType", `String "mark");
                              ("resourceId", `String "res-1");
                              ( "userId",
                                `String "did:web:example.org:users:alice" );
                              ( "params",
                                `Assoc
                                  [
                                    ("motivation", `String "tagging");
                                    ("schemaId", `String "s1");
                                    ("categories", `List [ `String "claim" ]);
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "progress";
                  shape = Events;
                  via = Observes { observes = "job:report-progress" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Job_report_progress_command.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("jobId", `String "job-1");
                              ("jobType", `String "yield");
                              ("percentage", `Float 12.5);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "complete";
                  shape = Events;
                  via = Observes { observes = "job:complete" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Job_complete_command.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("jobId", `String "job-1");
                              ("jobType", `String "yield");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "fail";
                  shape = Events;
                  via = Observes { observes = "job:fail" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref Definitions_schemas.Job_fail_command.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ("jobId", `String "job-1");
                              ("jobType", `String "yield");
                              ("error", `String "the model refused");
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "conclude";
                  shape = Events;
                  via = Observes { observes = "job:conclude" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref = Author.ref Definitions_schemas.Job_conclusion.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends =
                          `Assoc
                            [
                              ("jobId", `String "job-1");
                              ("jobType", `String "mark");
                              ("resourceId", `String "res-1");
                              ("outcome", `String "cancelled");
                              ( "requester",
                                `String "did:web:example.org:users:alice" );
                              ( "cancelledBy",
                                `String "did:web:example.org:users:alice" );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "announce";
                  shape = Events;
                  via = Observes { observes = "job:announce" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref Definitions_schemas.Job_announcement.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = Some "how a job stands";
                        args = `Assoc [];
                        sends =
                          `Assoc
                            [
                              ("jobId", `String "job-1");
                              ( "job",
                                `Assoc
                                  [
                                    ("status", `String "pending");
                                    ( "metadata",
                                      `Assoc
                                        [
                                          ("id", `String "job-1");
                                          ("type", `String "mark");
                                          ( "userId",
                                            `String
                                              "did:web:example.org:users:alice"
                                          );
                                          ( "created",
                                            `String "2026-10-01T00:00:00.000Z"
                                          );
                                          ("revision", `Int 1);
                                          ("retryCount", `Int 0);
                                          ("maxRetries", `Int 1);
                                        ] );
                                    ( "params",
                                      `Assoc
                                        [
                                          ("resourceId", `String "res-1");
                                          ("motivation", `String "highlighting");
                                        ] );
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "a job the queue has let go of";
                        args = `Assoc [];
                        sends = `Assoc [ ("jobId", `String "job-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "status";
                  shape = Promise;
                  via = Request { request = "job:status-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "jobId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref = Author.ref Definitions_schemas.Job_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref = Author.ref Definitions_schemas.Job.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("jobId", `String "job-1") ];
                        sends = `Assoc [ ("jobId", `String "job-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "pollUntilComplete";
                  shape = Promise;
                  via = Request { request = "job:status-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "jobId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref = Author.ref Definitions_schemas.Job_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                      Value
                        {
                          parameter = "options";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Job_poll_options.v;
                                   type_arguments = None;
                                 });
                          required = false;
                          absent = None;
                          refused = None;
                        };
                      Callback
                        {
                          parameter = "onStatus";
                          calls =
                            Reference
                              {
                                ref = Author.ref Definitions_schemas.Job.v;
                                type_arguments = None;
                              };
                          required = false;
                          returns = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref = Author.ref Definitions_schemas.Job.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("jobId", `String "job-1") ];
                        sends = `Assoc [ ("jobId", `String "job-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "list";
                  shape = Promise;
                  via = Request { request = "job:list-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "page";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Job_list_request.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref Definitions_schemas.Job_list_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = Some "the knowledge base's jobs";
                        args =
                          `Assoc [ ("page", `Assoc [ ("limit", `Int 200) ]) ];
                        sends = `Assoc [ ("limit", `Int 200) ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                      {
                        why = Some "one resource's, a page further on";
                        args =
                          `Assoc
                            [
                              ( "page",
                                `Assoc
                                  [
                                    ("resourceId", `String "res-1");
                                    ( "after",
                                      `Assoc
                                        [
                                          ( "created",
                                            `String "2026-10-01T00:00:00.000Z"
                                          );
                                          ("id", `String "job-1");
                                        ] );
                                    ("limit", `Int 50);
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ("resourceId", `String "res-1");
                              ( "after",
                                `Assoc
                                  [
                                    ( "created",
                                      `String "2026-10-01T00:00:00.000Z" );
                                    ("id", `String "job-1");
                                  ] );
                              ("limit", `Int 50);
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "cancel";
                  shape = Promise;
                  via = Request { request = "job:cancel-requested" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "jobId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref = Author.ref Definitions_schemas.Job_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref_at
                               Definitions_schemas.Job_cancel_result.v
                               "/properties/cancelled";
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("jobId", `String "job-1") ];
                        sends = `Assoc [ ("jobId", `String "job-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "claim";
                  shape = Claims;
                  via = Request { request = "job:claim" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "options";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Claim_options.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref = Author.ref Definitions_schemas.Job_running.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why =
                          Some
                            "a claim carries the filters of the jobs the \
                             worker takes, as it was given them";
                        args =
                          `Assoc
                            [
                              ( "options",
                                `Assoc
                                  [
                                    ( "accepts",
                                      `List
                                        [
                                          `Assoc
                                            [
                                              ("jobType", `String "mark");
                                              ( "params",
                                                `Assoc
                                                  [
                                                    ( "motivation",
                                                      `String "tagging" );
                                                  ] );
                                            ];
                                          `Assoc
                                            [
                                              ("jobType", `String "yield");
                                              ( "params",
                                                `Assoc
                                                  [
                                                    ( "yields",
                                                      `String "resource" );
                                                  ] );
                                            ];
                                        ] );
                                  ] );
                            ];
                        sends =
                          `Assoc
                            [
                              ( "accepts",
                                `List
                                  [
                                    `Assoc
                                      [
                                        ("jobType", `String "mark");
                                        ( "params",
                                          `Assoc
                                            [
                                              ("motivation", `String "tagging");
                                            ] );
                                      ];
                                    `Assoc
                                      [
                                        ("jobType", `String "yield");
                                        ( "params",
                                          `Assoc
                                            [ ("yields", `String "resource") ]
                                        );
                                      ];
                                  ] );
                            ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "conversation";
            docs =
              "Running a model over a conversation: what is recorded of a run \
               before the model is asked, of each tool it calls before that is \
               run, and of a run that ends with no answer. A run that answers \
               is ended by its turn (`yield.message`).";
            methods =
              [
                recorded "startRun" "conversation:start-run"
                  Definitions_schemas.Conversation_start_run_command.v
                  [
                    taking "runId" (Author.ref Definitions_schemas.Run_id.v);
                    taking "answersTurnId"
                      (Author.ref Definitions_schemas.Turn_id.v);
                    taking "shownFromTurnId"
                      (Author.ref Definitions_schemas.Turn_id.v);
                    taking "givenResourceIds"
                      (Author.ref_at
                         Definitions_schemas.Conversation_start_run_command.v
                         "/properties/givenResourceIds");
                    taking ~required:false "callsShownFromTurnId"
                      (Author.ref Definitions_schemas.Turn_id.v);
                  ]
                  [
                    the_run;
                    ("answersTurnId", `String "t-3");
                    ("shownFromTurnId", `String "t-1");
                    ( "givenResourceIds",
                      `List [ `String "res-instructions"; `String "res-tools" ]
                    );
                    ("callsShownFromTurnId", `String "t-3");
                  ];
                recorded "callTools" "conversation:call-tools"
                  Definitions_schemas.Conversation_call_tools_command.v
                  [
                    taking "runId" (Author.ref Definitions_schemas.Run_id.v);
                    taking "calls"
                      (Author.ref_at
                         Definitions_schemas.Conversation_call_tools_command.v
                         "/properties/calls");
                    taking ~required:false "said"
                      (Author.ref_at
                         Definitions_schemas.Conversation_call_tools_command.v
                         "/properties/said");
                  ]
                  [
                    the_run;
                    ( "calls",
                      `List
                        [
                          `Assoc
                            [
                              ("callId", `String "call-1");
                              ("tool", `String "match_search");
                              ( "arguments",
                                `Assoc
                                  [
                                    ("query", `String "the river");
                                    ("limit", `Int 5);
                                    ("exact", `Bool false);
                                    ("types", `List [ `String "Place" ]);
                                    ("within", `Assoc [ ("shelf", `Null) ]);
                                  ] );
                            ];
                        ] );
                    ("said", `String "I will look for the river.");
                  ];
                recorded "returnTool" "conversation:return-tool"
                  Definitions_schemas.Conversation_return_tool_command.v
                  [
                    taking "runId" (Author.ref Definitions_schemas.Run_id.v);
                    taking "callId" (Author.ref Definitions_schemas.Call_id.v);
                    taking "outcome"
                      (Author.ref_at
                         Definitions_schemas.Conversation_return_tool_command.v
                         "/properties/outcome");
                    taking "told"
                      (Author.ref_at
                         Definitions_schemas.Conversation_return_tool_command.v
                         "/properties/told");
                  ]
                  [
                    the_run;
                    ("callId", `String "call-1");
                    ("outcome", `String "returned");
                    ("told", `String "One resource: The river's source");
                  ];
                recorded "endRun" "conversation:end-run"
                  Definitions_schemas.Conversation_end_run_command.v
                  [
                    taking "runId" (Author.ref Definitions_schemas.Run_id.v);
                    taking "outcome"
                      (Author.ref_at
                         Definitions_schemas.Conversation_end_run_command.v
                         "/properties/outcome");
                    taking ~required:false "reason"
                      (Author.ref_at
                         Definitions_schemas.Conversation_end_run_command.v
                         "/properties/reason");
                  ]
                  [
                    the_run;
                    ("outcome", `String "failed");
                    ("reason", `String "the model was not reached");
                  ];
              ];
          };
          {
            namespace = "auth";
            docs =
              "The gateway's view of who is signed in. Present when the client \
               was given a gateway.";
            methods =
              [
                {
                  method_ = "me";
                  shape = Promise;
                  via = Gateway { gateway = "getCurrentUser" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref = Author.ref Definitions_schemas.User_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "mediaToken";
                  shape = Promise;
                  via = Gateway { gateway = "getMediaToken" };
                  parameters =
                    [
                      Value
                        {
                          parameter = "resourceId";
                          schema =
                            Some
                              (Reference
                                 {
                                   ref =
                                     Author.ref
                                       Definitions_schemas.Resource_id.v;
                                   type_arguments = None;
                                 });
                          required = true;
                          absent = None;
                          refused = None;
                        };
                    ];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Media_token_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [ ("resourceId", `String "res-1") ];
                        sends = `Assoc [ ("resourceId", `String "res-1") ];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "protectedResourceMetadata";
                  shape = Promise;
                  via = Gateway { gateway = "getProtectedResourceMetadata" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref
                               Definitions_schemas.Protected_resource_metadata.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
          {
            namespace = "system";
            docs =
              "What the knowledge base says about itself. Present when the \
               client was given a gateway.";
            methods =
              [
                {
                  method_ = "healthCheck";
                  shape = Promise;
                  via = Gateway { gateway = "healthCheck" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref Definitions_schemas.Health_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
                {
                  method_ = "status";
                  shape = Promise;
                  via = Gateway { gateway = "getStatus" };
                  parameters = [];
                  returns =
                    Some
                      (Reference
                         {
                           ref =
                             Author.ref Definitions_schemas.Status_response.v;
                           type_arguments = None;
                         });
                  cases =
                    [
                      {
                        why = None;
                        args = `Assoc [];
                        sends = `Assoc [];
                        answers = None;
                        then_ = None;
                        correlation_id = None;
                      };
                    ];
                };
              ];
          };
        ];
      worker =
        [
          {
            handed = "claims";
            docs =
              "What `job.claim` returns: each job the worker comes to hold, \
               one at a time, and what the worker can say of itself meanwhile. \
               How the jobs are read is the language's: subscribed to in \
               TypeScript, iterated in Python, asked for one at a time in Rust \
               and Kotlin (`next`), ranged over in Go.";
            record = None;
            members =
              [
                {
                  member = "next";
                  named =
                    Some
                      [
                        ( "go",
                          {
                            name = "All";
                            why =
                              "The claims are ranged over, `for job, err := \
                               range claims.All()`, and Go's standard library \
                               names the method that gives a sequence of every \
                               element `All` (`maps.All`, `slices.All`).";
                          } );
                      ];
                  takes = None;
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters = [];
                              returns = Some (Handed { handed = "heldJob" });
                              absent = Some true;
                            };
                      };
                };
                {
                  member = "refused";
                  named = None;
                  takes = None;
                  gives =
                    Stream
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Claim_refusal.v;
                                 type_arguments = None;
                               });
                      };
                };
                {
                  member = "stalled";
                  named = None;
                  takes = None;
                  gives =
                    Stream
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Held_job_stall.v;
                                 type_arguments = None;
                               });
                      };
                };
                {
                  member = "vitals";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Worker_vitals.v;
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "stop";
                  named =
                    Some
                      [
                        ( "python",
                          {
                            name = "aclose";
                            why =
                              "Python closes an asynchronous iterator with \
                               `aclose`: it is what an asynchronous generator \
                               has, and what `contextlib.aclosing` calls.";
                          } );
                        ( "go",
                          {
                            name = "Close";
                            why =
                              "Go stops what is held with `Close`, the name \
                               `io.Closer` gives it and what a `defer` calls.";
                          } );
                      ];
                  takes = None;
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
              ];
          };
          {
            handed = "heldJob";
            docs =
              "A job a worker holds, from its claim until it settles it. A \
               held job is its verb's, `mark` or `yield`. A member with \
               `takes` is one a held job has as its verb's, and it takes or \
               gives what that verb's entry names; every other member is the \
               same for both verbs, and a job held as either verb's has it \
               without its verb being asked.";
            record = Some "HeldJobRecord";
            members =
              [
                {
                  member = "jobId";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Held_job_record.v
                                     "/properties/jobId";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "jobType";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Held_job_record.v
                                     "/properties/jobType";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "resourceId";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Held_job_record.v
                                     "/properties/resourceId";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "params";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Held_job_record.v
                                     "/properties/params";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "completedUnits";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Held_job_record.v
                                     "/properties/completedUnits";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "unitCursors";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Held_job_record.v
                                     "/properties/unitCursors";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "retryCount";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Held_job_record.v
                                     "/properties/retryCount";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "maxRetries";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Held_job_record.v
                                     "/properties/maxRetries";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "description";
                  named = None;
                  takes =
                    Some
                      [ ("mark", "MarkJobParams"); ("yield", "YieldJobParams") ];
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Decided
                               {
                                 decided =
                                   {
                                     by = By_member { member = "jobType" };
                                     in_ = Takes;
                                   };
                               });
                        absent = None;
                      };
                };
                {
                  member = "attempt";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref_at
                                     Definitions_schemas.Job_start_command.v
                                     "/properties/attempt";
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "annotationId";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Annotation_id.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "trace";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Trace_carrier.v;
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "cancelled";
                  named = None;
                  takes = None;
                  gives = Cancels;
                };
                {
                  member = "settled";
                  named = None;
                  takes = None;
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Scalar
                               {
                                 type_ = Boolean;
                                 minimum = None;
                                 maximum = None;
                                 format = None;
                                 description =
                                   "Whether the job has settled: completed, \
                                    failed or cancelled.";
                               });
                        absent = None;
                      };
                };
                {
                  member = "start";
                  named = None;
                  takes = None;
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  instrument
                                    Definitions_schemas.Job_start_command.v;
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "progress";
                  named = None;
                  takes = None;
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "progress";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Job_progress
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "checkpoint";
                  named = None;
                  takes = None;
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "checkpoint";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Job_checkpoint
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "commit";
                  named = None;
                  takes = None;
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "resourceId";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref_at
                                                   Definitions_schemas
                                                   .Mark_commit_command
                                                   .v "/properties/resourceId";
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  Value
                                    {
                                      parameter = "annotations";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref_at
                                                   Definitions_schemas
                                                   .Mark_commit_command
                                                   .v "/properties/annotations";
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  instrument
                                    Definitions_schemas.Mark_commit_command.v;
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "complete";
                  named = None;
                  takes =
                    Some
                      [ ("mark", "MarkJobResult"); ("yield", "YieldJobResult") ];
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "result";
                                      schema =
                                        Some
                                          (Decided
                                             {
                                               decided =
                                                 {
                                                   by =
                                                     By_member
                                                       { member = "jobType" };
                                                   in_ = Takes;
                                                 };
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  instrument
                                    Definitions_schemas
                                    .Mark_job_complete_command
                                    .v;
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "fail";
                  named = None;
                  takes = None;
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "error";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref_at
                                                   Definitions_schemas
                                                   .Job_fail_command
                                                   .v "/properties/error";
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  Value
                                    {
                                      parameter = "failure";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Job_failure
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = false;
                                      absent = None;
                                      refused = None;
                                    };
                                  instrument
                                    Definitions_schemas.Job_fail_command.v;
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "cancel";
                  named = None;
                  takes = None;
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "reached";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Job_reached
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = false;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
              ];
          };
        ];
      state_units =
        [
          {
            unit = "mark";
            docs =
              "The composing and delegating of annotations on one resource: \
               the annotation being composed, the delegated job's motivation, \
               its progress and what that progress is of, why the last job \
               ended without completing, and the job's id. A request and a \
               submission reach it as the signals the mark namespace \
               publishes, which name its resource; a delegation, the \
               cancelling of the annotation being composed and the dismissing \
               of a job's progress are asked of the unit itself, so none \
               reaches a unit of another resource.";
            made =
              [
                ("ocaml", "Mark");
                ("csharp", "MarkStateUnit");
                ("typescript", "MarkStateUnit");
                ("rust", "MarkStateUnit");
                ("python", "MarkStateUnit");
                ("go", "MarkStateUnit");
                ("kotlin", "MarkStateUnit");
                ("swift", "MarkStateUnit");
                ("haskell", "MarkStateUnit");
              ];
            made_by =
              [
                ("typescript", "createMarkStateUnit");
                ("go", "NewMarkStateUnit");
                ("haskell", "newMarkStateUnit");
              ];
            type_parameters = None;
            members =
              [
                {
                  member = "pendingAnnotation";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Pending_annotation.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "delegatingMotivation";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref Definitions_schemas.Motivation.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "progress";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref Definitions_schemas.Job_progress.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "progressMotivation";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref Definitions_schemas.Motivation.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "failure";
                  gives = Watched { schema = None; absent = Some true };
                };
                {
                  member = "jobId";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref = Author.ref Definitions_schemas.Job_id.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "requestDelegate";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "params";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Mark_job_params
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "cancelPending";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
                {
                  member = "dismissProgress";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
              ];
          };
          {
            unit = "yield";
            docs =
              "A generation: whether a run is under way, its progress, what \
               the finished run produced, why the last run ended without a \
               result, and the job's id. It is moved by its own methods.";
            made =
              [
                ("ocaml", "Yield");
                ("csharp", "YieldStateUnit");
                ("typescript", "YieldStateUnit");
                ("rust", "YieldStateUnit");
                ("python", "YieldStateUnit");
                ("go", "YieldStateUnit");
                ("kotlin", "YieldStateUnit");
                ("swift", "YieldStateUnit");
                ("haskell", "YieldStateUnit");
              ];
            made_by =
              [
                ("typescript", "createYieldStateUnit");
                ("go", "NewYieldStateUnit");
                ("haskell", "newYieldStateUnit");
              ];
            type_parameters = None;
            members =
              [
                {
                  member = "isGenerating";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Scalar
                               {
                                 type_ = Boolean;
                                 minimum = None;
                                 maximum = None;
                                 format = None;
                                 description =
                                   "Whether a generation is on its way.";
                               });
                        absent = None;
                      };
                };
                {
                  member = "progress";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref Definitions_schemas.Job_progress.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "outcome";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Yield_job_done.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "failure";
                  gives = Watched { schema = None; absent = Some true };
                };
                {
                  member = "jobId";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref = Author.ref Definitions_schemas.Job_id.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "generate";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "params";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Generation_job_params
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  Value
                                    {
                                      parameter = "stallDeadlineMs";
                                      schema =
                                        Some
                                          (Scalar
                                             {
                                               type_ = Integer;
                                               minimum = Some 0;
                                               maximum = Some 9007199254740991;
                                               format = None;
                                               description =
                                                 "How long the followed \
                                                  generation may say nothing, \
                                                  in milliseconds, before it \
                                                  is given up on. The \
                                                  follower's own, never sent: \
                                                  left out, it grows with the \
                                                  generation's `maxTokens` as \
                                                  definitions/tables/client/timing.ml's \
                                                  generationStall timings say.";
                                             });
                                      required = false;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "dismissProgress";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
              ];
          };
          {
            unit = "gather";
            docs =
              "The context gathered around one resource: for the annotation \
               last asked about and for the resource last asked about, the \
               context, whether it is loading and why it failed. Each gather \
               is asked of the unit itself, so none reaches a unit of another \
               resource.";
            made =
              [
                ("ocaml", "Gather");
                ("csharp", "GatherStateUnit");
                ("typescript", "GatherStateUnit");
                ("rust", "GatherStateUnit");
                ("python", "GatherStateUnit");
                ("go", "GatherStateUnit");
                ("kotlin", "GatherStateUnit");
                ("swift", "GatherStateUnit");
                ("haskell", "GatherStateUnit");
              ];
            made_by =
              [
                ("typescript", "createGatherStateUnit");
                ("go", "NewGatherStateUnit");
                ("haskell", "newGatherStateUnit");
              ];
            type_parameters = None;
            members =
              [
                {
                  member = "context";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Gathered_context.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "loading";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Scalar
                               {
                                 type_ = Boolean;
                                 minimum = None;
                                 maximum = None;
                                 format = None;
                                 description =
                                   "Whether an annotation's gather is on its \
                                    way.";
                               });
                        absent = None;
                      };
                };
                {
                  member = "error";
                  gives = Watched { schema = None; absent = Some true };
                };
                {
                  member = "annotationId";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Annotation_id.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "resourceContext";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Gathered_context.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "resourceLoading";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Scalar
                               {
                                 type_ = Boolean;
                                 minimum = None;
                                 maximum = None;
                                 format = None;
                                 description =
                                   "Whether a resource's gather is on its way.";
                               });
                        absent = None;
                      };
                };
                {
                  member = "resourceError";
                  gives = Watched { schema = None; absent = Some true };
                };
                {
                  member = "gatherAnnotation";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "annotationId";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Annotation_id
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  Value
                                    {
                                      parameter = "options";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Gather_annotation_options
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = false;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "gatherResource";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "resourceId";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Resource_id
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  Value
                                    {
                                      parameter = "options";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Gather_resource_options
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = false;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
              ];
          };
          {
            unit = "match";
            docs =
              "Matching, run for whoever asks on the client's own bus: a \
               search asked for by a signal is run and answered under the \
               asker's correlation id. It holds no state: what it found is \
               what it said.";
            made =
              [
                ("ocaml", "Match");
                ("csharp", "MatchStateUnit");
                ("typescript", "MatchStateUnit");
                ("rust", "MatchStateUnit");
                ("python", "MatchStateUnit");
                ("go", "MatchStateUnit");
                ("kotlin", "MatchStateUnit");
                ("swift", "MatchStateUnit");
                ("haskell", "MatchStateUnit");
              ];
            made_by =
              [
                ("typescript", "createMatchStateUnit");
                ("go", "NewMatchStateUnit");
                ("haskell", "newMatchStateUnit");
              ];
            type_parameters = None;
            members = [];
          };
          {
            unit = "beckon";
            docs =
              "Attention on one resource: the annotation this participant \
               hovers, a sparkle for one the moment it is hovered, and a \
               focus, naming the unit's resource, for one clicked here or by \
               another participant.";
            made =
              [
                ("ocaml", "Beckon");
                ("csharp", "BeckonStateUnit");
                ("typescript", "BeckonStateUnit");
                ("rust", "BeckonStateUnit");
                ("python", "BeckonStateUnit");
                ("go", "BeckonStateUnit");
                ("kotlin", "BeckonStateUnit");
                ("swift", "BeckonStateUnit");
                ("haskell", "BeckonStateUnit");
              ];
            made_by =
              [
                ("typescript", "createBeckonStateUnit");
                ("go", "NewBeckonStateUnit");
                ("haskell", "newBeckonStateUnit");
              ];
            type_parameters = None;
            members =
              [
                {
                  member = "hoveredAnnotationId";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Annotation_id.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "focus";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "annotationId";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Annotation_id
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
              ];
          };
          {
            unit = "hoverDwell";
            docs =
              "A pointer's rest: an annotation is said to be hovered once the \
               pointer has rested on it for a delay, and none at once when it \
               leaves.";
            made =
              [
                ("ocaml", "Hover_dwell");
                ("csharp", "HoverDwell");
                ("typescript", "HoverDwell");
                ("rust", "HoverDwell");
                ("python", "HoverDwell");
                ("go", "HoverDwell");
                ("kotlin", "HoverDwell");
                ("swift", "HoverDwell");
                ("haskell", "HoverDwell");
              ];
            made_by =
              [
                ("typescript", "createHoverDwell");
                ("go", "NewHoverDwell");
                ("haskell", "newHoverDwell");
              ];
            type_parameters = None;
            members =
              [
                {
                  member = "enter";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "annotationId";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Annotation_id
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "leave";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
              ];
          };
          {
            unit = "search";
            docs =
              "A search that follows a query as it is typed: the query as last \
               set, and the results of the query it last settled on, once that \
               query has stayed the same for a debounce.";
            made =
              [
                ("ocaml", "Search");
                ("csharp", "SearchPipeline");
                ("typescript", "SearchPipeline");
                ("rust", "SearchPipeline");
                ("python", "SearchPipeline");
                ("go", "SearchPipeline");
                ("kotlin", "SearchPipeline");
                ("swift", "SearchPipeline");
                ("haskell", "SearchPipeline");
              ];
            made_by =
              [
                ("typescript", "createSearchPipeline");
                ("go", "NewSearchPipeline");
                ("haskell", "newSearchPipeline");
              ];
            type_parameters =
              Some
                [
                  {
                    name = "R";
                    docs =
                      "What one result is: what the search the unit is made \
                       with gives.";
                  };
                ];
            members =
              [
                {
                  member = "query";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Scalar
                               {
                                 type_ = String;
                                 minimum = None;
                                 maximum = None;
                                 format = None;
                                 description = "The query as last set.";
                               });
                        absent = None;
                      };
                };
                {
                  member = "state";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref Definitions_schemas.Search_state.v;
                                 type_arguments =
                                   Some
                                     [
                                       ( "R",
                                         Type_parameter { type_parameter = "R" }
                                       );
                                     ];
                               });
                        absent = None;
                      };
                };
                {
                  member = "setQuery";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "value";
                                      schema =
                                        Some
                                          (Scalar
                                             {
                                               type_ = String;
                                               minimum = None;
                                               maximum = None;
                                               format = None;
                                               description = "The query.";
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
              ];
          };
          {
            unit = "sessionSignals";
            docs =
              "What a host shows about a session, apart from the session: that \
               it ended and why, that a request was refused for lack of \
               permission, and that a different knowledge base answers at a \
               registered address. Each is a notice while something is raised \
               and none once it is acknowledged; raising it again is a new \
               occurrence, told to every reader even when the notice equals \
               the last. A host builds one beside each live session and wires \
               the session's failures into it.";
            made =
              [
                ("ocaml", "Session_signals");
                ("csharp", "SessionSignals");
                ("typescript", "SessionSignals");
                ("rust", "SessionSignals");
                ("python", "SessionSignals");
                ("go", "SessionSignals");
                ("kotlin", "SessionSignals");
                ("swift", "SessionSignals");
                ("haskell", "SessionSignals");
              ];
            made_by =
              [
                ("typescript", "createSessionSignals");
                ("go", "NewSessionSignals");
                ("haskell", "newSessionSignals");
              ];
            type_parameters = None;
            members =
              [
                {
                  member = "sessionEnded";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Session_ended.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "permissionDenied";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Permission_denied.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "kbIdentityConflict";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Kb_identity_conflict.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "notifySessionEnded";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "reason";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref_at
                                                   Definitions_schemas
                                                   .Session_ended
                                                   .v "/properties/reason";
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "notifyPermissionDenied";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "detail";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref_at
                                                   Definitions_schemas
                                                   .Permission_denied
                                                   .v "/properties/detail";
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "notifyKbIdentityConflict";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "conflict";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Kb_identity_conflict
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "acknowledgeSessionEnded";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
                {
                  member = "acknowledgePermissionDenied";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
                {
                  member = "acknowledgeKbIdentityConflict";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
              ];
          };
          {
            unit = "cache";
            docs =
              "Values the knowledge base answers with, kept by key and held as \
               state: each key's state (pending, ready with its value, or \
               failed), fetched when first observed and again when \
               invalidated, and set, removed or invalidated by its methods. \
               What it does is held by the cache's own tables \
               (definitions/tables/client/refresh.ml and the cache's rules in \
               each SDK), not by the behaviour table.";
            made =
              [
                ("ocaml", "Cache");
                ("csharp", "Cache");
                ("typescript", "Cache");
                ("rust", "Cache");
                ("python", "Cache");
                ("go", "Cache");
                ("kotlin", "Cache");
                ("swift", "Cache");
                ("haskell", "Cache");
              ];
            made_by =
              [
                ("typescript", "createCache");
                ("go", "NewCache");
                ("haskell", "newCache");
              ];
            type_parameters =
              Some
                [
                  {
                    name = "K";
                    docs =
                      "What a query is keyed by: the parameters of the method \
                       it is made for, together.";
                  };
                  {
                    name = "V";
                    docs = "What the query holds: what that method returns.";
                  };
                ];
            members =
              [
                {
                  member = "observe";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "key";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "K" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns =
                                Some
                                  (Stream
                                     {
                                       stream =
                                         Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas.Cache_state
                                                 .v;
                                             type_arguments =
                                               Some
                                                 [
                                                   ( "V",
                                                     Type_parameter
                                                       { type_parameter = "V" }
                                                   );
                                                 ];
                                           };
                                       refused = None;
                                     });
                              absent = None;
                            };
                      };
                };
                {
                  member = "fetch";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "key";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "K" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns =
                                Some (Type_parameter { type_parameter = "V" });
                              absent = None;
                            };
                      };
                };
                {
                  member = "get";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "key";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "K" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns =
                                Some (Type_parameter { type_parameter = "V" });
                              absent = Some true;
                            };
                      };
                };
                {
                  member = "known";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "key";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "K" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns =
                                Some
                                  (Scalar
                                     {
                                       type_ = Boolean;
                                       minimum = None;
                                       maximum = None;
                                       format = None;
                                       description =
                                         "Whether anything has asked for the \
                                          key and not let go of it: it holds a \
                                          value or a failure, or a fetch for \
                                          it is on its way.";
                                     });
                              absent = None;
                            };
                      };
                };
                {
                  member = "keys";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters = [];
                              returns =
                                Some
                                  (Items
                                     {
                                       list =
                                         Type_parameter { type_parameter = "K" };
                                     });
                              absent = None;
                            };
                      };
                };
                {
                  member = "invalidate";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "key";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "K" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "invalidateAll";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            { parameters = []; returns = None; absent = None };
                      };
                };
                {
                  member = "remove";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "key";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "K" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  Value
                                    {
                                      parameter = "gone";
                                      schema = None;
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "set";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "key";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "K" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  Value
                                    {
                                      parameter = "value";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "V" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "patch";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "key";
                                      schema =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "K" });
                                      required = true;
                                      absent = None;
                                      refused = None;
                                    };
                                  Callback
                                    {
                                      parameter = "change";
                                      calls =
                                        Type_parameter { type_parameter = "V" };
                                      required = true;
                                      returns =
                                        Some
                                          (Type_parameter
                                             { type_parameter = "V" });
                                    };
                                ];
                              returns = None;
                              absent = None;
                            };
                      };
                };
                {
                  member = "persistencePending";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters = [];
                              returns =
                                Some
                                  (Scalar
                                     {
                                       type_ = Boolean;
                                       minimum = None;
                                       maximum = None;
                                       format = None;
                                       description =
                                         "Whether the cache's content may be \
                                          ahead of what it has persisted: a \
                                          fetch on its way, or a save owed.";
                                     });
                              absent = None;
                            };
                      };
                };
                {
                  member = "keptFetching";
                  gives = Function { signature = None };
                };
                { member = "attach"; gives = Function { signature = None } };
                { member = "query"; gives = Function { signature = None } };
              ];
          };
          {
            unit = "session";
            docs =
              "A session with one knowledge base: the token its client's \
               transport sends and who is signed in, the token renewed before \
               it expires and when the gateway refuses it. It writes its token \
               and who is signed in, so it ends them; it only uses its client, \
               so it never ends it, and whoever made the client and the \
               session ends both. Its `errors` are its one stream of what went \
               wrong: its own errors (a SessionError: its sign-in could not be \
               checked or renewed, the gateway refused a token just issued, \
               what its client keeps could not be kept, its storage refused a \
               write of it) and its transport's failures, each said once; a \
               session takes no callback for them. They end when the session \
               ends. Whoever ends both closes the client first, waiting for \
               its closing flush, and then ends the session, so what that \
               flush meets is said before the errors end; what the client \
               meets once its session has ended is said nowhere. What it does \
               is held by the session's own table \
               (definitions/tables/session/cases.ml), not by the behaviour \
               table.";
            made =
              [
                ("ocaml", "Session");
                ("csharp", "XynologSession");
                ("typescript", "XynologSession");
                ("rust", "XynologSession");
                ("python", "XynologSession");
                ("go", "Session");
                ("kotlin", "XynologSession");
                ("swift", "XynologSession");
                ("haskell", "Session");
              ];
            made_by =
              [
                ("go", "StartSession");
                ("kotlin", "sessionFromKept");
                ("swift", "sessionFromKept");
                ("csharp", "FromKeptAsync");
                ("haskell", "newSession");
              ];
            type_parameters = None;
            members =
              [
                {
                  member = "id";
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Scalar
                               {
                                 type_ = String;
                                 minimum = None;
                                 maximum = None;
                                 format = None;
                                 description =
                                   "The session's own id: a session made again \
                                    for the same knowledge base has another.";
                               });
                        absent = None;
                      };
                };
                {
                  member = "kb";
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref Definitions_schemas.Kb_target.v;
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                {
                  member = "client";
                  gives = Value { schema = None; absent = None };
                };
                {
                  member = "token";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref Definitions_schemas.Access_token.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "user";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.User_response.v;
                                 type_arguments = None;
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "streamState";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref
                                     Definitions_schemas.Connection_state.v;
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
                { member = "errors"; gives = Stream { schema = None } };
                { member = "ready"; gives = Settles };
                {
                  member = "expiresAt";
                  gives =
                    Value
                      {
                        schema =
                          Some
                            (Scalar
                               {
                                 type_ = String;
                                 minimum = None;
                                 maximum = None;
                                 format = Some ();
                                 description =
                                   "When the session's token stops working, as \
                                    the token states it.";
                               });
                        absent = Some true;
                      };
                };
                {
                  member = "refresh";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters =
                                [
                                  Value
                                    {
                                      parameter = "refused";
                                      schema =
                                        Some
                                          (Reference
                                             {
                                               ref =
                                                 Author.ref
                                                   Definitions_schemas
                                                   .Access_token
                                                   .v;
                                               type_arguments = None;
                                             });
                                      required = true;
                                      absent = Some true;
                                      refused = None;
                                    };
                                ];
                              returns =
                                Some
                                  (Reference
                                     {
                                       ref =
                                         Author.ref
                                           Definitions_schemas.Access_token.v;
                                       type_arguments = None;
                                     });
                              absent = Some true;
                            };
                      };
                };
                {
                  member = "renewer";
                  gives =
                    Function
                      {
                        signature =
                          Some
                            {
                              parameters = [];
                              returns =
                                Some (Function { function_ = "refresh" });
                              absent = None;
                            };
                      };
                };
              ];
          };
          {
            unit = "jobs";
            docs =
              "Every job the queue of a knowledge base has, or those of one of \
               its resources, whoever asked for them: the open ones, and each \
               that ended, for as long as the queue keeps it. It lists them \
               each time its client's stream opens, and takes each change of a \
               job as the dispatcher announces it (contract/JOBS.md § \
               Following every job). It starts no job and cancels none.";
            made =
              [
                ("ocaml", "Jobs");
                ("csharp", "JobsStateUnit");
                ("typescript", "JobsStateUnit");
                ("rust", "JobsStateUnit");
                ("python", "JobsStateUnit");
                ("go", "JobsStateUnit");
                ("kotlin", "JobsStateUnit");
                ("swift", "JobsStateUnit");
                ("haskell", "JobsStateUnit");
              ];
            made_by =
              [
                ("typescript", "createJobsStateUnit");
                ("go", "NewJobsStateUnit");
                ("haskell", "newJobsStateUnit");
              ];
            type_parameters = None;
            members =
              [
                {
                  member = "state";
                  gives =
                    Watched
                      {
                        schema =
                          Some
                            (Reference
                               {
                                 ref =
                                   Author.ref Definitions_schemas.Jobs_state.v;
                                 type_arguments = None;
                               });
                        absent = None;
                      };
                };
              ];
          };
        ];
      wire =
        {
          docs =
            "The typed bus over a client's transport, which a client hands out \
             as `wire`: what it emits goes over the wire, and what it reads is \
             what the wire delivers. A read gives each frame with its \
             envelope, who emitted it and the trace its reader's work \
             continues (definitions/schemas/client/types/delivered.ml \
             `trace`). A channel of a resource's scope is read for one \
             resource, and the read holds that resource's scope while it is \
             read. The client's own in-process signals are on its own bus, \
             never here. It answers a request of an operation for a service \
             that holds that operation (`answer`, as \
             definitions/tables/bus/answer_cases.ml states): on its result \
             channel or its failure channel, under the request's correlation \
             id. It hands out no transport: a client's transport is the \
             client's `transport`, and only there.";
          made =
            [
              ("ocaml", "Bus");
              ("haskell", "Bus");
              ("csharp", "Bus");
              ("swift", "Bus");
              ("typescript", "Bus");
              ("rust", "Bus");
              ("python", "Bus");
              ("go", "Wire");
              ("kotlin", "Bus");
            ];
          members =
            [
              {
                member = "emit";
                gives =
                  Function
                    {
                      signature =
                        Some
                          {
                            parameters =
                              [
                                Value
                                  {
                                    parameter = "channel";
                                    schema =
                                      Some
                                        (Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas
                                                 .Channel_name
                                                 .v;
                                             type_arguments = None;
                                           });
                                    required = true;
                                    absent = None;
                                    refused = None;
                                  };
                                Value
                                  {
                                    parameter = "payload";
                                    schema =
                                      Some
                                        (Decided
                                           {
                                             decided =
                                               {
                                                 by =
                                                   By_parameter
                                                     { parameter = "channel" };
                                                 in_ = Channels;
                                               };
                                           });
                                    required = true;
                                    absent = None;
                                    refused = None;
                                  };
                                Value
                                  {
                                    parameter = "envelope";
                                    schema =
                                      Some
                                        (Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas.Envelope.v;
                                             type_arguments = None;
                                           });
                                    required = false;
                                    absent = None;
                                    refused = None;
                                  };
                              ];
                            returns =
                              Some
                                (Scalar
                                   {
                                     type_ = Integer;
                                     minimum = Some 0;
                                     maximum = Some 9007199254740991;
                                     format = None;
                                     description =
                                       "How many subscribers the emit reached.";
                                   });
                            absent = Some true;
                          };
                    };
              };
              {
                member = "frames";
                gives =
                  Function
                    {
                      signature =
                        Some
                          {
                            parameters =
                              [
                                Value
                                  {
                                    parameter = "channel";
                                    schema =
                                      Some
                                        (Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas
                                                 .Unscoped_channel_name
                                                 .v;
                                             type_arguments = None;
                                           });
                                    required = true;
                                    absent = None;
                                    refused = None;
                                  };
                              ];
                            returns =
                              Some
                                (Stream
                                   {
                                     stream =
                                       Reference
                                         {
                                           ref =
                                             Author.ref
                                               Definitions_schemas.Delivered.v;
                                           type_arguments =
                                             Some
                                               [
                                                 ( "P",
                                                   Decided
                                                     {
                                                       decided =
                                                         {
                                                           by =
                                                             By_parameter
                                                               {
                                                                 parameter =
                                                                   "channel";
                                                               };
                                                           in_ = Channels;
                                                         };
                                                     } );
                                               ];
                                         };
                                     refused =
                                       Some
                                         {
                                           ref =
                                             Author.ref
                                               Definitions_schemas.Frame_refusal
                                               .v;
                                           type_arguments = None;
                                         };
                                   });
                            absent = None;
                          };
                    };
              };
              {
                member = "framesOf";
                gives =
                  Function
                    {
                      signature =
                        Some
                          {
                            parameters =
                              [
                                Value
                                  {
                                    parameter = "channel";
                                    schema =
                                      Some
                                        (Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas
                                                 .Scoped_channel_name
                                                 .v;
                                             type_arguments = None;
                                           });
                                    required = true;
                                    absent = None;
                                    refused = None;
                                  };
                                Value
                                  {
                                    parameter = "resource";
                                    schema =
                                      Some
                                        (Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas.Resource_id
                                                 .v;
                                             type_arguments = None;
                                           });
                                    required = true;
                                    absent = None;
                                    refused = None;
                                  };
                              ];
                            returns =
                              Some
                                (Stream
                                   {
                                     stream =
                                       Reference
                                         {
                                           ref =
                                             Author.ref
                                               Definitions_schemas.Delivered.v;
                                           type_arguments =
                                             Some
                                               [
                                                 ( "P",
                                                   Decided
                                                     {
                                                       decided =
                                                         {
                                                           by =
                                                             By_parameter
                                                               {
                                                                 parameter =
                                                                   "channel";
                                                               };
                                                           in_ = Channels;
                                                         };
                                                     } );
                                               ];
                                         };
                                     refused =
                                       Some
                                         {
                                           ref =
                                             Author.ref
                                               Definitions_schemas.Frame_refusal
                                               .v;
                                           type_arguments = None;
                                         };
                                   });
                            absent = None;
                          };
                    };
              };
              {
                member = "request";
                gives =
                  Function
                    {
                      signature =
                        Some
                          {
                            parameters =
                              [
                                Value
                                  {
                                    parameter = "operation";
                                    schema =
                                      Some
                                        (Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas
                                                 .Operation_name
                                                 .v;
                                             type_arguments = None;
                                           });
                                    required = true;
                                    absent = None;
                                    refused = None;
                                  };
                                Value
                                  {
                                    parameter = "payload";
                                    schema =
                                      Some
                                        (Decided
                                           {
                                             decided =
                                               {
                                                 by =
                                                   By_parameter
                                                     { parameter = "operation" };
                                                 in_ = Request;
                                               };
                                           });
                                    required = true;
                                    absent = None;
                                    refused = None;
                                  };
                                Value
                                  {
                                    parameter = "timeoutMs";
                                    schema =
                                      Some
                                        (Scalar
                                           {
                                             type_ = Integer;
                                             minimum = Some 1;
                                             maximum = Some 9007199254740991;
                                             format = None;
                                             description =
                                               "How long the request has, from \
                                                the call, to be answered. Left \
                                                out, it is \
                                                definitions/tables/client/timing.ml's \
                                                busRequestTimeoutMs, as the \
                                                client keeps it.";
                                           });
                                    required = false;
                                    absent = None;
                                    refused = None;
                                  };
                              ];
                            returns =
                              Some
                                (Decided
                                   {
                                     decided =
                                       {
                                         by =
                                           By_parameter
                                             { parameter = "operation" };
                                         in_ = Result;
                                       };
                                   });
                            absent = None;
                          };
                    };
              };
              {
                member = "answer";
                gives =
                  Function
                    {
                      signature =
                        Some
                          {
                            parameters =
                              [
                                Value
                                  {
                                    parameter = "operation";
                                    schema =
                                      Some
                                        (Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas
                                                 .Operation_name
                                                 .v;
                                             type_arguments = None;
                                           });
                                    required = true;
                                    absent = None;
                                    refused = None;
                                  };
                                Value
                                  {
                                    parameter = "asked";
                                    schema =
                                      Some
                                        (Reference
                                           {
                                             ref =
                                               Author.ref
                                                 Definitions_schemas.Delivered.v;
                                             type_arguments =
                                               Some
                                                 [
                                                   ( "P",
                                                     Decided
                                                       {
                                                         decided =
                                                           {
                                                             by =
                                                               By_parameter
                                                                 {
                                                                   parameter =
                                                                     "operation";
                                                                 };
                                                             in_ = Request;
                                                           };
                                                       } );
                                                 ];
                                           });
                                    required = true;
                                    absent = None;
                                    refused =
                                      Some
                                        {
                                          ref =
                                            Author.ref
                                              Definitions_schemas.Frame_refusal
                                              .v;
                                          type_arguments = None;
                                        };
                                  };
                                Callback
                                  {
                                    parameter = "handle";
                                    calls =
                                      Reference
                                        {
                                          ref =
                                            Author.ref
                                              Definitions_schemas.Delivered.v;
                                          type_arguments =
                                            Some
                                              [
                                                ( "P",
                                                  Decided
                                                    {
                                                      decided =
                                                        {
                                                          by =
                                                            By_parameter
                                                              {
                                                                parameter =
                                                                  "operation";
                                                              };
                                                          in_ = Request;
                                                        };
                                                    } );
                                              ];
                                        };
                                    required = true;
                                    returns =
                                      Some
                                        (Decided
                                           {
                                             decided =
                                               {
                                                 by =
                                                   By_parameter
                                                     { parameter = "operation" };
                                                 in_ = Result;
                                               };
                                           });
                                  };
                              ];
                            returns = None;
                            absent = None;
                          };
                    };
              };
            ];
        };
      storage =
        {
          docs =
            "Where a client keeps what must outlive it: text under a key, in a \
             store the application supplies (a file, a browser's storage, a \
             platform's store), so nothing above it knows where it runs. A \
             client's sessions, its registry of knowledge bases and its kept \
             caches keep what they keep there. More than one context can write \
             one store, two windows or two processes: what is written from \
             what was read goes through `update`, which a store makes one \
             step, so one writer's change is never lost under another's; and \
             `subscribe` hears what another context writes, and is null where \
             no other context writes.";
          made =
            [
              ("ocaml", "Storage");
              ("haskell", "SessionStorage");
              ("csharp", "ISessionStorage");
              ("typescript", "SessionStorage");
              ("rust", "SessionStorage");
              ("python", "SessionStorage");
              ("go", "SessionStorage");
              ("kotlin", "SessionStorage");
              ("swift", "SessionStorage");
            ];
          members =
            [
              { member = "get" };
              { member = "set" };
              { member = "delete" };
              { member = "update" };
              { member = "subscribe" };
            ];
        };
      modules =
        [
          {
            module_ = "annotations";
            docs =
              "The readers of an annotation, its builders, and the reconciling \
               of a quote: what a program that reads or makes annotations is \
               given, so that none parses or builds one by hand. Held by \
               specs/src/annotations's tables.";
            members =
              [
                Reader { member = "bodySource" };
                Reader { member = "targetSource" };
                Reader { member = "targetSelector" };
                Reader { member = "commentText" };
                Reader { member = "textQuoteSelector" };
                Reader { member = "exactText" };
                Reader { member = "annotationExactText" };
                Reader { member = "entityTypes" };
                Reader { member = "tagCategory" };
                Reader { member = "tagSchemaId" };
                Function { member = "isBodyResolved"; named = None };
                Function { member = "isHighlight"; named = None };
                Function { member = "isReference"; named = None };
                Function { member = "isAssessment"; named = None };
                Function { member = "isComment"; named = None };
                Function { member = "isTag"; named = None };
                Function { member = "isStubReference"; named = None };
                Function { member = "isResolvedReference"; named = None };
                Reader { member = "textPositionSelector" };
                Reader { member = "svgSelector" };
                Reader { member = "fragmentSelector" };
                Function { member = "reconcile"; named = None };
                Function { member = "annotationOfSpan"; named = None };
                Function { member = "annotationOfResource"; named = None };
                Type
                  {
                    member = "QuotedText";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "TextSpan";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "ReconciledSpan";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "AnchorMethod";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "MatchQuality";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "SpanRefusedError";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "SpanRefusal";
                    named = Some [ ("haskell", "SpanRefusalCode") ];
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "Spanned";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "OfSpan";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "OfResource";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
              ];
          };
          {
            module_ = "jobFilter";
            docs =
              "Whether a job matches a filter: asked by the dispatcher \
               choosing a claim's next job, and by a worker checking a \
               `job:queued` against its claim. Held by \
               definitions/tables/jobs/filter_cases.ml.";
            members = [ Function { member = "jobMatchesFilter"; named = None } ];
          };
          {
            module_ = "claims";
            docs =
              "What a worker's stream names, and whether a failed job is run \
               again: the channels claiming reads and the channels committing \
               reads, each constant's `names`, and whether a failed attempt is \
               retried, which a held job reports on `job:fail`. Held by \
               definitions/tables/jobs/retry_cases.ml.";
            members =
              [
                Constant
                  {
                    member = "jobClaimChannels";
                    named = None;
                    names =
                      Some
                        {
                          replies_of = [ "job:claim" ];
                          channels = [ "job:queued"; "job:cancel-requested" ];
                        };
                    value = None;
                  };
                Constant
                  {
                    member = "jobCommitChannels";
                    named = None;
                    names =
                      Some { replies_of = [ "mark:commit" ]; channels = [] };
                    value = None;
                  };
                Function { member = "willRetryAfter"; named = None };
              ];
          };
          {
            module_ = "retry";
            docs =
              "Doing work again by a backoff, until it succeeds, it fails as \
               nothing can mend, or the attempts run out.";
            members = [ Function { member = "retryWithBackoff"; named = None } ];
          };
          {
            module_ = "hostName";
            docs =
              "Whether a host is one a knowledge base's HTTP endpoint may \
               name. Held by definitions/tables/session/gateway_url_cases.ml.";
            members = [ Function { member = "isValidHostname"; named = None } ];
          };
          {
            module_ = "tokens";
            docs =
              "What a session reads of an access token: a claim it names as \
               text, when it expires, whether it has, and when to renew it. \
               Held by definitions/tables/session/cases.ml.";
            members =
              [
                Function { member = "textClaim"; named = None };
                Function
                  {
                    member = "tokenExpiry";
                    named = Some [ ("typescript", "parseJwtExpiry") ];
                  };
                Function
                  {
                    member = "isTokenExpired";
                    named = Some [ ("typescript", "isJwtExpired") ];
                  };
                Function
                  {
                    member = "renewalDelay";
                    named = Some [ ("typescript", "renewalDelayMs") ];
                  };
                Function
                  {
                    member = "refreshDelay";
                    named = Some [ ("typescript", "refreshDelayMs") ];
                  };
              ];
          };
          {
            module_ = "storagePersister";
            docs =
              "Where a client keeps its queries' values: a session storage, \
               one key for each query it keeps for the person signed in, each \
               kept within a size.";
            members =
              [
                Type
                  {
                    member = "StoragePersister";
                    named =
                      Some
                        [
                          ("typescript", "sessionStoragePersister");
                          ("csharp", "CachePersistence");
                        ];
                    fields_named = None;
                    fields = None;
                  };
              ];
          };
          {
            module_ = "bus";
            docs =
              "What the bus's registry gives a program beside its channels: \
               the reply channels of given operations, the refusal of a \
               request whose replies cannot arrive, and the channels whose \
               events the record keeps; what a transport delivers in place of \
               a frame it refuses, and why it refuses it; and the typed read \
               of one thing a transport carried, as its channel's, which is \
               what a typed read of that channel gives for it: the frame, its \
               payload as the channel types it, or a refusal in its place. A \
               program that reads several channels as one stream, in the order \
               they were delivered, reads each frame as its channel's with it; \
               given what names another channel, it fails.";
            members =
              [
                Function { member = "replyChannelsFor"; named = None };
                Function { member = "unsubscribed"; named = None };
                Constant
                  {
                    member = "persistedEventTypes";
                    named = None;
                    names = None;
                    value = None;
                  };
                Type
                  {
                    member = "FrameRefusal";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "FrameRefusalReason";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "Carried";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function { member = "heard"; named = None };
              ];
          };
          {
            module_ = "registry";
            docs =
              "What an application holds beside its knowledge bases: the list \
               it has registered, which one is active and its session, what a \
               person has open in each, and what it keeps in its storage, \
               under which keys. Sessions are built by a factory it is given; \
               one over HTTP reaches a knowledge base at its gateway. A \
               person's sign-in by a page redirect lands on the entry for the \
               knowledge base that answered. It activates only a knowledge \
               base it holds an entry of, and refuses any other id with the \
               SDK's own error, which names it, changing nothing it holds or \
               keeps (definitions/tables/session/registry_cases.ml's \
               `activations`): only a sign-in adds an entry. It signs out of, \
               and removes, a knowledge base it holds an entry of or one a \
               sign-in is stored for, and refuses any other id in the same way \
               (definitions/tables/session/registry_cases.ml's `forgets`): a \
               sign-in whose entry is gone is forgotten all the same, so no \
               credential stays stored for want of an entry. Each sign-in it \
               forgets, by a sign-out or a removal, it also revokes at the \
               issuer that issued it (RFC 7009, at the stored sign-in's \
               `revocationEndpoint`, where it states one), in the background \
               and as a best effort: forgetting waits on no issuer, and an \
               issuer that refuses or does not answer changes nothing it holds \
               or keeps, the token then staying valid there until it expires. \
               What another context writes to its storage it hears and \
               follows, save the active knowledge base, which is its own: it \
               holds the knowledge bases storage holds, ends the active \
               session whose sign-in another context forgot, opens one over a \
               sign-in another context stored for the active knowledge base, \
               and shows what is open and was last viewed as another context \
               leaves it (definitions/tables/session/registry_cases.ml's \
               `writtenElsewhere`, `openWrittenElsewhere` and \
               `viewedWrittenElsewhere`). The registry is the one reader of \
               each session's errors, from the first thing the session said: \
               each of the session's own it says on its own errors; a refusal \
               for lack of permission is said through the session's signals; a \
               refusal for want of a valid token, and a failure of its \
               transport for any other reason, it does nothing with. It renews \
               no session: the transport that met such a refusal renews the \
               token it sent (contract/TRANSPORT-CONTRACT.md § A refused \
               credential). A factory reads none of them, so a session built \
               by a factory a host writes is read the same way.";
            members =
              [
                Type
                  {
                    member = "XynologBrowser";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function { member = "newXynologBrowser"; named = None };
                Type
                  {
                    member = "XynologBrowserConfig";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "SignedIn";
                    named = None;
                    fields_named = Some [ ("go", [ ("kbId", "KbID") ]) ];
                    fields = None;
                  };
                Type
                  {
                    member = "Expected";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "SignInOutcome";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "KbReadVerdict";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "KbReadKind";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "SessionFactory";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "SessionFactoryOptions";
                    named = None;
                    fields_named = None;
                    fields = Some [ "kb"; "storage"; "signals" ];
                  };
                Type
                  {
                    member = "HttpSessionFactory";
                    named =
                      Some
                        [
                          ("typescript", "createHttpSessionFactory");
                          ("haskell", "newHttpSessionFactory");
                        ];
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "KbSessionStatus";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "OpenResource";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "TabCheck";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "TabVerdict";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function { member = "applyTabChecks"; named = None };
                Function { member = "sortOpenResources"; named = None };
                Type
                  {
                    member = "StoredSession";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Constant
                  {
                    member = "knowledgeBasesKey";
                    named = Some [ ("typescript", "STORAGE_KEY") ];
                    names = None;
                    value = None;
                  };
                Constant
                  {
                    member = "activeKey";
                    named = None;
                    names = None;
                    value = None;
                  };
                Constant
                  {
                    member = "openResourcesByKbKey";
                    named = None;
                    names = None;
                    value = None;
                  };
                Constant
                  {
                    member = "lastViewedResourceByKbKey";
                    named = None;
                    names = None;
                    value = None;
                  };
                Function { member = "sessionKey"; named = None };
                Function { member = "kbOfSessionKey"; named = None };
                Function
                  {
                    member = "storedSession";
                    named =
                      Some
                        [
                          ("typescript", "getStoredSession");
                          ("go", "StoredSessionOf");
                        ];
                  };
                Function
                  {
                    member = "storeSession";
                    named = Some [ ("typescript", "setStoredSession") ];
                  };
                Function { member = "clearStoredSession"; named = None };
                Function { member = "loadKnowledgeBases"; named = None };
                Function { member = "saveKnowledgeBases"; named = None };
                Function { member = "keptIn"; named = None };
                Function { member = "beginSignIn"; named = None };
                Function { member = "completeSignIn"; named = None };
              ];
          };
          {
            module_ = "sessionNotices";
            docs =
              "What a session's signals raise: that a session ended and why, \
               that a request was refused for lack of permission, and that a \
               different knowledge base answers at a registered address. Each \
               is a client type of definitions/schemas/client/types.";
            members =
              [
                Type
                  {
                    member = "SessionEnded";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "PermissionDenied";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "KbIdentityConflict";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
              ];
          };
          {
            module_ = "redirectSignIn";
            docs =
              "A person's sign-in by a page redirect: the authorization-code \
               grant with PKCE, its pending record kept across the trip to the \
               issuer and back, and the question a completed sign-in asks the \
               knowledge base, who it is.";
            members =
              [
                Function { member = "codeChallenge"; named = None };
                Type
                  {
                    member = "PendingAuthorization";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Constant
                  {
                    member = "pendingAuthorizationKey";
                    named = None;
                    names = None;
                    value = None;
                  };
                Type
                  {
                    member = "BeginAuthorizationOptions";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function { member = "beginAuthorization"; named = None };
                Function { member = "completeAuthorization"; named = None };
                Function { member = "describeConnection"; named = None };
                Type
                  {
                    member = "ConnectionIdentity";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "IdentityUnverifiableError";
                    named = Some [ ("rust", "IdentityUnverifiable") ];
                    fields_named = None;
                    fields = None;
                  };
              ];
          };
          {
            module_ = "serviceToken";
            docs =
              "A service account's token, which a process holds for its own \
               account at the issuer a knowledge base trusts: the issuer's \
               token endpoint discovered once, through the HTTP client the \
               token was made with, one client-credentials grant at a time, \
               the token held until it is due for renewal, and the \
               `Authorization` header's value it gives (`authorization`).";
            members =
              [
                Type
                  {
                    member = "ServiceToken";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
              ];
          };
          {
            module_ = "signInStore";
            docs =
              "The sign-ins `xynolog login` keeps, as specs/src/sign-in-store \
               states them: the store, whose every change holds the lock every \
               writer takes, and where the launcher's state home is on each \
               system. Held by definitions/tables/sign_in_store/cases.ml.";
            members =
              [
                Type
                  {
                    member = "SignInStore";
                    named = Some [ ("ocaml", "t") ];
                    fields_named = None;
                    fields = None;
                  };
                Function
                  {
                    member = "stateDir";
                    named =
                      Some
                        [
                          ("haskell", "stateDirectory");
                          ("ocaml", "state_directory");
                        ];
                  };
                Type
                  {
                    member = "System";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function { member = "thisSystem"; named = None };
                Constant
                  {
                    member = "fileName";
                    named =
                      Some
                        [
                          ("go", "SignInFile");
                          ("haskell", "signInFileName");
                          ("swift", "signInFileName");
                        ];
                    names = None;
                    value = None;
                  };
                Type
                  {
                    member = "SignInFiles";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
              ];
          };
          {
            module_ = "keptSignIn";
            docs =
              "A sign-in a session holds and renews wherever it is kept (a \
               registry's storage, through the registry's keptIn; the sign-ins \
               `xynolog login` keeps; memory; a host's own), and what a script \
               does with one: signs a person in to it by the device grant, \
               opens a session over it, renews it at the issuer, and signs out \
               of it. A session opened over one asks the gateway who its token \
               is unless it is told not to (`validate`, true when it is left \
               out). That ask is a read: one that got no answer is sent once \
               more, as contract/TRANSPORT-CONTRACT.md § Failures says of \
               every read, and not again (definitions/tables/session/cases.ml, \
               `startup`). Its client keeps for the person the kept sign-in \
               names from the start, whether or not it asks \
               (definitions/tables/session/persisted_cases.ml, `startup`); \
               asking is how it learns the person when the sign-in names \
               nobody yet, and a session that does not ask then keeps for \
               nobody. docs/builder/SIGN-IN.md says which to use when.";
            members =
              [
                Type
                  {
                    member = "SignInKept";
                    named =
                      Some
                        [ ("csharp", "ISignInKept"); ("haskell", "KeptSignIn") ];
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "MemorySignIn";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function
                  {
                    member = "signInDevice";
                    named = Some [ ("go", "SignInWithDevice") ];
                  };
                Function
                  {
                    member = "sessionFromKept";
                    named = Some [ ("haskell", "fromKeptSession") ];
                  };
                Function { member = "renewKept"; named = None };
                Function { member = "signOut"; named = None };
              ];
          };
          {
            module_ = "discovery";
            docs =
              "The knowledge bases a launcher manages, as it publishes them: \
               its document read whole or not at all, absent told from empty, \
               entries told apart by address, and what changed since it was \
               last read.";
            members =
              [
                Constant
                  {
                    member = "discoveryInterval";
                    named = Some [ ("python", "DISCOVERY_INTERVAL_MS") ];
                    names = None;
                    value = None;
                  };
                Constant
                  {
                    member = "discoveryUrlPath";
                    named = Some [ ("go", "DiscoveryURLPath") ];
                    names = None;
                    value = Some (`String "/discovery/kbs.json");
                  };
                Type
                  {
                    member = "DiscoveryAbsentReason";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "DiscoveryRead";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "DiscoveryState";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "DiscoveryAbsent";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "DiscoveryManaged";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "DiscoveryUnchanged";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "DiscoveryTransport";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function { member = "parseDiscoveryDocument"; named = None };
                Function { member = "textDiscovery"; named = None };
                Function { member = "httpDiscovery"; named = None };
                Type
                  {
                    member = "DiscoveryDiff";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function { member = "subscribeDiscovery"; named = None };
              ];
          };
          {
            module_ = "testing";
            docs =
              "What a consumer's tests hold a composition and a registry to: \
               the liveness axioms, that under any behaviour of the wire \
               something is eventually said and every event is delivered \
               exactly once; a real session over test doubles; a factory of \
               scripted sessions for a registry; and a storage several \
               contexts share.";
            members =
              [
                Type
                  {
                    member = "LivenessScenario";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "LivenessSpec";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "Respond";
                    named =
                      Some
                        [ ("go", "MakeResponse"); ("python", "MakeResponse") ];
                    fields_named = None;
                    fields = None;
                  };
                Function
                  {
                    member = "faultActions";
                    named = Some [ ("typescript", "arbFaultAction") ];
                  };
                Function
                  {
                    member = "faultSchedules";
                    named = Some [ ("typescript", "arbFaultSchedule") ];
                  };
                Function { member = "assertLivenessAxioms"; named = None };
                Type
                  {
                    member = "DeliverySubject";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "DeliveryOp";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Function
                  {
                    member = "deliveryOps";
                    named = Some [ ("typescript", "arbDeliveryOps") ];
                  };
                Function { member = "assertExactlyOnceDelivery"; named = None };
                Function
                  {
                    member = "createTestSession";
                    named = Some [ ("go", "NewTestSession") ];
                  };
                Type
                  {
                    member = "TestSession";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "TestSessionOptions";
                    named = Some [ ("go", "TestSessionConfig") ];
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "ScriptedSessions";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "Renewal";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
                Type
                  {
                    member = "SharedStorage";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
              ];
          };
          {
            module_ = "refusals";
            docs =
              "The first fault a body has as a component schema, and what \
               every SDK says of it as it refuses it, in the words of \
               definitions/tables/client/fault_words.ml. Every SDK makes the \
               fault and what is said of it public, so that a service refuses \
               its settings document, and a transport an answer or a stream's \
               frame, in the same words. Held by the table of what each schema \
               requires (the consumer-owned generator).";
            members =
              [
                Function { member = "faultSaid"; named = None };
                Function { member = "faultOf"; named = None };
                Function { member = "said"; named = None };
                Type
                  {
                    member = "Fault";
                    named = None;
                    fields_named = None;
                    fields = None;
                  };
              ];
          };
          {
            module_ = "byteSource";
            docs =
              "An upload's bytes made from bytes the caller holds in memory: a \
               ByteSource of the produced kind \
               (definitions/schemas/client/types/byte_source.ml) that states \
               their length, and gives them all, from the first, each time it \
               is opened. Held bytes are the host's own handle, which a caller \
               gives as it is: no member makes them.";
            members = [ Function { member = "byteSourceOf"; named = None } ];
          };
        ];
      clock =
        [
          {
            source = "clock";
            docs =
              "What every wait an SDK makes, and every interval it measures, \
               keeps the time of: a clock its caller controls, so a caller who \
               moves it sees each wait end when \
               definitions/tables/client/clock_cases.ml says. Where the \
               runtime owns time, the caller moves the runtime's clock from \
               outside the SDK, which takes none (`outside`). Where the \
               ecosystem's waits take a clock, every public maker of something \
               that waits takes one, its system clock when none is given, \
               unless it is handed something that already carries one, whose \
               clock it keeps; and what it makes keeps its clock (`takes`). A \
               reading of the wall clock, which compares now with an instant a \
               server stated or stamps a record, is no part of it.";
            type_words =
              [
                "Clock"; "TimeSource"; "TimeProvider"; "Scheduler"; "EventLoop";
              ];
            outside =
              [
                ( "typescript",
                  "A test runner's fake timers, which fake every timer global \
                   and Date: every wait the SDK makes is a timer global." );
                ( "rust",
                  "Tokio's paused clock: every wait and interval is \
                   tokio::time's, reqwest's request deadline among them." );
                ( "python",
                  "The running asyncio loop's clock: every wait is the running \
                   loop's, and every request deadline is the SDK's own asyncio \
                   timeout." );
                ( "go",
                  "testing/synctest: every wait is package time's, on \
                   goroutines the caller's call starts." );
              ];
            takes =
              [
                ( "ocaml",
                  [
                    ("Clock.make", [ "Eio.Time.Mono.t"; "Eio.Time.clock" ]);
                    ("Subscription.start", [ "Clock.t" ]);
                    ("Session.start", [ "Clock.t" ]);
                    ("Http_wire.make", [ "Clock.t" ]);
                    ("Live_query.make", [ "Clock.t" ]);
                  ] );
                ( "kotlin",
                  [
                    ("XynologClient", [ "CoroutineContext"; "TimeSource" ]);
                    ("TestClient", [ "CoroutineContext"; "TimeSource" ]);
                    ("HttpTransport", [ "CoroutineContext"; "TimeSource" ]);
                    ("Bus", [ "CoroutineContext"; "TimeSource" ]);
                    ("request", [ "TimeSource" ]);
                    ("HoverDwell", [ "CoroutineContext" ]);
                    ("SearchPipeline", [ "CoroutineContext" ]);
                    ("Cache", [ "CoroutineContext" ]);
                    ("httpDiscovery", [ "CoroutineContext" ]);
                    ("FaultyTransport", [ "CoroutineContext" ]);
                    ("ServiceToken", [ "CoroutineContext"; "TimeSource" ]);
                    ("AgentToken", [ "CoroutineContext" ]);
                    ("signInDevice", [ "TimeSource" ]);
                    ("describeConnection", [ "TimeSource" ]);
                    ("TestSessionOptions", [ "CoroutineContext"; "TimeSource" ]);
                    ("LivenessSpec", [ "CoroutineContext" ]);
                    ("sessionFromKept", [ "CoroutineContext"; "TimeSource" ]);
                    ("HttpSessionFactory", [ "CoroutineContext"; "TimeSource" ]);
                    ( "XynologBrowserConfig",
                      [ "CoroutineContext"; "TimeSource" ] );
                    ("ScriptedSessions", [ "CoroutineContext"; "TimeSource" ]);
                    ("requestFuture", [ "CoroutineContext"; "TimeSource" ]);
                    ("retryWithBackoffFuture", [ "CoroutineContext" ]);
                    ("renewKeptFuture", [ "CoroutineContext" ]);
                    ("signInDeviceFuture", [ "CoroutineContext"; "TimeSource" ]);
                    ("signOutFuture", [ "CoroutineContext" ]);
                    ("beginAuthorizationFuture", [ "CoroutineContext" ]);
                    ("completeAuthorizationFuture", [ "CoroutineContext" ]);
                    ( "describeConnectionFuture",
                      [ "CoroutineContext"; "TimeSource" ] );
                    ( "sessionFromKeptFuture",
                      [ "CoroutineContext"; "TimeSource" ] );
                    ("createTestSessionFuture", [ "CoroutineContext" ]);
                  ] );
                ( "swift",
                  [
                    ("XynologClient", [ "Clock" ]);
                    ("HttpTransport", [ "Clock" ]);
                    ("Bus", [ "Clock" ]);
                    ("Cache", [ "Clock" ]);
                    ("HoverDwell", [ "Clock" ]);
                    ("SearchPipeline", [ "Clock" ]);
                    ("subscribeDiscovery", [ "Clock" ]);
                    ("httpDiscovery", [ "Clock" ]);
                    ("retryWithBackoff", [ "Clock" ]);
                    ("signInDevice", [ "Clock" ]);
                    ("renewKept", [ "Clock" ]);
                    ("ServiceToken", [ "Clock" ]);
                    ("AgentToken", [ "Clock" ]);
                    ("StoragePersister", [ "Clock" ]);
                    ("sessionFromKept", [ "Clock" ]);
                    ("HttpSessionFactory", [ "Clock" ]);
                    ("XynologBrowserConfig", [ "Clock" ]);
                    ("XynologClient.fromHttp", [ "Clock" ]);
                    ("signOut", [ "Clock" ]);
                    ("whoAmI", [ "Clock" ]);
                    ("beginAuthorization", [ "Clock" ]);
                    ("completeAuthorization", [ "Clock" ]);
                    ("describeConnection", [ "Clock" ]);
                    ("ScriptedTransport", [ "Clock" ]);
                    ("ScriptedSessions", [ "Clock" ]);
                    ("TestSessionOptions", [ "Clock" ]);
                    ("LivenessSpec", [ "Clock" ]);
                  ] );
                ( "csharp",
                  [
                    ("XynologClient", [ "TimeProvider" ]);
                    ("HttpTransport", [ "TimeProvider" ]);
                    ("Issuer", [ "TimeProvider" ]);
                    ("ServiceToken", [ "TimeProvider" ]);
                    ("AgentToken", [ "TimeProvider" ]);
                    ("FromKeptAsync", [ "TimeProvider" ]);
                    ("SignInStore", [ "TimeProvider" ]);
                    ("Cache", [ "TimeProvider" ]);
                    ("HoverDwell", [ "TimeProvider" ]);
                    ("SearchPipeline", [ "TimeProvider" ]);
                    ("HttpDiscovery", [ "TimeProvider" ]);
                    ("SubscribeDiscovery", [ "TimeProvider" ]);
                    ("GetCurrentUserAsync", [ "TimeProvider" ]);
                    ("HttpSessionFactory", [ "TimeProvider" ]);
                    ("XynologBrowserConfig", [ "TimeProvider" ]);
                    ("FaultyTransport", [ "TimeProvider" ]);
                    ("TestSessionOptions", [ "TimeProvider" ]);
                    ("ScriptedSessions", [ "TimeProvider" ]);
                    ("BeginAuthorizationAsync", [ "TimeProvider" ]);
                    ("CompleteAuthorizationAsync", [ "TimeProvider" ]);
                    ("DescribeConnectionAsync", [ "TimeProvider" ]);
                    ("LivenessSpec", [ "TimeProvider" ]);
                    ("RetryWithBackoffAsync", [ "TimeProvider" ]);
                  ] );
                ( "haskell",
                  [
                    ("newClient", [ "BusOptions" ]);
                    ("fromHttp", [ "HttpOptions" ]);
                    ("newHttpTransport", [ "HttpOptions" ]);
                    ("HttpOptions", [ "RetryOptions" ]);
                    ("newCache", [ "CacheOptions" ]);
                    ("newClaims", [ "WorkerOptions" ]);
                    ("WorkerOptions", [ "BusOptions" ]);
                    ("newBus", [ "BusOptions" ]);
                    ("newJob", [ "BusOptions" ]);
                    ("subscribeDiscovery", [ "DiscoveryOptions" ]);
                    ("retryWithBackoff", [ "RetryOptions" ]);
                    ("newSession", [ "RetryOptions" ]);
                    ("fromIssuedSession", [ "HttpOptions" ]);
                    ("signInDevice", [ "HttpOptions" ]);
                    ("IssuerOptions", [ "RetryOptions" ]);
                    ("newServiceTokenSecret", [ "IssuerOptions" ]);
                    ("newServiceTokenKey", [ "IssuerOptions" ]);
                    ("signInAgent", [ "HttpOptions" ]);
                    ("fromKeptSession", [ "HttpOptions" ]);
                    ("pollUntilComplete", [ "JobNamespace" ]);
                    ("httpDiscovery", [ "RetryOptions" ]);
                    ("newSignInStore", [ "SignInStoreOptions" ]);
                    ("SignInStoreOptions", [ "RetryOptions" ]);
                    ("newHttpSessionFactory", [ "HttpOptions" ]);
                    ("XynologBrowserConfig", [ "HttpOptions" ]);
                    ("describeConnection", [ "HttpOptions" ]);
                    ("newHoverDwell", [ "RetryOptions" ]);
                    ("newSearchPipeline", [ "RetryOptions" ]);
                    ("newMarkStateUnit", [ "RetryOptions" ]);
                    ("newFaultyTransport", [ "RetryOptions" ]);
                    ("newScriptedSessions", [ "RetryOptions" ]);
                    ("createTestSession", [ "TestSessionOptions" ]);
                    ("TestSessionOptions", [ "RetryOptions" ]);
                    ("assertLivenessAxioms", [ "LivenessSpec" ]);
                    ("LivenessSpec", [ "RetryOptions" ]);
                  ] );
              ];
          };
          {
            source = "random";
            docs =
              "What every jitter an SDK draws draws from: a random source its \
               caller controls, so a caller can make each draw the lowest the \
               source gives, as definitions/tables/client/clock_cases.ml does. \
               Where every draw can already be reached from outside the SDK, \
               the caller reaches it there, and the SDK takes none \
               (`outside`). Elsewhere every public maker of something that \
               backs off, and every public function that draws a jitter, takes \
               one, the system's source when none is given, unless it is \
               handed something that already carries one, whose source it \
               keeps; and what it makes keeps its source (`takes`). The \
               randomness of a secret, a PKCE verifier, a nonce or a client \
               assertion's `jti`, stays the platform's cryptographic source, \
               and is no part of it.";
            type_words = [ "Random"; "Rng" ];
            outside =
              [
                ( "typescript",
                  "Math.random, which a test replaces: every jitter draws from \
                   it." );
                ( "python",
                  "The random module, which a test seeds or patches: every \
                   jitter draws random.random()." );
              ];
            takes =
              [
                ( "ocaml",
                  [
                    ("Clock.make", [ "Random.State.t" ]);
                    ("Subscription.start", [ "Clock.t" ]);
                    ("Session.start", [ "Clock.t" ]);
                    ("Http_wire.make", [ "Clock.t" ]);
                    ("Live_query.make", [ "Clock.t" ]);
                  ] );
                ( "rust",
                  [
                    ("HttpTransportConfig", [ "Rng" ]);
                    ("XynologSessionConfig", [ "Rng" ]);
                    ("retry_with_backoff", [ "Rng" ]);
                    ("SessionFromKept", [ "Rng" ]);
                    ("AgentToken::sign_in", [ "Rng" ]);
                    ("equal_jitter", [ "Rng" ]);
                    ("HttpSession", [ "Rng" ]);
                    ("HttpSessionFactory::new", [ "Rng" ]);
                    ("describe_connection", [ "Rng" ]);
                    ("complete_sign_in", [ "Rng" ]);
                    ("ScriptedSessions::new", [ "Rng" ]);
                    ("ScriptedSessions::answering", [ "Rng" ]);
                  ] );
                ( "go",
                  [
                    ("HTTPTransportConfig", [ "rand.Rand" ]);
                    ("SessionConfig", [ "rand.Rand" ]);
                    ("ResumeConfig", [ "rand.Rand" ]);
                    ("SessionFromKeptConfig", [ "rand.Rand" ]);
                    ("Issuer", [ "rand.Rand" ]);
                    ("AgentConfig", [ "rand.Rand" ]);
                    ("HttpSessionFactory", [ "rand.Rand" ]);
                    ("CompleteSignIn", [ "rand.Rand" ]);
                    ("DescribeConnection", [ "rand.Rand" ]);
                    ("NewScriptedSessions", [ "rand.Rand" ]);
                    ("RetryWithBackoff", [ "rand.Rand" ]);
                    ("EqualJitter", [ "rand.Rand" ]);
                  ] );
                ( "kotlin",
                  [
                    ("HttpTransport", [ "Random" ]);
                    ("AgentToken", [ "Random" ]);
                    ("sessionFromKept", [ "Random" ]);
                    ("HttpSessionFactory", [ "Random" ]);
                    ("XynologBrowserConfig", [ "Random" ]);
                    ("ScriptedSessions", [ "Random" ]);
                    ("retryWithBackoff", [ "Random" ]);
                    ("equalJitter", [ "Random" ]);
                    ("describeConnection", [ "Random" ]);
                    ("renewKept", [ "Random" ]);
                    ("TestSessionOptions", [ "Random" ]);
                    ("retryWithBackoffFuture", [ "Random" ]);
                    ("renewKeptFuture", [ "Random" ]);
                    ("sessionFromKeptFuture", [ "Random" ]);
                    ("describeConnectionFuture", [ "Random" ]);
                  ] );
                ( "swift",
                  [
                    ("HttpTransport", [ "RandomNumberGenerator" ]);
                    ("retryWithBackoff", [ "RandomNumberGenerator" ]);
                    ("renewKept", [ "RandomNumberGenerator" ]);
                    ("AgentToken", [ "RandomNumberGenerator" ]);
                    ("sessionFromKept", [ "RandomNumberGenerator" ]);
                    ("HttpSessionFactory", [ "RandomNumberGenerator" ]);
                    ("XynologBrowserConfig", [ "RandomNumberGenerator" ]);
                    ("XynologClient.fromHttp", [ "RandomNumberGenerator" ]);
                    ("describeConnection", [ "RandomNumberGenerator" ]);
                    ("ScriptedSessions", [ "RandomNumberGenerator" ]);
                    ("TestSessionOptions", [ "RandomNumberGenerator" ]);
                  ] );
                ( "csharp",
                  [
                    ("XynologClient", [ "Random" ]);
                    ("HttpTransport", [ "Random" ]);
                    ("Issuer", [ "Random" ]);
                    ("ServiceToken", [ "Random" ]);
                    ("FromKeptAsync", [ "Random" ]);
                    ("SignInStore", [ "Random" ]);
                    ("HttpSessionFactory", [ "Random" ]);
                    ("XynologBrowserConfig", [ "Random" ]);
                    ("TestSessionOptions", [ "Random" ]);
                    ("ScriptedSessions", [ "Random" ]);
                    ("BeginAuthorizationAsync", [ "Random" ]);
                    ("CompleteAuthorizationAsync", [ "Random" ]);
                    ("DescribeConnectionAsync", [ "Random" ]);
                    ("RetryWithBackoffAsync", [ "Random" ]);
                  ] );
                ( "haskell",
                  [
                    ("newHttpTransport", [ "HttpOptions" ]);
                    ("HttpOptions", [ "RetryOptions" ]);
                    ("fromHttp", [ "HttpOptions" ]);
                    ("retryWithBackoff", [ "RetryOptions" ]);
                    ("newSession", [ "RetryOptions" ]);
                    ("fromIssuedSession", [ "HttpOptions" ]);
                    ("signInDevice", [ "HttpOptions" ]);
                    ("IssuerOptions", [ "RetryOptions" ]);
                    ("newServiceTokenSecret", [ "IssuerOptions" ]);
                    ("newServiceTokenKey", [ "IssuerOptions" ]);
                    ("signInAgent", [ "HttpOptions" ]);
                    ("fromKeptSession", [ "HttpOptions" ]);
                    ("newHttpSessionFactory", [ "HttpOptions" ]);
                    ("XynologBrowserConfig", [ "HttpOptions" ]);
                    ("describeConnection", [ "HttpOptions" ]);
                  ] );
              ];
          };
        ];
    }
