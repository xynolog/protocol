open Xynolog_protocol_schema

(* The words a rule may use. A word that is not here is no word of a rule's,
   and one that is has its row in definitions/tables/steward/words.ml. *)

let of_values values =
  Author.schema ~type_:[ String ]
    ~enum:(List.map (fun value -> Schema.String_literal value) values)
    ()

let predicate =
  of_values [ "resource"; "archived"; "content"; "textual"; "text" ]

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
         "definitions/tables/steward/words.ml: the words a rule of the \
          Steward's may use, and what each says."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "predicates",
             Author.schema
               ~description:"What may be said of a resource, and be so or not."
               ~type_:[ Array ]
               ~items:
                 (row predicate
                    ~beside:
                      [
                        ( "madeBy",
                          Author.schema
                            ~description:
                              "The kind of job that makes it so, of the same \
                               variables. Absent where no job does: a rule \
                               cannot ask for it."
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
       ~required:[ "$comment"; "predicates"; "people" ]
       ~additional_properties:(Boolean_schema false) ())
