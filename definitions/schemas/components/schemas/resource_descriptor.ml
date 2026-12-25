open Xynolog_protocol_schema

let v =
  Author.component "ResourceDescriptor"
    (Author.schema
       ~description:
         "Metadata about a resource (1:1 with its URI). JSON-LD subject is \
          @id. Link to concrete bytes via representations."
       ~type_:[ Object ]
       ~properties:
         [
           ( "@context",
             Author.schema
               ~description:"JSON-LD context; URI, object, or array of these."
               ~one_of:
                 [
                   Author.schema ~type_:[ String ] ~format:Uri ();
                   Author.schema ~type_:[ Object ]
                     ~additional_properties:(Boolean_schema true) ();
                   Author.schema ~type_:[ Array ]
                     ~items:
                       (Author.schema
                          ~one_of:
                            [
                              Author.schema ~type_:[ String ] ~format:Uri ();
                              Author.schema ~type_:[ Object ]
                                ~additional_properties:(Boolean_schema true) ();
                            ]
                          ())
                     ();
                 ]
               () );
           ( "@id",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The id of the resource being described." () );
           ( "@type",
             Author.schema
               ~ref_:(Author.ref One_or_more_strings.v)
               ~description:
                 "Type(s) of the resource (IRIs/CURIEs via @context)."
               () );
           ("name", Author.schema ~type_:[ String ] ());
           ("description", Author.schema ~type_:[ String ] ());
           ( "identifier",
             Author.schema
               ~description:"Persistent identifiers (e.g., DOI, URN)."
               ~one_of:
                 [
                   Author.schema ~type_:[ String ] ();
                   Author.schema ~type_:[ Array ]
                     ~items:(Author.schema ~type_:[ String ] ())
                     ~min_items:1 ();
                   Author.schema ~type_:[ Object ]
                     ~properties:
                       [
                         ("@id", Author.schema ~type_:[ String ] ~format:Uri ());
                         ("value", Author.schema ~type_:[ String ] ());
                         ("scheme", Author.schema ~type_:[ String ] ());
                       ]
                     ~additional_properties:(Boolean_schema true) ();
                 ]
               () );
           ( "about",
             Author.schema
               ~ref_:(Author.ref One_or_more_strings.v)
               ~description:"Topics (IRIs or strings)." () );
           ( "sameAs",
             Author.schema ~description:"Equivalent/authoritative references."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ~format:Uri ())
               () );
           ( "isPartOf",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ~format:Uri ())
               () );
           ( "hasPart",
             Author.schema ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ~format:Uri ())
               () );
           ("license", Author.schema ~type_:[ String ] ~format:Uri ());
           ("version", Author.schema ~type_:[ String ] ());
           ("dateCreated", Author.schema ~type_:[ String ] ~format:Date_time ());
           ("dateModified", Author.schema ~type_:[ String ] ~format:Date_time ());
           ( "wasDerivedFrom",
             Author.schema
               ~description:
                 "W3C PROV: the resource, or resources, this one was derived \
                  from, each by its id"
               ~one_of:
                 [
                   Author.schema ~ref_:(Author.ref Resource_id.v) ();
                   Author.schema ~type_:[ Array ]
                     ~items:(Author.schema ~ref_:(Author.ref Resource_id.v) ())
                     ();
                 ]
               () );
           ( "wasAttributedTo",
             Author.schema
               ~ref_:(Author.ref One_or_more_agents.v)
               ~description:
                 "W3C PROV — every party responsible for this resource, \
                  derived by the knowledge base at creation from verified \
                  identities: `[requester, generator]` for a resource a job \
                  made, collapsed to the one agent when the requester made it. \
                  Never accepted from an emitter."
               () );
           ( "generator",
             Author.schema ~ref_:(Author.ref Agent.v)
               ~description:
                 "Who made this resource (W3C Web Annotation model): the \
                  verified emitter of the write that created it, a person or \
                  software alike. Never accepted from an emitter. What the \
                  maker used is `instrument`. A descriptor read from the \
                  graph, as a search's may be, does not carry it."
               () );
           Instrument.member
             "What the resource was made with, each thing by its name, as the \
              upload or command that made it states: its maker's own word, \
              which nothing checks. It says how the resource came to be, so \
              new content leaves it as it is; what the new content was made \
              with is on the resource's display. A clone's is its own, and \
              never its source's. A descriptor read from the record carries it \
              when one was stated. One read from the graph, as a search's may \
              be, does not carry it.";
           ( "conformsTo",
             Author.schema
               ~ref_:(Author.ref One_or_more_uris.v)
               ~description:
                 "Profile/shape URI this resource description conforms to."
               () );
           ( "availableFormats",
             Author.schema
               ~description:
                 "Convenience set summarizing media types across \
                  representations."
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "representations",
             Author.schema
               ~description:
                 "Managed or referenced byte-level renditions of this \
                  resource, each with its `rel`. The one whose `rel` is \
                  `display` is the resource's content."
               ~one_of:
                 [
                   Author.schema ~ref_:(Author.ref Representation.v) ();
                   Author.schema ~type_:[ Array ]
                     ~items:
                       (Author.schema ~ref_:(Author.ref Representation.v) ())
                     ();
                 ]
               () );
           ( "archived",
             Author.schema
               ~description:
                 "Application-specific: Whether this resource is archived"
               ~type_:[ Boolean ] () );
           ( "entityTypes",
             Author.schema
               ~description:
                 "Application-specific: Entity types for this resource"
               ~type_:[ Array ]
               ~items:(Author.schema ~type_:[ String ] ())
               () );
           ( "isDraft",
             Author.schema
               ~description:
                 "Application-specific: Whether this resource is a draft"
               ~type_:[ Boolean ] () );
           ( "madeAs",
             Author.schema ~ref_:(Author.ref Made_as.v)
               ~description:
                 "What the resource was made as, when it was made for a \
                  conversation, as its `yield:created` records it. Absent for \
                  any other: a clone of a message is a document of its own, \
                  and a document a turn points to stays one."
               () );
           ( "sourceAnnotationId",
             Author.schema
               ~ref_:(Author.ref Annotation_id.v)
               ~description:
                 "Application-specific: ID of annotation that triggered \
                  generation"
               () );
           ( "sourceResourceId",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:
                 "Application-specific: ID of source resource for \
                  clones/derivatives"
               () );
           ( "originatedFrom",
             Author.schema
               ~ref_:(Author.ref Resource_origin.v)
               ~description:
                 "The address this resource came from and how it was learned, \
                  as its `yield:created` records them. It says how the \
                  resource came to be, so new content leaves it as it is. A \
                  descriptor read from the record carries it when one was \
                  stated. One read from the graph, as a search's may be, does \
                  not carry it. A clone has none of its own; its source, \
                  `sourceResourceId`, may."
               () );
         ]
       ~required:[ "@context"; "@id"; "name"; "representations" ]
       ~additional_properties:(Boolean_schema true) ())
