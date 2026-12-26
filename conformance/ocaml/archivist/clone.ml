(* Clone tokens (ARCHIVIST.md § Clone tokens): a token issued for a resource,
   looked up, and spent on a copy. *)

open Xynolog_conformance
open Support
open Case

let seconds_from_now moment =
  match Ptime.of_rfc3339 moment with
  | Ok (at, _, _) -> Ptime.to_float_s at -. Unix.gettimeofday ()
  | Error _ -> failwith (moment ^ " is no RFC 3339 moment")

(* Whoever made a copy asked for it: its event says so, whichever way it was
   made. *)
let by_who_made_it w clone (maker : A.client) =
  Check.matching "who is behind the copy"
    (attributed (person maker.did) (person maker.did))
    (Check.at (List.hd (A.stored w (Resource clone))) [ "payload" ])

let made_with_a_token w =
  let owner = A.person w "owner" in
  let cloner = A.person w "cloner" in
  let types = strs (entity_types 1) in
  let source =
    A.created w owner.did
      [
        ("name", "Original");
        ("storageUri", "file://clones/original.md");
        ("entityTypes", Yojson.Safe.to_string types);
        form_with (made_with "A pencil");
      ]
      "original\n"
  in
  let issued = A.ask cloner "yield:clone-token-requested" (on source) in
  let token = A.string_member "token" issued in
  Check.that
    ("the token's form: " ^ token)
    (Check.matches_re "^clone_[0-9a-f]{32}$" token);
  Check.like "the token's resource"
    (`Assoc [ ("@id", str source); ("name", str "Original") ])
    (Check.at issued [ "resource" ]);
  let expires_at = Check.at issued [ "expiresAt" ] in
  let lifetime = seconds_from_now (A.string_member "expiresAt" issued) in
  Check.that
    (Printf.sprintf "the token lives more than 14 minutes: %g s" lifetime)
    (lifetime > 14.0 *. 60.0);
  Check.that
    (Printf.sprintf "the token lives at most 15 minutes: %g s" lifetime)
    (lifetime <= 15.0 *. 60.0);
  (* Looking a token up does not spend it. *)
  for _ = 1 to 2 do
    Check.like "the token looked up"
      (`Assoc
         [
           ("sourceResource", `Assoc [ ("@id", str source) ]);
           ("expiresAt", expires_at);
         ])
      (A.ask cloner "yield:clone-resource-requested"
         (`Assoc [ ("token", str token) ]))
  done;
  let copy = "a copy, edited\n" in
  let uri = "file://clones/copy.md" in
  A.write w uri copy;
  let clone =
    A.string_member "resourceId"
      (A.ask cloner "yield:clone-create"
         (`Assoc
            [
              ("token", str token);
              ("name", str "Copy");
              ("storageUri", str uri);
              ("contentChecksum", str (A.sha256 copy));
              ("byteSize", `Int (String.length copy));
              ("format", str "text/markdown");
            ]))
  in
  Check.like "the copy's event"
    (`Assoc
       [
         ("type", str "yield:cloned");
         ("userId", str cloner.did);
         ( "payload",
           `Assoc
             [
               ("name", str "Copy");
               ("storageUri", str uri);
               ("contentChecksum", str (A.sha256 copy));
               ("parentResourceId", str source);
               ("entityTypes", types);
             ] );
         ("metadata", `Assoc [ ("sequenceNumber", `Int 1) ]);
       ])
    (List.hd (A.stored w (Resource clone)));
  by_who_made_it w clone cloner;
  Check.like "the copy's view"
    (`Assoc
       [
         ("name", str "Copy");
         ("sourceResourceId", str source);
         ("entityTypes", types);
         ( "representations",
           `List
             [
               `Assoc
                 [ ("storageUri", str uri); ("checksum", str (A.sha256 copy)) ];
             ] );
       ])
    (Check.at (view w clone) [ "resource" ]);
  let copied = Check.at (view w clone) [ "resource" ] in
  Check.matching "who the copy shows it is by"
    (List.remove_assoc "creator"
       (attributed (person cloner.did) (person cloner.did)))
    copied;
  (* Its source was made with something, and it was not said to be. *)
  made_with_each w clone "the copy" None [ None ];
  Check.equal "the copy's storage-uri entry" (uri_entry uri clone)
    (Option.get (A.storage_uri_entry w uri));
  (* The source is as it was. *)
  Check.equal "the source's archived" (`Bool false)
    (Check.at (view w source) [ "resource"; "archived" ]);
  (* The token is spent. *)
  Check.equal "the spent token looked up"
    (str (refusal "invalid-token" []))
    (str
       (A.refused cloner "yield:clone-resource-requested"
          (`Assoc [ ("token", str token) ])))

let made_by_an_upload w =
  let owner = A.person w "owner" in
  let pencil = made_with "A pencil" and pen = made_with "A pen" in
  let source =
    A.created w owner.did
      (form_with pencil :: fields "To replace" "file://clones/to-replace.md")
      "old\n"
  in
  let token =
    A.string_member "token"
      (A.ask owner "yield:clone-token-requested" (on source))
  in
  let clone =
    A.created w owner.did
      [
        ("name", "Replacement");
        ("storageUri", "file://clones/replacement.md");
        ("cloneToken", token);
        ("archiveOriginal", "true");
        form_with pen;
      ]
      "new\n"
  in
  Check.like "the copy's event"
    (`Assoc
       [
         ("type", str "yield:cloned");
         ("userId", str owner.did);
         ("instrument", pen);
         ("payload", `Assoc [ ("parentResourceId", str source) ]);
       ])
    (List.hd (A.stored w (Resource clone)));
  by_who_made_it w clone owner;
  Run.eventually "the source to be archived" 5.0 (fun () ->
      match Protocol.at (view w source) [ "resource"; "archived" ] with
      | Some (`Bool true) -> Some ()
      | _ -> None);
  Check.equal "the source's content" (str "old\n")
    (str (A.content w source).text);
  Check.like "the source's last event"
    (`Assoc
       [
         ("type", str "mark:archived");
         ("userId", str owner.did);
         ("instrument", pen);
       ])
    (last "the source's stream" (A.stored w (Resource source)));
  (* Each shows what it was made with itself. *)
  made_with_each w clone "the copy" (Some pen) [ Some pen ];
  made_with_each w source "the source" (Some pencil) [ Some pencil ]

let recorded_as_it_is w =
  let owner = A.person w "owner" in
  let cloner = A.person w "cloner" in
  let source =
    A.created w owner.did
      (fields "To copy" "file://clones/to-copy.md")
      "to copy\n"
  in
  let copy = "copied already\n" and uri = "file://clones/copied.md" in
  A.write w uri copy;
  let clone =
    A.string_member "resourceId"
      (A.ask cloner "yield:clone-persist"
         (`Assoc
            [
              ("parentResourceId", str source);
              ("name", str "Copied");
              ("storageUri", str uri);
              ("contentChecksum", str (A.sha256 copy));
              ("byteSize", `Int (String.length copy));
              ("format", str "text/markdown");
            ]))
  in
  Check.like "the copy's event"
    (`Assoc
       [
         ("type", str "yield:cloned");
         ("userId", str cloner.did);
         ("payload", `Assoc [ ("parentResourceId", str source) ]);
       ])
    (List.hd (A.stored w (Resource clone)));
  by_who_made_it w clone cloner

(* The upload's own origin is not read: neither the event, which is
   permanent, nor the view has it. *)
let without_an_origin w =
  let owner = A.person w "owner" in
  let stated address = Yojson.Safe.to_string (origin address "given") in
  let source =
    A.created w owner.did
      [
        ("name", "Kept from a page");
        ("storageUri", "file://clones/kept.md");
        ("originatedFrom", stated "https://example.org/kept");
      ]
      "kept\n"
  in
  let token =
    A.string_member "token"
      (A.ask owner "yield:clone-token-requested" (on source))
  in
  let clone =
    A.created w owner.did
      [
        ("name", "A copy of it");
        ("storageUri", "file://clones/kept-copy.md");
        ("cloneToken", token);
        ("originatedFrom", stated "https://example.org/other");
      ]
      "kept\n"
  in
  lacks "the copy's event"
    (List.hd (A.stored w (Resource clone)))
    [ "payload"; "originatedFrom" ];
  lacks "the copy's view" (view w clone) [ "resource"; "originatedFrom" ];
  Check.equal "the copy's source" (str source)
    (Check.at (view w clone) [ "resource"; "sourceResourceId" ]);
  Check.equal "the source's origin"
    (origin "https://example.org/kept" "given")
    (Check.at (view w source) [ "resource"; "originatedFrom" ])

let refused_without_a_source w =
  let cloner = A.person w "cloner" in
  let unissued = "clone_" ^ String.make 32 '0' in
  Check.equal "a token for a resource it does not hold"
    (str (refusal "clone-source-not-found" []))
    (str
       (A.refused cloner "yield:clone-token-requested"
          (on (String.make 32 'd'))));
  Check.equal "a token it did not issue, looked up"
    (str (refusal "invalid-token" []))
    (str
       (A.refused cloner "yield:clone-resource-requested"
          (`Assoc [ ("token", str unissued) ])));
  Check.equal "a token it did not issue, spent"
    (str (refusal "invalid-token" []))
    (str
       (A.refused cloner "yield:clone-create"
          (`Assoc
             [
               ("token", str unissued);
               ("name", str "x");
               ("storageUri", str "file://clones/x.md");
               ("contentChecksum", str (A.sha256 "x"));
               ("byteSize", `Int 1);
               ("format", str "text/markdown");
             ])));
  let uri = "file://clones/gone.md" in
  let gone =
    A.created w cloner.did [ ("name", "Gone"); ("storageUri", uri) ] "gone\n"
  in
  Sys.remove (A.content_path w uri);
  Check.equal "a token for a resource whose content is gone"
    (str (refusal "clone-content-not-found" []))
    (str (A.refused cloner "yield:clone-token-requested" (on gone)));
  (* A link to itself leads nowhere: whether the file is there cannot be told,
     and nobody is told that it is not. *)
  let path = A.content_path w uri in
  Unix.symlink (Filename.basename path) path;
  Check.that "a token for a resource whose content cannot be looked at"
    (A.refused cloner "yield:clone-token-requested" (on gone)
    <> refusal "clone-content-not-found" [])

let tests implementations =
  with_archivist implementations "a clone"
    [
      case "is made with a token, as a copy that names its source"
        made_with_a_token;
      case
        "is made by an upload that carries the token, archiving the source \
         when asked"
        made_by_an_upload;
      case "is recorded by yield:clone-persist, by whoever says it was made"
        recorded_as_it_is;
      case
        "carries no address it came from, neither its source's nor its own \
         upload's"
        without_an_origin;
      case
        "is refused without a token that names a resource whose content is \
         there"
        refused_without_a_source;
    ]
