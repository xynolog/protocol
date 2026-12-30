open Xynolog_protocol_schema

let closed ?description properties required =
  Author.schema ?description ~type_:[ Object ] ~properties ~required
    ~additional_properties:(Boolean_schema false) ()

let checksum description =
  Author.schema ~description ~type_:[ String ]
    ~pattern:("^" ^ Representation.checksum ^ "$")
    ()

let resource =
  closed
    [
      ("resourceId", Author.schema ~ref_:(Author.ref Resource_id.v) ());
      ("archived", Author.schema ~type_:[ Boolean ] ());
      ( "creator",
        Author.schema ~ref_:(Author.ref User_id.v)
          ~description:"The `creator` of the first event of its log." () );
      ( "display",
        closed ~description:"Absent where the resource has none."
          [
            ( "mediaType",
              Author.schema ~description:"As the record has it."
                ~type_:[ String ] () );
            ("checksum", checksum "The checksum of the bytes it has now.");
          ]
          [ "mediaType"; "checksum" ] );
      ( "texts",
        Author.schema
          ~description:
            "The `contentChecksum` of each anchored text it has, a decline \
             among them."
          ~type_:[ Array ]
          ~items:(checksum "The checksum of the bytes it was read from.")
          () );
    ]
    [ "resourceId"; "archived"; "creator"; "texts" ]

let v =
  Author.table_schema "steward" "rule-cases"
    (Author.schema
       ~description:
         "definitions/tables/steward/rule_cases.ml: which jobs a record lacks, \
          by its rules."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "definitions",
             Author.schema
               ~description:
                 "Words beside those that definitions/tables/steward/rules.ml \
                  defines, and of which these may be made. They are of these \
                  cases alone."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Steward_rules.v
                         "/properties/definitions/items")
                    ())
               ~min_items:1 () );
           ( "rules",
             Author.schema
               ~description:
                 "Rules beside those of definitions/tables/steward/rules.ml. \
                  They are of these cases alone, and no Steward carries them \
                  out."
               ~type_:[ Array ]
               ~items:
                 (Author.schema
                    ~ref_:
                      (Author.ref_at Steward_rules.v "/properties/rules/items")
                    ())
               ~min_items:1 () );
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (closed
                    [
                      ( "why",
                        Author.schema
                          ~ref_:
                            (Author.ref_at Case_table.v
                               "/properties/cases/items/properties/why")
                          () );
                      ( "record",
                        Author.schema
                          ~description:"Every resource the record has."
                          ~type_:[ Array ] ~items:resource () );
                      ( "lacks",
                        Author.schema
                          ~description:
                            "The jobs that would make so what is not, by all \
                             the rules together, in any order."
                          ~type_:[ Array ]
                          ~items:
                            (closed
                               [
                                 ( "rule",
                                   Author.schema
                                     ~description:
                                       "The name of the rule that asks for it."
                                     ~type_:[ String ] () );
                                 ( "requester",
                                   Author.schema ~ref_:(Author.ref User_id.v)
                                     ~description:"Whom it is for." () );
                                 ( "contentChecksum",
                                   Author.schema
                                     ~description:
                                       "The checksum of the content that is to \
                                        have the text. The job does not say \
                                        it, and its id is derived from it."
                                     ~type_:[ String ] () );
                                 ( "job",
                                   Author.schema
                                     ~ref_:(Author.ref Job_description.v)
                                     ~description:
                                       "As the `job` of a `job:ask` says it."
                                     () );
                               ]
                               [ "rule"; "requester"; "contentChecksum"; "job" ])
                          () );
                    ]
                    [ "why"; "record"; "lacks" ])
               () );
         ]
       ~required:[ "definitions"; "rules"; "cases" ]
       ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
