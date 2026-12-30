open Xynolog_protocol_schema

(* The facts, each with its row in definitions/tables/steward/words.ml. Any
   other word that a rule uses is defined (Steward_rules). *)

let of_values values =
  Author.schema ~type_:[ String ]
    ~enum:(List.map (fun value -> Schema.String_literal value) values)
    ()

let fact =
  of_values
    [ "resource"; "archived"; "content"; "decoded"; "derived"; "anchored" ]

let person = of_values [ "creator" ]
let sort = of_values [ "resource"; "content" ]

let row ?(beside = []) word =
  Author.schema ~type_:[ Object ]
    ~properties:
      ([
         ("word", word);
         ( "of",
           Author.schema
             ~description:"What each of its variables stands for, in order."
             ~type_:[ Array ] ~items:sort ~min_items:1 () );
         ( "means",
           Author.schema
             ~description:
               "What it says, of the variables `r`, a resource, and `c`, a \
                content."
             ~type_:[ String ] () );
       ]
      @ beside)
    ~required:[ "word"; "of"; "means" ]
    ~additional_properties:(Boolean_schema false) ()

let v =
  Author.table_schema "steward" "words"
    (Author.schema
       ~description:
         "definitions/tables/steward/words.ml: the words that the Steward's \
          rules are made of in the end, and what each says."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "facts",
             Author.schema
               ~description:
                 "What a Steward reads, of the record or of the registry of \
                  media types, and is so or not."
               ~type_:[ Array ]
               ~items:
                 (row fact
                    ~beside:
                      [
                        ( "madeBy",
                          Author.schema
                            ~description:
                              "The kind of job that makes it so, of the same \
                               variables. Absent where no job does."
                            ~type_:[ Object ]
                            ~properties:
                              [
                                ( "jobType",
                                  Author.schema ~ref_:(Author.ref Job_type.v) ()
                                );
                                Job_yield.beside_job_type;
                              ]
                            ~required:[ "jobType" ]
                            ~additional_properties:(Boolean_schema false) () );
                      ])
               ~min_items:1 () );
           ( "people",
             Author.schema
               ~description:"Who may be named by what they are to a resource."
               ~type_:[ Array ] ~items:(row person) ~min_items:1 () );
         ]
       ~required:[ "$comment"; "facts"; "people" ]
       ~additional_properties:(Boolean_schema false) ())
