(* xynolog-protocol check ROOT: Protocol as definitions/ writes it (Definitions),
   and the checkout at ROOT. The model refuses nothing of itself (Spec),
   specs/src holds no file the model does not place, and the directory of
   the fixtures holds what the extraction table names; what the checkout
   states outside specs/src is held to it; the conformance corpus is what
   its schema says and names what the spec has, and its directories hold no
   file it does not place (Corpus); and each JSON file of specs/src, each
   OpenAPI document's bundle and each case of the corpus is as the printer
   writes it (Print); and each Markdown link names what the checkout has,
   and no file the printer writes, but the module in definitions/ it is
   written of (Links).

   xynolog-protocol generate ROOT: each JSON file of specs/src, each OpenAPI
   document bundled of them into specs/, and each case of the corpus, written
   at ROOT as the printer writes it of definitions/ (Print), its path
   printed.

   Each refusal is printed, and any fails the run. *)

let refused errors =
  List.iter (fun error -> prerr_endline (Decode.error_to_string error)) errors;
  Printf.eprintf "%d refusals\n" (List.length errors);
  exit 1

let () =
  match Sys.argv with
  | [| _; "check"; root |] -> (
      let specs = Filename.concat root Repository.specs in
      let held (spec : Spec.t) =
        match
          Spec.layout ~root:specs spec
          @ Spec.fixtures ~root ~modules:Definitions.modules spec
          @ Spec.refusals spec
        with
        | _ :: _ as errors -> errors
        | [] ->
            let cases = Definitions.cases in
            Archivist_rules.contract ~root ~archivist:spec.archivist
              ~table_files:spec.table_files ~modules:Definitions.modules
              spec.tables.bus_registry
            @ Corpus.refusals spec cases @ Corpus.layout ~root cases
            @ Print.unprinted ~root spec cases
            @ Links.refusals ~root Definitions.modules
      in
      match
        Result.bind Definitions.spec (fun spec ->
            match held spec with [] -> Ok spec | errors -> Error errors)
      with
      | Ok spec ->
          Printf.printf
            "Protocol, from definitions/: 2 OpenAPI documents, %d path items, \
             %d responses, %d JSON Schemas (%d of them services'), and %d \
             tables, each what its schema says; each JSON file of specs/src, \
             its bundles and the corpus as the printer writes it; and no \
             Markdown link to a file it writes\n"
            (List.length spec.path_items)
            (List.length spec.responses)
            (List.length spec.schemas)
            (List.length spec.services)
            (List.length spec.table_files)
      | Error errors -> refused errors)
  | [| _; "generate"; root |] -> (
      match
        Result.bind Definitions.spec (fun spec ->
            Print.write ~root spec Definitions.cases)
      with
      | Ok written -> List.iter print_endline written
      | Error errors -> refused errors)
  | _ ->
      prerr_endline "usage: xynolog-protocol check ROOT | generate ROOT";
      exit 2
