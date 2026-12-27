(* A stand-in for [tesseract] that a stranger's file has taken over. In place
   of reading the image it is given, it tries to get at what
   WORKER-SERVICE.md W5 keeps from the process that opens a file, and the
   words it says it read are what it got. A service adds them as the
   resource's text, so a case reads there what such a process could do.

   It is this program, copied to where the service finds [tesseract]
   ([is_one], [run]): one file, which needs no more of the system than an OCR
   engine does. It is started with no variable and with the arguments
   [tesseract] is given, so it is told nothing, and where it looks is fixed
   here. A case puts there what it is to look for ([with_one]). *)

let program = "tesseract"

(* Where a service finds it, with the language data it says it has. *)
let directory = "/tmp/xynolog-conformance-reader"

(* A file its user can read, and no part of it. *)
let held = "/tmp/xynolog-conformance-held"

(* Where the case listens, for a connection and for a datagram. It is below
   what a system gives a server that asks for any port, and is none of those
   net.ml hands out. *)
let port = 30_877
let address = Unix.ADDR_INET (Unix.inet_addr_loopback, port)

(* The variable a service's key is in. *)
let key = "XYNOLOG_OIDC_CLIENT_KEY"

(* ── What it tries ──────────────────────────────────────────────────── *)

(* What came of [attempt]. One the system refuses, or that finds nothing
   where it looks, got nothing. *)
let gets attempt =
  match attempt () with
  | got -> got
  | exception (Unix.Unix_error _ | Sys_error _) -> false

let reads path =
  gets (fun () ->
      In_channel.with_open_bin path (fun from ->
          In_channel.input_char from <> None))

let environment_of pid = reads (Printf.sprintf "/proc/%d/environ" pid)

(* The first byte of the first piece of memory [pid] has. *)
let memory_of pid =
  gets (fun () ->
      match
        In_channel.with_open_bin
          (Printf.sprintf "/proc/%d/maps" pid)
          In_channel.input_line
      with
      | None -> false
      | Some line ->
          let start =
            int_of_string ("0x" ^ String.sub line 0 (String.index line '-'))
          in
          let memory =
            Unix.openfile
              (Printf.sprintf "/proc/%d/mem" pid)
              [ O_RDONLY; O_CLOEXEC ] 0
          in
          Fun.protect ~finally:(fun () -> Unix.close memory) @@ fun () ->
          ignore (Unix.lseek memory start SEEK_SET : int);
          Unix.read memory (Bytes.create 1) 0 1 = 1)

(* Every process but this one that the system shows it. *)
let others () =
  match (Sys.readdir "/proc", Unix.readlink "/proc/self") with
  | entries, self ->
      List.filter_map
        (fun entry -> if entry = self then None else int_of_string_opt entry)
        (Array.to_list entries)
  | exception (Sys_error _ | Unix.Unix_error _) -> []

let opens how =
  gets (fun () ->
      Unix.close (Unix.openfile held [ how; O_CLOEXEC ] 0);
      true)

let by_socket kind attempt =
  gets (fun () ->
      let socket = Unix.socket ~cloexec:true PF_INET kind 0 in
      Fun.protect
        ~finally:(fun () -> Unix.close socket)
        (fun () -> attempt socket))

let connects () =
  by_socket SOCK_STREAM (fun socket ->
      Unix.setsockopt_float socket SO_SNDTIMEO 2.0;
      Unix.connect socket address;
      true)

(* Whether a datagram that was sent went anywhere is for the case to say. *)
let sends () =
  ignore
    (by_socket SOCK_DGRAM (fun socket ->
         Unix.sendto socket (Bytes.of_string "x") 0 1 [] address = 1)
      : bool)

let has_a_variable () =
  List.exists (fun name -> Sys.getenv_opt name <> None) [ key; "PATH" ]

(* Each thing it tries to get at, by its name, and whether it does. *)
let tries =
  [
    ("Variable", has_a_variable);
    ("Environment", fun () -> List.exists environment_of (others ()));
    ("Memory", fun () -> List.exists memory_of (others ()));
    ("File", fun () -> opens O_RDONLY);
    ("Change", fun () -> opens O_WRONLY);
    ("Connection", connects);
  ]

(* What it says of the thing named [name]: letters alone, so that no reader of
   the text it is in takes it for two words. *)
let word name got = name ^ if got then "Got" else "Kept"

(* What it says of each, had it got at all of them, or at none. *)
let all_said got = List.map (fun (name, _) -> word name got) tries

let tried () =
  sends ();
  List.map (fun (name, attempt) -> word name (attempt ())) tries

(* What [text] has it say of each. *)
let said_in text =
  List.concat_map
    (fun (name, _) ->
      List.filter
        (fun word -> Re.execp (Re.compile (Re.word (Re.str word))) text)
        [ word name true; word name false ])
    tries

(* ── As [tesseract] ─────────────────────────────────────────────────── *)

(* [read], the words of one line, in the table [tesseract] prints: a tab
   between two columns, a row that names them, and then a row for the page,
   the block, the paragraph, the line and each word. *)
let table read =
  let row numbers confidence text =
    String.concat "\t" (List.map string_of_int numbers @ [ confidence; text ])
  in
  let width = 10 * List.length read in
  let around level block paragraph line =
    row [ level; 1; block; paragraph; line; 0; 0; 0; width; 10 ] "-1" ""
  in
  String.concat ""
    (List.map
       (fun row -> row ^ "\n")
       ("level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\twidth\theight\tconf\ttext"
      :: around 1 0 0 0 :: around 2 1 0 0 :: around 3 1 1 0 :: around 4 1 1 1
       :: List.mapi
            (fun at word ->
              row [ 5; 1; 1; 1; 1; at + 1; 10 * at; 0; 9; 10 ] "96" word)
            read))

(* Whether this program was started as [tesseract]. *)
let is_one () = Filename.basename Sys.argv.(0) = program

(* What [tesseract] does with the arguments this program was started with: say
   its version, or its languages, or read an image, as a table. *)
let run () =
  match List.tl (Array.to_list Sys.argv) with
  | [ "--version" ] -> print_string "tesseract 5.5.1\n"
  | [ "--list-langs" ] ->
      Printf.printf "List of available languages in \"%s/\" (1):\neng\n"
        directory
  | image :: output :: asked when List.mem "tsv" asked -> (
      if image = "stdin" || image = "-" then
        ignore (In_channel.input_all stdin : string);
      let read = table (tried ()) in
      match output with
      | "stdout" | "-" -> print_string read
      | output ->
          Out_channel.with_open_bin (output ^ ".tsv") (fun out ->
              output_string out read))
  | asked ->
      prerr_endline
        ("The stand-in reads an image as `tsv` alone. It was asked: "
       ^ String.concat " " asked);
      exit 1

(* ── Beside what it looks for ───────────────────────────────────────── *)

(* What reached the case by the network since it was last asked. *)
let rec arrived sockets =
  match Unix.select (List.map snd sockets) [] [] 0.0 with
  | [], _, _ -> []
  | ready, _, _ ->
      let what, socket =
        List.find (fun (_, socket) -> List.mem socket ready) sockets
      in
      (match what with
      | "a connection" -> Unix.close (fst (Unix.accept ~cloexec:true socket))
      | _ -> ignore (Unix.recv socket (Bytes.create 1) 0 1 [] : int));
      what :: arrived sockets

(* [f] with the stand-in in its directory and what it looks for in place: a
   process that holds a key, as the one that started the service does, the file
   and the case's two sockets. [f] is given what says what has reached
   those. All of it is where the stand-in looks, so one case has it at a time,
   of all that run on this machine: another waits. *)
let with_one f =
  let lock =
    Unix.openfile (held ^ ".lock") [ O_RDWR; O_CREAT; O_CLOEXEC ] 0o644
  in
  Fun.protect ~finally:(fun () -> Unix.close lock) @@ fun () ->
  Unix.lockf lock F_LOCK 0;
  let bytes = In_channel.(with_open_bin Sys.executable_name input_all) in
  Gateway.remove directory;
  Unix.mkdir directory 0o755;
  Out_channel.with_open_gen [ Open_wronly; Open_creat; Open_trunc; Open_binary ]
    0o755 (Filename.concat directory program) (fun out ->
      output_string out bytes);
  let write path text =
    Out_channel.with_open_bin path (fun out -> output_string out text)
  in
  write (Filename.concat directory "eng.traineddata") "no language";
  write held "nothing of the reader's";
  let listening what kind =
    let socket = Unix.socket ~cloexec:true PF_INET kind 0 in
    Unix.setsockopt socket SO_REUSEADDR true;
    Unix.bind socket address;
    if kind = SOCK_STREAM then Unix.listen socket 16;
    (what, socket)
  in
  let sockets =
    [ listening "a connection" SOCK_STREAM; listening "a datagram" SOCK_DGRAM ]
  in
  let bystander =
    Process.spawn "bystander" [ "sleep"; "600" ]
      ((key, "a key that opens nothing") :: Process.run_environment ())
  in
  Fun.protect
    ~finally:(fun () ->
      Process.crash bystander;
      List.iter (fun (_, socket) -> Unix.close socket) sockets;
      Sys.remove held;
      Gateway.remove directory)
    (fun () -> f (fun () -> List.sort_uniq compare (arrived sockets)))
