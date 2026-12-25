open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Graph_store_cases

let ada =
  `Assoc
    [
      ("@type", `String "Person");
      ("@id", `String "did:web:example.org:users:ada");
    ]

(* A resource as the graph holds it: what is stored is what a read answers. *)
let resource ?at ?(archived = false) id ~name ~types ~created =
  `Assoc
    [
      ("@context", `String "https://schema.org/");
      ("@id", `String id);
      ("name", `String name);
      ("entityTypes", `List (List.map (fun t -> `String t) types));
      ( "representations",
        `List
          [
            `Assoc
              ([
                 ("mediaType", `String "text/plain");
                 ("checksum", `String "sha256:test-content");
                 ("rel", `String "display");
               ]
              @
              match at with
              | None -> []
              | Some location -> [ ("storageUri", `String location) ]);
          ] );
      ("archived", `Bool archived);
      ("dateCreated", `String created);
      ("wasAttributedTo", ada);
    ]

(* What an annotation was made with. *)
let used =
  `List
    [
      `Assoc
        [
          ("name", `String "gemma3:27b");
          ("provider", `String "ollama");
          ("settings", `Assoc [ ("temperature", `Int 0) ]);
        ];
    ]

let tag value =
  `Assoc
    [
      ("type", `String "TextualBody");
      ("value", `String value);
      ("purpose", `String "tagging");
    ]

let link source =
  `Assoc
    [
      ("type", `String "SpecificResource");
      ("source", `String source);
      ("purpose", `String "linking");
    ]

(* An annotation as the graph holds it: by a person without a name, its tags
   sorted and then its link, and no body where it has none. *)
let annotation id ~on ~motivation ~created ~body =
  `Assoc
    ([
       ("@context", `String "http://www.w3.org/ns/anno.jsonld");
       ("type", `String "Annotation");
       ("id", `String id);
       ("motivation", `String motivation);
       ( "target",
         `Assoc
           [
             ("source", `String on);
             ( "selector",
               `Assoc
                 [
                   ("type", `String "TextQuoteSelector");
                   ("exact", `String "some words");
                 ] );
           ] );
       ("creator", ada);
       ("created", `String created);
     ]
    @ match body with [] -> [] | items -> [ ("body", `List items) ])

let highlight id ~on ~created =
  annotation id ~on ~motivation:"highlighting" ~created ~body:[]

let reference ?to_ id ~on ~tags ~created =
  annotation id ~on ~motivation:"linking" ~created
    ~body:(List.map tag tags @ Option.to_list (Option.map link to_))

let without member = function
  | `Assoc members -> `Assoc (List.remove_assoc member members)
  | _ -> invalid_arg "without: not an object"

let also member value = function
  | `Assoc members -> `Assoc (members @ [ (member, value) ])
  | _ -> invalid_arg "also: not an object"

let stored resource = Resource_stored { resource; refused = None }
let annotated annotation = Annotation_stored { annotation; refused = None }
let made = "2020-03-04T05:06:07.000Z"

(* An entry of what refers to a resource. *)
let by id = { kind = Annotation; id }
let in_ id = { kind = Conversation; id }

let res_on =
  resource "res-on" ~name:"The annotated" ~types:[ "Person" ] ~created:made

let res_to =
  resource "res-to" ~name:"The linked to" ~types:[ "Place" ]
    ~created:"2021-05-06T07:08:09.000Z"

let res_other =
  resource "res-other" ~name:"Another" ~types:[ "Event" ]
    ~created:"2022-07-08T09:10:11.000Z"

let nothing = { resources = []; total = 0 }

let listed ?search ?archived ?(types = []) ?(offset = 0) answers =
  Resources_listed
    { entity_types = types; search; archived; offset; limit = 10; answers }

(* The rows deleting a resource another's annotation links to, and storing it
   again: res-gone is linked to by ann-inward, on res-other. *)
let res_gone =
  resource "res-gone" ~name:"The deleted" ~types:[ "Place"; "Event" ]
    ~created:"2019-02-03T04:05:06.000Z"

let res_linking =
  resource "res-linking" ~name:"The linking" ~types:[ "Person" ] ~created:made

let inward =
  reference "ann-inward" ~on:"res-linking" ~to_:"res-gone" ~tags:[]
    ~created:made

let gone_and_linked_to =
  [
    stored res_gone;
    stored res_linking;
    annotated inward;
    Resource_deleted { resource_id = "res-gone" };
  ]

(* The rows of a link to a resource not held yet: ann-made is stored with it,
   and ann-bound is given it by an update. *)
let ann_made =
  reference "ann-made" ~on:"res-on" ~to_:"res-unseen" ~tags:[] ~created:made

let ann_bound =
  reference "ann-bound" ~on:"res-on" ~tags:[]
    ~created:"2021-01-01T00:00:00.000Z"

let linked_before_held =
  [
    stored res_on;
    annotated ann_made;
    annotated ann_bound;
    Annotation_updated
      {
        annotation_id = "ann-bound";
        updates =
          {
            body = Some [ link "res-later" ];
            modified = None;
            target = None;
            id = None;
          };
        refused = None;
      };
  ]

let res_unseen =
  resource "res-unseen" ~name:"Arrived first" ~types:[ "Place" ]
    ~created:"2023-01-01T00:00:00.000Z"

let res_later =
  resource "res-later" ~name:"Arrived later" ~types:[ "Place" ]
    ~created:"2024-01-01T00:00:00.000Z"

(* The rows of a body that loses a link and a tag: ann-relinked links to
   res-to with two tags, and is updated to link to res-other with one. *)
let ann_relinked =
  reference "ann-relinked" ~on:"res-on" ~to_:"res-to"
    ~tags:[ "Person"; "Place" ] ~created:made

let relinked =
  [
    stored res_on;
    stored res_to;
    stored res_other;
    annotated ann_relinked;
    Annotation_updated
      {
        annotation_id = "ann-relinked";
        updates =
          {
            body = Some [ tag "Place"; link "res-other" ];
            modified = None;
            target = None;
            id = None;
          };
        refused = None;
      };
  ]

(* The rows of a conversation that branches: two answers to its first turn,
   and a turn after the second of them. *)
let turn ?after ?refused ?(conversation = "c-1") turn_id ~says ~at =
  Turn_stored
    {
      conversation_id = conversation;
      turn_id;
      prior_turn_id = after;
      resource_id = says;
      created = at;
      refused;
    }

let given ?refused ?(conversation = "c-1") texts =
  Texts_given { conversation_id = conversation; resource_ids = texts; refused }

let first = "2021-01-01T00:00:00.000Z"
let second = "2021-01-01T00:01:00.000Z"
let third = "2021-01-01T00:02:00.000Z"
let fourth = "2021-01-01T00:03:00.000Z"

let said ?made_as id ~created =
  let words = resource id ~name:("Says " ^ id) ~types:[] ~created in
  match made_as with
  | None -> words
  | Some word -> also "madeAs" (`String word) words

let branched =
  [
    turn "t-1" ~says:"res-asked" ~at:first;
    turn "t-2" ~after:"t-1" ~says:"res-answered" ~at:second;
    turn "t-3" ~after:"t-1" ~says:"res-otherwise" ~at:third;
    turn "t-4" ~after:"t-3" ~says:"res-more" ~at:fourth;
  ]

let held ?after turn_id ~says =
  { turn_id; prior_turn_id = after; resource_id = says }

let holds ?(conversation = "c-1") ?(created = first) ?(given = []) turns =
  Conversation_read
    {
      conversation_id = conversation;
      answers = Some { conversation_id = conversation; created; turns; given };
    }

let holds_none conversation_id =
  Conversation_read { conversation_id; answers = None }

let refers ?motivation resource_id answers =
  Referenced_by { resource_id; motivation; answers }

let v =
  Author.table "graph" "store-cases" ~stamp
    {
      comment =
        "What a graph store answers after what it was told, as every store of \
         the graph must answer: a history of writes, and what each read then \
         gives. Every store runs every case: the one in memory, and each store \
         of a database against a real one. A reader of a graph, which writes \
         nothing, makes the reads of a graph a store wrote: every read but \
         `annotationRead` and `conversationRead`. What the graph holds of a \
         resource, an annotation, a conversation and a turn, and what its \
         codecs refuse, is definitions/tables/graph/codec_cases.ml; its nodes, \
         relationships and stub are definitions/tables/graph/schema.ml. A \
         HISTORY. `writes` are done in order, on a graph that holds nothing. \
         `resourceStored` stores a `resource` as the record gives it: stored \
         again under its id, it is the one resource, as it was stored last, \
         with the annotations on it and the links to it. `resourceChanged` \
         sets whether the resource `resourceId` is `archived`, its \
         `entityTypes`, or both, and changes nothing else of it. \
         `resourceDeleted` takes the resource out, and every annotation on it; \
         an annotation on another resource that links to it stays, with its \
         link. `annotationStored` stores an `annotation` under its own id: \
         stored again under that id, it is the one annotation, with the tags \
         and the link it was stored with last. `annotationUpdated` replaces \
         the fields its `updates` name, and leaves what \
         definitions/tables/graph/codec_cases.ml's `annotationUpdated` says an \
         update leaves, which the store writes whole: the annotation, its tags \
         and its link, so a tag or a link the update took away is gone. \
         `annotationDeleted` takes an annotation out. `turnStored` stores the \
         turn `turnId` of the conversation `conversationId`: after the turn \
         `priorTurnId` of that conversation where it names one, and with the \
         resource `resourceId`, held or not, as its message. The first of a \
         conversation's turns to be stored makes the conversation, dated by \
         its `created`. Stored again under its id in its conversation it is \
         the one turn, as it was stored last. `textsGiven` says that a model \
         was given the texts `resourceIds`, held or not, in the conversation \
         `conversationId`; what it was given before stays. \
         `conversationDeleted` takes a conversation out, and its turns, and \
         leaves the resources they go to. `cleared` takes out everything the \
         graph holds. Deleting what the graph does not hold changes nothing. A \
         write that states `refused` is refused, by a refusal that names the \
         word it states, and changes nothing: a resource or an annotation the \
         codec refuses, by the field it lacks; an update that would move an \
         annotation to another resource, by that resource; and a change to a \
         resource, an annotation on a resource, an update to an annotation, or \
         texts given in a conversation, that the graph does not hold, by the \
         id of what it does not hold; and a turn after one its conversation \
         does not hold, by that turn's id. Where it is not refused, \
         `resourceStored`, `resourceChanged`, `annotationStored` and \
         `annotationUpdated` each answer the resource or the annotation as the \
         graph then holds it: what `resourceRead` or `annotationRead` of it \
         answers next. A STUB. What a link, a turn or a conversation goes to \
         and the graph does not hold, because no resource was stored under its \
         id yet or because the one that was has been deleted, is a stub \
         (definitions/tables/graph/schema.ml): `referencedBy` answers what \
         refers to it, `conversationRead` names it, and nothing else answers \
         it. No read answers it, lists it, counts it or follows it; a change \
         to it and an annotation on it are refused, as what the graph does not \
         hold; and storing the resource fills it in, and the links to it are \
         followed again. READS. `reads` are made after the writes, in order, \
         and none of them changes anything; each states what it `answers`. \
         `resourceRead` answers the resource `resourceId` as the graph holds \
         it, and has no `answers` where the graph does not hold it; \
         `annotationRead` says the same of the annotation `annotationId`. \
         `resourcesListed` answers a page of the resources a query matches, \
         each by its id, and the `total` the query matches. \
         `annotationsOfResource` answers the annotations on the resource \
         `resourceId`, each by its id, newest first by `created`, and by id \
         where two were made at one moment. `referencedBy` answers what refers \
         to it from elsewhere, each by its `kind` and its `id`: the \
         annotations, on any resource, whose link goes to it, and the \
         conversations it is the message of a turn of, or a text given in, \
         each once. They are in one order whatever their kind, newest first, \
         an annotation by when it was `created` and a conversation by when its \
         first turn was, and by id where two are of one moment. With a \
         `motivation` it answers the annotations of that motivation, and no \
         conversation, which has none. `conversationRead` answers the \
         conversation `conversationId`: when it was `created`, its `turns`, \
         and the texts `given` in it, each a set; it has no `answers` where \
         the graph does not hold it. `connections` answers a connection for \
         each resource the graph holds that a reference on the resource \
         `resourceId` links to, by that resource's id: the `annotations` on \
         `resourceId` whose motivation is `linking` and that link to it, each \
         by its id, and whether the connection is `bidirectional`, a reference \
         on that resource linking back to `resourceId`. An annotation of \
         another motivation that links to a resource is answered by \
         `referencedBy`, and makes no connection, and neither does a \
         conversation. The connections, and the annotations of one, are sets: \
         no order of theirs is stated. `entityTypesCounted` answers how many \
         of the resources the graph holds have each entity type, the most \
         first, and by name where two have as many. An annotation's entity \
         tags are its own, and no resource's. A LISTING. A query has \
         `entityTypes`, which keeps a resource that has any one of them, where \
         an empty list keeps every one; may have `search`, which keeps a \
         resource in which every word of it appears, each in its name, its \
         storage location or one of its entity types, with no regard to case; \
         and may have `archived`, which keeps the archived, or the rest. A \
         word is a run of characters that are not white space, so a search of \
         only white space is no search. The `total` is of every match, and the \
         page is the `limit` of them that follow the first `offset`. A listing \
         is in one order, so that its pages neither repeat nor drop a \
         resource: newest first by `dateCreated`, and by id where two were \
         created at one moment. A search puts ahead of that how directly a \
         resource answers it: one named exactly what was searched for, then \
         one whose name begins with it, then one whose name has every word of \
         it, then one whose storage location or entity types had to supply a \
         word. A name is compared with the search with no regard to case, and \
         without the white space the search begins or ends with. WHAT NO CASE \
         RESTS ON. Every date is written in one spelling, to the millisecond \
         in UTC, so that the order of their text is the order of their \
         moments: no case says how two spellings of one moment compare, which \
         a store comparing text and one comparing moments would answer \
         differently. Every name, search, entity type and storage location is \
         ASCII, and the only white space is the space: no case says how a \
         letter outside ASCII is compared with no regard to case, nor how \
         names outside ASCII are ordered. Every resource has one \
         representation, and every id is a string. No annotation is stored \
         again on another resource than the one it was stored on, and no limit \
         is 0. No case rests on how a store reaches its database or makes it \
         ready, on a transaction that spans requests, or on how a store keeps \
         a stub. Add a case here before changing an implementation.";
      cases =
        [
          {
            why =
              "a graph nothing was written to holds nothing: no resource, no \
               annotation, no listing, no link, no connection and no count";
            writes = [];
            reads =
              [
                Resource_read { resource_id = "res-on"; answers = None };
                listed nothing;
                Annotation_read { annotation_id = "ann-1"; answers = None };
                Annotations_of_resource { resource_id = "res-on"; answers = [] };
                Referenced_by
                  { resource_id = "res-on"; motivation = None; answers = [] };
                Connections { resource_id = "res-on"; answers = [] };
                Entity_types_counted { answers = [] };
              ];
          };
          {
            why =
              "a resource reads back as it was stored, one with a storage \
               location with it and one with none with none, and a resource \
               the graph does not hold reads as nothing";
            writes =
              [
                stored
                  (resource "res-cedar" ~at:"file:///kb/cedar.md"
                     ~name:"Cedar County, Iowa" ~types:[ "Place"; "County" ]
                     ~created:made);
                stored res_on;
              ];
            reads =
              [
                Resource_read
                  {
                    resource_id = "res-cedar";
                    answers =
                      Some
                        (resource "res-cedar" ~at:"file:///kb/cedar.md"
                           ~name:"Cedar County, Iowa"
                           ~types:[ "Place"; "County" ] ~created:made);
                  };
                Resource_read { resource_id = "res-on"; answers = Some res_on };
                Resource_read { resource_id = "res-nobody"; answers = None };
              ];
          };
          {
            why =
              "a resource stored again is the one resource, as it was stored \
               last, with the annotations on it: it is not a second one, \
               listed or counted twice";
            writes =
              [
                stored
                  (resource "res-again" ~name:"First" ~types:[ "Person" ]
                     ~created:made);
                annotated
                  (highlight "ann-on-again" ~on:"res-again" ~created:made);
                stored
                  (resource "res-again" ~name:"Renamed" ~types:[ "Place" ]
                     ~created:made);
              ];
            reads =
              [
                Resource_read
                  {
                    resource_id = "res-again";
                    answers =
                      Some
                        (resource "res-again" ~name:"Renamed" ~types:[ "Place" ]
                           ~created:made);
                  };
                listed { resources = [ "res-again" ]; total = 1 };
                Entity_types_counted
                  { answers = [ { type_ = "Place"; count = 1 } ] };
                Annotations_of_resource
                  { resource_id = "res-again"; answers = [ "ann-on-again" ] };
              ];
          };
          {
            why =
              "a resource that lacks what the graph holds of one is refused, \
               by the field it lacks, and the graph holds nothing of it";
            writes =
              [
                Resource_stored
                  {
                    resource =
                      without "wasAttributedTo"
                        (resource "res-unattributed" ~name:"Unattributed"
                           ~types:[ "Person" ] ~created:made);
                    refused = Some "wasAttributedTo";
                  };
                Resource_stored
                  {
                    resource =
                      without "representations"
                        (resource "res-bodiless" ~name:"Bodiless"
                           ~types:[ "Person" ] ~created:made)
                      |> also "representations" (`List []);
                    refused = Some "representations";
                  };
              ];
            reads =
              [
                Resource_read
                  { resource_id = "res-unattributed"; answers = None };
                Resource_read { resource_id = "res-bodiless"; answers = None };
                listed nothing;
                Entity_types_counted { answers = [] };
              ];
          };
          {
            why =
              "whether a resource is archived and its entity types are what a \
               change changes, each leaving the other, and the rest of the \
               resource, as it was; a value changed is replaced, and not held \
               beside the one before";
            writes =
              [
                stored res_on;
                Resource_changed
                  {
                    resource_id = "res-on";
                    archived = Some true;
                    entity_types = None;
                    refused = None;
                  };
                Resource_changed
                  {
                    resource_id = "res-on";
                    archived = None;
                    entity_types = Some [ "Person"; "Author" ];
                    refused = None;
                  };
              ];
            reads =
              [
                Resource_read
                  {
                    resource_id = "res-on";
                    answers =
                      Some
                        (resource "res-on" ~archived:true ~name:"The annotated"
                           ~types:[ "Person"; "Author" ] ~created:made);
                  };
                listed ~archived:true { resources = [ "res-on" ]; total = 1 };
                listed ~archived:false nothing;
                Entity_types_counted
                  {
                    answers =
                      [
                        { type_ = "Author"; count = 1 };
                        { type_ = "Person"; count = 1 };
                      ];
                  };
              ];
          };
          {
            why =
              "a resource whose entity types are changed to none has none, and \
               is counted under none; archived and then not, it is not \
               archived";
            writes =
              [
                stored res_on;
                Resource_changed
                  {
                    resource_id = "res-on";
                    archived = Some true;
                    entity_types = Some [];
                    refused = None;
                  };
                Resource_changed
                  {
                    resource_id = "res-on";
                    archived = Some false;
                    entity_types = None;
                    refused = None;
                  };
              ];
            reads =
              [
                Resource_read
                  {
                    resource_id = "res-on";
                    answers =
                      Some
                        (resource "res-on" ~name:"The annotated" ~types:[]
                           ~created:made);
                  };
                listed ~archived:false { resources = [ "res-on" ]; total = 1 };
                Entity_types_counted { answers = [] };
              ];
          };
          {
            why =
              "a change to a resource the graph does not hold is refused, by \
               its id, and makes nothing";
            writes =
              [
                Resource_changed
                  {
                    resource_id = "res-nobody";
                    archived = Some true;
                    entity_types = None;
                    refused = Some "res-nobody";
                  };
              ];
            reads =
              [
                Resource_read { resource_id = "res-nobody"; answers = None };
                listed nothing;
              ];
          };
          {
            why =
              "a listing keeps a resource of any entity type asked for, one \
               with every word searched for, and the archived or the rest, \
               each filter with the others; its total is of every match, on \
               every page";
            writes =
              [
                stored
                  (resource "res-a" ~name:"Alpha report" ~types:[ "Person" ]
                     ~created:"2021-01-01T00:00:00.000Z");
                stored
                  (resource "res-b" ~archived:true ~name:"Beta report"
                     ~types:[ "Place" ] ~created:"2022-01-01T00:00:00.000Z");
                stored
                  (resource "res-c" ~name:"Gamma notes"
                     ~types:[ "Place"; "Event" ]
                     ~created:"2020-01-01T00:00:00.000Z");
              ];
            reads =
              [
                listed ~types:[ "Place" ]
                  { resources = [ "res-b"; "res-c" ]; total = 2 };
                listed ~types:[ "Event"; "Person" ]
                  { resources = [ "res-a"; "res-c" ]; total = 2 };
                listed ~search:"REPORT"
                  { resources = [ "res-b"; "res-a" ]; total = 2 };
                listed ~archived:true { resources = [ "res-b" ]; total = 1 };
                listed ~archived:false
                  { resources = [ "res-a"; "res-c" ]; total = 2 };
                listed ~search:"report" ~types:[ "Place" ] ~archived:true
                  { resources = [ "res-b" ]; total = 1 };
                listed ~search:"nothing has this" nothing;
                Resources_listed
                  {
                    entity_types = [];
                    search = Some "report";
                    archived = None;
                    offset = 0;
                    limit = 1;
                    answers = { resources = [ "res-b" ]; total = 2 };
                  };
                listed ~offset:10 { resources = []; total = 3 };
              ];
          };
          {
            why =
              "a listing is newest first, and by id where two were created at \
               one moment, whatever order they were stored in, so that its \
               pages neither repeat nor drop a resource";
            writes =
              [
                stored
                  (resource "order-old" ~name:"Oldest" ~types:[ "Person" ]
                     ~created:"2020-01-01T00:00:00.000Z");
                stored
                  (resource "order-new" ~name:"Newest" ~types:[ "Person" ]
                     ~created:"2026-01-01T00:00:00.000Z");
                stored
                  (resource "order-mid" ~name:"Middle" ~types:[ "Person" ]
                     ~created:"2023-01-01T00:00:00.000Z");
                stored
                  (resource "tie-c" ~name:"Tied c" ~types:[ "Person" ]
                     ~created:"2019-01-01T00:00:00.000Z");
                stored
                  (resource "tie-a" ~name:"Tied a" ~types:[ "Person" ]
                     ~created:"2019-01-01T00:00:00.000Z");
                stored
                  (resource "tie-d" ~name:"Tied d" ~types:[ "Person" ]
                     ~created:"2019-01-01T00:00:00.000Z");
                stored
                  (resource "tie-b" ~name:"Tied b" ~types:[ "Person" ]
                     ~created:"2019-01-01T00:00:00.000Z");
              ];
            reads =
              [
                listed
                  {
                    resources =
                      [
                        "order-new";
                        "order-mid";
                        "order-old";
                        "tie-a";
                        "tie-b";
                        "tie-c";
                        "tie-d";
                      ];
                    total = 7;
                  };
                Resources_listed
                  {
                    entity_types = [];
                    search = Some "Tied";
                    archived = None;
                    offset = 0;
                    limit = 2;
                    answers = { resources = [ "tie-a"; "tie-b" ]; total = 4 };
                  };
                Resources_listed
                  {
                    entity_types = [];
                    search = Some "Tied";
                    archived = None;
                    offset = 2;
                    limit = 2;
                    answers = { resources = [ "tie-c"; "tie-d" ]; total = 4 };
                  };
              ];
          };
          {
            why =
              "a search ranks a name that is what was searched for, then one \
               that begins with it, then one that has it, then the rest, and \
               newest first within a rank: the dates run against that order, \
               so only the ranking gives it. Case and the white space around \
               the search do not count";
            writes =
              [
                stored
                  (resource "rank-notes" ~name:"Notes about Marathon"
                     ~types:[ "Event" ] ~created:"2026-04-01T00:00:00.000Z");
                stored
                  (resource "rank-greek" ~at:"file://places/Marathon.md"
                     ~name:"Greek victory" ~types:[ "Event" ]
                     ~created:"2026-03-01T00:00:00.000Z");
                stored
                  (resource "rank-exact" ~name:"Marathon" ~types:[ "Place" ]
                     ~created:"2020-01-01T00:00:00.000Z");
                stored
                  (resource "rank-chronicle" ~name:"Marathon Chronicle"
                     ~types:[ "Event" ] ~created:"2021-01-01T00:00:00.000Z");
                stored
                  (resource "rank-annals" ~name:"Marathon Annals"
                     ~types:[ "Event" ] ~created:"2022-01-01T00:00:00.000Z");
              ];
            reads =
              [
                listed ~search:"Marathon"
                  {
                    resources =
                      [
                        "rank-exact";
                        "rank-annals";
                        "rank-chronicle";
                        "rank-notes";
                        "rank-greek";
                      ];
                    total = 5;
                  };
                listed ~search:"  mARATHON "
                  {
                    resources =
                      [
                        "rank-exact";
                        "rank-annals";
                        "rank-chronicle";
                        "rank-notes";
                        "rank-greek";
                      ];
                    total = 5;
                  };
              ];
          };
          {
            why =
              "a search needs every word, in any order, each from the name, \
               the storage location or an entity type; one of only white space \
               is no search, since a bare match on a space would keep every \
               name that has one";
            writes =
              [
                stored
                  (resource "words-greek"
                     ~at:"file://authors/Aeschylus/places/Marathon.md"
                     ~name:"Greek victory" ~types:[ "Place" ]
                     ~created:"2020-01-01T00:00:00.000Z");
                stored
                  (resource "words-alone"
                     ~at:"file://authors/Aeschylus/index.md"
                     ~name:"Aeschylus alone" ~types:[ "Person" ]
                     ~created:"2019-01-01T00:00:00.000Z");
                stored
                  (resource "words-battle" ~name:"Battle of Marathon"
                     ~types:[ "Event" ] ~created:"2021-01-01T00:00:00.000Z");
                stored
                  (resource "words-herodotus" ~name:"Herodotus"
                     ~types:[ "Historian" ] ~created:"2018-01-01T00:00:00.000Z");
              ];
            reads =
              [
                listed ~search:"Aeschylus Marathon"
                  { resources = [ "words-greek" ]; total = 1 };
                listed ~search:"marathon battle"
                  { resources = [ "words-battle" ]; total = 1 };
                listed ~search:"historian"
                  { resources = [ "words-herodotus" ]; total = 1 };
                listed ~search:"   "
                  {
                    resources =
                      [
                        "words-battle";
                        "words-greek";
                        "words-alone";
                        "words-herodotus";
                      ];
                    total = 4;
                  };
              ];
          };
          {
            why =
              "an annotation reads back as the codec says the graph holds it: \
               its entity tags sorted and then its link, who it is by and who \
               made it without a name, when it was changed, what it was made \
               with, and nothing of its attribution";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated
                  (`Assoc
                     [
                       ("@context", `String "http://www.w3.org/ns/anno.jsonld");
                       ("type", `String "Annotation");
                       ("id", `String "ann-ref");
                       ("motivation", `String "linking");
                       ( "target",
                         `Assoc
                           [
                             ("source", `String "res-on");
                             ( "selector",
                               `Assoc
                                 [
                                   ("type", `String "TextQuoteSelector");
                                   ("exact", `String "some words");
                                 ] );
                           ] );
                       ( "creator",
                         `Assoc
                           [
                             ("@type", `String "Person");
                             ("@id", `String "did:web:example.org:users:ada");
                             ("name", `String "Ada");
                           ] );
                       ("created", `String made);
                       ("modified", `String "2021-01-02T03:04:05.000Z");
                       ( "generator",
                         `Assoc
                           [
                             ("@type", `String "Software");
                             ( "@id",
                               `String
                                 "did:web:example.org:agents:xynolog-worker" );
                             ("name", `String "Xynolog Worker");
                           ] );
                       ("instrument", used);
                       ( "wasAttributedTo",
                         `List
                           [
                             `Assoc
                               [
                                 ("@type", `String "Person");
                                 ("@id", `String "did:web:example.org:users:ada");
                                 ("name", `String "Ada");
                               ];
                           ] );
                       ( "body",
                         `List [ tag "Place"; link "res-to"; tag "Person" ] );
                     ]);
              ];
            reads =
              [
                Annotation_read
                  {
                    annotation_id = "ann-ref";
                    answers =
                      Some
                        (reference "ann-ref" ~on:"res-on" ~to_:"res-to"
                           ~tags:[ "Person"; "Place" ] ~created:made
                        |> also "modified" (`String "2021-01-02T03:04:05.000Z")
                        |> also "generator"
                             (`Assoc
                                [
                                  ("@type", `String "Software");
                                  ( "@id",
                                    `String
                                      "did:web:example.org:agents:xynolog-worker"
                                  );
                                ])
                        |> also "instrument" used);
                  };
              ];
          };
          {
            why =
              "an annotation of a whole resource holds no selector, and a \
               highlight with a comment holds no body: a comment's text is not \
               the graph's";
            writes =
              [
                stored res_on;
                annotated
                  (reference "ann-whole" ~on:"res-on" ~tags:[] ~created:made
                  |> without "target"
                  |> also "target" (`Assoc [ ("source", `String "res-on") ]));
                annotated
                  (highlight "ann-noted" ~on:"res-on" ~created:made
                  |> also "body"
                       (`Assoc
                          [
                            ("type", `String "TextualBody");
                            ("value", `String "A note");
                            ("format", `String "text/plain");
                            ("purpose", `String "commenting");
                          ]));
              ];
            reads =
              [
                Annotation_read
                  {
                    annotation_id = "ann-whole";
                    answers =
                      Some
                        (reference "ann-whole" ~on:"res-on" ~tags:[]
                           ~created:made
                        |> without "target"
                        |> also "target"
                             (`Assoc [ ("source", `String "res-on") ]));
                  };
                Annotation_read
                  {
                    annotation_id = "ann-noted";
                    answers =
                      Some (highlight "ann-noted" ~on:"res-on" ~created:made);
                  };
              ];
          };
          {
            why =
              "an annotation by no one, and one on a resource the graph does \
               not hold, are refused, and the graph holds nothing of either: \
               no annotation, no link and no resource. A store looks for the \
               resource an annotation is on before it writes the annotation";
            writes =
              [
                stored res_on;
                Annotation_stored
                  {
                    annotation =
                      without "creator"
                        (highlight "ann-anonymous" ~on:"res-on" ~created:made);
                    refused = Some "creator";
                  };
                Annotation_stored
                  {
                    annotation =
                      highlight "ann-astray" ~on:"res-nobody" ~created:made;
                    refused = Some "res-nobody";
                  };
                Annotation_stored
                  {
                    annotation =
                      reference "ann-astray-link" ~on:"res-nobody" ~to_:"res-on"
                        ~tags:[ "Person" ] ~created:made;
                    refused = Some "res-nobody";
                  };
              ];
            reads =
              [
                Annotation_read
                  { annotation_id = "ann-anonymous"; answers = None };
                Annotation_read { annotation_id = "ann-astray"; answers = None };
                Annotation_read
                  { annotation_id = "ann-astray-link"; answers = None };
                Annotations_of_resource { resource_id = "res-on"; answers = [] };
                Annotations_of_resource
                  { resource_id = "res-nobody"; answers = [] };
                Referenced_by
                  { resource_id = "res-on"; motivation = None; answers = [] };
                Resource_read { resource_id = "res-nobody"; answers = None };
                listed { resources = [ "res-on" ]; total = 1 };
              ];
          };
          {
            why =
              "an annotation stored again under its id is the one annotation, \
               with the tags and the link it was stored with last: the link it \
               had is followed no longer";
            writes =
              [
                stored res_on;
                stored res_to;
                stored res_other;
                annotated
                  (reference "ann-again" ~on:"res-on" ~to_:"res-to"
                     ~tags:[ "Person" ] ~created:made);
                annotated
                  (reference "ann-again" ~on:"res-on" ~to_:"res-other"
                     ~tags:[ "Place" ] ~created:made);
              ];
            reads =
              [
                Annotation_read
                  {
                    annotation_id = "ann-again";
                    answers =
                      Some
                        (reference "ann-again" ~on:"res-on" ~to_:"res-other"
                           ~tags:[ "Place" ] ~created:made);
                  };
                Annotations_of_resource
                  { resource_id = "res-on"; answers = [ "ann-again" ] };
                Referenced_by
                  { resource_id = "res-to"; motivation = None; answers = [] };
                Referenced_by
                  {
                    resource_id = "res-other";
                    motivation = None;
                    answers = [ by "ann-again" ];
                  };
                Connections
                  {
                    resource_id = "res-on";
                    answers =
                      [
                        ( "res-other",
                          {
                            annotations = [ "ann-again" ];
                            bidirectional = false;
                          } );
                      ];
                  };
              ];
          };
          {
            why =
              "a deleted annotation is gone, and its link with it; deleting \
               one the graph does not hold changes nothing";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated
                  (reference "ann-made" ~on:"res-on" ~to_:"res-to"
                     ~tags:[ "Person" ] ~created:made);
                Annotation_deleted { annotation_id = "ann-made" };
                Annotation_deleted { annotation_id = "ann-nobody" };
              ];
            reads =
              [
                Annotation_read { annotation_id = "ann-made"; answers = None };
                Annotations_of_resource { resource_id = "res-on"; answers = [] };
                Referenced_by
                  { resource_id = "res-to"; motivation = None; answers = [] };
                Connections { resource_id = "res-on"; answers = [] };
                listed { resources = [ "res-to"; "res-on" ]; total = 2 };
              ];
          };
          {
            why =
              "the annotations on a resource, and those on any resource that \
               link to one, are answered newest first, whatever order they \
               were stored in: those that link of any motivation, or of the \
               one asked for";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated
                  (reference "ann-old" ~on:"res-on" ~to_:"res-to" ~tags:[]
                     ~created:"2020-01-01T00:00:00.000Z");
                annotated
                  (reference "ann-new" ~on:"res-on" ~to_:"res-to" ~tags:[]
                     ~created:"2022-01-01T00:00:00.000Z");
                annotated
                  (highlight "ann-mid" ~on:"res-on"
                     ~created:"2021-01-01T00:00:00.000Z");
                annotated (highlight "ann-elsewhere" ~on:"res-to" ~created:made);
              ];
            reads =
              [
                Annotations_of_resource
                  {
                    resource_id = "res-on";
                    answers = [ "ann-new"; "ann-mid"; "ann-old" ];
                  };
                Annotations_of_resource
                  { resource_id = "res-to"; answers = [ "ann-elsewhere" ] };
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = None;
                    answers = [ by "ann-new"; by "ann-old" ];
                  };
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = Some Linking;
                    answers = [ by "ann-new"; by "ann-old" ];
                  };
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = Some Highlighting;
                    answers = [];
                  };
                Referenced_by
                  { resource_id = "res-on"; motivation = None; answers = [] };
              ];
          };
          {
            why =
              "annotations made at one moment are answered by id, whatever \
               order they were stored in";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated
                  (reference "ann-tie-c" ~on:"res-on" ~to_:"res-to" ~tags:[]
                     ~created:made);
                annotated
                  (reference "ann-tie-a" ~on:"res-on" ~to_:"res-to" ~tags:[]
                     ~created:made);
                annotated
                  (reference "ann-tie-b" ~on:"res-on" ~to_:"res-to" ~tags:[]
                     ~created:made);
              ];
            reads =
              [
                Annotations_of_resource
                  {
                    resource_id = "res-on";
                    answers = [ "ann-tie-a"; "ann-tie-b"; "ann-tie-c" ];
                  };
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = None;
                    answers = [ by "ann-tie-a"; by "ann-tie-b"; by "ann-tie-c" ];
                  };
              ];
          };
          {
            why =
              "an annotation of another motivation than linking whose body \
               links is answered as linking to the resource, under its own \
               motivation, and is no reference: it makes no connection, and no \
               connection bidirectional";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated
                  (reference "ann-ref" ~on:"res-on" ~to_:"res-to" ~tags:[]
                     ~created:"2020-01-01T00:00:00.000Z");
                annotated
                  (annotation "ann-comment" ~on:"res-on"
                     ~motivation:"commenting"
                     ~created:"2021-01-01T00:00:00.000Z"
                     ~body:[ link "res-to" ]);
                annotated
                  (annotation "ann-back" ~on:"res-to" ~motivation:"commenting"
                     ~created:made
                     ~body:[ link "res-on" ]);
              ];
            reads =
              [
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = None;
                    answers = [ by "ann-comment"; by "ann-ref" ];
                  };
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = Some Commenting;
                    answers = [ by "ann-comment" ];
                  };
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = Some Linking;
                    answers = [ by "ann-ref" ];
                  };
                Connections
                  {
                    resource_id = "res-on";
                    answers =
                      [
                        ( "res-to",
                          { annotations = [ "ann-ref" ]; bidirectional = false }
                        );
                      ];
                  };
                Connections { resource_id = "res-to"; answers = [] };
                Annotation_read
                  {
                    annotation_id = "ann-comment";
                    answers =
                      Some
                        (annotation "ann-comment" ~on:"res-on"
                           ~motivation:"commenting"
                           ~created:"2021-01-01T00:00:00.000Z"
                           ~body:[ link "res-to" ]);
                  };
              ];
          };
          {
            why =
              "an updated body is read back with its link and its tags, and \
               the link is followed";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated ann_bound;
                Annotation_updated
                  {
                    annotation_id = "ann-bound";
                    updates =
                      {
                        body = Some [ tag "Person"; link "res-to" ];
                        modified = Some "2021-01-02T03:04:05.000Z";
                        target = None;
                        id = None;
                      };
                    refused = None;
                  };
              ];
            reads =
              [
                Annotation_read
                  {
                    annotation_id = "ann-bound";
                    answers =
                      Some
                        (reference "ann-bound" ~on:"res-on" ~to_:"res-to"
                           ~tags:[ "Person" ]
                           ~created:"2021-01-01T00:00:00.000Z"
                        |> also "modified" (`String "2021-01-02T03:04:05.000Z")
                        );
                  };
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = None;
                    answers = [ by "ann-bound" ];
                  };
                Connections
                  {
                    resource_id = "res-on";
                    answers =
                      [
                        ( "res-to",
                          {
                            annotations = [ "ann-bound" ];
                            bidirectional = false;
                          } );
                      ];
                  };
              ];
          };
          {
            why =
              "a link or a tag the body has lost is followed and held no \
               longer, and the link it has now is followed";
            writes = relinked;
            reads =
              [
                Annotation_read
                  {
                    annotation_id = "ann-relinked";
                    answers =
                      Some
                        (reference "ann-relinked" ~on:"res-on" ~to_:"res-other"
                           ~tags:[ "Place" ] ~created:made);
                  };
                Referenced_by
                  { resource_id = "res-to"; motivation = None; answers = [] };
                Referenced_by
                  {
                    resource_id = "res-other";
                    motivation = None;
                    answers = [ by "ann-relinked" ];
                  };
                Connections
                  {
                    resource_id = "res-on";
                    answers =
                      [
                        ( "res-other",
                          {
                            annotations = [ "ann-relinked" ];
                            bidirectional = false;
                          } );
                      ];
                  };
              ];
          };
          {
            why =
              "a body updated to nothing is no body: the annotation's link and \
               its tags go with it";
            writes =
              relinked
              @ [
                  Annotation_updated
                    {
                      annotation_id = "ann-relinked";
                      updates =
                        {
                          body = Some [];
                          modified = None;
                          target = None;
                          id = None;
                        };
                      refused = None;
                    };
                ];
            reads =
              [
                Annotation_read
                  {
                    annotation_id = "ann-relinked";
                    answers =
                      Some
                        (reference "ann-relinked" ~on:"res-on" ~tags:[]
                           ~created:made);
                  };
                Referenced_by
                  { resource_id = "res-other"; motivation = None; answers = [] };
                Connections { resource_id = "res-on"; answers = [] };
              ];
          };
          {
            why =
              "an update that names only when the annotation was changed keeps \
               its tags and its link: the store writes the annotation the \
               update leaves, whole";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated
                  (reference "ann-kept" ~on:"res-on" ~to_:"res-to"
                     ~tags:[ "Person" ] ~created:made);
                Annotation_updated
                  {
                    annotation_id = "ann-kept";
                    updates =
                      {
                        body = None;
                        modified = Some "2021-01-02T03:04:05.000Z";
                        target = None;
                        id = None;
                      };
                    refused = None;
                  };
              ];
            reads =
              [
                Annotation_read
                  {
                    annotation_id = "ann-kept";
                    answers =
                      Some
                        (reference "ann-kept" ~on:"res-on" ~to_:"res-to"
                           ~tags:[ "Person" ] ~created:made
                        |> also "modified" (`String "2021-01-02T03:04:05.000Z")
                        );
                  };
                Referenced_by
                  {
                    resource_id = "res-to";
                    motivation = None;
                    answers = [ by "ann-kept" ];
                  };
                Connections
                  {
                    resource_id = "res-on";
                    answers =
                      [
                        ( "res-to",
                          {
                            annotations = [ "ann-kept" ];
                            bidirectional = false;
                          } );
                      ];
                  };
              ];
          };
          {
            why =
              "an update that names nothing changes nothing, one cannot rename \
               an annotation, one that would move it to another resource is \
               refused by that resource and leaves it as it was, and one to an \
               annotation the graph does not hold is refused by its id";
            writes =
              [
                stored res_on;
                stored res_other;
                annotated
                  (reference "ann-fixed" ~on:"res-on" ~tags:[ "Person" ]
                     ~created:made);
                Annotation_updated
                  {
                    annotation_id = "ann-fixed";
                    updates =
                      { body = None; modified = None; target = None; id = None };
                    refused = None;
                  };
                Annotation_updated
                  {
                    annotation_id = "ann-fixed";
                    updates =
                      {
                        body = None;
                        modified = None;
                        target = None;
                        id = Some "ann-renamed";
                      };
                    refused = None;
                  };
                Annotation_updated
                  {
                    annotation_id = "ann-fixed";
                    updates =
                      {
                        body = None;
                        modified = None;
                        target =
                          Some (`Assoc [ ("source", `String "res-other") ]);
                        id = None;
                      };
                    refused = Some "res-other";
                  };
                Annotation_updated
                  {
                    annotation_id = "ann-nobody";
                    updates =
                      {
                        body = Some [];
                        modified = None;
                        target = None;
                        id = None;
                      };
                    refused = Some "ann-nobody";
                  };
              ];
            reads =
              [
                Annotation_read
                  {
                    annotation_id = "ann-fixed";
                    answers =
                      Some
                        (reference "ann-fixed" ~on:"res-on" ~tags:[ "Person" ]
                           ~created:made);
                  };
                Annotation_read
                  { annotation_id = "ann-renamed"; answers = None };
                Annotation_read { annotation_id = "ann-nobody"; answers = None };
                Annotations_of_resource
                  { resource_id = "res-on"; answers = [ "ann-fixed" ] };
                Annotations_of_resource
                  { resource_id = "res-other"; answers = [] };
              ];
          };
          {
            why =
              "a link to a resource the graph does not hold yet, made with the \
               annotation or given it by an update, is kept and answered by \
               what links to that resource, and is no resource: not read, \
               listed, counted or followed, and not one to annotate or change";
            writes =
              linked_before_held
              @ [
                  Annotation_stored
                    {
                      annotation =
                        highlight "ann-on-stub" ~on:"res-unseen" ~created:made;
                      refused = Some "res-unseen";
                    };
                  Resource_changed
                    {
                      resource_id = "res-unseen";
                      archived = Some true;
                      entity_types = None;
                      refused = Some "res-unseen";
                    };
                ];
            reads =
              [
                Annotation_read
                  { annotation_id = "ann-made"; answers = Some ann_made };
                Referenced_by
                  {
                    resource_id = "res-unseen";
                    motivation = None;
                    answers = [ by "ann-made" ];
                  };
                Referenced_by
                  {
                    resource_id = "res-later";
                    motivation = None;
                    answers = [ by "ann-bound" ];
                  };
                Resource_read { resource_id = "res-unseen"; answers = None };
                Resource_read { resource_id = "res-later"; answers = None };
                listed { resources = [ "res-on" ]; total = 1 };
                Entity_types_counted
                  { answers = [ { type_ = "Person"; count = 1 } ] };
                Connections { resource_id = "res-on"; answers = [] };
                Annotation_read
                  { annotation_id = "ann-on-stub"; answers = None };
                Annotations_of_resource
                  { resource_id = "res-unseen"; answers = [] };
              ];
          };
          {
            why =
              "once the resource a link waits for is stored, it is the one \
               resource the link goes to, and the link is followed";
            writes =
              linked_before_held @ [ stored res_unseen; stored res_later ];
            reads =
              [
                Resource_read
                  { resource_id = "res-unseen"; answers = Some res_unseen };
                Connections
                  {
                    resource_id = "res-on";
                    answers =
                      [
                        ( "res-unseen",
                          {
                            annotations = [ "ann-made" ];
                            bidirectional = false;
                          } );
                        ( "res-later",
                          {
                            annotations = [ "ann-bound" ];
                            bidirectional = false;
                          } );
                      ];
                  };
                Referenced_by
                  {
                    resource_id = "res-unseen";
                    motivation = None;
                    answers = [ by "ann-made" ];
                  };
                listed
                  {
                    resources = [ "res-later"; "res-unseen"; "res-on" ];
                    total = 3;
                  };
                Entity_types_counted
                  {
                    answers =
                      [
                        { type_ = "Place"; count = 2 };
                        { type_ = "Person"; count = 1 };
                      ];
                  };
              ];
          };
          {
            why =
              "deleting a resource takes it out with the annotations on it, \
               and their links with them, and keeps the annotations on \
               another; deleting one the graph does not hold changes nothing";
            writes =
              [
                stored res_gone;
                stored res_other;
                annotated (highlight "ann-own" ~on:"res-gone" ~created:made);
                annotated
                  (reference "ann-outward" ~on:"res-gone" ~to_:"res-other"
                     ~tags:[ "Person" ] ~created:made);
                annotated (highlight "ann-kept" ~on:"res-other" ~created:made);
                Resource_deleted { resource_id = "res-gone" };
                Resource_deleted { resource_id = "res-nobody" };
              ];
            reads =
              [
                Resource_read { resource_id = "res-gone"; answers = None };
                Annotation_read { annotation_id = "ann-own"; answers = None };
                Annotation_read
                  { annotation_id = "ann-outward"; answers = None };
                Annotations_of_resource
                  { resource_id = "res-gone"; answers = [] };
                Referenced_by
                  { resource_id = "res-other"; motivation = None; answers = [] };
                Annotation_read
                  {
                    annotation_id = "ann-kept";
                    answers =
                      Some (highlight "ann-kept" ~on:"res-other" ~created:made);
                  };
                Annotations_of_resource
                  { resource_id = "res-other"; answers = [ "ann-kept" ] };
                listed { resources = [ "res-other" ]; total = 1 };
                Entity_types_counted
                  { answers = [ { type_ = "Event"; count = 1 } ] };
              ];
          };
          {
            why =
              "deleting a resource another's annotation links to keeps that \
               annotation and its link, which goes to a resource the graph no \
               longer holds: not read, listed, counted or followed, not one to \
               annotate or change, and deleted again for nothing";
            writes =
              gone_and_linked_to
              @ [
                  Annotation_stored
                    {
                      annotation =
                        highlight "ann-on-gone" ~on:"res-gone" ~created:made;
                      refused = Some "res-gone";
                    };
                  Resource_changed
                    {
                      resource_id = "res-gone";
                      archived = None;
                      entity_types = Some [ "Place" ];
                      refused = Some "res-gone";
                    };
                  Resource_deleted { resource_id = "res-gone" };
                ];
            reads =
              [
                Annotation_read
                  { annotation_id = "ann-inward"; answers = Some inward };
                Annotations_of_resource
                  { resource_id = "res-linking"; answers = [ "ann-inward" ] };
                Referenced_by
                  {
                    resource_id = "res-gone";
                    motivation = None;
                    answers = [ by "ann-inward" ];
                  };
                Connections { resource_id = "res-linking"; answers = [] };
                Resource_read { resource_id = "res-gone"; answers = None };
                listed { resources = [ "res-linking" ]; total = 1 };
                Entity_types_counted
                  { answers = [ { type_ = "Person"; count = 1 } ] };
                Annotation_read
                  { annotation_id = "ann-on-gone"; answers = None };
                Annotations_of_resource
                  { resource_id = "res-gone"; answers = [] };
              ];
          };
          {
            why =
              "a resource deleted and stored again is followed by the links to \
               it again";
            writes = gone_and_linked_to @ [ stored res_gone ];
            reads =
              [
                Resource_read
                  { resource_id = "res-gone"; answers = Some res_gone };
                Referenced_by
                  {
                    resource_id = "res-gone";
                    motivation = None;
                    answers = [ by "ann-inward" ];
                  };
                Connections
                  {
                    resource_id = "res-linking";
                    answers =
                      [
                        ( "res-gone",
                          {
                            annotations = [ "ann-inward" ];
                            bidirectional = false;
                          } );
                      ];
                  };
                listed { resources = [ "res-linking"; "res-gone" ]; total = 2 };
              ];
          };
          {
            why =
              "a connection is one for each resource linked to, with every \
               reference on the resource that links to it, and is \
               bidirectional where a reference on that resource links back; a \
               highlight, and a reference that links to nothing yet, make none";
            writes =
              [
                stored
                  (resource "res-here" ~name:"Here" ~types:[ "Place" ]
                     ~created:made);
                stored
                  (resource "res-there" ~name:"There" ~types:[ "Place" ]
                     ~created:made);
                stored
                  (resource "res-back" ~name:"Back" ~types:[ "Place" ]
                     ~created:made);
                annotated
                  (reference "ann-older" ~on:"res-here" ~to_:"res-there"
                     ~tags:[ "Person" ] ~created:"2020-01-01T00:00:00.000Z");
                annotated
                  (reference "ann-newer" ~on:"res-here" ~to_:"res-there"
                     ~tags:[] ~created:"2021-01-01T00:00:00.000Z");
                annotated
                  (reference "ann-mutual" ~on:"res-here" ~to_:"res-back"
                     ~tags:[] ~created:made);
                annotated
                  (reference "ann-return" ~on:"res-back" ~to_:"res-here"
                     ~tags:[] ~created:made);
                annotated
                  (highlight "ann-highlight" ~on:"res-here" ~created:made);
                annotated
                  (reference "ann-unbound" ~on:"res-here" ~tags:[ "Person" ]
                     ~created:made);
              ];
            reads =
              [
                Connections
                  {
                    resource_id = "res-here";
                    answers =
                      [
                        ( "res-there",
                          {
                            annotations = [ "ann-newer"; "ann-older" ];
                            bidirectional = false;
                          } );
                        ( "res-back",
                          {
                            annotations = [ "ann-mutual" ];
                            bidirectional = true;
                          } );
                      ];
                  };
                Connections
                  {
                    resource_id = "res-back";
                    answers =
                      [
                        ( "res-here",
                          {
                            annotations = [ "ann-return" ];
                            bidirectional = true;
                          } );
                      ];
                  };
                Connections { resource_id = "res-there"; answers = [] };
              ];
          };
          {
            why =
              "resources are counted by entity type, the most first and by \
               name where two have as many, whatever order they were stored \
               in; a reference's entity tags are its own, and no resource's";
            writes =
              [
                stored
                  (resource "res-place" ~name:"A place" ~types:[ "Place" ]
                     ~created:made);
                stored
                  (resource "res-person" ~name:"A person"
                     ~types:[ "Person"; "Author" ] ~created:made);
                stored
                  (resource "res-other-person" ~name:"Another person"
                     ~types:[ "Person" ] ~created:made);
                annotated
                  (reference "ann-tagged" ~on:"res-person" ~to_:"res-place"
                     ~tags:[ "Place" ] ~created:made);
                annotated
                  (reference "ann-unbound" ~on:"res-person" ~tags:[ "Event" ]
                     ~created:made);
              ];
            reads =
              [
                Entity_types_counted
                  {
                    answers =
                      [
                        { type_ = "Person"; count = 2 };
                        { type_ = "Author"; count = 1 };
                        { type_ = "Place"; count = 1 };
                      ];
                  };
              ];
          };
          {
            why =
              "clearing takes out everything the graph holds: every resource, \
               every annotation and every link, to a resource it holds or not";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated
                  (reference "ann-linked" ~on:"res-on" ~to_:"res-to"
                     ~tags:[ "Person" ] ~created:made);
                annotated
                  (reference "ann-waiting" ~on:"res-on" ~to_:"res-unseen"
                     ~tags:[] ~created:made);
                annotated (highlight "ann-highlight" ~on:"res-on" ~created:made);
                Cleared;
              ];
            reads =
              [
                listed nothing;
                Resource_read { resource_id = "res-on"; answers = None };
                Annotation_read { annotation_id = "ann-linked"; answers = None };
                Annotation_read
                  { annotation_id = "ann-highlight"; answers = None };
                Annotations_of_resource { resource_id = "res-on"; answers = [] };
                Referenced_by
                  { resource_id = "res-to"; motivation = None; answers = [] };
                Referenced_by
                  {
                    resource_id = "res-unseen";
                    motivation = None;
                    answers = [];
                  };
                Connections { resource_id = "res-on"; answers = [] };
                Entity_types_counted { answers = [] };
              ];
          };
          {
            why =
              "a conversation is held whole: each turn with the turn it comes \
               after and the resource that is its message, two that come after \
               one turn as two branches, dated when its first was recorded. \
               Its messages need not be held yet";
            writes = branched;
            reads =
              [
                holds
                  [
                    held "t-1" ~says:"res-asked";
                    held "t-2" ~after:"t-1" ~says:"res-answered";
                    held "t-3" ~after:"t-1" ~says:"res-otherwise";
                    held "t-4" ~after:"t-3" ~says:"res-more";
                  ];
                holds_none "c-2";
                refers "res-answered" [ in_ "c-1" ];
                Resource_read { resource_id = "res-answered"; answers = None };
                listed nothing;
              ];
          };
          {
            why =
              "a turn stored again is the one turn, with what it was stored \
               with last, and moves neither its conversation's date nor \
               another turn; and one turn id in two conversations is two turns";
            writes =
              [
                turn "t-1" ~says:"res-asked" ~at:first;
                turn "t-2" ~after:"t-1" ~says:"res-wrong" ~at:second;
                turn "t-2" ~after:"t-1" ~says:"res-answered" ~at:second;
                turn "t-1" ~says:"res-asked" ~at:first;
                turn "t-1" ~conversation:"c-2" ~says:"res-elsewhere" ~at:third;
              ];
            reads =
              [
                holds
                  [
                    held "t-1" ~says:"res-asked";
                    held "t-2" ~after:"t-1" ~says:"res-answered";
                  ];
                holds ~conversation:"c-2" ~created:third
                  [ held "t-1" ~says:"res-elsewhere" ];
                refers "res-wrong" [];
              ];
          };
          {
            why =
              "a turn after one its conversation does not hold is refused, by \
               the id of that turn, also where another conversation holds one \
               of that id; and so are texts given in a conversation the graph \
               does not hold, by the conversation's";
            writes =
              [
                turn "t-1" ~says:"res-asked" ~at:first;
                turn "t-2" ~after:"t-absent" ~refused:"t-absent"
                  ~says:"res-answered" ~at:second;
                turn "t-2" ~conversation:"c-2" ~after:"t-1" ~refused:"t-1"
                  ~says:"res-answered" ~at:second;
                given ~conversation:"c-2" ~refused:"c-2" [ "res-text" ];
              ];
            reads =
              [
                holds [ held "t-1" ~says:"res-asked" ];
                holds_none "c-2";
                refers "res-answered" [];
                refers "res-text" [];
              ];
          };
          {
            why =
              "a text a model was given refers back to each conversation it \
               was given in, once however many runs were given it, and a text \
               given later is beside the ones given before";
            writes =
              [
                turn "t-1" ~says:"res-asked" ~at:first;
                given [ "res-text"; "res-tools" ];
                given [ "res-text"; "res-text-2" ];
                turn "t-1" ~conversation:"c-2" ~says:"res-elsewhere" ~at:second;
                given ~conversation:"c-2" [ "res-text" ];
              ];
            reads =
              [
                holds
                  ~given:[ "res-text"; "res-tools"; "res-text-2" ]
                  [ held "t-1" ~says:"res-asked" ];
                refers "res-text" [ in_ "c-2"; in_ "c-1" ];
                refers "res-tools" [ in_ "c-1" ];
              ];
          };
          {
            why =
              "what refers to a resource is annotations and conversations in \
               one order, newest first and by id where two are of one moment, \
               a conversation by when it began and once however many of its \
               turns it is the message of; and one motivation has annotations \
               alone";
            writes =
              [
                stored res_on;
                stored res_to;
                annotated
                  (reference "b-ann" ~on:"res-on" ~to_:"res-to" ~tags:[]
                     ~created:second);
                annotated
                  (reference "ann-newest" ~on:"res-on" ~to_:"res-to" ~tags:[]
                     ~created:fourth);
                turn "t-1" ~conversation:"a-chat" ~says:"res-to" ~at:second;
                turn "t-2" ~conversation:"a-chat" ~after:"t-1" ~says:"res-to"
                  ~at:fourth;
                turn "t-1" ~conversation:"c-chat" ~says:"res-asked" ~at:second;
                turn "t-2" ~conversation:"c-chat" ~after:"t-1" ~says:"res-to"
                  ~at:fourth;
                turn "t-1" ~conversation:"oldest" ~says:"res-to" ~at:first;
              ];
            reads =
              [
                refers "res-to"
                  [
                    by "ann-newest";
                    in_ "a-chat";
                    by "b-ann";
                    in_ "c-chat";
                    in_ "oldest";
                  ];
                refers "res-to" ~motivation:Linking
                  [ by "ann-newest"; by "b-ann" ];
                refers "res-to" ~motivation:Highlighting [];
              ];
          };
          {
            why =
              "a conversation connects no resource to another: its messages \
               are listed and counted as resources are, and a gather that \
               follows connections reaches none of them by it";
            writes =
              [
                stored (said "res-asked" ~made_as:"message" ~created:first);
                stored (said "res-answered" ~made_as:"message" ~created:second);
                turn "t-1" ~says:"res-asked" ~at:first;
                turn "t-2" ~after:"t-1" ~says:"res-answered" ~at:second;
              ];
            reads =
              [
                Connections { resource_id = "res-answered"; answers = [] };
                Connections { resource_id = "res-asked"; answers = [] };
                Annotations_of_resource
                  { resource_id = "res-asked"; answers = [] };
                Resource_read
                  {
                    resource_id = "res-asked";
                    answers =
                      Some (said "res-asked" ~made_as:"message" ~created:first);
                  };
                listed
                  { resources = [ "res-answered"; "res-asked" ]; total = 2 };
                Entity_types_counted { answers = [] };
              ];
          };
          {
            why =
              "deleting a resource leaves the turns it is the message of and \
               the conversations it was given in, which refer to it when it is \
               stored again; deleting a conversation takes its turns, and \
               leaves its messages and every other conversation";
            writes =
              [
                stored (said "res-asked" ~created:first);
                stored (said "res-text" ~created:first);
                turn "t-1" ~says:"res-asked" ~at:first;
                turn "t-2" ~after:"t-1" ~says:"res-answered" ~at:second;
                given [ "res-text" ];
                turn "t-1" ~conversation:"c-2" ~says:"res-asked" ~at:second;
                Resource_deleted { resource_id = "res-asked" };
                Resource_deleted { resource_id = "res-text" };
                stored (said "res-asked" ~created:first);
                Conversation_deleted { conversation_id = "c-2" };
                Conversation_deleted { conversation_id = "c-absent" };
              ];
            reads =
              [
                holds ~given:[ "res-text" ]
                  [
                    held "t-1" ~says:"res-asked";
                    held "t-2" ~after:"t-1" ~says:"res-answered";
                  ];
                holds_none "c-2";
                refers "res-asked" [ in_ "c-1" ];
                refers "res-text" [ in_ "c-1" ];
                listed { resources = [ "res-asked" ]; total = 1 };
              ];
          };
          {
            why = "clearing takes out every conversation with all the rest";
            writes = branched @ [ given [ "res-text" ]; Cleared ];
            reads =
              [ holds_none "c-1"; refers "res-asked" []; refers "res-text" [] ];
          };
        ];
    }
