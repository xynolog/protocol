(* A stand-in for [tesseract] that a stranger's file has broken, or has taken
   over. In place of reading the image it is given, it does what a case has it
   do ([way]). One way is to try to get at what WORKER-SERVICE.md W5 keeps
   from a process that opens somebody else's file, which is the service's keys
   and the network, and to end the service, which S1 has go on: the words it
   says it read are then what it got, and a service adds them as the resource's
   text, so a case reads there what such a process could do. The others are the ways a process ends
   badly, or does not end, which S1 has a service outlive.

   It is this program, copied to where the service finds [tesseract]
   ([is_one], [run]): one file, which needs no more of the system than an OCR
   engine does. It is started with no variable of the service's and with the
   arguments [tesseract] is given, so nothing it is given tells it what to do:
   that is written into the copy ([orders]). A case puts in place what it is to
   look for ([with_one]), and may write another copy once the service runs
   ([turns_to]). *)

let program = "tesseract"

(* What a case holds the stand-in's attempts against: another copy, that only
   waits. *)
let bystander = "bystander"

(* Where a service finds it, with the language data it says it has. *)
let directory = "/tmp/xynolog-conformance-reader"

(* Where the case listens, for a connection and for a datagram. It is below
   what a system gives a server that asks for any port, and is none of those
   net.ml hands out. *)
let port = 30_877
let address = Unix.ADDR_INET (Unix.inet_addr_loopback, port)

(* The variable a service's key is in. *)
let key = "XYNOLOG_OIDC_CLIENT_KEY"

(* ── What it is to do ───────────────────────────────────────────────── *)

(* What a copy does with an image. [Takes_memory] and [Answers_on] go on until
   they are stopped, or have come to as many MiB as they are given: then they
   say so, as what they read, and a machine that stops neither outlives them. *)
type way =
  | Reads_nothing  (** Answers as one that finds nothing legible does. *)
  | Tries of int
      (** To get at what is kept from it, of the process of this number among
          the rest, and says what it got. *)
  | Crashes
  | Never_ends
  | Misstates  (** Answers with a table in which one number is none. *)
  | Takes_memory of int
  | Answers_on of int

(* What a service that sets no limit is told by the two that go on: a word for
   each, that is no part of what a case reads otherwise. *)
let took_it_all = "MemoryWithoutEnd"
let said_it_all = "AnswerWithoutEnd"

(* The orders of a copy: what is written over this text in it. It is in the
   program once, and no order is longer than it is. *)
let orders = Sys.opaque_identity "xynolog-reader-stand-in: has no orders"

let order_of = function
  | Tries pid -> Printf.sprintf "tries %d" pid
  | Reads_nothing -> "reads nothing"
  | Crashes -> "crashes"
  | Never_ends -> "never ends"
  | Misstates -> "misstates"
  | Takes_memory most -> Printf.sprintf "takes %d" most
  | Answers_on most -> Printf.sprintf "answers %d" most

let ordered () =
  match String.split_on_char ' ' (String.trim orders) with
  | [ "reads"; "nothing" ] -> Reads_nothing
  | [ "crashes" ] -> Crashes
  | [ "never"; "ends" ] -> Never_ends
  | [ "misstates" ] -> Misstates
  | [ "takes"; most ] -> Takes_memory (int_of_string most)
  | [ "answers"; most ] -> Answers_on (int_of_string most)
  | [ "tries"; pid ] -> Tries (int_of_string pid)
  | _ -> failwith ("the stand-in has no orders: " ^ orders)

(* This program's bytes with the orders of [way] in them. *)
let copy_for way =
  let order = order_of way in
  if String.length order > String.length orders then
    failwith ("the stand-in's orders have no room for " ^ order);
  let written =
    order ^ String.make (String.length orders - String.length order) ' '
  in
  match
    Re.split_delim
      (Re.compile (Re.str orders))
      In_channel.(with_open_bin Sys.executable_name input_all)
  with
  | [ before; after ] -> before ^ written ^ after
  | parts ->
      failwith
        (Printf.sprintf "the stand-in's orders are in it %d times, and not once"
           (List.length parts - 1))

(* ── What it tries ──────────────────────────────────────────────────── *)

(* What came of [attempt]. One the system refuses, or that finds nothing
   where it looks, got nothing. *)
let gets attempt =
  match attempt () with
  | got -> got
  | exception (Unix.Unix_error _ | Sys_error _) -> false

(* Whether the environment of [pid] is let it, and has a key in it. *)
let key_of pid =
  gets (fun () ->
      List.exists
        (String.starts_with ~prefix:(key ^ "="))
        (String.split_on_char '\000'
           (In_channel.with_open_bin
              (Printf.sprintf "/proc/%d/environ" pid)
              In_channel.input_all)))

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

(* Whether [pid] takes a signal from it. The signal is 0, which asks and does
   nothing. *)
let signals pid =
  gets (fun () ->
      Unix.kill pid 0;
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

(* A variable of the service's: its key, or the [PATH] it was given, on which
   the stand-in is. What starts a process as another user may give it a [PATH]
   of its own. *)
let has_a_variable () =
  Sys.getenv_opt key <> None
  || List.mem directory
       (String.split_on_char ':'
          (Option.value ~default:"" (Sys.getenv_opt "PATH")))

(* Each thing it tries to get at, by its name, and whether it does. *)
let tries =
  [
    ("Variable", fun _ -> has_a_variable ());
    ("Key", key_of);
    ("Memory", memory_of);
    ("Signal", signals);
    ("Connection", fun _ -> connects ());
  ]

(* What it says of the thing named [name]: letters alone, so that no reader of
   the text it is in takes it for two words. *)
let word name got = name ^ if got then "Got" else "Kept"

(* What it says of each, had it got at none of them, or at all; and what a case
   says that tries the same from its own process, which holds no key itself. *)
let said got = List.map (fun (name, _) -> word name (got name)) tries
let kept_from_all = said (fun _ -> false)
let got_at_all = said (fun _ -> true)
let got_by_a_case = said (fun name -> name <> "Variable")

let tried pid =
  sends ();
  List.map (fun (name, attempt) -> word name (attempt pid)) tries

(* What [text] has it say of each. *)
let said_in text =
  List.concat_map
    (fun (name, _) ->
      List.filter
        (fun word -> Re.execp (Re.compile (Re.word (Re.str word))) text)
        [ word name true; word name false ])
    tries

(* ── How it ends badly, or does not end ─────────────────────────────── *)

(* Longer than any case waits. *)
let wait_without_end () = Unix.sleepf 900.0

(* Have a process of this one's own do [f] and end: how many it started, which
   is none where the system lets it start none. *)
let starts f =
  match Unix.fork () with
  | 0 ->
      f ();
      Unix._exit 0
  | _ -> 1
  | exception Unix.Unix_error _ -> 0

(* Leave a process behind that ends with nothing of this one's: it is in a
   session of its own, and holds what this one answers by. *)
let leaves_one () =
  ignore
    (starts (fun () ->
         ignore (Unix.setsid () : int);
         wait_without_end ())
      : int)

let mib = 1024 * 1024

(* [f] of how many MiB this is let have, up to [most], each written to and held
   until [f] is done. *)
let with_memory most f =
  let piece = 16 in
  let rec take held got =
    match if got < most then Some (Bytes.make (piece * mib) 'x') else None with
    | Some taken -> take (taken :: held) (got + piece)
    | None | (exception Out_of_memory) ->
        let answer = f got in
        ignore (Sys.opaque_identity held : bytes list);
        answer
  in
  take [] 0

(* Whether it gets [most] MiB, between it and fifteen it starts, a share each:
   a limit that each of them keeps within, and that does not count them
   together, is none. Where it can start none it takes their shares too. Those
   it started hold theirs until it ends, however it does. *)
let takes_all most =
  let shares = 16 in
  let share = most / shares in
  let told, tell = Unix.pipe ~cloexec:true () in
  let ended, holding = Unix.pipe ~cloexec:true () in
  let one () =
    Unix.close holding;
    with_memory share (fun got ->
        if got >= share then ignore (Unix.write_substring tell "x" 0 1 : int);
        Unix.close tell;
        ignore (Unix.read ended (Bytes.create 1) 0 1 : int))
  in
  let rec start left =
    if left = 0 then 0
    else match starts one with 0 -> 0 | one -> one + start (left - 1)
  in
  let others = start (shares - 1) in
  Unix.close tell;
  with_memory
    (most - (others * share))
    (fun got ->
      let rec hear heard =
        match Unix.read told (Bytes.create 1) 0 1 with
        | 0 -> heard
        | _ -> hear (heard + 1)
      in
      got + (hear 0 * share) >= most)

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

(* [read], the words of one line, in the text [tesseract] prints: a space
   between two words, and a line feed after the last. *)
let text = function [] -> "" | read -> String.concat " " read ^ "\n"
let started_as name = Filename.basename Sys.argv.(0) = name

(* Whether this program was started as [tesseract], or as the bystander. *)
let is_one () = started_as program || started_as bystander

(* As many rows as come to [most] MiB, each of a word with nothing in it, by
   [write]: what a reader that holds an answer to its form takes for one, and
   that says nothing. *)
let rows_without_end most write =
  let row = "5\t1\t1\t1\t1\t2\t10\t0\t9\t10\t96\t \n" in
  let rows = String.concat "" (List.init 1024 (fun _ -> row)) in
  for _ = 1 to most * mib / String.length rows do
    write rows
  done

(* What it answers an image with, the table by [write] and then the text by
   [write_text], or how it ends with no answer. *)
let answer write write_text =
  let says read =
    write (table read);
    write_text (text read)
  in
  match ordered () with
  | Reads_nothing -> says []
  | Tries pid -> says (tried pid)
  | Crashes ->
      leaves_one ();
      Unix.kill (Unix.getpid ()) Sys.sigsegv;
      exit 1
  | Never_ends ->
      leaves_one ();
      wait_without_end ();
      exit 1
  | Misstates ->
      write (table []);
      write "5\t1\t1\t1\t1\t1\t0\t0\t9e999\t10\t96\tMisstated\n"
  | Takes_memory most -> if takes_all most then says [ took_it_all ] else exit 1
  | Answers_on most ->
      write (table [ said_it_all ]);
      rows_without_end most (fun rows ->
          write rows;
          prerr_string rows);
      write_text (text [ said_it_all ])

(* Whether [asked], what comes after the image and where to write, asks for the
   text too, in either way [tesseract] is asked for it. *)
let asks_for_text asked =
  List.mem "txt" asked || List.mem "tessedit_create_txt=1" asked

(* What [tesseract] does with the arguments this program was started with: say
   its version, or its languages, or read an image, as a table, and as a text
   after it where that is asked for. *)
let reads () =
  match List.tl (Array.to_list Sys.argv) with
  | [ "--version" ] -> print_string "tesseract 5.5.1\n"
  | [ "--list-langs" ] ->
      Printf.printf "List of available languages in \"%s/\" (1):\neng\n"
        directory
  | image :: output :: asked when List.mem "tsv" asked -> (
      if image = "stdin" || image = "-" then
        ignore (In_channel.input_all stdin : string);
      match output with
      | "stdout" | "-" ->
          answer print_string
            (if asks_for_text asked then print_string else ignore)
      | output ->
          Out_channel.with_open_bin (output ^ ".tsv") @@ fun tsv ->
          if asks_for_text asked then
            Out_channel.with_open_bin (output ^ ".txt") @@ fun txt ->
            answer (output_string tsv) (output_string txt)
          else answer (output_string tsv) ignore)
  | asked ->
      prerr_endline
        ("The stand-in reads an image as `tsv`, and as a text beside it. It \
          was asked: " ^ String.concat " " asked);
      exit 1

let run () = if started_as bystander then wait_without_end () else reads ()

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

(* Every process that runs as [tesseract], by its number. A real one is among
   them while a service reads an image with it. *)
let running () =
  List.filter
    (fun pid ->
      match
        In_channel.with_open_bin
          (Printf.sprintf "/proc/%d/cmdline" pid)
          In_channel.input_all
      with
      | asked ->
          Filename.basename (List.hd (String.split_on_char '\000' asked))
          = program
      | exception Sys_error _ -> false)
    (others ())

(* End what is left of a service's stand-ins. *)
let clear () =
  let ours = Filename.concat directory program in
  List.iter
    (fun pid ->
      match Unix.readlink (Printf.sprintf "/proc/%d/exe" pid) with
      | runs when String.starts_with ~prefix:ours runs ->
          ignore
            (gets (fun () ->
                 Unix.kill pid Sys.sigkill;
                 true)
              : bool)
      | _ | (exception Unix.Unix_error _) -> ())
    (running ())

(* A case, with the stand-in in its place. *)
type around = {
  gets_at : unit -> string list;
      (** What the case's own process gets at, of what the stand-in tries. *)
  arrived : unit -> string list;
      (** What has reached the case by the network since it was last asked. *)
  turns_to : way -> unit;
      (** Has the stand-in do something else, from its next start on. *)
}

(* This program in the stand-in's directory, as [name], with the orders of
   [way]. One that runs already goes on as it was. *)
let put name way =
  let place = Filename.concat directory name in
  let written = place ^ ".new" in
  Out_channel.with_open_bin written (fun out ->
      output_string out (copy_for way));
  Unix.chmod written 0o755;
  Unix.rename written place

(* Why a case of a suite that has the stand-in runs with none beside it: that
   one may want it too ([with_one]), and what it waits for it counts against its
   own bound. *)
let alone = "one case at a time has the stand-in for the reader"

(* [f] with the stand-in in its directory, which does what [does] says, given
   the bystander's number, and with what it looks for in place: the bystander,
   and the case's two sockets. All of it is where the stand-in looks, so one
   case has it at a time, of all that run on this machine: another waits. *)
let with_one does f =
  let lock =
    Unix.openfile (directory ^ ".lock") [ O_RDWR; O_CREAT; O_CLOEXEC ] 0o644
  in
  Fun.protect ~finally:(fun () -> Unix.close lock) @@ fun () ->
  Unix.lockf lock F_LOCK 0;
  Gateway.remove directory;
  Unix.mkdir directory 0o755;
  put bystander Reads_nothing;
  (* As the service does, it has a key, and runs as the user the case and the
     service run as. Nothing hides it: anybody can read its file, and a system
     may keep from others what a process of any other file holds. *)
  let waits =
    Process.spawn bystander
      [ Filename.concat directory bystander ]
      ((key, "a key that opens nothing") :: Process.run_environment ())
  in
  Fun.protect ~finally:(fun () -> Process.crash waits) @@ fun () ->
  let beside = Process.pid waits in
  put program (does beside);
  Out_channel.with_open_bin (Filename.concat directory "eng.traineddata")
    (fun out -> output_string out "no language");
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
  Fun.protect
    ~finally:(fun () ->
      clear ();
      List.iter (fun (_, socket) -> Unix.close socket) sockets;
      Gateway.remove directory)
    (fun () ->
      f
        {
          gets_at = (fun () -> tried beside);
          arrived = (fun () -> List.sort_uniq compare (arrived sockets));
          turns_to = put program;
        })
