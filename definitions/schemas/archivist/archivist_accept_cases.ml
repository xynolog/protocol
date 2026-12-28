open Xynolog_protocol_schema

let why =
  Author.schema
    ~ref_:(Author.ref_at Case_table.v "/properties/cases/items/properties/why")
    ()

let representations =
  Author.schema
    ~description:
      "What the resource holds, in the order its description lists it."
    ~type_:[ Array ]
    ~items:
      (Author.schema ~type_:[ Object ]
         ~properties:
           [
             ( "name",
               Author.schema
                 ~description:
                   "What the case calls it: no two of a resource have the same."
                 ~type_:[ String ] ~min_length:1 () );
             ( "rel",
               Author.schema
                 ~ref_:(Author.ref_at Representation.v "/properties/rel")
                 () );
             ( "mediaType",
               Author.schema
                 ~ref_:(Author.ref_at Representation.v "/properties/mediaType")
                 () );
           ]
         ~required:[ "name"; "rel"; "mediaType" ]
         ~additional_properties:(Boolean_schema false) ())
    ~min_items:1 ()

let accept =
  Author.schema
    ~description:
      "The value of each `Accept` line the read carries, in order: none, where \
       it carries no `Accept`."
    ~type_:[ Array ]
    ~items:(Author.schema ~type_:[ String ] ())
    ()

let answer title description (name, schema) =
  Author.schema ~title ~description ~type_:[ Object ]
    ~properties:[ (name, schema) ]
    ~required:[ name ] ~additional_properties:(Boolean_schema false) ()

let answers =
  Author.schema ~description:"What the read is answered."
    ~one_of:
      [
        answer "Given" "One of the representations."
          ( "given",
            Author.schema ~description:"The one's name." ~type_:[ String ]
              ~min_length:1 () );
        answer "Described" "The resource's description."
          ( "described",
            Author.schema ~type_:[ Boolean ] ~enum:[ Bool_literal true ] () );
        answer "Refused" "Neither."
          ( "refused",
            Author.schema
              ~ref_:
                (Author.ref_at Representation_not_acceptable.v
                   "/allOf/1/properties/code")
              ~description:"The `code` of its 406." () );
      ]
    ()

let v =
  Author.table_schema "archivist" "accept-cases"
    (Author.schema
       ~description:
         "definitions/tables/archivist/accept_cases.ml: which of a resource's \
          representations a read is given that names none by its checksum."
       ~type_:[ Object ]
       ~properties:
         [
           ("$comment", Boolean_schema true);
           ( "cases",
             Author.schema ~type_:[ Array ]
               ~items:
                 (Author.schema ~type_:[ Object ]
                    ~properties:
                      [
                        ("why", why);
                        ("representations", representations);
                        ("accept", accept);
                        ("answer", answers);
                      ]
                    ~required:[ "why"; "representations"; "accept"; "answer" ]
                    ~additional_properties:(Boolean_schema false) ())
               ~min_items:1 () );
         ]
       ~required:[ "cases" ] ~additional_properties:(Boolean_schema false)
       ~all_of:[ Author.schema ~ref_:(Author.ref Case_table.v) () ]
       ())
