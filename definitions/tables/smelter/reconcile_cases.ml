open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Smelter_reconcile_cases

(* The bytes res-1 has, where it is a PDF. *)
let bytes = "sha256:res-1"

(* res-1 is a PDF of those bytes, and has [text], an anchored text: its
   checksum, and that of the bytes it was read from. The index holds [points]
   of it, made from bytes read as [points_of], or remembers having [declined] it:
   the checksum of the bytes, and that of the anchored text of them. *)
let pdf why ?points ?(points_of = "application/pdf") ?declined
    ?(entity_types = []) ?text work : cases_item =
  {
    why;
    index =
      {
        resources =
          (match points with
          | None -> []
          | Some (checksum, anchored_text_checksum) ->
              [
                {
                  id = "res-1";
                  checksum = Some checksum;
                  media_type = Some points_of;
                  anchored_text_checksum;
                  entity_types = [];
                };
              ]);
        declined =
          (match declined with
          | None -> []
          | Some (checksum, anchored_text_checksum) ->
              [
                {
                  id = "res-1";
                  checksum;
                  media_type = "application/pdf";
                  anchored_text_checksum;
                };
              ]);
        annotations = [];
      };
    catalog =
      [
        {
          id = "res-1";
          media_type = Some "application/pdf";
          checksum = Some bytes;
          anchored_text =
            (match text with
            | None -> None
            | Some (checksum, content_checksum) ->
                Some { checksum; content_checksum });
          entity_types;
          annotations = [];
        };
      ];
    work;
  }

let v =
  Author.table "smelter" "reconcile-cases" ~stamp
    {
      comment =
        "The work a Smelter plans when it starts, as every implementation of \
         the Smelter must plan it. A Smelter that starts reads two things and \
         compares them: what its vector index holds, and what the catalog says \
         the knowledge base holds. Where they differ it plans work, and then \
         does it. This table is the plan and nothing after it: not how the \
         work is done, and not what the Smelter counts and reports when it is \
         done. Every Smelter runs every case and fails on a difference, in \
         whatever language it is written. WHAT A CASE STATES. `index` is what \
         the vector index holds. Its `resources` are the resources it holds \
         points for, each with what those points carry: the `checksum` of the \
         bytes they were made from, the `mediaType` those bytes were read as \
         and the `anchoredTextChecksum` of the anchored text they were cut \
         from, each absent when the points carry none, and their \
         `entityTypes`. Its `declined` are the resources it remembers \
         declining, whose bytes gave no text: each with the `checksum` of \
         those bytes, the `mediaType` they were read as and the \
         `anchoredTextChecksum` of the anchored text that says so, or that has \
         no text in it, where there was one. A resource is in one of the two \
         or in neither. Its `annotations` are the annotations it holds a point \
         for, each with its id and the `entityTypes` its point carries: the \
         plan is told nothing else of such a point, and not which resource its \
         annotation is on. `catalog` is the resources of the knowledge base \
         that are not archived, each with the `mediaType` and the `checksum` \
         of its display, its `anchoredText` where it has one, with its own \
         `checksum` and the `contentChecksum` of the bytes it was read from, \
         its `entityTypes`, and its `annotations`, each with its id, its \
         `quote` and the `entityTypes` its body states. The `quote` is the \
         text its target quotes, which is the empty string when it quotes \
         none. The `checksum` is absent when the catalog states none, and both \
         it and the `mediaType` are absent for a resource that has no display. \
         A list of entity types states each type once. An archived resource is \
         not in the catalog at all, and neither are its annotations: a Smelter \
         asks the catalog for the resources that are not archived, so to the \
         plan a resource that was archived and one that is gone are the same. \
         `work` is what is planned: each item has a `kind` and says what it is \
         about. WHAT A MEDIA TYPE MEANS is not this table's to say. Whether a \
         type has text a Smelter reads, and whether that text is derived, is \
         read from definitions/tables/media_types/registry.ml: a type whose \
         `textSource` is `none` has no text, and the text of one whose \
         `textSource` is `derived` is its anchored text. A type the registry \
         does not list is decoded when it is a `text/` type, and has no text \
         otherwise. A type is looked up without its parameters. A resource \
         that has no display has no media type, and so no text. A case here \
         states a media type and the work that follows from it. THE TEXT A \
         RESOURCE HAS, where its text is derived, is its `anchoredText` where \
         that was read from the bytes the resource has: its `contentChecksum` \
         is the `checksum` the catalog states of the display. An anchored text \
         read from other bytes is none, as no reader takes it \
         (definitions/tables/text/anchored_text_cases.ml). THE RULE, OF \
         RESOURCES. `purge` a `resource`, which takes out its points and what \
         is remembered of its decline: the index holds either of it, and it is \
         not a resource of the catalog whose media type has text. A resource \
         of the catalog whose media type has text is planned at most one of \
         `embed` and `restamp`. One whose text is derived, and that has none, \
         is never embedded: there is nothing to index until somebody adds a \
         text, so the points it has stay, whatever bytes and whatever text \
         they were made from, and so does what is remembered of its decline. \
         `embed` any other, which indexes its text in place of whatever points \
         it has: it has no points, and the index remembers no decline of the \
         checksum and the media type the catalog states of it and, where its \
         text is derived, of the text it has; or the catalog states its \
         checksum and its points do not carry that checksum, carrying another \
         or none; or its points carry another media type than the catalog \
         states, or none; or its text is derived, and the points were not cut \
         from the text it has. A media type is compared as it is written, with \
         whatever parameters it states: the same bytes read as another type \
         are another text. A catalog that states no checksum does not say \
         which bytes a resource has, so a remembered decline keeps no such \
         resource from being embedded where its text is decoded, and where it \
         is derived it has none. Otherwise `restamp` it, which rewrites the \
         entity types its points carry and embeds nothing: its points carry \
         other entity types than the catalog's, compared in no order, and it \
         may be one whose text is derived and that has none. A catalog that \
         states no checksum for a resource does not say whether its bytes \
         changed, nor whether an anchored text was read from them: such a \
         resource is embedded only when its text is decoded and it has no \
         points. THE RULE, OF ANNOTATIONS. An annotation quotes text when its \
         quote has a character that is not white space. White space is the \
         characters Unicode gives the White_Space property, as \
         definitions/tables/text/chunk_cases.ml counts it, and no language's \
         own trimming: the next line (U+0085) is white space, and the byte \
         order mark (U+FEFF) and the four separators U+001C to U+001F are not. \
         `embed-annotation` an `annotation`, naming the `resource` it is on: \
         it is on a resource of the catalog, whatever that resource's media \
         type; it quotes text; and it has no point. `restamp-annotation` an \
         `annotation`, naming the `resource` it is on, which rewrites the \
         entity types its point carries and embeds nothing: it is such an \
         annotation, it has a point, and its point carries other entity types \
         than its body states, compared in no order. `purge-annotation` an \
         `annotation`, which takes its point out: the index holds a point for \
         it, and it is not an annotation of the catalog that quotes text. THE \
         ORDER. A plan is a list, and one order in it is part of the rule: \
         where a plan has both an `embed` of a resource and an \
         `embed-annotation` on that resource, the `embed` comes first. An \
         annotation's point takes the mark of text read from pixels from its \
         resource's points, as they are when the annotation is indexed, so the \
         resource is indexed first. The work is otherwise in no stated order: \
         the order of the work for different resources is not part of the \
         rule. Every list of a case is a set, stated in no order, and its \
         `work` is one too: no case shows the order above, and a runner checks \
         it of every plan it is given. Add a case here before changing an \
         implementation.";
      cases =
        [
          {
            why =
              "nothing is planned where the two agree: each resource with text \
               has points that carry the catalog's checksum and entity types, \
               the PDF's name the anchored text it has, each annotation that \
               quotes text has its point, and an image, with an annotation \
               that quotes nothing, has no points";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [ "Person" ];
                    };
                    {
                      id = "res-2";
                      checksum = Some "sha256:res-2";
                      media_type = Some "application/pdf";
                      anchored_text_checksum = Some "sha256:text-2";
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations =
                  [
                    { id = "ann-1"; entity_types = [] };
                    { id = "ann-2"; entity_types = [] };
                  ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [ "Person" ];
                  annotations =
                    [
                      { id = "ann-1"; quote = "Black Hawk"; entity_types = [] };
                    ];
                };
                {
                  id = "res-2";
                  media_type = Some "application/pdf";
                  checksum = Some "sha256:res-2";
                  anchored_text =
                    Some
                      {
                        checksum = "sha256:text-2";
                        content_checksum = "sha256:res-2";
                      };
                  entity_types = [];
                  annotations =
                    [
                      {
                        id = "ann-2";
                        quote = "the treaty of 1804";
                        entity_types = [];
                      };
                    ];
                };
                {
                  id = "res-3";
                  media_type = Some "image/png";
                  checksum = Some "sha256:res-3";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [ { id = "ann-3"; quote = ""; entity_types = [] } ];
                };
              ];
            work = [];
          };
          {
            why =
              "a resource of the catalog whose media type has text, and which \
               has no points, is indexed";
            index = { resources = []; declined = []; annotations = [] };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "points that carry another checksum than the catalog states were \
               made from earlier bytes: the resource is indexed again";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1-before";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "points that carry no checksum, where the catalog states one, \
               are not known to be of the bytes the resource has now: it is \
               indexed again";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = None;
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "a resource whose bytes and whose entity types both changed is \
               indexed again and nothing more: indexing it gives its new \
               points its entity types as they now are";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1-before";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [ "Place" ];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [ "Person" ];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "a resource for which the catalog states no checksum, and which \
               has no points, is indexed";
            index = { resources = []; declined = []; annotations = [] };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = None;
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "a catalog that states no checksum for a resource does not say \
               whether its bytes changed: a resource that has points is not \
               indexed again, whether those points carry a checksum or none";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                    {
                      id = "res-2";
                      checksum = None;
                      media_type = Some "text/plain";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = None;
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
                {
                  id = "res-2";
                  media_type = Some "text/plain";
                  checksum = None;
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [];
          };
          {
            why =
              "entity types are compared where the catalog states no checksum \
               too: points that carry other entity types have them rewritten";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [ "Place" ];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = None;
                  anchored_text = None;
                  entity_types = [ "Person" ];
                  annotations = [];
                };
              ];
            work = [ Restamp { resource = "res-1" } ];
          };
          {
            why =
              "points that carry the catalog's checksum and other entity types \
               have their entity types rewritten: the resource is not indexed \
               again";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [ "Place" ];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [ "Person" ];
                  annotations = [];
                };
              ];
            work = [ Restamp { resource = "res-1" } ];
          };
          {
            why =
              "an entity type given to one resource and one taken from \
               another, while the Smelter was not running: each resource's \
               points have their entity types rewritten";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                    {
                      id = "res-2";
                      checksum = Some "sha256:res-2";
                      media_type = Some "text/plain";
                      anchored_text_checksum = None;
                      entity_types = [ "Question" ];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [ "Question" ];
                  annotations = [];
                };
                {
                  id = "res-2";
                  media_type = Some "text/plain";
                  checksum = Some "sha256:res-2";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work =
              [ Restamp { resource = "res-1" }; Restamp { resource = "res-2" } ];
          };
          {
            why =
              "entity types are compared in no order: points that carry the \
               catalog's entity types in another order are left alone";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [ "Person"; "Place" ];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [ "Place"; "Person" ];
                  annotations = [];
                };
              ];
            work = [];
          };
          pdf
            "a PDF whose points were cut from the anchored text it has is left \
             alone"
            ~points:(bytes, Some "sha256:text-1")
            ~text:("sha256:text-1", bytes) [];
          pdf
            "a PDF whose points were cut from another anchored text than it \
             has is indexed again, from the one it has: somebody added one \
             while the Smelter was not running"
            ~points:(bytes, Some "sha256:text-0")
            ~text:("sha256:text-1", bytes)
            [ Embed { resource = "res-1" } ];
          pdf
            "a PDF whose points do not say which anchored text they were cut \
             from is indexed again, from the one it has"
            ~points:(bytes, None) ~text:("sha256:text-1", bytes)
            [ Embed { resource = "res-1" } ];
          pdf
            "a PDF that has no anchored text is left alone, and keeps its \
             points: the text they were cut from is not in the record any \
             more, and there is no other to index"
            ~points:(bytes, Some "sha256:text-1")
            [];
          pdf
            "so is one whose points name no anchored text: they are found \
             until somebody adds one"
            ~points:(bytes, None) [];
          pdf
            "an anchored text read from other bytes than the PDF has is none, \
             though its points were cut from it: the PDF is left alone"
            ~points:(bytes, Some "sha256:text-1")
            ~text:("sha256:text-1", "sha256:res-1-before")
            [];
          pdf
            "a PDF whose bytes changed, and which has no text read from the \
             bytes it has now, keeps the points of those it had: it is found \
             by its old passages until the new text is there"
            ~points:("sha256:res-1-before", Some "sha256:text-1")
            ~text:("sha256:text-1", "sha256:res-1-before")
            [];
          pdf
            "a resource whose bytes were plain text and are a PDF's now keeps \
             its points so too, though they carry another media type"
            ~points:("sha256:res-1-before", None)
            ~points_of:"text/plain" [];
          pdf
            "a PDF that has no text yet, and whose points carry other entity \
             types, has them rewritten, whatever bytes the points were made \
             from"
            ~points:("sha256:res-1-before", Some "sha256:text-1")
            ~entity_types:[ "Person" ]
            ~text:("sha256:text-1", "sha256:res-1-before")
            [ Restamp { resource = "res-1" } ];
          pdf
            "a PDF whose bytes changed, and whose anchored text was read from \
             the bytes it has now, is indexed again from that text"
            ~points:("sha256:res-1-before", Some "sha256:text-0")
            ~text:("sha256:text-1", bytes)
            [ Embed { resource = "res-1" } ];
          pdf
            "a PDF whose points were cut from the text it has, and carry other \
             entity types, has them rewritten: it is not indexed again"
            ~points:(bytes, Some "sha256:text-1")
            ~entity_types:[ "Person" ] ~text:("sha256:text-1", bytes)
            [ Restamp { resource = "res-1" } ];
          pdf
            "a PDF whose points were cut from another text, and carry other \
             entity types, is indexed again and nothing more: indexing it \
             gives its new points its entity types as they now are"
            ~points:(bytes, Some "sha256:text-0")
            ~entity_types:[ "Person" ] ~text:("sha256:text-1", bytes)
            [ Embed { resource = "res-1" } ];
          pdf "a PDF that has an anchored text and no points is indexed from it"
            ~text:("sha256:text-1", bytes)
            [ Embed { resource = "res-1" } ];
          pdf "a PDF that has neither is not indexed: there is no text to index"
            [];
          pdf
            "a PDF whose decline the index remembers by the anchored text that \
             says it is left alone"
            ~declined:(bytes, Some "sha256:text-1")
            ~text:("sha256:text-1", bytes) [];
          pdf
            "a PDF that was declined, and has another anchored text now, is \
             indexed from it: somebody wrote its text out"
            ~declined:(bytes, Some "sha256:text-0")
            ~text:("sha256:text-1", bytes)
            [ Embed { resource = "res-1" } ];
          pdf
            "a remembered decline that names no anchored text says nothing of \
             the one the PDF has: it is indexed"
            ~declined:(bytes, None) ~text:("sha256:text-1", bytes)
            [ Embed { resource = "res-1" } ];
          pdf
            "a PDF that was declined, and has no anchored text now, is left \
             alone, with what is remembered of its decline"
            ~declined:(bytes, Some "sha256:text-1")
            [];
          pdf "so is one whose remembered decline names none"
            ~declined:(bytes, None) [];
          {
            why =
              "a PDF for which the catalog states no checksum is not indexed \
               for its anchored text, whatever that was read from, and whether \
               or not it has points: the catalog does not say which bytes it \
               has now";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "application/pdf";
                      anchored_text_checksum = Some "sha256:text-0";
                      entity_types = [];
                    };
                    {
                      id = "res-2";
                      checksum = Some "sha256:res-2";
                      media_type = Some "application/pdf";
                      anchored_text_checksum = Some "sha256:text-2";
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "application/pdf";
                  checksum = None;
                  anchored_text =
                    Some
                      {
                        checksum = "sha256:text-1";
                        content_checksum = "sha256:res-1";
                      };
                  entity_types = [];
                  annotations = [];
                };
                {
                  id = "res-2";
                  media_type = Some "application/pdf";
                  checksum = None;
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
                {
                  id = "res-3";
                  media_type = Some "application/pdf";
                  checksum = None;
                  anchored_text =
                    Some
                      {
                        checksum = "sha256:text-3";
                        content_checksum = "sha256:res-3";
                      };
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [];
          };
          {
            why =
              "a resource whose text is decoded has no anchored text, and is \
               wanted to have none: with points that carry the catalog's \
               checksum and entity types it is left alone";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/plain";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/plain";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [];
          };
          {
            why =
              "points of a resource the catalog does not list are taken out, \
               and those of a resource it lists are left alone";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                    {
                      id = "res-2";
                      checksum = Some "sha256:res-2";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Purge { resource = "res-2" } ];
          };
          {
            why =
              "points of a resource the catalog lists, whose media type has no \
               text, are taken out";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "image/png";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Purge { resource = "res-1" } ];
          };
          {
            why =
              "a resource of the catalog that has no representation has no \
               media type, and so no text: its points are taken out, and its \
               annotations are read all the same, so one that quotes text and \
               has no point is indexed";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = None;
                  checksum = None;
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = "Black Hawk"; entity_types = [] };
                    ];
                };
              ];
            work =
              [
                Purge { resource = "res-1" };
                Embed_annotation { annotation = "ann-1"; resource = "res-1" };
              ];
          };
          {
            why =
              "a `text/` media type the registry does not list is decoded: a \
               resource of such a type, with no points, is indexed";
            index = { resources = []; declined = []; annotations = [] };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/x-unheard-of";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "a media type the registry does not list, and which is not a \
               `text/` type, has no text: points of a resource of such a type \
               are taken out";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "application/x-unheard-of";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Purge { resource = "res-1" } ];
          };
          {
            why =
              "a media type is looked up without its parameters: a resource \
               stated as JSON in UTF-8, with no points, is indexed as any JSON \
               is";
            index = { resources = []; declined = []; annotations = [] };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "application/json; charset=utf-8";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why = "an annotation that quotes text, and has no point, is indexed";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = "Black Hawk"; entity_types = [] };
                    ];
                };
              ];
            work =
              [ Embed_annotation { annotation = "ann-1"; resource = "res-1" } ];
          };
          {
            why =
              "an annotation that quotes no text has no point and is given \
               none, and neither is one that quotes only white space";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = ""; entity_types = [] };
                      { id = "ann-2"; quote = " \t\n"; entity_types = [] };
                    ];
                };
              ];
            work = [];
          };
          {
            why =
              "a point whose annotation no longer quotes text is taken out, \
               whether the annotation now quotes nothing or only white space";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations =
                  [
                    { id = "ann-1"; entity_types = [] };
                    { id = "ann-2"; entity_types = [] };
                  ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = ""; entity_types = [] };
                      { id = "ann-2"; quote = " \t\n"; entity_types = [] };
                    ];
                };
              ];
            work =
              [
                Purge_annotation { annotation = "ann-1" };
                Purge_annotation { annotation = "ann-2" };
              ];
          };
          {
            why =
              "white space is what Unicode gives the White_Space property: a \
               quote that is the next line (U+0085) alone, or an ideographic \
               space (U+3000) and the next line, quotes no text, so its \
               annotation has no point and a point it had is taken out";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [ { id = "ann-1"; entity_types = [] } ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = ""; entity_types = [] };
                      { id = "ann-2"; quote = "　"; entity_types = [] };
                    ];
                };
              ];
            work = [ Purge_annotation { annotation = "ann-1" } ];
          };
          {
            why =
              "a byte order mark (U+FEFF) and a unit separator (U+001F) do not \
               have the White_Space property: a quote that is either alone \
               quotes text, so its annotation is indexed where it has no point \
               and keeps the point it has";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [ { id = "ann-2"; entity_types = [] } ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = "﻿"; entity_types = [] };
                      { id = "ann-2"; quote = "\x1f"; entity_types = [] };
                    ];
                };
              ];
            work =
              [ Embed_annotation { annotation = "ann-1"; resource = "res-1" } ];
          };
          {
            why =
              "the annotations of every resource of the catalog are read, \
               whatever its media type: on a resource whose media type has no \
               text, an annotation that quotes text and has no point is \
               indexed, and one that has a point keeps it";
            index =
              {
                resources = [];
                declined = [];
                annotations = [ { id = "ann-2"; entity_types = [] } ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "image/png";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = "Rock Island"; entity_types = [] };
                      { id = "ann-2"; quote = "Saukenuk"; entity_types = [] };
                    ];
                };
              ];
            work =
              [ Embed_annotation { annotation = "ann-1"; resource = "res-1" } ];
          };
          {
            why =
              "a point whose annotation is not among the catalog's is taken \
               out, though the resource it was on is still there";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations =
                  [
                    { id = "ann-1"; entity_types = [] };
                    { id = "ann-2"; entity_types = [] };
                  ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = "Black Hawk"; entity_types = [] };
                    ];
                };
              ];
            work = [ Purge_annotation { annotation = "ann-2" } ];
          };
          {
            why =
              "a resource that was archived is not in the catalog, and neither \
               are its annotations: its points and theirs are taken out, and \
               those of the resource still listed are left alone";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                    {
                      id = "res-2";
                      checksum = Some "sha256:res-2";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations =
                  [
                    { id = "ann-1"; entity_types = [] };
                    { id = "ann-2"; entity_types = [] };
                  ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = "Black Hawk"; entity_types = [] };
                    ];
                };
              ];
            work =
              [
                Purge { resource = "res-2" };
                Purge_annotation { annotation = "ann-2" };
              ];
          };
          {
            why =
              "an index that holds nothing is filled whole: every resource \
               that has text is indexed, and every annotation that quotes \
               text; each resource, the PDF as the other, is planned before \
               the annotation on it";
            index = { resources = []; declined = []; annotations = [] };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [ "Person" ];
                  annotations =
                    [
                      { id = "ann-1"; quote = "Black Hawk"; entity_types = [] };
                      { id = "ann-2"; quote = ""; entity_types = [] };
                    ];
                };
                {
                  id = "res-2";
                  media_type = Some "application/pdf";
                  checksum = Some "sha256:res-2";
                  anchored_text =
                    Some
                      {
                        checksum = "sha256:text-2";
                        content_checksum = "sha256:res-2";
                      };
                  entity_types = [];
                  annotations =
                    [
                      {
                        id = "ann-3";
                        quote = "the treaty of 1804";
                        entity_types = [];
                      };
                    ];
                };
                {
                  id = "res-3";
                  media_type = Some "image/png";
                  checksum = Some "sha256:res-3";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [ { id = "ann-4"; quote = ""; entity_types = [] } ];
                };
              ];
            work =
              [
                Embed { resource = "res-1" };
                Embed { resource = "res-2" };
                Embed_annotation { annotation = "ann-1"; resource = "res-1" };
                Embed_annotation { annotation = "ann-3"; resource = "res-2" };
              ];
          };
          {
            why =
              "a point that carries other entity types than its annotation's \
               body states has them rewritten, and nothing is embedded: a body \
               changes nothing an annotation quotes";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [ { id = "ann-1"; entity_types = [ "Person" ] } ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      {
                        id = "ann-1";
                        quote = "Black Hawk";
                        entity_types = [ "Person"; "Leader" ];
                      };
                    ];
                };
              ];
            work =
              [
                Restamp_annotation { annotation = "ann-1"; resource = "res-1" };
              ];
          };
          {
            why =
              "a point that carries entity types where its annotation's body \
               now states none has them rewritten";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [ { id = "ann-1"; entity_types = [ "Person" ] } ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = "Black Hawk"; entity_types = [] };
                    ];
                };
              ];
            work =
              [
                Restamp_annotation { annotation = "ann-1"; resource = "res-1" };
              ];
          };
          {
            why =
              "an annotation's entity types are compared in no order: a point \
               that carries its body's entity types in another order is left \
               alone";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations =
                  [ { id = "ann-1"; entity_types = [ "Leader"; "Person" ] } ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      {
                        id = "ann-1";
                        quote = "Black Hawk";
                        entity_types = [ "Person"; "Leader" ];
                      };
                    ];
                };
              ];
            work = [];
          };
          {
            why =
              "an annotation that has no point is indexed and nothing more, \
               whatever entity types its body states: indexing it gives its \
               point its entity types as they now are";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      {
                        id = "ann-1";
                        quote = "Black Hawk";
                        entity_types = [ "Person" ];
                      };
                    ];
                };
              ];
            work =
              [ Embed_annotation { annotation = "ann-1"; resource = "res-1" } ];
          };
          {
            why =
              "a point whose annotation no longer quotes text is taken out and \
               nothing more, though its body states other entity types than \
               the point carries";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [ { id = "ann-1"; entity_types = [ "Person" ] } ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations =
                    [
                      { id = "ann-1"; quote = ""; entity_types = [ "Leader" ] };
                    ];
                };
              ];
            work = [ Purge_annotation { annotation = "ann-1" } ];
          };
          {
            why =
              "an annotation's entity types are compared whatever its \
               resource's media type, and apart from its resource's: on an \
               image, which has no points, a point that carries other entity \
               types than its annotation's body states has them rewritten, and \
               the resource's own entity types are no part of it";
            index =
              {
                resources = [];
                declined = [];
                annotations = [ { id = "ann-1"; entity_types = [ "Person" ] } ];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "image/png";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [ "Person" ];
                  annotations =
                    [
                      {
                        id = "ann-1";
                        quote = "Black Hawk";
                        entity_types = [ "Place" ];
                      };
                    ];
                };
              ];
            work =
              [
                Restamp_annotation { annotation = "ann-1"; resource = "res-1" };
              ];
          };
          {
            why =
              "points that carry the catalog's checksum and another media type \
               than the catalog states are of the same bytes read as another \
               type, which is another text: the resource is indexed again";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/plain";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "application/pdf";
                  checksum = Some "sha256:res-1";
                  anchored_text =
                    Some
                      {
                        checksum = "sha256:text-1";
                        content_checksum = "sha256:res-1";
                      };
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "points that carry no media type, where they carry the catalog's \
               checksum, do not say what their bytes were read as: the \
               resource is indexed again";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = None;
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "a media type is compared as it is written, with its parameters: \
               points of bytes read as plain text in UTF-8 are not points of \
               the same bytes read as plain text of no stated encoding, and \
               the resource is indexed again";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/plain; charset=utf-8";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/plain";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "a resource that has no points, and whose decline the index \
               remembers by the checksum and the media type the catalog \
               states, is not indexed again: its bytes gave no text, and they \
               are the bytes it still has";
            index =
              {
                resources = [];
                declined =
                  [
                    {
                      id = "res-1";
                      checksum = "sha256:res-1";
                      media_type = "text/markdown";
                      anchored_text_checksum = None;
                    };
                  ];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [];
          };
          {
            why =
              "a remembered decline of other bytes than the catalog states \
               says nothing of the bytes the resource has now: it is indexed";
            index =
              {
                resources = [];
                declined =
                  [
                    {
                      id = "res-1";
                      checksum = "sha256:res-1-before";
                      media_type = "text/markdown";
                      anchored_text_checksum = None;
                    };
                  ];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "a remembered decline of the same bytes read as another media \
               type says nothing of them read as the catalog's: the resource \
               is indexed";
            index =
              {
                resources = [];
                declined =
                  [
                    {
                      id = "res-1";
                      checksum = "sha256:res-1";
                      media_type = "text/plain";
                      anchored_text_checksum = None;
                    };
                  ];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "a catalog that states no checksum for a resource does not say \
               that its bytes are the ones that were declined: the resource is \
               indexed, whatever the index remembers";
            index =
              {
                resources = [];
                declined =
                  [
                    {
                      id = "res-1";
                      checksum = "sha256:res-1";
                      media_type = "text/markdown";
                      anchored_text_checksum = None;
                    };
                  ];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "text/markdown";
                  checksum = None;
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Embed { resource = "res-1" } ];
          };
          {
            why =
              "what the index remembers of the decline of a resource the \
               catalog does not list is taken out, as its points would be";
            index =
              {
                resources = [];
                declined =
                  [
                    {
                      id = "res-1";
                      checksum = "sha256:res-1";
                      media_type = "text/markdown";
                      anchored_text_checksum = None;
                    };
                  ];
                annotations = [];
              };
            catalog = [];
            work = [ Purge { resource = "res-1" } ];
          };
          {
            why =
              "what the index remembers of the decline of a resource whose \
               media type now has no text is taken out: a type with no text is \
               told from the catalog, and nothing is remembered of it";
            index =
              {
                resources = [];
                declined =
                  [
                    {
                      id = "res-1";
                      checksum = "sha256:res-1";
                      media_type = "text/markdown";
                      anchored_text_checksum = None;
                    };
                  ];
                annotations = [];
              };
            catalog =
              [
                {
                  id = "res-1";
                  media_type = Some "image/png";
                  checksum = Some "sha256:res-1";
                  anchored_text = None;
                  entity_types = [];
                  annotations = [];
                };
              ];
            work = [ Purge { resource = "res-1" } ];
          };
          {
            why =
              "against a catalog that lists nothing, every point is taken out: \
               each resource's and each annotation's";
            index =
              {
                resources =
                  [
                    {
                      id = "res-1";
                      checksum = Some "sha256:res-1";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [ "Person" ];
                    };
                    {
                      id = "res-2";
                      checksum = Some "sha256:res-2";
                      media_type = Some "text/markdown";
                      anchored_text_checksum = None;
                      entity_types = [];
                    };
                  ];
                declined = [];
                annotations =
                  [
                    { id = "ann-1"; entity_types = [] };
                    { id = "ann-2"; entity_types = [] };
                  ];
              };
            catalog = [];
            work =
              [
                Purge { resource = "res-1" };
                Purge { resource = "res-2" };
                Purge_annotation { annotation = "ann-1" };
                Purge_annotation { annotation = "ann-2" };
              ];
          };
        ];
    }
