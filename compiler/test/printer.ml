(* printer.exe: the printer writes each file a value definitions/' index lists
   is placed at, each OpenAPI document's bundle, the types for Lean, and no
   other file (Definitions.modules). A print that lacks one of them is refused at it,
   naming its module, and so is one that holds a file no module is written
   of, and one that writes two values to one file. Written into an empty
   directory, the print is each of those files. *)

let failures = ref 0

let fail fmt =
  Printf.ksprintf
    (fun message ->
      incr failures;
      prerr_endline message)
    fmt

let spec =
  match Definitions.spec with
  | Ok spec -> spec
  | Error errors ->
      List.iter (fun e -> prerr_endline (Decode.error_to_string e)) errors;
      exit 1

let cases = Definitions.cases
let modules = Definitions.modules

let printed ~why cases =
  match Print.texts ~modules spec cases with
  | Ok _ -> ()
  | Error errors ->
      fail "A print %s was refused with [%s]" why
        (String.concat "; " (List.map Decode.error_to_string errors))

let refused ~why cases expected =
  match Print.texts ~modules spec cases with
  | Error errors when List.map Decode.error_to_string errors = [ expected ] ->
      ()
  | Error errors ->
      fail "A print %s was refused with [%s], not [%s]" why
        (String.concat "; " (List.map Decode.error_to_string errors))
        expected
  | Ok _ -> fail "A print %s was printed" why

let () =
  printed ~why:"of the model" cases;
  let lacking = List.hd cases in
  let file = Corpus.file lacking in
  refused ~why:"of the model without a case the index lists" (List.tl cases)
    (Printf.sprintf "%s: /: is written of %s, and is not printed" file
       (List.assoc file modules));
  let stray = { lacking with name = "stray-case" } in
  refused ~why:"that holds a case no module is written of" (cases @ [ stray ])
    (Corpus.file stray ^ ": /: is written of no module the index lists");
  refused ~why:"that writes two cases to one file" (cases @ [ lacking ])
    (file ^ ": /: is the file of two values")

let () =
  let root = Filename.temp_dir "printer" "" in
  match Print.write ~root ~modules spec cases with
  | Error errors ->
      fail "The model could not be written: [%s]"
        (String.concat "; " (List.map Decode.error_to_string errors))
  | Ok written ->
      List.iter
        (fun (file, _) ->
          if
            not
              (List.mem file written
              && Sys.file_exists (Filename.concat root file))
          then fail "%s was not written" file)
        modules

let () =
  if !failures > 0 then (
    Printf.eprintf "%d failures\n" !failures;
    exit 1)
