open Xynolog_protocol_schema

let v =
  Author.schema_file "smelter" "SmelterReconcileSummary"
    (Author.schema
       ~description:
         "What a Smelter's reconcile came to (SMELTER.md § Reconcile), as its \
          health reports a pass that is done (SmelterHealth's \
          `reconcile.summary`). The first four add up to how many resources it \
          set out to index, less any whose indexing was no longer wanted when \
          its turn came."
       ~type_:[ Object ]
       ~properties:
         [
           ( "resourcesEmbedded",
             Author.schema
               ~description:
                 "How many resources it set out to index were indexed."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "resourcesSkipped",
             Author.schema
               ~description:
                 "How many were skipped, by the reason each was skipped for: a \
                  reason `smelt:settled` carries (SmeltSettled)."
               ~type_:[ Object ]
               ~additional_properties:
                 (Author.schema ~type_:[ Integer ] ~minimum:0.
                    ~maximum:9007199254740991. ())
               () );
           ( "resourcesUnavailable",
             Author.schema ~description:"How many could not be read."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "resourcesFailed",
             Author.schema ~description:"How many failed." ~type_:[ Integer ]
               ~minimum:0. ~maximum:9007199254740991. () );
           ( "resourcesRestamped",
             Author.schema
               ~description:
                 "How many resources it planned to rewrite the entity types of."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "resourcesReanchored",
             Author.schema
               ~description:
                 "How many resources it planned to derive the anchored text of \
                  again."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "resourceVectorsDeleted",
             Author.schema
               ~description:
                 "How many resources it planned to take out of the index."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "annotationsEmbedded",
             Author.schema
               ~description:"How many annotations it planned to index."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "annotationsRestamped",
             Author.schema
               ~description:
                 "How many annotations it planned to rewrite the entity types \
                  of."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "annotationVectorsDeleted",
             Author.schema
               ~description:
                 "How many annotations it planned to take out of the index."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "resourcesEligible",
             Author.schema
               ~description:"How many resources of the catalog have text."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "resourcesIndexed",
             Author.schema
               ~description:"How many resources have points when it ends."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
         ]
       ~required:
         [
           "resourcesEmbedded";
           "resourcesSkipped";
           "resourcesUnavailable";
           "resourcesFailed";
           "resourcesRestamped";
           "resourcesReanchored";
           "resourceVectorsDeleted";
           "annotationsEmbedded";
           "annotationsRestamped";
           "annotationVectorsDeleted";
           "resourcesEligible";
           "resourcesIndexed";
         ]
       ~additional_properties:(Boolean_schema false) ())
