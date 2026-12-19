open Xynolog_protocol_schema

let v =
  Author.table_schema "bus" "reply-bounds"
    (Author.schema
       ~description:
         "definitions/tables/bus/reply_bounds.ml: each list or map an \
          operation's reply carries that its own schema does not bound, and \
          what bounds it."
       ~type_:[ Object ]
       ~properties:
         [
           ( "$comment",
             Author.schema
               ~ref_:(Author.ref_at Case_table.v "/properties/$comment")
               () );
           ( "replies",
             Author.schema
               ~description:"Each operation, by its request's channel."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema
                    ~description:"Each list or map of the reply, by its path."
                    ~type_:[ Object ]
                    ~additional_properties:
                      (Author.schema
                         ~one_of:
                           [
                             Author.schema ~title:"By"
                               ~description:
                                 "A list or map bounded by a member of the \
                                  request."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "by",
                                     Author.schema
                                       ~description:
                                         "The way to the member of the request \
                                          that bounds it, an array or an \
                                          integer with a maximum: the names of \
                                          the members it is within and its \
                                          own, joined by dots."
                                       ~type_:[ String ]
                                       ~pattern:
                                         "^[a-z][A-Za-z]*(\\.[a-z][A-Za-z]*)*$"
                                       () );
                                 ]
                               ~required:[ "by" ]
                               ~additional_properties:(Boolean_schema false) ();
                             Author.schema ~title:"Never"
                               ~description:
                                 "A list or map of a schema the reply shares \
                                  with another operation's, which this one \
                                  never states."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "never",
                                     Author.schema
                                       ~description:"Why it never states it."
                                       ~type_:[ String ] ~pattern:"^since \\S"
                                       () );
                                 ]
                               ~required:[ "never" ]
                               ~additional_properties:(Boolean_schema false) ();
                             Author.schema ~title:"Grows"
                               ~description:
                                 "A list or map not yet bounded, which grows."
                               ~type_:[ Object ]
                               ~properties:
                                 [
                                   ( "grows",
                                     Author.schema
                                       ~description:"What it grows with."
                                       ~type_:[ String ] ~pattern:"^with \\S" ()
                                   );
                                 ]
                               ~required:[ "grows" ]
                               ~additional_properties:(Boolean_schema false) ();
                           ]
                         ())
                    ())
               () );
         ]
       ~required:[ "$comment"; "replies" ]
       ~additional_properties:(Boolean_schema false) ())
