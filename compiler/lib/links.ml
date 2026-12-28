(* Protocol's Markdown links what Protocol has, and no file the printer
   writes: a link to one names the module in definitions/ it is written of
   instead, and a link to a directory every file of which the printer writes
   names the directories of their modules. A link is a Markdown inline link
   or link reference definition outside a fenced code block, whose target
   names no scheme and is no anchor of its own file. *)

let inline =
  Re.compile
    (Re.seq
       [
         Re.str "](";
         Re.group (Re.rep1 (Re.compl [ Re.set "() \t" ]));
         Re.opt
           (Re.seq
              [
                Re.rep1 Re.blank;
                Re.char '"';
                Re.rep (Re.compl [ Re.char '"' ]);
                Re.char '"';
              ]);
         Re.char ')';
       ])

let definition =
  Re.compile
    (Re.seq
       [
         Re.bos;
         Re.repn (Re.char ' ') 0 (Some 3);
         Re.char '[';
         Re.rep1 (Re.compl [ Re.char ']' ]);
         Re.str "]:";
         Re.rep1 Re.blank;
         Re.group (Re.rep1 (Re.compl [ Re.blank ]));
       ])

let fence =
  Re.compile
    (Re.seq
       [
         Re.bos;
         Re.repn (Re.char ' ') 0 (Some 3);
         Re.alt [ Re.str "```"; Re.str "~~~" ];
       ])

let scheme =
  Re.compile
    (Re.seq
       [
         Re.bos;
         Re.alpha;
         Re.rep (Re.alt [ Re.alnum; Re.set "+.-" ]);
         Re.char ':';
       ])

(* Each link of [text], by its line, in order. *)
let links text =
  let rec from number fenced = function
    | [] -> []
    | line :: rest when Re.execp fence line ->
        from (number + 1) (not fenced) rest
    | _ :: rest when fenced -> from (number + 1) fenced rest
    | line :: rest ->
        List.map
          (fun group -> (number, Re.Group.get group 1))
          (Re.all inline line @ Re.all definition line)
        @ from (number + 1) fenced rest
  in
  from 1 false (String.split_on_char '\n' text)

(* [target], linked from a file in [directory], as a path from the root, its
   anchor dropped: none where it leaves the root. *)
let resolved directory target =
  let path = List.hd (String.split_on_char '#' target) in
  let rec walk kept = function
    | [] -> Some (String.concat "/" (List.rev kept))
    | ("" | ".") :: rest -> walk kept rest
    | ".." :: rest -> (
        match kept with _ :: kept -> walk kept rest | [] -> None)
    | name :: rest -> walk (name :: kept) rest
  in
  walk []
    (String.split_on_char '/'
       (if directory = "" || String.starts_with ~prefix:"/" path then path
        else directory ^ "/" ^ path))

let hidden = String.starts_with ~prefix:"."

(* Every file under [root]'s [relative], as a path from [root], but those
   whose name or a directory's is [passed_over] or begins with "_", those a
   symbolic link reaches, and those of another repository's checkout, a
   directory that holds a .git. *)
let rec files ~passed_over root relative =
  Sys.readdir (Filename.concat root relative)
  |> Array.to_list |> List.sort compare
  |> List.concat_map (fun name ->
      let path = if relative = "" then name else relative ^ "/" ^ name in
      let full = Filename.concat root path in
      if
        passed_over name
        || String.starts_with ~prefix:"_" name
        || (Unix.lstat full).st_kind = Unix.S_LNK
      then []
      else if Sys.is_directory full then
        if Sys.file_exists (Filename.concat full ".git") then []
        else files ~passed_over root path
      else [ path ])

(* Each link of each Markdown file under [root] that names a file the printer
   writes, a directory every file of which it writes, or what [root] does not
   have. [modules] is each file the printer writes, from [root], and the
   module it is written of (Definitions.modules). *)
let refusals ~root modules =
  let held = files ~passed_over:hidden root "" in
  let printed file = List.mem_assoc file modules in
  let sources file =
    List.filter_map
      (fun (written, source) -> if written = file then Some source else None)
      modules
  in
  let refused file (line, target) =
    let refusal message =
      Some
        {
          Decode.file;
          pointer = "";
          message = Printf.sprintf "line %d links %s, %s" line target message;
        }
    in
    match resolved (Filename.dirname file) target with
    | Some linked when printed linked ->
        refusal
          ("which the printer writes, and not its module "
          ^ String.concat " and " (sources linked))
    | Some linked when Sys.file_exists (Filename.concat root linked) -> (
        match List.filter (String.starts_with ~prefix:(linked ^ "/")) held with
        | _ :: _ as within when List.for_all printed within ->
            refusal
              ("every file of which the printer writes, and not its modules' \
                directory "
              ^ String.concat " and "
                  (List.sort_uniq compare
                     (List.concat_map
                        (fun file -> List.map Filename.dirname (sources file))
                        within)))
        | _ -> None)
    | _ -> refusal "which Protocol does not have"
  in
  List.concat_map
    (fun file ->
      List.filter_map (refused file)
        (List.filter
           (fun (_, target) ->
             not
               (Re.execp scheme target || String.starts_with ~prefix:"#" target))
           (links
              (In_channel.with_open_bin
                 (Filename.concat root file)
                 In_channel.input_all))))
    (List.filter (fun file -> Filename.check_suffix file ".md") held)
