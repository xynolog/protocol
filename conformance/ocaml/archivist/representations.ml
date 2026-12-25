(* A resource's representations (ARCHIVIST.md § How each event changes the
   views, § The HTTP surface): the display a resource is created with, the
   files added to it, each read by its checksum, and what moving one or
   removing one changes. *)

open Xynolog_conformance
open Support
open Case

let picture = "\x89PNG\r\n\x1a\na sketch, as a picture"
let strokes = "a sketch, as its strokes"
let png = "image/png"
let drawing = "application/vnd.apple.drawing"
let ada w = World.person_did w.A.world "ada"

(* What an upload states of a file it adds: its place, its media type and
   its role. *)
let stated ?(format = drawing) ?(rel = "source") uri =
  [ ("storageUri", uri); ("format", format); ("rel", rel) ]

(* What each upload that is refused for its role would add, and the role. *)
let never_added =
  [ ("a second display", "display"); ("an anchored text", "anchored-text") ]

(* The representation a resource holds of [content], as [fields] states
   it. *)
let held fields content =
  `Assoc
    [
      ("mediaType", str (List.assoc "format" fields));
      ("checksum", str (A.sha256 content));
      ("byteSize", `Int (String.length content));
      ("rel", str (List.assoc "rel" fields));
      ("storageUri", str (List.assoc "storageUri" fields));
    ]

let display uri = held (stated ~format:png ~rel:"display" uri) picture

(* A picture, in a place of [name]'s own, and the place of the drawing it
   was made from. *)
let places name =
  ( Printf.sprintf "file://sketches/%s.png" name,
    Printf.sprintf "file://sketches/%s.drawing" name )

(* The picture of [name] as a resource's display, its place [spelled] so in
   the upload: the resource, and the two places. *)
let sketch ?(spelled = Fun.id) w name =
  let uri, beside = places name in
  let id =
    A.created w (ada w) (("format", png) :: fields name (spelled uri)) picture
  in
  (id, uri, beside)

let representations w id =
  Check.at (view w id) [ "resource"; "representations" ]

let answered what fields content (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  Check.equal what
    (`Assoc [ ("representation", held fields content) ])
    (json_of what reply)

(* Fail unless [reply] is an error of [status] that says [named]. *)
let naming ?(status = 400) what named (reply : Call.reply) =
  Check.equal (what ^ ": its status") (`Int status) (`Int reply.status);
  Check.contains_text what named (A.string_member "error" (json_of what reply))

(* Another spelling of the place [uri] names. *)
let spelled_otherwise uri = "file:///" ^ String.sub uri 7 (String.length uri - 7)

(* Each place an empty part has in a path, before it, inside it and after it;
   and a part that is only `.`. *)
let other_spellings =
  [
    spelled_otherwise;
    (fun uri -> Filename.dirname uri ^ "//" ^ Filename.basename uri);
    (fun uri -> uri ^ "/");
    (fun uri -> Filename.dirname uri ^ "/./" ^ Filename.basename uri);
  ]

(* Places whose last part is longer than a file's name may be, in a directory
   that is there and in one that is not. *)
let unstorable =
  List.map
    (fun directory -> "file://" ^ directory ^ "/" ^ String.make 300 'x')
    [ "sketches"; "no-directory-yet" ]

let staged w uri = A.until_indexed w (A.in_tree w (A.content_path w uri))

let absent w uri =
  Check.that
    ("nothing is stored at " ^ uri)
    (not (Sys.file_exists (A.content_path w uri)));
  Check.that ("nothing is indexed at " ^ uri) (A.storage_uri_entry w uri = None)

(* The resource [id] holds the file of [bytes] at [uri], a place's plain
   spelling. *)
let at_its_place w id uri bytes =
  Check.equal ("the bytes at " ^ uri) (str bytes)
    (str (A.read_file (A.content_path w uri)));
  Check.equal
    ("the storage-uri entry for " ^ uri)
    (uri_entry uri id)
    (present uri (A.storage_uri_entry w uri))

(* What is in the directory the sketches are in, hidden names among it. *)
let sketches w =
  strs
    (sorted (Array.to_list (Sys.readdir (A.content_path w "file://sketches"))))

let recorded_resources w = strs (A.recorded_resources w)

(* Make a directory of [name]'s own and, beside it, more names of it: links to
   it, and [name] in capitals, which is a link too where the disk does not take
   the two for one already. Answers what each name is, and the first part of its
   files' URIs by it, the directory's own first. *)
let by_other_names w name =
  let at part = "file://" ^ part ^ "/" in
  let path part = A.content_path w ("file://" ^ part) in
  Sys.mkdir (path name) 0o755;
  let other what target name =
    (try Unix.symlink target (path name)
     with Unix.Unix_error (EEXIST, _, _) -> ());
    (what, at name)
  in
  ( at name,
    [
      other "through a link" name (name ^ "-linked");
      other "through a link that begins with a dot" ("./" ^ name)
        (name ^ "-dotted");
      other "in capitals" name (String.uppercase_ascii name);
    ] )

(* Whether the disk has one place for two names: whether it makes the second
   where the first is. *)
let takes_for_one w one another =
  let asked = A.content_path w ("file://asked-" ^ Fresh.uuid ()) in
  let made name =
    let path = asked // name in
    try
      Sys.mkdir path 0o755;
      true
    with Sys_error _ when Sys.file_exists path -> false
  in
  Sys.mkdir asked 0o755;
  Check.that "the first name is made" (made one);
  not (made another)

(* Files large enough that who sent them is gone before they are stored. *)
let large letter = String.make (4 * 1024 * 1024) letter

(* A file so large that it is not at its place yet once its directory, which
   storing it makes, is there. *)
let very_large = lazy (String.make (64 * 1024 * 1024) 's')

(* What [upload] is answered, and what [meanwhile] comes to, done once it has
   made [path], or once it is over. *)
let once_it_made path upload meanwhile =
  let over = ref false in
  Eio.Fiber.pair
    (fun () -> Fun.protect ~finally:(fun () -> over := true) upload)
    (fun () ->
      Run.eventually ~every:0.001 (path ^ " to be made") 10.0 (fun () ->
          if Sys.file_exists path || !over then Some () else None);
      meanwhile ())

(* For an upload whose caller has gone. *)
let until_its_directory w uri =
  let directory = Filename.dirname (A.content_path w uri) in
  Run.eventually ~every:0.001 (directory ^ " to be made") 10.0 (fun () ->
      if Sys.file_exists directory then Some () else None)

(* Make a file of [bytes] at [uri] unless something is there: whether it was
   made. *)
let put_there w uri bytes =
  match
    Out_channel.with_open_gen
      [ Open_wronly; Open_creat; Open_excl; Open_binary ]
      0o644 (A.content_path w uri) (fun out ->
        Out_channel.output_string out bytes)
  with
  | () -> true
  | exception Sys_error _ -> false

(* Nothing half written is beside the file at [uri]. *)
let none_half_written w uri =
  Check.that "no file is half written"
    (Array.for_all
       (fun name -> not (String.starts_with ~prefix:"." name))
       (Sys.readdir (Filename.dirname (A.content_path w uri))))

(* Wait until the view of the resource [id] has its event [last]. *)
let until_viewed w id last =
  Run.eventually (Printf.sprintf "the view of event %d" last) 10.0 (fun () ->
      match A.view w id with
      | Some view when Protocol.at view [ "lastSequence" ] = Some (`Int last) ->
          Some ()
      | _ -> None)

(* The one resource made since [before] were all there were. *)
let made_since w before =
  Run.eventually "a resource of an upload whose caller went away" 10.0
    (fun () ->
      List.find_opt
        (fun id -> not (List.mem id before))
        (A.recorded_resources w))

(* Their directory's listing names the resource [id] for each of [uris]. *)
let listed_as reader id uris =
  let entries =
    Check.list
      (A.ask reader "browse:directory-requested"
         (`Assoc [ ("path", str "sketches") ]))
      [ "entries" ]
  in
  let entry uri =
    let name = Filename.basename uri in
    present name
      (List.find_opt
         (fun entry -> Protocol.at entry [ "name" ] = Some (str name))
         entries)
  in
  Check.like "the files, as listed"
    (`List
       (List.map
          (fun _ -> `Assoc [ ("tracked", `Bool true); ("resourceId", str id) ])
          uris))
    (`List (List.map entry uris))

let added w =
  let id, uri, beside = sketch w "added" in
  let follower = A.person w "follower" ~scopes:[ id ] in
  let bea = World.person_did w.A.world "bea" in
  let source = stated beside in
  answered "the representation added" source strokes
    (A.add w bea id source strokes);
  Check.equal "the bytes in the working tree" (str strokes)
    (str (A.read_file (A.content_path w beside)));
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id);
  let event = last "the stream" (A.stored w (Resource id)) in
  Check.like "the event"
    (`Assoc
       [
         ("type", str "yield:representation-added");
         ("resourceId", str id);
         ("userId", str bea);
         ("metadata", `Assoc [ ("sequenceNumber", `Int 2) ]);
       ])
    event;
  Check.equal "the event's payload"
    (`Assoc [ ("representation", held source strokes) ])
    (Check.at event [ "payload" ]);
  let _, frame =
    scoped_fact follower "the scoped fact" "yield:representation-added" id
  in
  Check.equal "the scoped fact" event (Protocol.unstamped frame.payload);
  (* Every file a resource holds is known as its own. *)
  List.iter
    (fun uri ->
      Check.equal
        ("the storage-uri entry for " ^ uri)
        (uri_entry uri id)
        (present uri (A.storage_uri_entry w uri)))
    [ uri; beside ];
  listed_as follower id [ uri; beside ];
  staged w beside

let placed w =
  List.iteri
    (fun index spelled ->
      let id, uri, beside = sketch w (Printf.sprintf "placed-%d" index) in
      let source = stated (spelled beside) in
      answered (spelled beside) source strokes
        (A.add w (ada w) id source strokes);
      Check.equal "the resource's representations"
        (`List [ display uri; held source strokes ])
        (representations w id);
      at_its_place w id beside strokes;
      staged w beside)
    other_spellings

let one_entry w =
  let no_entry uri =
    Check.that
      ("there is no storage-uri entry for " ^ uri)
      (A.storage_uri_entry w uri = None)
  in
  List.iteri
    (fun index spelled ->
      let id, uri, _ =
        sketch ~spelled w (Printf.sprintf "one-entry-%d" index)
      in
      at_its_place w id uri picture;
      no_entry (spelled uri))
    other_spellings;
  (* Another name of its place is no spelling: the entry is by the path of the
     name the record uses. *)
  let directory, others = by_other_names w "one-entry-a-name" in
  List.iteri
    (fun index (what, other) ->
      let file = Printf.sprintf "%d.png" index in
      let uri = other ^ file in
      let id =
        A.created w (ada w) (("format", png) :: fields what uri) picture
      in
      at_its_place w id uri picture;
      no_entry (directory ^ file))
    others

(* git takes no path that goes through a link. *)
let staged_by_its_own_name w =
  let own, others = by_other_names w "staged-through-a-link" in
  let linked = List.assoc "through a link" others in
  let id =
    A.created w (ada w)
      (("format", png) :: fields "Through a link" (linked ^ "it.png"))
      picture
  in
  let source = stated (linked ^ "it.drawing") in
  answered "the file added through the link" source strokes
    (A.add w (ada w) id source strokes);
  List.iter (fun name -> staged w (own ^ name)) [ "it.png"; "it.drawing" ]

let listed w =
  let reader = A.person w "reader" in
  List.iteri
    (fun index spelled ->
      let id, uri, beside =
        sketch ~spelled w (Printf.sprintf "listed-%d" index)
      in
      let source = stated (spelled beside) in
      answered (spelled beside) source strokes
        (A.add w (ada w) id source strokes);
      listed_as reader id [ uri; beside ])
    other_spellings

let with_a_language w =
  let id, _, beside = sketch w "with-a-language" in
  let fields =
    stated ~format:"text/markdown" beside @ [ ("language", "es-ES") ]
  in
  let reply = A.add w (ada w) id fields "# Boceto\n" in
  Check.equal "the representation's language" (str "es-ES")
    (Check.at
       (json_of "the representation added" reply)
       [ "representation"; "language" ])

let already_held w =
  let id, uri, beside = sketch w "already-held" in
  let source = stated beside in
  answered "the representation added" source strokes
    (A.add w (ada w) id source strokes);
  let elsewhere = "file://sketches/already-held-elsewhere.drawing" in
  (* Its bytes say it is held, and not its key, its role or its place. *)
  answered "the same file added again" source strokes
    (A.add w (ada w) id source strokes);
  answered "the same bytes, stated otherwise" source strokes
    (A.add w (ada w) id (stated ~rel:"other" elsewhere) strokes);
  answered "the display's bytes"
    (stated ~format:png ~rel:"display" uri)
    picture
    (A.add w (ada w) id (stated ~format:png ~rel:"preview" elsewhere) picture);
  absent w elsewhere;
  Check.equal "the resource's events"
    (strs [ "yield:created"; "yield:representation-added" ])
    (types_of (A.stored w (Resource id)))

(* What an addition stopped between storing its file and recording it leaves
   is taken into the record when it is sent again. *)
let stored_and_not_recorded w =
  List.iteri
    (fun index spelled ->
      let id, uri, beside = sketch w (Printf.sprintf "stored-%d" index) in
      A.write w beside strokes;
      let source = stated (spelled beside) in
      answered (spelled beside) source strokes
        (A.add w (ada w) id source strokes);
      Check.equal "the resource's representations"
        (`List [ display uri; held source strokes ])
        (representations w id))
    (Fun.id :: other_spellings);
  (* By another name of its place too. *)
  let directory, others = by_other_names w "nobodys" in
  List.iteri
    (fun index (what, other) ->
      let id, uri, _ = sketch w (Printf.sprintf "nobodys-%d" index) in
      let file = Printf.sprintf "%d.drawing" index in
      A.write w (directory ^ file) strokes;
      let source = stated (other ^ file) in
      answered what source strokes (A.add w (ada w) id source strokes);
      Check.equal "the resource's representations"
        (`List [ display uri; held source strokes ])
        (representations w id))
    others

(* A link to another resource's file is a place of its own, and so is another
   hard link to it. *)
let at_a_link_to_anothers w =
  let holder, _, beside = sketch w "linked-to" in
  ignore (A.add w (ada w) holder (stated beside) strokes : Call.reply);
  let file = A.content_path w beside in
  List.iter
    (fun (name, link) ->
      let id, uri, place = sketch w name in
      link (A.content_path w place);
      let source = stated place in
      answered name source strokes (A.add w (ada w) id source strokes);
      Check.equal "the resource's representations"
        (`List [ display uri; held source strokes ])
        (representations w id);
      at_its_place w id place strokes)
    [
      ("a-link", Unix.symlink (Filename.basename file));
      ("a-hard-link", Unix.link file);
    ];
  at_its_place w holder beside strokes

let at_once w =
  let id, _, beside = sketch w "at-once" in
  let source = stated beside in
  let one, two =
    Eio.Fiber.pair
      (fun () -> A.add w (ada w) id source strokes)
      (fun () -> A.add w (ada w) id source strokes)
  in
  answered "the first" source strokes one;
  answered "the second" source strokes two;
  Check.equal "the resource's events"
    (strs [ "yield:created"; "yield:representation-added" ])
    (types_of (A.stored w (Resource id)))

let one_place_at_once w =
  (* An Archivist that stores both at once adds both, when their bytes are the
     same: so many that the two would be stored at once, and each two sent
     several times over, since they may still miss each other. *)
  let many = large 's' in
  let times = 3 in
  let directory, others = by_other_names w "one-place" in
  List.iter
    (fun (name, (ones_uri, ones), (others_uri, others)) ->
      let one, _, _ = sketch w name in
      let other, _, _ = sketch w (name ^ "-again") in
      let first, second =
        Eio.Fiber.pair
          (fun () -> A.add w (ada w) one (stated ones_uri) ones)
          (fun () -> A.add w (ada w) other (stated others_uri) others)
      in
      let (added, holder, uri, bytes), (refused, its_uri) =
        if first.Call.status = 200 then
          ((first, one, ones_uri, ones), (second, others_uri))
        else ((second, other, others_uri, others), (first, ones_uri))
      in
      answered "the one added" (stated uri) bytes added;
      holds_http_error "the other" "representation-place-taken"
        [ ("uri", its_uri) ]
        refused;
      Check.that "the bytes at the place are the one added's"
        (A.read_file (A.content_path w uri) = bytes);
      Check.equal "the storage-uri entry" (uri_entry uri holder)
        (present uri (A.storage_uri_entry w uri));
      Check.equal "the files added to the two" (`Int 1)
        (`Int
           (List.length
              (List.filter
                 (of_type "yield:representation-added")
                 (List.concat_map
                    (fun id -> A.stored w (Resource id))
                    [ one; other ])))))
    (let _, beside = places "one-place" in
     ("one-place", (beside, strokes), (beside, "other strokes"))
     :: List.concat_map
          (fun time ->
            List.mapi
              (fun index (what, other) ->
                let file = Printf.sprintf "%d-%d-strokes.drawing" index time in
                ( Printf.sprintf "one-place-%s-%d"
                    (String.map (function ' ' -> '-' | c -> c) what)
                    time,
                  (directory ^ file, many),
                  (other ^ file, many) ))
              (("by one name", directory) :: others))
          (List.init times Fun.id))

(* A place is another resource's by each of its names: its file there or gone,
   and whether the index is as it was written, rebuilt or kept from before. *)
let taken_by_another_name w =
  let directory, others = by_other_names w "held-by-another" in
  let id, uri, _ = sketch w "asking-by-another-name" in
  let held_there index (what, other) =
    List.concat
      (List.mapi
         (fun way (by, asked) ->
           let file kind = Printf.sprintf "%s-%d-%d.png" kind index way in
           let there = file "there" and gone = file "gone" in
           List.iter
             (fun (name, file) ->
               ignore
                 (A.created w (ada w)
                    (("format", png) :: fields name (by ^ file))
                    strokes
                   : string))
             [ ("There", there); ("Gone", gone) ];
           Sys.remove (A.content_path w (by ^ gone));
           [
             (what ^ ", its file there", asked ^ there);
             (what ^ ", its file gone", asked ^ gone);
           ])
         [ (directory, other); (other, directory) ])
  in
  let asked = List.concat (List.mapi held_there others) in
  let listed () =
    strs
      (sorted
         (Array.to_list (Sys.readdir (A.content_path w (directory ^ ".")))))
  in
  let there = listed () in
  let refused when_ =
    List.iter
      (fun (what, uri) ->
        List.iter
          (fun bytes ->
            holds_http_error
              (Printf.sprintf "%s, %s" what when_)
              "representation-place-taken"
              [ ("uri", uri) ]
              (A.add w (ada w) id (stated uri) bytes))
          [ strokes; "other strokes" ])
      asked
  in
  refused "as recorded";
  A.restart w;
  refused "the index rebuilt";
  A.without_a_rebuild w (fun () -> refused "the index kept");
  Check.equal "what is in the directory" there (listed ());
  Check.equal "the resource's representations"
    (`List [ display uri ])
    (representations w id)

(* Two names that differ in case, or in how an accent is written, are one place
   where the disk says so, and two where it does not, whatever another disk would
   say. *)
let named_alike w =
  let at name = Printf.sprintf "file://sketches/%s.drawing" name in
  List.iter
    (fun (pair, first, second) ->
      let one, _, _ = sketch w (pair ^ "-one") in
      let other, _, _ = sketch w (pair ^ "-other") in
      let brought =
        [ (at ("both" ^ first), strokes); (at ("both" ^ second), "others") ]
      in
      answered "the first added"
        (stated (at first))
        strokes
        (A.add w (ada w) one (stated (at first)) strokes);
      let again = A.add w (ada w) other (stated (at second)) strokes in
      let before = recorded_resources w in
      let whole =
        A.upload w
          ~further:(List.map (fun (uri, bytes) -> (stated uri, bytes)) brought)
          (ada w)
          (("format", png)
          :: fields "Both" (Printf.sprintf "file://sketches/%s-both.png" pair))
          picture
      in
      if takes_for_one w first second then (
        holds_http_error ("the second, " ^ pair) "representation-place-taken"
          [ ("uri", at second) ]
          again;
        holds_http_error
          ("an upload that brings both, " ^ pair)
          "upload-place-taken"
          [ ("uri", at ("both" ^ second)) ]
          whole;
        Check.equal "the resources recorded" before (recorded_resources w))
      else (
        answered ("the second, " ^ pair) (stated (at second)) strokes again;
        at_its_place w one (at first) strokes;
        at_its_place w other (at second) strokes;
        let id = A.recorded_id whole in
        List.iter (fun (uri, bytes) -> at_its_place w id uri bytes) brought))
    [
      ("in-capitals", "letters", "LETTERS");
      ("accented", "caf\u{e9}", "cafe\u{301}");
      ( "in-cyrillic-capitals",
        "\u{44d}\u{441}\u{43a}\u{438}\u{437}",
        "\u{42d}\u{421}\u{41a}\u{418}\u{417}" );
    ]

let refused w =
  let id, uri, beside = sketch w "refused" in
  let other, others, _ = sketch w "anothers" in
  let by = ada w in
  let source = stated beside in
  let post headers parts =
    let kind, body = Call.multipart parts in
    A.http w ~route:"/resources/{id}/representations" ~body
      ~headers:(("content-type", kind) :: headers)
      "POST"
      (A.resource_path id "/representations")
  in
  let parts = A.text_parts source @ [ A.file_part "file" strokes ] in
  holds_http_error "unattributed" "representation-unattributed" []
    (post [ ("Idempotency-Key", Fresh.uuid ()) ] parts);
  naming "unkeyed" "Idempotency-Key" (post [ ("Xynolog-Principal", by) ] parts);
  holds_http_error "not multipart" "representation-not-multipart" []
    (A.http w ~route:"/resources/{id}/representations"
       ~json:(`Assoc (List.map (fun (name, value) -> (name, str value)) source))
       ~headers:
         [ ("Xynolog-Principal", by); ("Idempotency-Key", Fresh.uuid ()) ]
       "POST"
       (A.resource_path id "/representations"));
  List.iter
    (fun (what, fields) ->
      naming what "file"
        (post
           [ ("Xynolog-Principal", by); ("Idempotency-Key", Fresh.uuid ()) ]
           (A.text_parts fields)))
    [
      ("without a file", source);
      ("a file with no filename", ("file", strokes) :: source);
    ];
  List.iter
    (fun missing ->
      naming ("without " ^ missing) missing
        (A.add w by id (List.remove_assoc missing source) strokes))
    [ "format"; "rel"; "storageUri" ];
  (* A resource has the display it was created with, and no other; and no
     upload adds an anchored text. *)
  List.iter
    (fun (what, rel) ->
      naming what "rel" (A.add w by id (stated ~rel beside) strokes))
    never_added;
  let unknown = "application/x-not-a-thing" in
  holds_http_error "an unknown media type" "representation-unsupported-media"
    [ ("type", unknown) ]
    (A.add w by id (stated ~format:unknown beside) strokes);
  holds_unnameable w (fun uri refusal ->
      holds_http_error uri "representation-place-invalid"
        [ ("refusal", refusal) ]
        (A.add w by id (stated uri) strokes));
  (* An addition replaces no file: not one the record holds, by whatever URI
     its place is named, nor one of the working tree's that it does not. *)
  let untracked = "file://sketches/refused-untracked.drawing" in
  A.write w untracked "somebody's own file";
  let unfollowed = "file://sketches/refused-unfollowed.drawing" in
  Unix.symlink "nothing-is-here" (A.content_path w unfollowed);
  let inside_it = unfollowed ^ "/strokes.drawing" in
  let there = sketches w in
  List.iter
    (fun uri ->
      naming
        ~status:(http_status "representation-refused")
        "a file that cannot be stored" uri
        (A.add w by id (stated uri) strokes))
    unstorable;
  List.iter
    (fun (what, uri) ->
      holds_http_error what "representation-place-taken"
        [ ("uri", uri) ]
        (A.add w by id (stated uri) strokes))
    ([
       ("the display's own place", uri);
       ("another resource's place", others);
       ("the place of a file the record does not hold", untracked);
       ("the place of a directory", "file://sketches");
       ("a place inside a file", others ^ "/strokes.drawing");
       ("the place of a link to nothing", unfollowed);
     ]
    @ List.map
        (fun spelled ->
          ("another resource's place, spelled otherwise", spelled others))
        other_spellings
    @ [ ("a place inside a link to nothing", inside_it) ]);
  Check.equal "what is in the directory" there (sketches w);
  List.iter (absent w) (unfollowed :: inside_it :: unstorable);
  List.iter
    (fun (uri, bytes) ->
      Check.equal ("the bytes at " ^ uri) (str bytes)
        (str (A.read_file (A.content_path w uri))))
    [ (others, picture); (untracked, "somebody's own file") ];
  (* Nor is another resource's file taken for one nobody holds, when its
     bytes are the ones added and either spells its place otherwise. *)
  let strokes_at name spelled =
    let _, uri = places name in
    ignore
      (A.created w by (("format", drawing) :: fields name (spelled uri)) strokes
        : string);
    uri
  in
  let the_same = strokes_at "the-same-bytes" Fun.id in
  List.iter
    (fun (what, uri) ->
      holds_http_error what "representation-place-taken"
        [ ("uri", uri) ]
        (A.add w by id (stated uri) strokes))
    (( "the same bytes, which the record spells otherwise",
       strokes_at "the-same-bytes-again" spelled_otherwise )
    :: List.map
         (fun spelled ->
           ( "the same bytes, another resource's, spelled otherwise",
             spelled the_same ))
         other_spellings);
  List.iter
    (fun (what, id) ->
      holds_http_error what "representation-no-resource" []
        (A.add w by id source strokes))
    [
      ("a resource not held", String.make 32 'd');
      ("an id that is not one", "not an id");
    ];
  absent w beside;
  Check.equal "the display's bytes" (str picture)
    (str (A.read_file (A.content_path w uri)));
  List.iter
    (fun id ->
      Check.equal "the resource's events" (strs [ "yield:created" ])
        (types_of (A.stored w (Resource id))))
    [ id; other ]

(* Its caller goes away once all of the upload is sent: one there to be read
   at once, and one whose caller is gone before it is stored. *)
let added_all_the_same w =
  List.iter
    (fun (name, drawn) ->
      let id, uri, beside = sketch w name in
      let source = stated beside in
      A.add_and_leave w (ada w) id source drawn;
      until_viewed w id 2;
      Check.equal "the resource's representations"
        (`List [ display uri; held source drawn ])
        (representations w id);
      none_half_written w beside)
    [ ("a-small-file-left", strokes); ("a-large-file-left", large 'a') ]

(* A file somebody puts at its place while it is being stored is no less theirs
   than one that was there before. When its own is there first, there is nothing
   to say of it. *)
let added_too_late w =
  let id, uri, _ = sketch w "added-too-late" in
  let beside = "file://added-too-late/strokes.drawing" in
  let theirs = "somebody's own drawing" in
  let source = stated beside and drawn = Lazy.force very_large in
  let reply, is_theirs =
    once_it_made
      (Filename.dirname (A.content_path w beside))
      (fun () -> A.add w (ada w) id source drawn)
      (fun () -> put_there w beside theirs)
  in
  if not is_theirs then answered "the addition" source drawn reply
  else (
    holds_http_error "the addition" "representation-place-taken"
      [ ("uri", beside) ]
      reply;
    Check.equal "the bytes of the file put there" (str theirs)
      (str (A.read_file (A.content_path w beside)));
    none_half_written w beside;
    Check.equal "the resource's representations"
      (`List [ display uri ])
      (representations w id))

(* Its caller has gone, and it is still being stored, when the Archivist is
   told to stop. *)
let added_at_a_stop (w : A.t) =
  let id, uri, _ = sketch w "added-at-a-stop" in
  let beside = "file://added-at-a-stop/strokes.drawing" in
  let source = stated beside in
  let drawn = Lazy.force very_large in
  A.add_and_leave w (ada w) id source drawn;
  until_its_directory w beside;
  ignore (Archivist.stop w.archivist : int option);
  A.restart w;
  Check.equal "the resource's representations"
    (`List [ display uri; held source drawn ])
    (representations w id);
  none_half_written w beside;
  staged w beside

(* What a read of a resource's bytes answers. *)
let reads w id what ?checksum media bytes =
  let reply = A.content w ?checksum id in
  Check.equal (what ^ ": its status") (`Int 200) (`Int reply.status);
  Check.equal
    (what ^ ": its content type")
    (str media)
    (header reply "content-type");
  Check.that (what ^ ": its bytes") (reply.text = bytes)

let served w =
  let id, _, beside = sketch w "served" in
  ignore (A.add w (ada w) id (stated beside) strokes : Call.reply);
  let answers = reads w id in
  answers "with no checksum" png picture;
  answers "the display's checksum" ~checksum:(A.sha256 picture) png picture;
  answers "the source's checksum" ~checksum:(A.sha256 strokes) drawing strokes;
  Byte_range.holds "a range of the source" ~media_type:drawing ~bytes:strokes
    (Part (1, 3))
    (A.content w ~checksum:(A.sha256 strokes)
       ~headers:[ ("range", "bytes=1-3") ]
       id);
  List.iter
    (fun (what, checksum) ->
      holds_http_error what "content-no-checksum"
        [ ("id", id); ("checksum", checksum) ]
        (A.content w ~checksum id))
    [
      ("a checksum no representation has", A.sha256 "other bytes");
      ("the checksum in capitals", String.uppercase_ascii (A.sha256 strokes));
      ("what is no checksum", "strokes");
      ("an empty checksum", "");
    ];
  let nowhere = String.make 32 'd' in
  holds_http_error "a resource not held" "content-no-resource"
    [ ("id", nowhere) ]
    (A.content w ~checksum:(A.sha256 strokes) nowhere)

(* New content is the display's: another representation keeps its own, and
   its file is no new content of the resource's. *)
let updated w =
  let id, uri, beside = sketch w "updated" in
  let source = stated beside in
  let editor = A.person w "editor" in
  ignore (A.add w (ada w) id source strokes : Call.reply);
  Check.equal "the refusal of another file's place"
    (str (refusal "update-not-the-display" [ ("uri", beside) ]))
    (str (A.refused editor "yield:update" (new_content id beside strokes)));
  let next = picture ^ ", drawn again" in
  renewed w editor id uri next;
  Check.equal "the resource's representations"
    (`List
       [
         held (stated ~format:png ~rel:"display" uri) next; held source strokes;
       ])
    (representations w id)

(* Who joins ranges names them by a checksum, so as to join no others. *)
let range_of_one_content w =
  let id, uri, _ = sketch w "range-of-one-content" in
  let range_of bytes =
    A.content w ~checksum:(A.sha256 bytes)
      ~headers:[ ("range", "bytes=1-3") ]
      id
  in
  let served what bytes =
    Byte_range.holds what ~media_type:png ~bytes (Part (1, 3)) (range_of bytes)
  in
  served "a range of its content" picture;
  let next = picture ^ ", drawn again" in
  renewed w (A.person w "editor") id uri next;
  holds_http_error "a range of the content it had" "content-no-checksum"
    [ ("id", id); ("checksum", A.sha256 picture) ]
    (range_of picture);
  served "a range of its new content" next

let updated_by_another_spelling w =
  let id, uri, _ = sketch w "updated-by-another-spelling" in
  let editor = A.person w "editor" in
  List.iter
    (fun spelled ->
      let next = picture ^ ", drawn again at " ^ spelled uri in
      renewed ~spelled w editor id uri next;
      Check.equal "the resource's representations"
        (`List [ held (stated ~format:png ~rel:"display" uri) next ])
        (representations w id))
    other_spellings;
  (* A link to its directory gives its place another path, not a spelling of
     its own. *)
  let directory, others = by_other_names w "updated-through-a-link" in
  let by name = name ^ "picture.png" in
  let id =
    A.created w (ada w)
      (("format", png) :: fields "Updated through a link" (by directory))
      picture
  in
  let linked = by (List.assoc "through a link" others) in
  Check.equal "the refusal of its place through a link"
    (str (refusal "update-not-the-display" [ ("uri", linked) ]))
    (str (A.refused editor "yield:update" (new_content id linked picture)))

(* ── Further files, in the upload that makes the resource ───────────── *)

let created_whole w =
  let uri, beside = places "created-whole" in
  let preview = "file://sketches/created-whole-small.png" in
  let small = picture ^ ", small" in
  let source = stated beside
  and smaller = stated ~format:png ~rel:"preview" preview in
  let sent = ("format", png) :: fields "Created whole" uri in
  let further = [ (source, strokes); (smaller, small) ] in
  let key = Fresh.uuid () in
  let id = A.recorded_id (A.upload w ~key ~further (ada w) sent picture) in
  let whole () =
    Check.equal "the resource's representations"
      (`List [ display uri; held source strokes; held smaller small ])
      (representations w id);
    Check.like "the resource's events"
      (`List
         (List.mapi
            (fun index type_ ->
              `Assoc
                [
                  ("type", str type_);
                  ("userId", str (ada w));
                  ("metadata", `Assoc [ ("sequenceNumber", `Int (index + 1)) ]);
                ])
            [
              "yield:created";
              "yield:representation-added";
              "yield:representation-added";
            ]))
      (`List (A.stored w (Resource id)))
  in
  whole ();
  List.iter
    (fun (uri, bytes) -> at_its_place w id uri bytes)
    [ (uri, picture); (beside, strokes); (preview, small) ];
  List.iter (staged w) [ beside; preview ];
  Check.equal "the upload sent again" (str id)
    (str (A.recorded_id (A.upload w ~key ~further (ada w) sent picture)));
  whole ()

let placed_whole w =
  List.iteri
    (fun index spelled ->
      let uri, beside = places (Printf.sprintf "placed-whole-%d" index) in
      let source = stated (spelled beside) in
      let id =
        A.recorded_id
          (A.upload w
             ~further:[ (source, strokes) ]
             (ada w)
             (("format", png) :: fields "Placed whole" uri)
             picture)
      in
      Check.equal "the resource's representations"
        (`List [ display uri; held source strokes ])
        (representations w id);
      at_its_place w id beside strokes)
    other_spellings

(* A key is held to the display alone, so a repeat may bring a file the first
   attempt did not. *)
let completed w =
  let uri, beside = places "completed" in
  let source = stated beside in
  let sent = ("format", png) :: fields "Completed" uri in
  let key = Fresh.uuid () in
  let id = A.recorded_id (A.upload w ~key (ada w) sent picture) in
  (* Its parts the other way round: they come in any order. *)
  let again =
    A.forwarded w ~route:"/resources" ~roles:[] ~key (ada w)
      (List.rev (A.upload_parts ~further:[ (source, strokes) ] sent picture))
      "/resources"
  in
  Check.equal "the upload sent again" (str id) (str (A.recorded_id again));
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id)

(* Its caller goes away once all of the upload is sent, as an addition's
   does. *)
let seen_to_its_end w =
  List.iter
    (fun (name, drawn, small) ->
      let uri, beside = places name in
      let preview = Printf.sprintf "file://sketches/%s-small.png" name in
      let source = stated beside
      and smaller = stated ~format:png ~rel:"preview" preview in
      let before = A.recorded_resources w in
      A.upload_and_leave w
        ~further:[ (source, drawn); (smaller, small) ]
        (ada w)
        (("format", png) :: fields name uri)
        picture;
      let id = made_since w before in
      until_viewed w id 3;
      Check.equal "the resource's representations"
        (`List [ display uri; held source drawn; held smaller small ])
        (representations w id);
      none_half_written w uri)
    [
      ("small-files-left", strokes, picture ^ ", small");
      ("large-files-left", large 'd', large 's');
    ]

(* Its caller has gone, and it is still storing its files, when the Archivist
   is told to stop. *)
let stopped_in_hand (w : A.t) =
  let at name = "file://stopped-in-hand/" ^ name in
  let uri = at "picture.png" in
  let further =
    List.init 8 (fun index ->
        ( stated (at (Printf.sprintf "%d.drawing" index)),
          large (Char.chr (Char.code 'a' + index)) ))
  in
  let before = A.recorded_resources w in
  A.upload_and_leave w ~further (ada w)
    (("format", png) :: fields "Stopped in hand" uri)
    picture;
  until_its_directory w uri;
  let code = Archivist.stop w.archivist in
  A.restart w;
  Check.equal "its exit code" (`Int 0)
    (match code with Some code -> `Int code | None -> `Null);
  Check.equal "the resource's representations"
    (`List
       (display uri
       :: List.map (fun (fields, bytes) -> held fields bytes) further))
    (representations w (made_since w before));
  none_half_written w uri;
  List.iter (staged w)
    (uri :: List.map (fun (fields, _) -> List.assoc "storageUri" fields) further)

(* A crash, played out: the record loses the line of the last file, and
   the very upload is sent again. *)
let crashed_partway (w : A.t) =
  let uri, beside = places "crashed-partway" in
  let source = stated beside in
  let sent = ("format", png) :: fields "Crashed partway" uri in
  let key = Fresh.uuid () in
  let upload () =
    A.recorded_id
      (A.upload w ~key ~further:[ (source, strokes) ] (ada w) sent picture)
  in
  let id = upload () in
  let file = A.stream_dir w (Resource id) // A.first_event_file () in
  let created =
    match String.split_on_char '\n' (A.read_file file) with
    | [ created; _; "" ] -> created
    | lines ->
        failwith
          (Printf.sprintf "the stream's file holds %d lines" (List.length lines))
  in
  ignore (Archivist.stop w.archivist : int option);
  A.write_file file (created ^ "\n");
  A.restart w;
  Check.equal "the representations, one's line lost"
    (`List [ display uri ])
    (representations w id);
  Check.equal "the upload sent again" (str id) (str (upload ()));
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id)

(* A repeat is refused as the upload would be, and before it adds any of its
   files: the resource is left as it was. *)
let completed_too_late w =
  let uri, beside = places "too-late" in
  let sent = ("format", png) :: fields "Too late" uri in
  let key = Fresh.uuid () in
  let id = A.recorded_id (A.upload w ~key (ada w) sent picture) in
  ignore
    (A.created w (ada w)
       (("format", drawing) :: fields "There by then" beside)
       "other strokes"
      : string);
  let preview = "file://sketches/too-late-small.png" in
  let smaller = stated ~format:png ~rel:"preview" preview in
  holds_http_error "the upload sent again" "upload-place-taken"
    [ ("uri", beside) ]
    (A.upload w ~key
       ~further:[ (smaller, picture ^ ", small"); (stated beside, strokes) ]
       (ada w) sent picture);
  absent w preview;
  Check.equal "the resource's representations"
    (`List [ display uri ])
    (representations w id)

(* A resource holds the same bytes once, in the upload that makes it too. A
   file it will not hold has no place to be refused for, and keeps none from a
   later one. *)
let bytes_sent_twice w =
  let _, taken, _ = sketch w "a-place-of-its-own" in
  let uri, beside = places "sent-twice" in
  let _, again = places "sent-twice-again" in
  let source = stated beside in
  let id =
    A.recorded_id
      (A.upload w
         ~further:
           [
             (stated ~format:png ~rel:"preview" taken, picture);
             (stated ~format:png ~rel:"thumbnail" beside, picture);
             (source, strokes);
             (stated ~rel:"other" beside, strokes);
             (stated ~rel:"other" again, strokes);
           ]
         (ada w)
         (("format", png) :: fields "Sent twice" uri)
         picture)
  in
  absent w again;
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id);
  Check.equal "the resource's events"
    (strs [ "yield:created"; "yield:representation-added" ])
    (types_of (A.stored w (Resource id)))

let refused_whole w =
  let _, taken, _ = sketch w "a-place-taken" in
  let untracked = "file://sketches/refused-whole-untracked.drawing" in
  A.write w untracked "somebody's own file";
  let not_replaced = "file://sketches/refused-whole-not-replaced.png" in
  A.write w not_replaced "somebody's own picture";
  let unfollowed = "file://sketches/refused-whole-unfollowed" in
  Unix.symlink "nothing-is-here" (A.content_path w unfollowed);
  let inside_it = unfollowed ^ "/strokes.drawing" in
  let _, beside = places "refused-whole" in
  (* In a directory nothing else is in, so there is none yet. *)
  let around = "file://refused-whole" in
  let uri = around ^ "/picture.png" in
  let apart = "file://refused-apart/strokes.drawing" in
  let sent = ("format", png) :: fields "Refused whole" uri in
  let before = recorded_resources w and there = sketches w in
  let good = (stated beside, strokes) in
  let upload ?(shown = uri) further =
    A.upload w ~further (ada w)
      (("format", png) :: fields "Refused whole" shown)
      picture
  in
  holds_unnameable w (fun uri refusal ->
      let refuses what =
        holds_http_error
          (what ^ " at " ^ uri)
          "upload-place-invalid"
          [ ("refusal", refusal) ]
      in
      refuses "a further file" (upload [ good; (stated uri, strokes) ]);
      (* Before a further file is, for its place. *)
      refuses "a display" (upload ~shown:uri [ good; (stated taken, "others") ]));
  List.iter
    (fun uri ->
      naming
        ~status:(http_status "upload-refused")
        "a file that cannot be stored" uri
        (upload ~shown:not_replaced [ good; (stated uri, "others") ]))
    unstorable;
  (* The display's place is a directory, which no file replaces: found only
     once the good file is stored. *)
  naming
    ~status:(http_status "upload-refused")
    "a display that cannot be stored" "file://sketches"
    (A.upload w
       ~further:[ (stated apart, strokes) ]
       (ada w)
       (("format", png) :: fields "In a directory's place" "file://sketches")
       picture);
  (* A resource the record refuses, once every file is stored: its further
     files are taken out again, and not the one that was there before. *)
  holds_http_error "a resource that is refused" "upload-refused"
    [ ("refusal", refusal ~channel:"yield:create" "uncited-worker" []) ]
    (A.upload w ~roles:(Protocol.worker_roles ())
       ~further:[ good; (stated untracked, "somebody's own file") ]
       (ada w)
       (("format", png)
       :: fields "Refused by the record" "file://refused-by-the-record/it.png")
       picture);
  holds_http_error "a copy that is refused" "upload-refused"
    [ ("refusal", refusal "invalid-token" []) ]
    (A.upload w ~further:[ good ] (ada w)
       ([ ("format", png); ("cloneToken", "nobody-was-given-this-one") ]
       @ fields "Refused as a copy" "file://refused-by-the-record/copy.png")
       picture);
  holds_http_error "a display somebody's file is in the place of"
    "upload-place-taken"
    [ ("uri", taken) ]
    (upload ~shown:not_replaced [ good; (stated taken, "others") ]);
  List.iter
    (fun (what, place, further) ->
      holds_http_error what "upload-place-taken"
        [ ("uri", place) ]
        (upload further))
    ([
       ("another resource's place", taken, [ good; (stated taken, "others") ]);
       ("the display's own place", uri, [ (stated uri, strokes) ]);
       ("one place for two", beside, [ good; (stated beside, "others") ]);
       ( "a place inside the display's",
         uri ^ "/strokes.drawing",
         [ (stated (uri ^ "/strokes.drawing"), strokes) ] );
       ("a place the display's is inside", around, [ (stated around, strokes) ]);
       ( "the place of a file the record does not hold",
         untracked,
         [ good; (stated untracked, "others") ] );
     ]
    @ List.concat_map
        (fun spelled ->
          [
            ( "the display's own place, spelled otherwise",
              spelled uri,
              [ (stated (spelled uri), strokes) ] );
            ( "one place for two, spelled otherwise",
              spelled beside,
              [ good; (stated (spelled beside), "others") ] );
          ])
        other_spellings
    @ [
        ( "a place inside a link to nothing",
          inside_it,
          [ good; (stated inside_it, "others") ] );
      ]);
  let unknown = "application/x-not-a-thing" in
  holds_http_error "an unknown media type" "upload-unsupported-media"
    [ ("type", unknown) ]
    (upload [ (stated ~format:unknown beside, strokes) ]);
  let described fields parts =
    A.forwarded w ~route:"/resources" ~roles:[] ~key:(Fresh.uuid ()) (ada w)
      (A.text_parts (sent @ fields)
      @ A.file_part "file" picture
        :: List.map (A.file_part "representation") parts)
      "/resources"
  in
  let one =
    Yojson.Safe.to_string
      (`List [ `Assoc (List.map (fun (k, v) -> (k, str v)) (stated beside)) ])
  in
  naming "a part that has no filename" "representation"
    (described
       [ ("representationFields", one); ("representation", strokes) ]
       []);
  List.iter
    (fun (what, fields, parts) ->
      naming what "representationFields" (described fields parts))
    ([
       ("a file nothing describes", [], [ strokes ]);
       ("a description of no file", [ ("representationFields", one) ], []);
       ( "one description for two files",
         [ ("representationFields", one) ],
         [ strokes; "others" ] );
       ("what is no JSON", [ ("representationFields", "not json") ], [ strokes ]);
       ( "what is no list",
         [ ("representationFields", {|{"rel":"source"}|}) ],
         [ strokes ] );
     ]
    @ List.map
        (fun (what, rel) ->
          ( what,
            [
              ( "representationFields",
                Yojson.Safe.to_string
                  (`List
                     [
                       `Assoc
                         (List.map
                            (fun (k, v) -> (k, str v))
                            (stated ~rel beside));
                     ]) );
            ],
            [ strokes ] ))
        never_added);
  Check.equal "the resources recorded" before (recorded_resources w);
  Check.equal "what is in the directory" there (sketches w);
  List.iter
    (fun (uri, bytes) ->
      Check.equal ("what was at " ^ uri) (str bytes)
        (str (A.read_file (A.content_path w uri))))
    [
      (untracked, "somebody's own file");
      (not_replaced, "somebody's own picture");
    ];
  List.iter (absent w)
    (uri :: beside :: apart :: unfollowed :: inside_it :: unstorable)

(* Nothing is stored for it, so there is no directory made for it either. *)
let refused_by_another_name w =
  let directory, others = by_other_names w "one-place-for-two" in
  let before = recorded_resources w in
  let upload display further =
    A.upload w
      ~further:(List.map (fun (uri, bytes) -> (stated uri, bytes)) further)
      (ada w)
      (("format", png) :: fields "One place for two" display)
      picture
  in
  List.iter
    (fun (what, other) ->
      List.iter
        (fun (by, again) ->
          List.iter
            (fun (where, shown, beside) ->
              let refused what uri reply =
                holds_http_error what "upload-place-taken"
                  [ ("uri", uri) ]
                  reply
              in
              refused
                (Printf.sprintf "%s the display's, %s" where what)
                (again ^ beside)
                (upload (by ^ shown) [ (again ^ beside, strokes) ]);
              refused
                (Printf.sprintf "%s another further file's, %s" where what)
                (again ^ beside)
                (upload "file://one-place-for-two.png"
                   [ (by ^ shown, "others"); (again ^ beside, strokes) ]))
            [
              ("the place that is", "new/it", "new/it");
              ("a place inside", "new/it", "new/it/strokes");
              ("a place around", "new/it/shown", "new/it");
            ])
        [ (directory, other); (other, directory) ])
    others;
  Check.equal "the resources recorded" before (recorded_resources w);
  Check.equal "what is in the directory" (strs [])
    (strs (Array.to_list (Sys.readdir (A.content_path w (directory ^ ".")))));
  absent w "file://one-place-for-two.png"

(* A place in a directory of [name]'s own, and the same place through a link. *)
let by_two_names w name =
  let directory, others = by_other_names w name in
  let linked = List.assoc "through a link" others in
  (directory ^ "strokes.drawing", linked ^ "strokes.drawing")

(* An upload whose resource the record refuses, once every file is stored. *)
let refused_by_the_record w further =
  let directory = Filename.dirname (fst (List.hd further)) in
  A.upload w ~roles:(Protocol.worker_roles ())
    ~further:(List.map (fun (uri, bytes) -> (stated uri, bytes)) further)
    (ada w)
    (("format", png)
    :: fields "Refused by the record" (directory ^ "/picture.png"))
    picture

(* So many files beside [first] that an upload that brings them after it is
   still storing them once it is there. *)
let many_beside first =
  List.init 400 (fun index ->
      ( Printf.sprintf "%s/%d.drawing" (Filename.dirname first) index,
        Printf.sprintf "drawing %d" index ))

(* Do [meanwhile] while an upload that the record refuses is in hand, the first
   of its further files at [first]. One that is refused before that is seen has
   nothing to wait for. *)
let while_refused w first meanwhile =
  let rest = many_beside first in
  let reply, () =
    once_it_made (A.content_path w first)
      (fun () -> refused_by_the_record w ((first, strokes) :: rest))
      meanwhile
  in
  holds_http_error "the upload" "upload-refused"
    [ ("refusal", refusal ~channel:"yield:create" "uncited-worker" []) ]
    reply;
  List.iter (fun (uri, _) -> absent w uri) rest

(* A file somebody puts in the tree while an upload's are stored is no less
   theirs than one that was there before. When the upload's own is there first,
   there is nothing to say of it. *)
let taken_meanwhile w =
  let first = "file://taken-meanwhile/strokes.drawing" in
  let further = (first, strokes) :: many_beside first in
  let last = fst (List.nth further (List.length further - 1)) in
  let uri = "file://sketches/taken-meanwhile.png" in
  let before = recorded_resources w in
  let theirs = "somebody's own drawing" in
  let reply, is_theirs =
    once_it_made (A.content_path w first)
      (fun () ->
        A.upload w
          ~further:(List.map (fun (uri, bytes) -> (stated uri, bytes)) further)
          (ada w)
          (("format", png) :: fields "Taken meanwhile" uri)
          picture)
      (fun () -> put_there w last theirs)
  in
  if not is_theirs then ignore (A.recorded_id reply : string)
  else (
    holds_http_error "the upload" "upload-place-taken" [ ("uri", last) ] reply;
    Check.equal "the bytes of the file put there" (str theirs)
      (str (A.read_file (A.content_path w last)));
    Check.equal "the resources recorded" before (recorded_resources w);
    List.iter
      (fun (place, _) -> if place <> last then absent w place)
      ((uri, picture) :: further))

(* The other resource's file is stored anew once the refused upload's are taken
   out, whether it is added, shown or brought. The one that is added stays when a
   second upload, refused for its place, brings it too. *)
let refused_beside_another w =
  let id, uri, _ = sketch w "by-another-name" in
  let first, again = by_two_names w "given-to-another" in
  let source = stated again in
  while_refused w first (fun () ->
      answered "the file added by another name of its place" source strokes
        (A.add w (ada w) id source strokes));
  at_its_place w id again strokes;
  holds_http_error "a second upload that brings it" "upload-place-taken"
    [ ("uri", first) ]
    (refused_by_the_record w [ (first, strokes) ]);
  at_its_place w id again strokes;
  Check.equal "the resource's representations"
    (`List [ display uri; held source strokes ])
    (representations w id);
  List.iter
    (fun (name, bytes, upload) ->
      let first, again = by_two_names w name in
      let made = ref None in
      while_refused w first (fun () ->
          made := Some (A.recorded_id (upload again)));
      at_its_place w (Option.get !made) again bytes)
    [
      ( "shown-by-another",
        picture,
        fun again ->
          A.upload w (ada w)
            (("format", png) :: fields "Shown there" again)
            picture );
      ( "brought-by-another",
        strokes,
        fun again ->
          A.upload w
            ~further:[ (stated again, strokes) ]
            (ada w)
            (("format", png)
            :: fields "Brought there" "file://sketches/brought-by-another.png")
            picture );
    ]

(* What a command says of [strokes], a file that is at [uri] already. *)
let already_at uri =
  [
    ("name", str "Already there");
    ("storageUri", str uri);
    ("contentChecksum", str (A.sha256 strokes));
    ("byteSize", `Int (String.length strokes));
    ("format", str drawing);
  ]

(* The file is the refused upload's alone, so once it is taken out there is none
   to record. *)
let refused_before_a_command w =
  let editor = A.person w "editor" in
  let first, again = by_two_names w "taken-out" in
  let before = recorded_resources w in
  while_refused w first (fun () ->
      ignore
        (A.refused editor "yield:create" (`Assoc (already_at again)) : string));
  Check.equal "the resources recorded" before (recorded_resources w);
  List.iter (absent w) [ first; again ]

(* What is storing a file when such an upload arrives has recorded it by the
   time the upload is answered, wherever its own files go. A file that is in the
   record before the upload is sent has nothing to say of that. *)
let waits_for_what_is_at_work w =
  let drawn = Lazy.force very_large in
  let id, _, _ = sketch w "at-work-already" in
  List.iter
    (fun (name, take) ->
      let stored = Printf.sprintf "file://%s/strokes.drawing" name in
      let uri, beside = places name in
      let reply, recorded =
        once_it_made
          (Filename.dirname (A.content_path w stored))
          (fun () -> take stored)
          (fun () ->
            ignore
              (A.recorded_id
                 (A.upload w
                    ~further:[ (stated beside, strokes) ]
                    (ada w)
                    (("format", png) :: fields name uri)
                    picture)
                : string);
            A.storage_uri_entry w stored <> None)
      in
      Check.equal (name ^ ": its status") (`Int 200) (`Int reply.Call.status);
      Check.that
        (name ^ ": the file was in the record once the upload was answered")
        recorded)
    [
      ("after-an-addition", fun uri -> A.add w (ada w) id (stated uri) drawn);
      ( "after-an-upload",
        fun uri ->
          A.upload w (ada w)
            (("format", drawing) :: fields "At work already" uri)
            drawn );
    ]

(* Of the files at [uris] that an upload stored and was refused, none is left once
   [what], sent while it was at work, is answered. *)
let taken_out w what uris =
  Check.equal
    (what ^ ": the refused upload's files, once it is answered")
    (strs [])
    (strs
       (List.filter (fun uri -> Sys.file_exists (A.content_path w uri)) uris))

(* Whatever takes a file into the record once such an upload is at work waits
   for it, wherever its own file goes: when it is answered, the refused upload's
   further files are taken out. *)
let waited_for_everywhere w =
  let editor = A.person w "editor" in
  let id, shown, beside = sketch w "waits-elsewhere" in
  let asked channel payload =
    ignore (A.ask editor channel (`Assoc payload) : Yojson.Safe.t)
  in
  (* A file in the working tree already, for a command to take from there. *)
  let there uri =
    A.write w uri strokes;
    already_at uri
  in
  let created = there "file://sketches/created-elsewhere.drawing" in
  let persisted = there "file://sketches/persisted-elsewhere.drawing" in
  let copied = there "file://sketches/copied-elsewhere.drawing" in
  let issued = A.ask editor "yield:clone-token-requested" (on id) in
  List.iter
    (fun (name, take) ->
      let first = Printf.sprintf "file://%s/strokes.drawing" name in
      while_refused w first (fun () ->
          take ();
          taken_out w name (first :: List.map fst (many_beside first))))
    [
      ( "before-an-addition",
        fun () ->
          answered "the addition" (stated beside) strokes
            (A.add w (ada w) id (stated beside) strokes) );
      ( "before-an-upload",
        fun () ->
          ignore
            (A.created w (ada w)
               (("format", png)
               :: fields "Elsewhere" "file://sketches/shown-elsewhere.png")
               picture
              : string) );
      ( "before-an-upload-with-further-files",
        fun () ->
          let brought = "file://sketches/brought-elsewhere.drawing" in
          ignore
            (A.recorded_id
               (A.upload w
                  ~further:[ (stated brought, strokes) ]
                  (ada w)
                  (("format", png)
                  :: fields "Elsewhere"
                       "file://sketches/shown-elsewhere-too.png")
                  picture)
              : string) );
      ("before-a-create", fun () -> asked "yield:create" created);
      ( "before-an-update",
        fun () -> renewed w editor id shown "the picture again" );
      ( "before-a-clone-persist",
        fun () ->
          asked "yield:clone-persist" (("parentResourceId", str id) :: persisted)
      );
      ( "before-a-clone-create",
        fun () ->
          asked "yield:clone-create"
            (("token", Check.at issued [ "token" ]) :: copied) );
    ]

(* An upload sent again for files its resource lacks is waited for as well, and
   takes out those it has stored when a later one cannot be. *)
let refused_when_sent_again w =
  let uri, _ = places "refused-when-sent-again" in
  let other, _, elsewhere = sketch w "added-elsewhere" in
  let first = "file://sent-again/strokes.drawing" in
  (* In a directory that is not there, only storing it shows that its name is
     too long. *)
  let unstorable = "file://sent-again-later/" ^ String.make 300 'x' in
  let further = (first, strokes) :: many_beside first in
  let key = Fresh.uuid () in
  let upload further =
    A.upload w ~key
      ~further:(List.map (fun (uri, bytes) -> (stated uri, bytes)) further)
      (ada w)
      (("format", png) :: fields "Sent again" uri)
      picture
  in
  let id = A.recorded_id (upload []) in
  let reply, () =
    once_it_made (A.content_path w first)
      (fun () -> upload (further @ [ (unstorable, "others") ]))
      (fun () ->
        answered "the addition" (stated elsewhere) strokes
          (A.add w (ada w) other (stated elsewhere) strokes);
        taken_out w "an addition elsewhere" (List.map fst further))
  in
  naming
    ~status:(http_status "upload-refused")
    "the upload sent again" unstorable reply;
  List.iter (fun (uri, _) -> absent w uri) further;
  Check.equal "the resource's events" (strs [ "yield:created" ])
    (types_of (A.stored w (Resource id)))

let cloned w =
  let source, _, beside = sketch w "cloned" in
  ignore (A.add w (ada w) source (stated beside) strokes : Call.reply);
  let owner = A.person w "owner" in
  let token =
    A.string_member "token"
      (A.ask owner "yield:clone-token-requested" (on source))
  in
  let uri, beside = places "the-clone" in
  let traced = stated ~format:"image/svg+xml" beside in
  let clone =
    A.recorded_id
      (A.upload w
         ~further:[ (traced, "<svg/>") ]
         owner.did
         ([ ("format", png); ("cloneToken", token) ] @ fields "The clone" uri)
         picture)
  in
  Check.equal "the clone's events"
    (strs [ "yield:cloned"; "yield:representation-added" ])
    (types_of (A.stored w (Resource clone)));
  Check.equal "the clone's representations"
    (`List [ display uri; held traced "<svg/>" ])
    (representations w clone)

(* ── What no command records yet, read from the log ─────────────────── *)

(* Write events of [id], each its type and its payload, at the end of its
   stream while the Archivist is stopped, and start it again. *)
let recorded_by_hand (w : A.t) id events =
  let next = List.length (A.stored w (Resource id)) + 1 in
  let file = A.stream_dir w (Resource id) // A.first_event_file () in
  ignore (Archivist.stop w.archivist : int option);
  Out_channel.with_open_gen [ Open_append; Open_binary ] 0o644 file (fun out ->
      List.iteri
        (fun index (type_, payload) ->
          output_string out
            (Yojson.Safe.to_string
               (`Assoc
                  [
                    ("type", str type_);
                    ("resourceId", str id);
                    ("userId", str (ada w));
                    ("version", `Int 1);
                    ("payload", `Assoc payload);
                    ("id", str (Fresh.uuid ()));
                    ("timestamp", str "2026-02-02T02:02:02.002Z");
                    ( "metadata",
                      `Assoc [ ("sequenceNumber", `Int (next + index)) ] );
                  ])
            ^ "\n"))
        events);
  A.restart w

(* The display is told by its role, not by where it is in the list, and
   nothing is read in place of one that is not there. *)
let told_by_its_role w =
  let id, uri, beside = sketch w "told-by-its-role" in
  let source = stated beside in
  let editor = A.person w "editor" in
  ignore (A.add w (ada w) id source strokes : Call.reply);
  recorded_by_hand w id
    [
      ("yield:representation-removed", [ ("checksum", str (A.sha256 picture)) ]);
    ];
  Check.equal "the representations, the display removed"
    (`List [ held source strokes ])
    (representations w id);
  holds_http_error "the bytes of a resource with no display"
    "content-no-representation"
    [ ("id", id) ]
    (A.content w id);
  reads w id "the source's checksum" ~checksum:(A.sha256 strokes) drawing
    strokes;
  Check.equal "the refusal of new content for no display"
    (str (refusal "update-not-the-display" [ ("uri", uri) ]))
    (str (A.refused editor "yield:update" (new_content id uri picture)));
  Check.equal "its anchored text"
    (`Assoc [ ("kind", str "unknown") ])
    (A.anchored_text w id);
  Check.equal "the refusal of an annotation on it"
    (str (refusal "resource-not-found" []))
    (str
       (A.refused editor "mark:create-request"
          (`Assoc
             [ ("resourceId", str id); ("request", highlight id "a sketch" 0) ])));
  Check.equal "the refusal of a token to copy it"
    (str (refusal "clone-content-not-found" []))
    (str (A.refused editor "yield:clone-token-requested" (on id)));
  recorded_by_hand w id
    [ ("yield:representation-added", [ ("representation", display uri) ]) ];
  Check.equal "the representations, the display last"
    (`List [ held source strokes; display uri ])
    (representations w id);
  reads w id "with no checksum" png picture;
  let next = picture ^ ", drawn again" in
  renewed w editor id uri next;
  Check.equal "the representations, the display given new content"
    (`List
       [
         held source strokes; held (stated ~format:png ~rel:"display" uri) next;
       ])
    (representations w id);
  reads w id "the new content" png next;
  renewed w editor id uri strokes;
  reads w id "the checksum the display and the source have"
    ~checksum:(A.sha256 strokes) png strokes

let moved w =
  let id, uri, beside = sketch w "moved" in
  ignore (A.add w (ada w) id (stated beside) strokes : Call.reply);
  let filed = "file://sketches/filed/moved.drawing"
  and shown = "file://sketches/filed/moved.png" in
  let move from to_ =
    ("yield:moved", [ ("fromUri", str from); ("toUri", str to_) ])
  in
  recorded_by_hand w id [ move beside filed ];
  Check.equal "the representations, the source moved"
    (`List [ display uri; held (stated filed) strokes ])
    (representations w id);
  recorded_by_hand w id [ move uri shown ];
  Check.equal "the representations, the display moved"
    (`List [ display shown; held (stated filed) strokes ])
    (representations w id);
  List.iter
    (fun uri ->
      Check.that
        ("no storage-uri entry for " ^ uri)
        (A.storage_uri_entry w uri = None))
    [ uri; beside ];
  List.iter
    (fun uri ->
      Check.equal
        ("the storage-uri entry for " ^ uri)
        (uri_entry uri id)
        (present uri (A.storage_uri_entry w uri)))
    [ shown; filed ]

(* Two resources have been at one place, and the one that was there first
   leaves it: the place is still the other's. *)
let left_to_another w =
  let first, uri, _ = sketch w "left" in
  let second =
    A.created w (ada w)
      (("format", png) :: fields "Left to another" uri)
      "another picture"
  in
  Check.equal "the storage-uri entry" (uri_entry uri second)
    (present uri (A.storage_uri_entry w uri));
  let elsewhere = "file://sketches/left/first.png" in
  recorded_by_hand w first
    [ ("yield:moved", [ ("fromUri", str uri); ("toUri", str elsewhere) ]) ];
  Check.equal "the entry for the place it left" (uri_entry uri second)
    (present uri (A.storage_uri_entry w uri));
  Check.equal "the entry for the place it moved to"
    (uri_entry elsewhere first)
    (present elsewhere (A.storage_uri_entry w elsewhere))

let removed w =
  let id, uri, beside = sketch w "removed" in
  let source = stated beside in
  ignore (A.add w (ada w) id source strokes : Call.reply);
  let elsewhere = "file://sketches/removed-elsewhere.drawing" in
  (* An addition of bytes the resource holds changes neither the view nor the
     index. *)
  recorded_by_hand w id
    [
      ( "yield:representation-added",
        [ ("representation", held (stated elsewhere) strokes) ] );
    ];
  Check.equal "the representations, the same bytes added again"
    (`List [ display uri; held source strokes ])
    (representations w id);
  Check.that "no storage-uri entry for the second place"
    (A.storage_uri_entry w elsewhere = None);
  recorded_by_hand w id
    [
      ("yield:representation-removed", [ ("checksum", str (A.sha256 strokes)) ]);
    ];
  Check.equal "the representations, the source removed"
    (`List [ display uri ])
    (representations w id);
  Check.that "no storage-uri entry for the file removed"
    (A.storage_uri_entry w beside = None);
  Check.equal "the display's storage-uri entry" (uri_entry uri id)
    (present uri (A.storage_uri_entry w uri))

let tests implementations =
  with_archivist implementations "a representation"
    [
      case
        "is added to a resource beside its display: stored, recorded, indexed \
         and published"
        added;
      case
        "goes to the place its URI names, however the URI spells it: stored, \
         recorded, indexed and staged"
        placed;
      case
        "has one storage-uri entry, by its path's one URI, however its own \
         spells it"
        one_entry;
      case
        "sent through a link to its directory, as the display may be too, is \
         staged by the directory's own name"
        staged_by_its_own_name;
      case
        "is tracked in its directory's listing, the display or another, \
         however its URI spells its place"
        listed;
      case "keeps the language its upload states" with_a_language;
      case
        "whose bytes the resource holds is answered with the one that holds \
         them, and nothing is stored or recorded"
        already_held;
      case
        "whose bytes are at its place already, and not in the record, is \
         recorded"
        stored_and_not_recorded;
      case
        "is recorded at a link to a file another resource holds: the link is a \
         place of its own"
        at_a_link_to_anothers;
      case "is added though its sender goes away before the answer"
        added_all_the_same;
      case "is added though the Archivist is told to stop, its sender gone"
        added_at_a_stop;
      case
        "is refused, and replaces nothing, for a file somebody put at its \
         place while it was stored"
        added_too_late;
      case "added twice at once is recorded once" at_once;
      case
        "added at one place for two resources at once is added to one, and \
         refused to the other, of the same bytes too"
        one_place_at_once;
      case
        "is refused the place of a file another resource holds by another name \
         of it, the file there or gone, and after a restart"
        taken_by_another_name;
      case
        "goes to a place of its own when its name differs from another's in \
         case, or in how an accent is written, unless the disk ignores that"
        named_alike;
      case "that cannot be added is refused, and nothing is stored or recorded"
        refused;
      case
        "is read by its checksum, and the display with none; a checksum the \
         resource has no representation of is 404"
        served;
      case
        "keeps its bytes when the display is given new content, and is no new \
         content of the resource's"
        updated;
      case
        "that is the display, once given new content, is no longer named by \
         the checksum of the old, for a range either"
        range_of_one_content;
      case
        "that is the display is given new content at its place, however the \
         command's URI spells it, and is refused it by another name of that \
         place"
        updated_by_another_spelling;
      case
        "is the display by its role, wherever it is among them, and with none \
         the resource has no content"
        told_by_its_role;
      case "moves by the place it was in, whichever it is" moved;
      case "that moves leaves its place to a resource that is there by then"
        left_to_another;
      case "is removed by its checksum, and its storage-uri entry with it"
        removed;
    ]
  @ with_archivist implementations "an upload with further files"
      [
        case
          "makes a resource that holds them all, each recorded after it, and \
           sent again adds nothing"
          created_whole;
        case "puts each at the place its URI names, however the URI spells it"
          placed_whole;
        case "sent again with a file its resource lacks adds it" completed;
        case "is recorded whole though its caller goes away before the answer"
          seen_to_its_end;
        case
          "is recorded whole though the Archivist is told to stop, its caller \
           gone"
          stopped_in_hand;
        case "sent again adds a file a crash kept from being recorded"
          crashed_partway;
        case
          "sent again is refused, and adds nothing, when a file's place has \
           been taken since"
          completed_too_late;
        case "holds once the bytes it brings twice" bytes_sent_twice;
        case "is refused whole for a file that cannot be added" refused_whole;
        case
          "is refused whole, and makes no directory, when two of its files go \
           to one place, or one inside the other, by two names"
          refused_by_another_name;
        case
          "makes a clone that holds the files it brings, and not its source's"
          cloned;
        case
          "is refused whole, and replaces nothing, for a file somebody put at \
           one of its places while it was stored"
          taken_meanwhile;
        case
          "leaves another resource the file it was given meanwhile, by another \
           name of its place, when it is refused"
          refused_beside_another;
        case
          "gives no resource a file it takes out again, when it is refused, by \
           another name of its place"
          refused_before_a_command;
        case
          "waits for a file that is being stored when it arrives, wherever its \
           own go"
          waits_for_what_is_at_work;
        case
          "is waited for until it is refused and its files are taken out, by \
           whatever takes a file into the record, wherever that file goes"
          waited_for_everywhere;
        case
          "sent again is waited for too, and takes out the files it stored \
           when a later one cannot be"
          refused_when_sent_again;
      ]
