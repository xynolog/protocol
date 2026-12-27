(* Annotations (ARCHIVIST.md § Annotations, § Attribution, § Enrichment): an
   annotation assembled and recorded, a batch committed, bodies changed,
   annotations removed, and what each reads back as. *)

open Xynolog_conformance
open Support
open Case

let text = "The quick brown fox jumps over the lazy dog.\n"

let resource w name =
  A.created w
    (World.person_did w.A.world "ada")
    [
      ("name", name);
      ("storageUri", Printf.sprintf "file://annotated/%s.md" (Fresh.uuid ()));
    ]
    text

let whole ?extra = whole ?extra text

let linking request =
  match request with
  | `Assoc members ->
      `Assoc
        (List.map
           (function
             | "motivation", _ -> ("motivation", str "linking") | m -> m)
           members)
  | other -> other

let nth what list n =
  match List.nth_opt list n with
  | Some item -> item
  | None -> failwith (Printf.sprintf "%s holds no item %d" what n)

let first_annotation w id =
  nth "the view's annotations"
    (Check.list (view w id) [ "annotations"; "annotations" ])
    0

let listed w id =
  match A.annotations w id with
  | Some listed -> listed
  | None -> failwith ("the annotations of " ^ id ^ " were answered 404")

let assembled w =
  let id = resource w "Assembled" in
  let grace = A.person ~scopes:[ id ] w "grace" in
  let annotation_id = marked grace id (highlight id "quick brown" 4) in
  Check.that
    (annotation_id ^ " is no 32 lowercase hex digits")
    (Check.matches_re "^[0-9a-f]{32}$" annotation_id);
  let added = nth "the stream" (A.stored w (Resource id)) 1 in
  Check.like "the added event"
    (`Assoc
       [
         ("type", str "mark:added");
         ("resourceId", str id);
         ("userId", str grace.did);
         ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
       ])
    added;
  let annotation = Check.at added [ "payload"; "annotation" ] in
  Check.like "the annotation"
    (`Assoc
       [
         ("@context", annotation_constant "@context");
         ("type", annotation_constant "type");
         ("id", str annotation_id);
         ("motivation", str "highlighting");
         ("target", `Assoc [ ("source", str id) ]);
       ])
    annotation;
  Check.matching "who is behind the annotation"
    (attributed (person grace.did) (person grace.did))
    annotation;
  Check.equal "its created and modified"
    (Check.at annotation [ "created" ])
    (Check.at annotation [ "modified" ]);
  Check.like "the view"
    (`Assoc
       [
         ("lastSequence", `Int 2);
         ( "annotations",
           `Assoc [ ("version", `Int 2); ("annotations", `List [ annotation ]) ]
         );
       ])
    (view w id);
  (* The published fact carries the annotation as the view holds it, beside
     its payload. *)
  let _, fact = scoped_fact grace "the scoped fact" "mark:added" id in
  let named = `Assoc [ ("id", str annotation_id) ] in
  Check.like "the fact"
    (`Assoc
       [
         ("type", str "mark:added");
         ("payload", `Assoc [ ("annotation", named) ]);
         ("annotation", named);
       ])
    fact.payload;
  lacks "the stored line"
    (Yojson.Safe.from_string
       (nth "the stream's lines" (A.stream_lines w (Resource id)) 1))
    [ "annotation" ]

module Registry = Xynolog_protocol.Tables.Media_types_registry

(* What came of annotating, as a whole, a resource of [row]'s media type: the
   refusal of it, or of the upload before it, null where neither was refused;
   and the events the resource's stream then holds. *)
let annotated w grace (row : Registry.media_types_item) =
  let reply =
    A.upload w
      (World.person_did w.A.world "ada")
      [
        ("name", row.label);
        ( "storageUri",
          Printf.sprintf "file://annotated/%s%s" (Fresh.uuid ()) row.extension
        );
        ("format", row.media_type);
      ]
      row.media_type
  in
  if reply.status <> 200 then (str reply.text, `List [])
  else
    let id = A.recorded_id reply in
    let answer =
      A.request grace "mark:create-request"
        (`Assoc
           [
             ("resourceId", str id);
             ( "request",
               `Assoc
                 [
                   ("motivation", str "highlighting");
                   ("target", `Assoc [ ("source", str id) ]);
                 ] );
           ])
    in
    ( (if answer.ok then `Null else Check.at answer.payload [ "message" ]),
      types_of (A.stored w (Resource id)) )

(* A resource of a media type the registry has an anchoring for is annotated;
   one of any other is refused, by its type's name, and nothing is recorded.
   No resource is of an anchored text's type, whose upload is refused. A
   failure names each type answered otherwise. *)
let by_media_type w =
  let grace = A.person w "grace" in
  let is_a_resource's (row : Registry.media_types_item) =
    row.media_type <> Page_anchored_text.media_type
  in
  let answered_otherwise (row : Registry.media_types_item) =
    let expected =
      if row.anchoring = "none" then
        ( str (refusal "not-annotatable" [ ("mediaType", row.media_type) ]),
          strs [ "yield:created" ] )
      else (`Null, strs [ "yield:created"; "mark:added" ])
    in
    let refused, recorded = annotated w grace row in
    if (refused, recorded) = expected then None
    else
      Some
        (`Assoc
           [
             ("mediaType", str row.media_type);
             ("anchoring", str row.anchoring);
             ("refused", refused);
             ("recorded", recorded);
           ])
  in
  Check.equal "the media types answered otherwise than their anchoring says"
    (`List [])
    (`List
       (List.filter_map answered_otherwise
          (List.filter is_a_resource's
             (Protocol.tables ()).media_types_registry.media_types)))

(* A target the Archivist holds no view of names no media type: it is refused
   as a resource not found, not as content that cannot be annotated. *)
let unheld_target (w : A.t) =
  let grace = A.person w "grace" in
  let channel = "mark:create-request" in
  let id = String.make 32 'c' in
  let answer =
    A.request grace channel
      (`Assoc [ ("resourceId", str id); ("request", highlight id "PK" 0) ])
  in
  Check.that "it is refused" (not answer.ok);
  Check.equal "the refusal"
    (refusal_body ~channel "resource-not-found" [])
    answer.payload

(* An annotation is in the log of the resource it targets, whichever command
   brings it. *)
let targets_its_own_resource w =
  let grace = A.person w "grace" in
  let id = resource w "Named" and source = resource w "Targeted" in
  List.iter
    (fun (channel, payload) ->
      Check.equal channel
        (str
           (refusal ~channel "annotation-elsewhere"
              [ ("source", source); ("resourceId", id) ]))
        (str (A.refused grace channel payload)))
    [
      ("mark:commit", commit id [ whole id "quick"; whole source "fox" ]);
      ( "mark:create-request",
        `Assoc
          [ ("resourceId", str id); ("request", highlight source "fox" 16) ] );
    ];
  List.iter
    (fun id ->
      Check.equal ("the events of " ^ id) (strs [ "yield:created" ])
        (types_of (A.stored w (Resource id))))
    [ id; source ]

let read_back w =
  let id = resource w "Read back" in
  let grace = A.person w "grace" in
  let first = marked grace id (highlight id "quick" 4) in
  let second = marked grace id (highlight id "lazy dog" 35) in
  let listed = listed w id in
  Check.equal "the listed ids"
    (`List [ str first; str second ])
    (ids (Check.list listed [ "annotations" ]));
  Check.equal "the total" (`Int 2) (Check.at listed [ "total" ]);
  let one =
    A.ask grace "browse:annotation-requested"
      (`Assoc [ ("resourceId", str id); ("annotationId", str second) ])
  in
  Check.like "the annotation read back"
    (`Assoc
       [
         ("annotation", `Assoc [ ("id", str second) ]);
         ("resource", `Assoc [ ("@id", str id); ("name", str "Read back") ]);
         ("resolvedResource", `Null);
       ])
    one;
  Check.equal "the refusal"
    (str (refusal "annotation-not-found" []))
    (str
       (A.refused grace "browse:annotation-requested"
          (`Assoc
             [
               ("resourceId", str id); ("annotationId", str (String.make 32 'f'));
             ])))

let over_http w =
  let id = resource w "Listed over HTTP" in
  let grace = A.person w "grace" in
  let first = marked grace id (highlight id "quick" 4) in
  let second = marked grace id (highlight id "lazy dog" 35) in
  let route = "/resources/{id}/annotations" in
  let reply = A.http w ~route "GET" (A.resource_path id "/annotations") in
  Check.equal "its status" (`Int 200) (`Int reply.status);
  Check.equal "its content type" (str "application/json")
    (header reply "content-type");
  let listed = json_of "the annotations" reply in
  Check.equal "the listed ids"
    (`List [ str first; str second ])
    (ids (Check.list listed [ "annotations" ]));
  Check.equal "the total" (`Int 2) (Check.at listed [ "total" ]);
  let none =
    A.http w ~route "GET" (A.resource_path (String.make 32 'e') "/annotations")
  in
  holds_http_error "a resource it does not hold" "annotations-not-found" [] none

(* A span of a recording's time: its selector is in the event, and in the
   resource's annotations as they are read back, as it was sent. *)
let of_a_span w =
  let id =
    A.created w
      (World.person_did w.A.world "ada")
      [
        ("name", "An interview");
        ("storageUri", "file://annotated/interview.mp3");
        ("format", "audio/mpeg");
      ]
      "ID3"
  in
  let grace = A.person w "grace" in
  let target =
    `Assoc
      [
        ("source", str id);
        ( "selector",
          `List
            [
              `Assoc
                [
                  ("type", str "FragmentSelector");
                  ("conformsTo", str "http://www.w3.org/TR/media-frags/");
                  ("value", str "t=12.5,17");
                ];
            ] );
      ]
  in
  let made =
    marked grace id
      (`Assoc [ ("motivation", str "highlighting"); ("target", target) ])
  in
  let holds what annotation =
    Check.equal (what ^ "'s id") (str made) (Check.at annotation [ "id" ]);
    Check.equal (what ^ "'s target") target (Check.at annotation [ "target" ])
  in
  holds "the recorded annotation"
    (Check.at
       (nth "the stream" (A.stored w (Resource id)) 1)
       [ "payload"; "annotation" ]);
  holds "the listed annotation"
    (nth "the annotations" (Check.list (listed w id) [ "annotations" ]) 0)

let committed w =
  let id = resource w "Committed" in
  let importer = A.person w "importer" in
  let batch = [ whole id "quick"; whole id "brown"; whole id "lazy" ] in
  let first = made_with "The first commit" in
  Check.equal "the first commit"
    (`Assoc [ ("persisted", `Int 3); ("annotationIds", ids batch) ])
    (A.ask importer "mark:commit" (said_with first (commit id batch)));
  Check.equal "the stream"
    (`List
       [
         str "yield:created";
         str "mark:added";
         str "mark:added";
         str "mark:added";
       ])
    (types_of (A.stored w (Resource id)));
  let second = made_with "The second commit" in
  let again =
    A.ask importer "mark:commit"
      (said_with second (commit id (batch @ [ whole id "dog" ])))
  in
  Check.equal "the second commit's persisted" (`Int 4)
    (Check.at again [ "persisted" ]);
  Check.equal "the stream's length" (`Int 5)
    (`Int (List.length (A.stored w (Resource id))));
  let held = Check.list (view w id) [ "annotations"; "annotations" ] in
  Check.equal "the view's annotations"
    (`List
       (List.map (fun a -> str (id_of a)) batch
       @ [ nth "the annotation ids" (Check.list again [ "annotationIds" ]) 3 ]))
    (ids held);
  (* What the first commit recorded stands: the second says nothing of it. *)
  Check.equal "what each was made with"
    (`List [ first; first; first; second ])
    (`List (List.map (fun a -> Check.at a [ "instrument" ]) held));
  Check.equal "the recorded annotation"
    (match List.hd batch with
    | `Assoc members ->
        `Assoc (members @ attributed (person importer.did) (person importer.did))
    | other -> other)
    (Check.at
       (nth "the stream" (A.stored w (Resource id)) 1)
       [ "payload"; "annotation" ])

(* The members of an annotation the knowledge base sets, each as somebody
   might send it, in the order it looks for them. *)
let forged_members w =
  let other = person (World.person_did w.A.world "someone-else") in
  let sent = attributed other other @ [ ("instrument", made_with "A pen") ] in
  List.map
    (fun member ->
      match List.assoc_opt member sent with
      | Some value -> (member, value)
      | None -> failwith ("nothing here sends an annotation's " ^ member))
    Protocol.set_by_the_knowledge_base

let forged w =
  let id = resource w "Refused" in
  let importer = A.person w "importer" in
  let refused_for member extra =
    let forged = whole id "quick" ~extra in
    Check.equal
      ("the refusal of an annotation that says its " ^ member)
      (str
         (refusal ~channel:"mark:commit" "annotation-with-provenance"
            [ ("member", member); ("annotationId", id_of forged) ]))
      (str (A.refused importer "mark:commit" (commit id [ forged ])))
  in
  let members = forged_members w in
  List.iter
    (fun (member, value) -> refused_for member [ (member, value) ])
    members;
  (* One with several is refused for the first of them, wherever each is. *)
  let rec from = function
    | (member, _) :: (_ :: _ as rest) as held ->
        refused_for member (List.rev held);
        from rest
    | _ -> ()
  in
  from members;
  Check.equal "the stream's length" (`Int 1)
    (`Int (List.length (A.stored w (Resource id))))

let removed w =
  let id = resource w "Removed" in
  let grace = A.person w "grace" in
  let annotation_id = marked grace id (highlight id "quick" 4) in
  let named = [ ("resourceId", str id); ("annotationId", str annotation_id) ] in
  let history =
    A.ask grace "browse:annotation-history-requested" (`Assoc named)
  in
  Check.equal "the history's events"
    (`List [ str "mark:added" ])
    (types_of (Check.list history [ "events" ]));
  Check.like "the history"
    (`Assoc
       [
         ("total", `Int 1);
         ("annotationId", str annotation_id);
         ("resourceId", str id);
       ])
    history;
  Check.equal "the deletion"
    (`Assoc [ ("annotationId", str annotation_id) ])
    (A.ask grace "mark:delete" (`Assoc named));
  Check.like "the removal"
    (`Assoc
       [
         ("type", str "mark:removed");
         ("userId", str grace.did);
         ("payload", `Assoc [ ("annotationId", str annotation_id) ]);
         ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
       ])
    (nth "the stream" (A.stored w (Resource id)) 2);
  Check.like "the view"
    (`Assoc
       [
         ("lastSequence", `Int 3);
         ( "annotations",
           `Assoc [ ("version", `Int 3); ("annotations", `List []) ] );
       ])
    (view w id);
  Check.equal "the annotations over HTTP"
    (`Assoc [ ("annotations", `List []); ("total", `Int 0) ])
    (listed w id)

let update_body c id annotation_id operations =
  A.ask c "bind:update-body"
    (`Assoc
       [
         ("resourceId", str id);
         ("annotationId", str annotation_id);
         ("operations", `List operations);
       ])

let op name members = `Assoc (("op", str name) :: members)

let link_to target =
  `Assoc
    [
      ("type", str "SpecificResource");
      ("source", str target);
      ("purpose", str "linking");
    ]

let tagging value =
  `Assoc
    [
      ("type", str "TextualBody");
      ("value", str value);
      ("purpose", str "tagging");
    ]

(* A resource nobody recorded has no log, and none is begun for it by a command
   that would record something of it. *)
let unheld_commands (w : A.t) =
  let grace = A.person w "grace" in
  let on_annotation members id =
    `Assoc
      ([ ("resourceId", str id); ("annotationId", str (Fresh.hex 16)) ]
      @ members)
  in
  let commands =
    [
      ("mark:commit", fun id -> commit id [ whole id "fox" ]);
      ("mark:delete", on_annotation []);
      ("mark:archive", on);
      ("mark:unarchive", on);
      ( "mark:update-entity-types",
        fun id ->
          `Assoc
            [
              ("resourceId", str id);
              ("currentEntityTypes", `List []);
              ("updatedEntityTypes", strs (entity_types 1));
            ] );
      ( "bind:update-body",
        on_annotation
          [ ("operations", `List [ op "add" [ ("item", tagging "Fox") ] ]) ] );
    ]
  in
  let tried = "mark:create-request" :: List.map fst commands in
  Check.equal "the commands that record something of a resource they name"
    (strs
       (sorted
          (List.filter (( <> ) "job:append")
             (List.concat_map
                (fun (r : M.refusals_item) ->
                  if r.name = "resource-not-found" then
                    List.filter
                      (fun operation ->
                        not
                          (String.starts_with ~prefix:"browse:" operation
                          || operation = "yield:create"))
                      r.operations
                  else [])
                (messages ()).refusals))))
    (strs (sorted tried));
  List.iter
    (fun id ->
      List.iter
        (fun (channel, payload) ->
          let answer = A.request grace channel (payload id) in
          Check.that (channel ^ " is refused") (not answer.ok);
          Check.equal channel
            (refusal_body ~channel "resource-not-found" [])
            answer.payload)
        commands;
      Check.that (id ^ " has no log")
        (not (List.mem id (A.recorded_resources w))))
    unused_ids

let body_changed w =
  let id = resource w "Bound" in
  let target = resource w "Linked to" in
  let grace = A.person ~scopes:[ id ] w "grace" in
  let annotation_id = marked grace id (linking (highlight id "fox" 16)) in
  let tag = tagging "Animal" in
  let link = link_to target in
  Check.equal "the update's answer" (`Assoc [])
    (update_body grace id annotation_id
       [
         op "add" [ ("item", tag) ];
         op "add" [ ("item", link) ];
         op "add" [ ("item", tag) ];
       ]);
  Check.equal "the body"
    (`List [ tag; link ])
    (Check.at (first_annotation w id) [ "body" ]);
  let updated = nth "the stream" (A.stored w (Resource id)) 2 in
  Check.like "the update"
    (`Assoc
       [
         ("type", str "mark:body-updated");
         ("userId", str grace.did);
         ("payload", `Assoc [ ("annotationId", str annotation_id) ]);
         ("metadata", `Assoc [ ("sequenceNumber", `Int 3) ]);
       ])
    updated;
  Check.equal "the annotation's modified"
    (Check.at updated [ "timestamp" ])
    (Check.at (first_annotation w id) [ "modified" ]);
  (* The fact carries the annotation with its body as it now stands. *)
  let _, fact = scoped_fact grace "the scoped fact" "mark:body-updated" id in
  Check.like "the fact"
    (`Assoc
       [
         ( "annotation",
           `Assoc [ ("id", str annotation_id); ("body", `List [ tag; link ]) ]
         );
       ])
    fact.payload;
  let retag = tagging "Mammal" in
  ignore
    (update_body grace id annotation_id
       [
         op "replace" [ ("oldItem", tag); ("newItem", retag) ];
         op "remove" [ ("item", link) ];
       ]
      : Yojson.Safe.t);
  Check.equal "the body" (`List [ retag ])
    (Check.at (first_annotation w id) [ "body" ]);
  (* What the annotation links to reads back with it. *)
  ignore
    (update_body grace id annotation_id [ op "add" [ ("item", link) ] ]
      : Yojson.Safe.t);
  Check.like "the annotation read back"
    (`Assoc
       [
         ( "resolvedResource",
           `Assoc [ ("@id", str target); ("name", str "Linked to") ] );
       ])
    (A.ask grace "browse:annotation-requested"
       (`Assoc [ ("resourceId", str id); ("annotationId", str annotation_id) ]))

(* A reference holds one link (contract/flows/BIND.md § Rules): a link its
   body does not hold takes the place of the one it holds, where that one
   was. A link that names another purpose is not the one it holds, and takes
   its place; one that names no purpose is, and changes nothing. Removing the
   link leaves none. *)
let rebound w =
  let id = resource w "Rebound" in
  let first = resource w "Bound first" in
  let second = resource w "Bound second" in
  let grace = A.person ~scopes:[ id ] w "grace" in
  let annotation_id = marked grace id (linking (highlight id "dog" 40)) in
  let tag = tagging "Animal" in
  let changed operations =
    ignore (update_body grace id annotation_id operations : Yojson.Safe.t);
    Check.at (first_annotation w id) [ "body" ]
  in
  Check.equal "the body bound"
    (`List [ link_to first; tag ])
    (changed
       [ op "add" [ ("item", link_to first) ]; op "add" [ ("item", tag) ] ]);
  Check.equal "the body bound again"
    (`List [ link_to second; tag ])
    (changed [ op "add" [ ("item", link_to second) ] ]);
  let identifying =
    `Assoc
      [
        ("type", str "SpecificResource");
        ("source", str second);
        ("purpose", str "identifying");
      ]
  in
  Check.equal "the body bound to its link for another purpose"
    (`List [ identifying; tag ])
    (changed [ op "add" [ ("item", identifying) ] ]);
  Check.equal "the body bound to its link with no purpose"
    (`List [ identifying; tag ])
    (changed
       [
         op "add"
           [
             ( "item",
               `Assoc
                 [ ("type", str "SpecificResource"); ("source", str second) ] );
           ];
       ]);
  Check.equal "the body unbound" (`List [ tag ])
    (changed [ op "remove" [ ("item", identifying) ] ])

(* An annotation whose body has lost its last item has no `body`, wherever it is
   read, and by a view built again from the log. There is no empty list
   (definitions/schemas/components/schemas/annotation_bodies.ml). *)
let left_with_nothing (w : A.t) =
  let id = resource w "Unbound" in
  let target = resource w "Linked to, once" in
  let grace = A.person ~scopes:[ id ] w "grace" in
  let annotation_id = marked grace id (linking (highlight id "fox" 16)) in
  let changed name =
    ignore
      (update_body grace id annotation_id
         [ op name [ ("item", link_to target) ] ]
        : Yojson.Safe.t)
  in
  changed "add";
  Check.equal "the body bound"
    (`List [ link_to target ])
    (Check.at (first_annotation w id) [ "body" ]);
  changed "remove";
  let fact =
    A.fact grace "mark:body-updated" ~matches:(fun e ->
        Protocol.at e [ "metadata"; "sequenceNumber" ] = Some (`Int 4))
  in
  lacks "the fact" fact [ "annotation"; "body" ];
  let read_by reader whence =
    let has_none what annotation =
      let what = what ^ whence in
      Check.equal (what ^ ": its id") (str annotation_id)
        (Check.at annotation [ "id" ]);
      lacks what annotation [ "body" ]
    in
    has_none "the view's annotation" (first_annotation w id);
    has_none "the annotation over HTTP"
      (nth "the annotations" (Check.list (listed w id) [ "annotations" ]) 0);
    has_none "the annotation read alone"
      (Check.at
         (A.ask reader "browse:annotation-requested"
            (`Assoc
               [ ("resourceId", str id); ("annotationId", str annotation_id) ]))
         [ "annotation" ])
  in
  read_by grace "";
  A.restart w;
  read_by (A.person w "grace") ", after a restart"

(* The last event of [id]'s stream is the link from [annotation_id] to
   [generated], recorded as [grace], and the annotation's body is that
   link. *)
let linked w (grace : A.client) id annotation_id generated =
  let link = link_to generated in
  Check.like "the link"
    (`Assoc
       [
         ("type", str "mark:body-updated");
         ("userId", str grace.did);
         ( "payload",
           `Assoc
             [
               ("annotationId", str annotation_id);
               ("operations", `List [ op "add" [ ("item", link) ] ]);
             ] );
       ])
    (last "the stream" (A.stored w (Resource id)));
  Check.equal "the body" (`List [ link ])
    (Check.at (first_annotation w id) [ "body" ])

let generated_on_upload w =
  let made = made_with "A pen" in
  let id = resource w "Source" in
  let grace = A.person ~scopes:[ id ] w "grace" in
  let annotation_id = marked grace id (linking (highlight id "fox" 16)) in
  let generated =
    A.created w grace.did
      [
        ("name", "About the fox");
        ("storageUri", "file://generated/fox.md");
        ("sourceResourceId", id);
        ("sourceAnnotationId", annotation_id);
        ("generationPrompt", "Tell me about the fox");
        form_with made;
      ]
      "Foxes.\n"
  in
  (* The record is read as the answer arrives, with nothing waited for: the
     link is recorded before the answer is sent. *)
  linked w grace id annotation_id generated;
  says "the link" (Some made) (last "the stream" (A.stored w (Resource id)));
  Check.like "the generated resource's record"
    (`Assoc
       [
         ( "generatedFrom",
           `Assoc
             [ ("resourceId", str id); ("annotationId", str annotation_id) ] );
         ("generationPrompt", str "Tell me about the fox");
       ])
    (Check.at
       (nth "the stream" (A.stored w (Resource generated)) 0)
       [ "payload" ]);
  Check.like "the generated resource"
    (`Assoc [ ("wasDerivedFrom", str id) ])
    (Check.at (view w generated) [ "resource" ]);
  (* The link is published as any event is, to its resource's scope. *)
  ignore
    (scoped_fact grace "the link" "mark:body-updated" id
      : Bus_stream.message * Bus_stream.frame)

let generated_on_create w =
  let id = resource w "Another source" in
  let grace = A.person ~scopes:[ id ] w "grace" in
  let annotation_id = marked grace id (linking (highlight id "dog" 40)) in
  let uri = "file://generated/dog.md" in
  let content = "Dogs.\n" in
  A.write w uri content;
  let generated =
    A.string_member "resourceId"
      (A.ask grace "yield:create"
         (`Assoc
            [
              ("name", str "About the dog");
              ("storageUri", str uri);
              ("contentChecksum", str (A.sha256 content));
              ("byteSize", `Int (String.length content));
              ("format", str "text/markdown");
              ( "generatedFrom",
                `Assoc
                  [
                    ("resourceId", str id); ("annotationId", str annotation_id);
                  ] );
            ]))
  in
  (* As above: read as the reply arrives. *)
  linked w grace id annotation_id generated

let tests implementations =
  with_archivist implementations "an annotation"
    [
      case "is assembled, recorded and attributed to whoever asked" assembled;
      case
        "is taken on each media type the registry has an anchoring for, and \
         refused on every other"
        by_media_type;
      case "is refused on a resource the knowledge base does not hold"
        unheld_target;
      case
        "is recorded, changed and removed on no resource the knowledge base \
         does not hold, as nothing else is that names one"
        unheld_commands;
      case "is recorded on the resource it targets, and by no other's name"
        targets_its_own_resource;
      case
        "reads back alone, with its resource, and among its resource's \
         annotations"
        read_back;
      case
        "answers a resource's annotations over HTTP, and 404 for a resource it \
         does not hold"
        over_http;
      case "of a span of a recording is kept as it was sent" of_a_span;
      case "records a batch once, however often it is sent" committed;
      case
        "refuses an annotation that says who made it, or what with: the \
         knowledge base sets that"
        forged;
      case "is removed, and its history stays in the log" removed;
      case "has its body changed by add, replace and remove, in order"
        body_changed;
      case
        "holds one link: one added takes the place of the one it holds, and \
         removing it leaves none"
        rebound;
      case "has no body once the last item of it is removed" left_with_nothing;
      case
        "has linked a generated resource from the annotation it was generated \
         for when it answers the upload"
        generated_on_upload;
      case "has linked a generated resource when it replies to yield:create"
        generated_on_create;
    ]
