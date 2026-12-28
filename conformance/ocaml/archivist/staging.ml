(* Staging (ARCHIVIST.md § Staging): what reaches the git index, within the
   bound the document sets, and that a knowledge base that does not sync git
   runs none. *)

open Xynolog_conformance
open Support
open Case

let content_of w uri = A.in_tree w (A.content_path w uri)

(* The first file of a stream's log. *)
let log_of w stream =
  A.in_tree w (A.stream_dir w stream // A.first_event_file ())

let new_resource (w : A.t) =
  let started = Run.steady () in
  let uri = "file://staged/new.md" in
  let id =
    A.created w (World.person_did w.world "ada") (fields "Staged" uri) "new\n"
  in
  let content = content_of w uri and log = log_of w (Resource id) in
  A.until_indexed w content;
  A.until_indexed w log;
  Check.that "staged within the bound"
    (Run.steady () -. started < A.max_wait w +. 5.0);
  List.iter
    (fun path -> Check.that (path ^ " is staged") (List.mem path (A.staged w)))
    [ content; log ]

let every_kind w =
  A.until_indexed w (log_of w Vocabulary);
  let namer = writes_called w ~called:"The Namer" "namer" "Staged" in
  A.until_indexed w (log_of w (Principal namer))

(* What is beside a stream's events may be half written: a text of the
   resource's, or a message of the conversation's. The index is held until such
   a file is there, so it is there when the new stream is staged. *)
let not_beside_a_log (w : A.t) =
  let ada = World.person_did w.world "ada" in
  let release = A.hold_git_index w.dirs.root in
  let begun =
    Fun.protect ~finally:release (fun () ->
        let id =
          A.created w ada (fields "Begun" "file://staged/begun.md") "begun\n"
        in
        let conversation = Conversations.fresh () in
        ignore
          (Conversations.said w conversation "q"
             (Conversing.message "Begun")
             "begun\n"
            : string);
        List.map
          (fun stream ->
            let half = A.stream_dir w stream // "half-written" in
            A.write_file half "half";
            (stream, A.in_tree w half))
          [ A.Resource id; A.Conversation conversation ])
  in
  List.iter
    (fun (stream, half) ->
      A.until_indexed w (log_of w stream);
      Check.that (half ^ " is not staged") (not (List.mem half (A.indexed w)));
      Sys.remove (w.dirs.root // half))
    begun

(* Wait until the index holds a stream's log as it is on disk. *)
let until_log_indexed (w : A.t) stream =
  let log = log_of w stream in
  Run.eventually
    ("the index to hold " ^ log ^ " as it is on disk")
    (A.max_wait w +. 5.0)
    (fun () ->
      if
        List.mem log (A.indexed w)
        && A.git w [ "show"; ":" ^ log ] = A.read_file (w.dirs.root // log)
      then Some ()
      else None)

let later_events (w : A.t) =
  let editor = A.person w "editor" in
  let id =
    A.created w editor.did
      (fields "Appended" "file://staged/appended.md")
      "appended\n"
  in
  ignore (A.ask editor "mark:archive" (on id) : Yojson.Safe.t);
  ignore (A.ask editor "mark:unarchive" (on id) : Yojson.Safe.t);
  until_log_indexed w (Resource id);
  Check.equal "the events on disk" (`Int 3)
    (`Int
       (List.length
          (List.filter
             (fun l -> l <> "")
             (String.split_on_char '\n'
                (A.read_file (w.dirs.root // log_of w (Resource id)))))))

let updated w =
  let editor = A.person w "editor" in
  let uri = "file://staged/edited.md" in
  let id = A.created w editor.did (fields "Edited" uri) "first\n" in
  let content = content_of w uri in
  A.until_indexed w content;
  let second = "second\n" in
  renewed w editor id uri second;
  Run.eventually "the index to hold the new content"
    (A.max_wait w +. 5.0)
    (fun () ->
      if A.git w [ "show"; ":" ^ content ] = second then Some () else None)

(* git takes a path with any of these in it for a pattern, unless it is told
   otherwise: some versions always, and others once no file has that very
   name. *)
let not_a_pattern (w : A.t) =
  let editor = A.person w "editor" in
  let matched = "file://patterns/ab.md" in
  A.write w matched "a person's own\n";
  let named =
    List.map
      (fun name ->
        let uri = "file://patterns/" ^ name in
        (A.created w editor.did (fields "Named so" uri) "first\n", uri))
      [ "a*.md"; "a?.md"; "a[bc].md" ]
  in
  let paths = List.map (fun (_, uri) -> content_of w uri) named in
  let alone when_ =
    Check.that
      ("the file that each name would match is not staged, with " ^ when_)
      (not (List.mem (content_of w matched) (A.indexed w)))
  in
  List.iter (A.until_indexed w) paths;
  alone "the files there";
  let release = A.hold_git_index w.dirs.root in
  Fun.protect ~finally:release (fun () ->
      List.iter
        (fun (id, uri) ->
          renewed w editor id uri "second\n";
          Sys.remove (A.content_path w uri))
        named);
  Run.eventually "the index to hold none of the files that are gone"
    (A.max_wait w +. 5.0)
    (fun () ->
      let indexed = A.indexed w in
      if List.exists (fun path -> List.mem path indexed) paths then None
      else Some ());
  alone "the files gone"

let archived w =
  let owner = A.person w "owner" in
  let uri = "file://staged/archived.md" in
  let id = A.created w owner.did (fields "Archived" uri) "archived\n" in
  let other =
    A.created w owner.did (fields "Beside" "file://staged/beside.md") "beside\n"
  in
  let paths = [ content_of w uri; log_of w (Resource other) ] in
  List.iter (A.until_indexed w) paths;
  List.iter
    (fun path ->
      List.iter
        (fun keeping ->
          ignore
            (A.ask owner "mark:archive"
               (`Assoc
                  (("resourceId", str id)
                  :: ("storageUri", str ("file://" ^ path))
                  :: keeping))
              : Yojson.Safe.t);
          ignore (A.ask owner "mark:unarchive" (on id) : Yojson.Safe.t))
        [ []; [ ("keepFile", `Bool true) ] ])
    paths;
  (* Once the last event is in the index, so is any change an archive made to
     it. *)
  until_log_indexed w (Resource id);
  let indexed = A.indexed w in
  List.iter
    (fun path ->
      Check.that (path ^ " is still in the index") (List.mem path indexed))
    paths

let branch w =
  let reader = A.person w "reader" in
  let git args = ignore (A.git_by_hand w.dirs.root args : string) in
  let named () =
    Check.at (A.ask reader "browse:kb-requested" (`Assoc [])) [ "gitBranch" ]
  in
  git [ "commit"; "--quiet"; "--allow-empty"; "-m"; "a first commit" ];
  git [ "checkout"; "--quiet"; "-b"; "a-branch-of-its-own" ];
  Check.equal "the branch named" (str "a-branch-of-its-own") (named ());
  git [ "checkout"; "--quiet"; "-b"; "another" ];
  Check.equal "the branch named next" (str "another") (named ())

let degraded (w : A.t) =
  let editor = A.person w "editor" in
  let uri = "file://staged/degraded.md" in
  let release = A.hold_git_index w.dirs.root in
  Fun.protect ~finally:release (fun () ->
      let id = A.created w editor.did (fields "Degraded" uri) "degraded\n" in
      ignore (A.ask editor "mark:archive" (on id) : Yojson.Safe.t);
      Check.equal "the events recorded"
        (`List [ str "yield:created"; str "mark:archived" ])
        (types_of (A.stored w (Resource id)));
      Check.equal "its health's status" (`Int 200)
        (`Int (A.http w ~anonymous:true ~route:"/health" "GET" "/health").status));
  (* Held back by the lock, the changes are staged once it is gone. *)
  A.until_indexed w (content_of w uri)

(* git adds nothing of a command with a path in it that it refuses. The index is
   held until every one is waiting, so they are given to git together. *)
let one_refused (w : A.t) =
  let editor = A.person w "editor" in
  let uri name = Printf.sprintf "file://together/%s.md" name in
  let gone = uri "gone" and others = List.map uri [ "a"; "b"; "y"; "z" ] in
  let release = A.hold_git_index w.dirs.root in
  Fun.protect ~finally:release (fun () ->
      List.iter
        (fun uri ->
          ignore
            (A.created w editor.did (fields "Together" uri) "together\n"
              : string))
        (gone :: others);
      Sys.remove (A.content_path w gone));
  List.iter (fun uri -> A.until_indexed w (content_of w uri)) others;
  Check.that "the file that is gone is not in the index"
    (not (List.mem (content_of w gone) (A.indexed w)));
  logs_naming w (content_of w gone)

let unsynced (w : A.t) =
  let owner = A.person w "owner" in
  let uri = "file://unstaged/plain.md" in
  let id = A.created w owner.did (fields "Plain" uri) "plain\n" in
  renewed w owner id uri "plain, edited\n";
  Check.that "the knowledge base names no branch"
    (Protocol.at (A.ask owner "browse:kb-requested" (`Assoc [])) [ "gitBranch" ]
    = None);
  ignore
    (A.ask owner "mark:archive"
       (`Assoc [ ("resourceId", str id); ("storageUri", str uri) ])
      : Yojson.Safe.t);
  Check.that "the archived file is still there"
    (Sys.file_exists (A.content_path w uri));
  Check.equal "the events recorded"
    (`List [ str "yield:created"; str "yield:updated"; str "mark:archived" ])
    (types_of (A.stored w (Resource id)));
  Run.sleep (A.max_wait w +. 0.5);
  Check.equal "the runs of git" (`List []) (strs (A.git_runs w));
  Check.that "the tree is no checkout"
    (not (Sys.file_exists (w.dirs.root // ".git")))

let tests implementations =
  with_archivist implementations
    ~staging:[ ("flushMs", 100); ("maxWaitMs", 1_000) ]
    "staging, in a knowledge base that syncs git"
    [
      case "stages the content and the log of a new resource, within the bound"
        new_resource;
      case
        "stages the vocabulary's stream, which was begun at boot, and a \
         principal's"
        every_kind;
      case
        "stages the log of a new stream, and no other file that is in its \
         directory"
        not_beside_a_log;
      case
        "stages each later event of a stream: the index holds the log as it is \
         on disk"
        later_events;
      case "stages new content recorded by yield:update" updated;
      case
        "stages a file by its name, and no other that the name would match as \
         a pattern"
        not_a_pattern;
      case "unstages nothing for an archive, whatever file the command names"
        archived;
      case "names the branch the tree is on, read when asked" branch;
      case "stays up, and goes on recording, when a batch cannot be staged"
        degraded;
      case
        "stages every path of a batch but the one that git refuses, and logs \
         which that is"
        one_refused;
    ]
  @ with_archivist implementations ~git_sync:false ~git_tripwire:true
      "staging, in a knowledge base that does not sync git"
      [ case "records, moves nothing to an index, and never runs git" unsynced ]
