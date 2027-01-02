(* xynolog-protocol check ROOT: Protocol as definitions/ writes it (Definitions),
   and the checkout at ROOT. The model refuses nothing of itself (Spec), and
   the directory of the fixtures holds what the extraction table names; what
   the checkout states outside definitions/ is held to it; the conformance
   corpus is what its schema says and names what the spec has (Corpus); the
   printer writes each file a value the index lists is placed at, each
   OpenAPI document's bundle, the types for Lean, and no other
   (Print); and each Markdown link
   names what the checkout has, and no file the printer writes, but the
   module in definitions/ it is written of (Links); and no file but the
   layout's module writes the name of a knowledge base's folder
   (Folder_rules). It reads no file the printer writes.

   xynolog-protocol generate ROOT: each JSON file of specs/src, each OpenAPI
   document bundled of them into specs/, each case of the corpus and the
   types for Lean, written at ROOT as the printer writes it of
   definitions/ (Print), its path printed.

   Each refusal is printed, and any fails the run. *)

let refused errors =
  List.iter (fun error -> prerr_endline (Decode.error_to_string error)) errors;
  Printf.eprintf "%d refusals\n" (List.length errors);
  exit 1

let () =
  match Sys.argv with
  | [| _; "check"; root |] -> (
      let held (spec : Spec.t) =
        match
          Spec.fixtures ~root ~modules:Definitions.modules spec
          @ Spec.refusals spec
        with
        | _ :: _ as errors -> errors
        | [] -> (
            let cases = Definitions.cases in
            Archivist_rules.contract ~root ~archivist:spec.archivist
              ~table_files:spec.table_files ~modules:Definitions.modules
              spec.tables.bus_registry
            @ Steward_rules.contract ~root spec.tables.steward_words
                spec.tables.steward_rules
            @ Shown_rules.contract ~root ~schema_at:(Spec.schema_at spec)
                spec.tables.bus_registry spec.tables.archivist_messages
            @ Control_page.contract ~root
            @ Corpus.refusals spec cases
            @ Links.refusals ~root Definitions.modules
            @ Folder_rules.refusals ~root ~modules:Definitions.modules
                spec.tables.archivist_layout
            @
            match Print.texts ~modules:Definitions.modules spec cases with
            | Ok _ -> []
            | Error errors -> errors)
      in
      match
        Result.bind Definitions.spec (fun spec ->
            match held spec with [] -> Ok spec | errors -> Error errors)
      with
      | Ok spec ->
          Printf.printf
            "Protocol, from definitions/: 2 OpenAPI documents, %d path items, \
             %d responses, %d JSON Schemas (%d of them services'), and %d \
             tables, each what its schema says; %d files the printer writes, \
             each of a module the index lists; and no Markdown link to one\n"
            (List.length spec.path_items)
            (List.length spec.responses)
            (List.length spec.schemas)
            (List.length spec.services)
            (List.length spec.table_files)
            (List.length Definitions.modules)
      | Error errors -> refused errors)
  | [| _; "generate"; root |] -> (
      match
        Result.bind Definitions.spec (fun spec ->
            Print.write ~root ~modules:Definitions.modules spec
              Definitions.cases)
      with
      | Ok written -> List.iter print_endline written
      | Error errors -> refused errors)
  | _ ->
      prerr_endline "usage: xynolog-protocol check ROOT | generate ROOT";
      exit 2
