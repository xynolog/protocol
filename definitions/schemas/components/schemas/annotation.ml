open Xynolog_protocol_schema

let v =
  Author.component "Annotation"
    (Author.schema ~type_:[ Object ]
       ~properties:
         [
           ( "@context",
             Author.schema ~description:"W3C Web Annotation JSON-LD context"
               ~type_:[ String ]
               ~enum:[ String_literal "http://www.w3.org/ns/anno.jsonld" ]
               ~default:(String_literal "http://www.w3.org/ns/anno.jsonld") ()
           );
           ( "type",
             Author.schema ~description:"W3C Annotation type" ~type_:[ String ]
               ~enum:[ String_literal "Annotation" ]
               ~default:(String_literal "Annotation") () );
           ("id", Author.schema ~ref_:(Author.ref Annotation_id.v) ());
           ("motivation", Author.schema ~ref_:(Author.ref Motivation.v) ());
           ( "target",
             Author.schema
               ~description:
                 "W3C Web Annotation target: the id of the resource annotated, \
                  when the whole of it is, or an object with source and \
                  optional selector (fragment)"
               ~one_of:
                 [
                   Author.schema ~ref_:(Author.ref Resource_id.v) ();
                   Author.schema ~ref_:(Author.ref Annotation_target.v) ();
                 ]
               () );
           ( "body",
             Author.schema
               ~ref_:(Author.ref Annotation_bodies.v)
               ~description:
                 "W3C Web Annotation body. Optional per the W3C spec — \
                  annotations whose motivation alone is meaningful \
                  (highlighting) legitimately omit it. Present values are \
                  either a single body or a non-empty array of bodies; there \
                  is no empty array."
               () );
           ( "creator",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:
                 "Web Annotation creator — who requested the annotation. \
                  DERIVED by the knowledge base at write time, never accepted \
                  from an emitter (a payload carrying it is refused): the \
                  verified emitter of the write, or, when the write cites a \
                  job, the verified emitter of the job:create that produced \
                  it. A Person for human-requested work; a Software peer for \
                  autonomous-agent work."
               () );
           ( "created",
             Author.schema
               ~description:
                 "When the annotation was MADE — the authoring moment, carried \
                  from the event that created it. Not when a projection \
                  happened to write it: a store that rebuilds from the log \
                  must preserve this value, never restamp it."
               ~type_:[ String ] ~format:Date_time () );
           ("modified", Author.schema ~type_:[ String ] ~format:Date_time ());
           ( "generator",
             Author.schema
               ~ref_:(Author.ref One_or_more_agents.v)
               ~description:
                 "Web Annotation generator — the Software peer that produced \
                  the annotation, when software did. Absent for a person's own \
                  annotation. An emitter may supply it to carry the model's \
                  parameters, but its identity must be the emitter's own: the \
                  knowledge base refuses a generator naming anyone else, and \
                  supplies it from the verified emitter when omitted. One \
                  producer per write — a write carrying the array form is \
                  refused."
               () );
           ( "wasAttributedTo",
             Author.schema
               ~ref_:(Author.ref One_or_more_agents.v)
               ~description:
                 "PROV-O wasAttributedTo — every party responsible for this \
                  annotation, DERIVED by the knowledge base from `creator` and \
                  the verified executor of the write: `[creator, generator]` \
                  when one agent requested the work and software produced it; \
                  collapsed to the one agent when requester and producer are \
                  the same. Never accepted from an emitter."
               () );
         ]
       ~required:[ "@context"; "type"; "id"; "motivation"; "target"; "created" ]
       ())
