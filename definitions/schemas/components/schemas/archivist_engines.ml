open Xynolog_protocol_schema

let v =
  Author.component "ArchivistEngines"
    (Author.schema
       ~description:
         "The engine for each job and each Librarian actor, behind \
          `browse:engines`: a provider and a model, and no credential. It is \
          the knowledge base's Inference document's `engines` as they stand, \
          with no fallback, so a job or an actor absent here has no engine."
       ~type_:[ Object ]
       ~properties:
         [
           ( "jobs",
             Author.schema
               ~description:
                 "The engine each job is done with when software does it, \
                  keyed as a job description is: by `jobType`, for `mark` by \
                  motivation, and for `yield` by what is yielded."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "mark",
                     Author.schema
                       ~description:
                         "The engine for `mark` jobs of each motivation."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( "highlighting",
                             Author.schema ~ref_:(Author.ref Engine.v) () );
                           ( "commenting",
                             Author.schema ~ref_:(Author.ref Engine.v) () );
                           ( "assessing",
                             Author.schema ~ref_:(Author.ref Engine.v) () );
                           ( "linking",
                             Author.schema ~ref_:(Author.ref Engine.v) () );
                           ( "tagging",
                             Author.schema ~ref_:(Author.ref Engine.v) () );
                         ]
                       ~additional_properties:(Boolean_schema false) () );
                   ( "yield",
                     Author.schema
                       ~description:
                         "The engine for `yield` jobs of each thing a model \
                          yields."
                       ~type_:[ Object ]
                       ~properties:
                         [
                           ( Job_yield.resource,
                             Author.schema ~ref_:(Author.ref Engine.v) () );
                         ]
                       ~additional_properties:(Boolean_schema false) () );
                 ]
               ~additional_properties:(Boolean_schema false) () );
           ( "actors",
             Author.schema
               ~description:
                 "The engine each Librarian actor that calls a model asks."
               ~type_:[ Object ]
               ~properties:
                 [
                   ("gatherer", Author.schema ~ref_:(Author.ref Engine.v) ());
                   ("matcher", Author.schema ~ref_:(Author.ref Engine.v) ());
                 ]
               ~additional_properties:(Boolean_schema false) () );
         ]
       ~required:[ "jobs"; "actors" ]
       ~additional_properties:(Boolean_schema false) ())
