open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Worker_citation_cases

let v =
  Author.table "worker" "citation-cases" ~stamp
    {
      comment =
        "How a worker resolves the citations in a text it generated under \
         `cite`, as every worker must resolve them. The model was asked to \
         wrap the words of each claim in a token naming the source it rests \
         on: `[[<resourceId>: <claim>]]`, or `[[<resourceId>/<annotationId>: \
         <claim>]]` where the passage it read came from an annotation. A token \
         is transport, never content: every token is taken out of the text, a \
         marked token leaving its claim where it stood and a bare token its \
         source's name, and each citation that names what the context really \
         showed becomes a citation of exactly those words. Nothing is guessed. \
         THE TOKENS. A token is bare or marked. A BARE token is `[[`, an id, \
         optionally `/` and a second id, then `]]`, where an id is one or more \
         characters none of which is white space, `[`, `]` or `/`. A MARKED \
         token is `[[`, one or more citations separated by commas, `:`, then \
         its claim up to the first `]]` after the `:`, which ends it; a \
         citation is an id, optionally `/` and a second id, where an id is one \
         or more characters none of which is white space, `[`, `]`, `/`, `,` \
         or `:`, and white space may stand on either side of a comma. Anything \
         else in double brackets is no token and stays in the text. Tokens are \
         taken left to right, and one that can be read as marked is marked. A \
         MARKED token whose claim is not empty is replaced by its CLAIM: what \
         stands between its `:` and its `]]`, less the white space at its \
         ends. Each of its citations cites the claim, in the order the token \
         lists them. A BARE token is replaced by its source's NAME, the one \
         `contextNames` holds for its first id, written as `format` writes it \
         (below), and its citation cites the name as written. A marked token \
         whose claim is empty is taken as bare tokens are, one for each of its \
         citations, in order, each put where the one before it ended. Where a \
         token puts something in its place, the text since the token before it \
         is kept as it is. Where it puts nothing, that text is kept less the \
         run of spaces and tabs at its very end; a line end is neither, so \
         spaces that stand before a line end are not at the end and are kept \
         with it. The text after the last token is kept as it is. What a token \
         puts in the text is never read for tokens. A citation makes none, and \
         is `dropped`, when its first id is not a ResourceId \
         (definitions/tables/identifiers/kinds.ml) or is not one of \
         `contextResourceIds`; when it has a second id and that id is not an \
         AnnotationId (the same file) or is not one of `contextAnnotationIds`; \
         or, of a bare token, when `contextNames` holds no name for its \
         source: the token then puts nothing in its place. A marked token's \
         claim stays in the text whether any of its citations cites it or none \
         does. What a model invents is never linked, and no id is ever written \
         into the text as a name. THE NAME. `format` is the media type the \
         text is written in: text/plain, text/markdown, or application/pdf, \
         whose text is the Typst source the model wrote. In text/plain a name \
         is written as it is. In text/markdown and in application/pdf each of \
         its ASCII punctuation characters, the 32 of \
         `!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~`, is written after a backslash, \
         which both read as that character itself, so that no part of a name \
         is read as markup wherever it stands. No other character is. `start` \
         and `end` are offsets in the resolved text, counting its code points \
         (definitions/tables/text/offset_cases.ml), a character outside the \
         Basic Multilingual Plane being one; `exact` is the text between them, \
         so a name's citation quotes the name as written, backslashes and all; \
         and `annotationId` is the citation's second id where it had one. \
         `dropped` lists the first id of each dropped citation, in order: the \
         worker logs a warning for each. White space is what Unicode gives the \
         White_Space property; no case rests on U+0085 or U+FEFF, about which \
         implementations disagree. `contexts` holds which ids a gathered \
         context makes citable, and the names it gives them. `resourceIds`, a \
         set: its focus resource (for a focus that is an annotation, the \
         resource the annotation is in), every node of its graph that is a \
         resource, the resource of every semantically similar passage, and \
         every key of a resource focus's related content. `annotationIds`, a \
         set: the annotation of every semantically similar passage that came \
         from one, and no other: not the annotation a focus is, and not an \
         annotation among the graph's nodes. `names`, from a resource id to \
         its name: the first name the context gives the resource, read in the \
         order the focus's `name`, a graph node's `label`, a similar passage's \
         `resourceName`, that is more than white space and more than the \
         resource's id, less the white space at its ends. A key of the related \
         content gives none. So a resource the context names only by its id, \
         as the Librarian labels a citer whose view it could not read, has no \
         name: a bare token cannot cite it, and a marked one can. Neither set \
         nor `names` has an entry where there is no context. Every worker runs \
         every case against its resolving of citation tokens and its \
         collecting of the ids a model may cite, in whatever language it is \
         written. Add a case here before changing an implementation.";
      cases =
        [
          {
            why =
              "a bare token is replaced by its source's name where it stood, \
               the space before it kept, and its citation is exactly that \
               name: nothing is guessed";
            text = "Paris is the capital of France, as [[ctx-9]] says.";
            format = Text_markdown;
            context_resource_ids = [ "src-1"; "ctx-9" ];
            context_annotation_ids = [];
            context_names =
              [ ("src-1", "Source Doc"); ("ctx-9", "Context Doc") ];
            resolved =
              {
                text = "Paris is the capital of France, as Context Doc says.";
                citations =
                  [
                    {
                      resource_id = "ctx-9";
                      annotation_id = None;
                      start = 35;
                      end_ = 46;
                      exact = "Context Doc";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a bare token after a finished sentence is replaced all the \
               same: the text reads as a fragment, and the link is on the name";
            text = "Paris is the capital of France. [[ctx-9]] It is large.";
            format = Text_markdown;
            context_resource_ids = [ "src-1"; "ctx-9" ];
            context_annotation_ids = [];
            context_names =
              [ ("src-1", "Source Doc"); ("ctx-9", "Context Doc") ];
            resolved =
              {
                text =
                  "Paris is the capital of France. Context Doc It is large.";
                citations =
                  [
                    {
                      resource_id = "ctx-9";
                      annotation_id = None;
                      start = 32;
                      end_ = 43;
                      exact = "Context Doc";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "the name is the context's, never the model's: a name written in \
               a token is no id the context showed, and the token is taken out \
               and cites nothing";
            text = "Built in [[Rome]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved = { text = "Built in."; citations = [] };
            dropped = [ "Rome" ];
          };
          {
            why = "two bare tokens are two names, each cited where it was put";
            text = "Compare [[r1]] with [[r2]].";
            format = Text_markdown;
            context_resource_ids = [ "r1"; "r2" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome"); ("r2", "Tea Notes") ];
            resolved =
              {
                text = "Compare Rome with Tea Notes.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 8;
                      end_ = 12;
                      exact = "Rome";
                    };
                    {
                      resource_id = "r2";
                      annotation_id = None;
                      start = 18;
                      end_ = 27;
                      exact = "Tea Notes";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a bare token that names an annotation the context showed \
               carries that annotation's id, and is replaced by its resource's \
               name";
            text = "Ice melts, says [[r1/ann-7]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [ "ann-7" ];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "Ice melts, says Rome.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = Some "ann-7";
                      start = 16;
                      end_ = 20;
                      exact = "Rome";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "an id the context did not hold is a model's invention: the \
               token is taken out with the space before it, puts nothing in \
               its place, and cites nothing";
            text = "A bold claim [[not-in-context]].";
            format = Text_markdown;
            context_resource_ids = [ "src-1"; "ctx-9" ];
            context_annotation_ids = [];
            context_names =
              [ ("src-1", "Source Doc"); ("ctx-9", "Context Doc") ];
            resolved = { text = "A bold claim."; citations = [] };
            dropped = [ "not-in-context" ];
          };
          {
            why =
              "a dropped token is taken out like any other, and a later name's \
               positions are in the text without it";
            text = "One [[zzz]] and [[r1]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "One and Rome.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 8;
                      end_ = 12;
                      exact = "Rome";
                    };
                  ];
              };
            dropped = [ "zzz" ];
          };
          {
            why =
              "what is not a resource id is never cited, even where the \
               context's related content is keyed by it";
            text = "It rains [[doc.1]].";
            format = Text_markdown;
            context_resource_ids = [ "doc.1" ];
            context_annotation_ids = [];
            context_names = [];
            resolved = { text = "It rains."; citations = [] };
            dropped = [ "doc.1" ];
          };
          {
            why =
              "a bare token needs no text before it: it is its source's name \
               wherever it stands";
            text = "[[r1]] was founded on seven hills.";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "Rome was founded on seven hills.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 4;
                      exact = "Rome";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "double brackets around white space, around more than two ids, \
               or around nothing are no token, and stay in the text";
            text = "See [[a b]], [[a/b/c]], [[]] and [a].";
            format = Text_markdown;
            context_resource_ids = [ "a" ];
            context_annotation_ids = [];
            context_names = [];
            resolved =
              { text = "See [[a b]], [[a/b/c]], [[]] and [a]."; citations = [] };
            dropped = [];
          };
          {
            why =
              "tabs before a token that puts nothing in its place are taken \
               out with the spaces";
            text = "Salt dissolves\t  [[zzz]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved = { text = "Salt dissolves."; citations = [] };
            dropped = [ "zzz" ];
          };
          {
            why =
              "spaces and tabs before a token that is replaced by a name stay: \
               the name takes the token's place";
            text = "Built by\t[[r1]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "Built by\tRome.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 9;
                      end_ = 13;
                      exact = "Rome";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why = "a line feed before a token is not taken out with it";
            text = "Heading\n[[zzz]]\nBody.";
            format = Text_markdown;
            context_resource_ids = [];
            context_annotation_ids = [];
            context_names = [];
            resolved = { text = "Heading\n\nBody."; citations = [] };
            dropped = [ "zzz" ];
          };
          {
            why =
              "spaces that stand before a line feed are not at the end of the \
               text before a token that puts nothing in its place: they stay \
               in the text with the line feed";
            text = "Tea is hot. \n[[zzz]]";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved = { text = "Tea is hot. \n"; citations = [] };
            dropped = [ "zzz" ];
          };
          {
            why =
              "a source the context gave no name, as it gives none to a \
               resource it names only by its id, has none to put in a bare \
               token's place: the token is taken out with the space before it, \
               and cites nothing";
            text = "It is cited by [[res-4]].";
            format = Text_markdown;
            context_resource_ids = [ "res-4" ];
            context_annotation_ids = [];
            context_names = [];
            resolved = { text = "It is cited by."; citations = [] };
            dropped = [ "res-4" ];
          };
          {
            why =
              "a marked token cites a source the context gave no name as it \
               cites any other: a marked claim needs no name";
            text = "[[res-4: It cites the focus]].";
            format = Text_markdown;
            context_resource_ids = [ "res-4" ];
            context_annotation_ids = [];
            context_names = [];
            resolved =
              {
                text = "It cites the focus.";
                citations =
                  [
                    {
                      resource_id = "res-4";
                      annotation_id = None;
                      start = 0;
                      end_ = 18;
                      exact = "It cites the focus";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why = "a text with no token is left as it is";
            text = "Nothing is cited here.";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved = { text = "Nothing is cited here."; citations = [] };
            dropped = [];
          };
          {
            why = "positions count the text's characters, not its bytes";
            text = "Café ouvert, dit [[r1]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Thé servi") ];
            resolved =
              {
                text = "Café ouvert, dit Thé servi.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 17;
                      end_ = 26;
                      exact = "Thé servi";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "positions count the text's code points, not its UTF-16 code \
               units: after an emoji, a name with an emoji in it starts at 10 \
               and ends at 21, where a count of code units would say 11 and 23";
            text = "🎉 Opened: [[r1]]";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Thé 😀 servi") ];
            resolved =
              {
                text = "🎉 Opened: Thé 😀 servi";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 10;
                      end_ = 21;
                      exact = "Thé 😀 servi";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a token that names an annotation the context did not show makes \
               no citation, though its resource is one the context showed; a \
               later token for the resource alone is its name";
            text = "Ice melts [[r1/ann-8]]. Salt dissolves in [[r1]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [ "ann-7" ];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "Ice melts. Salt dissolves in Rome.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 29;
                      end_ = 33;
                      exact = "Rome";
                    };
                  ];
              };
            dropped = [ "r1" ];
          };
          {
            why =
              "what is not an annotation id is never cited, even where the \
               context names it";
            text = "It rains [[r1/ann.7]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [ "ann.7" ];
            context_names = [ ("r1", "Rome") ];
            resolved = { text = "It rains."; citations = [] };
            dropped = [ "r1" ];
          };
          {
            why =
              "in Markdown a name's ASCII punctuation is written after a \
               backslash, so that none of it is read as markup; the citation \
               is of the name as written, backslashes and all";
            text = "First described in [[r1]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "On *Radiant* Matter (1879)") ];
            resolved =
              {
                text = "First described in On \\*Radiant\\* Matter \\(1879\\).";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 19;
                      end_ = 49;
                      exact = "On \\*Radiant\\* Matter \\(1879\\)";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "in Markdown every one of the 32 ASCII punctuation characters is \
               written after a backslash";
            text = "[[r1]]";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~") ];
            resolved =
              {
                text =
                  "\\!\\\"\\#\\$\\%\\&\\'\\(\\)\\*\\+\\,\\-\\.\\/\\:\\;\\<\\=\\>\\?\\@\\[\\\\\\]\\^\\_\\`\\{\\|\\}\\~";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 64;
                      exact =
                        "\\!\\\"\\#\\$\\%\\&\\'\\(\\)\\*\\+\\,\\-\\.\\/\\:\\;\\<\\=\\>\\?\\@\\[\\\\\\]\\^\\_\\`\\{\\|\\}\\~";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "in a PDF's source, which is Typst, every one of the 32 ASCII \
               punctuation characters is written after a backslash, as in \
               Markdown";
            text = "[[r1]]";
            format = Application_pdf;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~") ];
            resolved =
              {
                text =
                  "\\!\\\"\\#\\$\\%\\&\\'\\(\\)\\*\\+\\,\\-\\.\\/\\:\\;\\<\\=\\>\\?\\@\\[\\\\\\]\\^\\_\\`\\{\\|\\}\\~";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 64;
                      exact =
                        "\\!\\\"\\#\\$\\%\\&\\'\\(\\)\\*\\+\\,\\-\\.\\/\\:\\;\\<\\=\\>\\?\\@\\[\\\\\\]\\^\\_\\`\\{\\|\\}\\~";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why = "in plain text a name is written as it is";
            text = "[[r1]]";
            format = Text_plain;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~") ];
            resolved =
              {
                text = "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 32;
                      exact = "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "only ASCII punctuation is written after a backslash: a curly \
               quotation mark or a dash outside ASCII is written as it is";
            text = "See [[r1]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "“Rome” – Notes") ];
            resolved =
              {
                text = "See “Rome” – Notes.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 4;
                      end_ = 18;
                      exact = "“Rome” – Notes";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a name is put in the text and never read for tokens: a name \
               that holds double brackets is no token";
            text = "See [[r1]].";
            format = Text_plain;
            context_resource_ids = [ "r1"; "r2" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "[[r2]]"); ("r2", "Tea Notes") ];
            resolved =
              {
                text = "See [[r2]].";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 4;
                      end_ = 10;
                      exact = "[[r2]]";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a marked token's claim stays in the text where the token was, \
               with the space before it, and its citation is exactly the \
               claim: nothing is guessed";
            text = "The theory was [[r1: proposed by Smith]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "The theory was proposed by Smith.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 15;
                      end_ = 32;
                      exact = "proposed by Smith";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a mark inside a sentence cites what it wraps and nothing more";
            text = "Tea is [[r1: hot]], they said.";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "Tea is hot, they said.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 7;
                      end_ = 10;
                      exact = "hot";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a marked claim with an abbreviation, a file name, a decimal and \
               a full stop of its own is cited whole: no sentence is read in \
               it";
            text =
              "[[r1: Dr. Lovelace edited config.json at 3.14 a.m.]] Then she \
               left.";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text =
                  "Dr. Lovelace edited config.json at 3.14 a.m. Then she left.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 44;
                      exact = "Dr. Lovelace edited config.json at 3.14 a.m.";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why = "a marked claim of two sentences is cited whole";
            text = "[[r1: It rained. The river rose.]]";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "It rained. The river rose.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 26;
                      exact = "It rained. The river rose.";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a token that lists several ids cites its claim once for each, \
               over the one span, in the order it lists them";
            text = "Both [[r1,r2: agree on it]].";
            format = Text_markdown;
            context_resource_ids = [ "r1"; "r2" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome"); ("r2", "Tea Notes") ];
            resolved =
              {
                text = "Both agree on it.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 5;
                      end_ = 16;
                      exact = "agree on it";
                    };
                    {
                      resource_id = "r2";
                      annotation_id = None;
                      start = 5;
                      end_ = 16;
                      exact = "agree on it";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "white space may stand on either side of the comma between two \
               ids";
            text = "Both [[r1 , r2: agree]].";
            format = Text_markdown;
            context_resource_ids = [ "r1"; "r2" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome"); ("r2", "Tea Notes") ];
            resolved =
              {
                text = "Both agree.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 5;
                      end_ = 10;
                      exact = "agree";
                    };
                    {
                      resource_id = "r2";
                      annotation_id = None;
                      start = 5;
                      end_ = 10;
                      exact = "agree";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "an id of a marked token that the context did not show cites \
               nothing: the claim stays, and the token's other ids cite it";
            text = "Seen [[zzz,r1: twice]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "Seen twice.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 5;
                      end_ = 10;
                      exact = "twice";
                    };
                  ];
              };
            dropped = [ "zzz" ];
          };
          {
            why =
              "a marked token none of whose ids the context showed leaves its \
               claim in the text, and cites nothing";
            text = "Seen [[zzz: once]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved = { text = "Seen once."; citations = [] };
            dropped = [ "zzz" ];
          };
          {
            why =
              "what is not a resource id is never cited from a marked token \
               either, and its claim stays";
            text = "[[doc.1: x]]";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved = { text = "x"; citations = [] };
            dropped = [ "doc.1" ];
          };
          {
            why =
              "a marked token names the annotation a passage came from as a \
               bare one does";
            text = "Ice [[r1/ann-7: melts]].";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [ "ann-7" ];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "Ice melts.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = Some "ann-7";
                      start = 4;
                      end_ = 9;
                      exact = "melts";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a marked token whose claim is empty is taken as a bare token: \
               it is its source's name";
            text = "Named [[r1: ]] here.";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "Named Rome here.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 6;
                      end_ = 10;
                      exact = "Rome";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a marked token whose claim is empty and that lists several ids \
               is taken as as many bare tokens, each put where the one before \
               it ended: their names stand together";
            text = "By [[r1,r2: ]].";
            format = Text_markdown;
            context_resource_ids = [ "r1"; "r2" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome"); ("r2", "Tea Notes") ];
            resolved =
              {
                text = "By RomeTea Notes.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 3;
                      end_ = 7;
                      exact = "Rome";
                    };
                    {
                      resource_id = "r2";
                      annotation_id = None;
                      start = 7;
                      end_ = 16;
                      exact = "Tea Notes";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a claim ends at the first ]] after its colon: what follows \
               stays in the text";
            text = "[[r1: one]] two]]";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "one two]]";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 3;
                      exact = "one";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "the white space at the ends of a claim is the token's, and \
               leaves the text with it: the claim is its words";
            text = "A [[r1:   spaced claim  ]] end.";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "A spaced claim end.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 2;
                      end_ = 14;
                      exact = "spaced claim";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why = "a marked claim may run over a line end";
            text = "[[r1: line one\nline two]]";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "line one\nline two";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 17;
                      exact = "line one\nline two";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a marked claim's offsets count code points: after an emoji it \
               starts at 2, where a count of UTF-16 code units says 3";
            text = "😀 [[r1: ok]]";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved =
              {
                text = "😀 ok";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 2;
                      end_ = 4;
                      exact = "ok";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a bare token after a marked one is its source's name, as a bare \
               token always is";
            text = "[[r1: Alpha holds]], as [[r2]] says.";
            format = Text_markdown;
            context_resource_ids = [ "r1"; "r2" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome"); ("r2", "Tea Notes") ];
            resolved =
              {
                text = "Alpha holds, as Tea Notes says.";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 11;
                      exact = "Alpha holds";
                    };
                    {
                      resource_id = "r2";
                      annotation_id = None;
                      start = 16;
                      end_ = 25;
                      exact = "Tea Notes";
                    };
                  ];
              };
            dropped = [];
          };
          {
            why =
              "a marked token with no closing ]] is no token, and stays in the \
               text as it is";
            text = "Seen [[r1: no end";
            format = Text_markdown;
            context_resource_ids = [ "r1" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome") ];
            resolved = { text = "Seen [[r1: no end"; citations = [] };
            dropped = [];
          };
          {
            why =
              "a token inside a claim is no token of its own: the claim ends \
               at the first ]], what was inside it is the claim's, and what \
               follows stays in the text";
            text = "[[r1: see [[r2]] here]]";
            format = Text_markdown;
            context_resource_ids = [ "r1"; "r2" ];
            context_annotation_ids = [];
            context_names = [ ("r1", "Rome"); ("r2", "Tea Notes") ];
            resolved =
              {
                text = "see [[r2 here]]";
                citations =
                  [
                    {
                      resource_id = "r1";
                      annotation_id = None;
                      start = 0;
                      end_ = 8;
                      exact = "see [[r2";
                    };
                  ];
              };
            dropped = [];
          };
        ];
      contexts =
        [
          {
            why =
              "a resource focus: the focus itself, the graph's resources (not \
               its annotations), the resources of similar passages, and the \
               keys of the related content; the one annotation a similar \
               passage came from, which the graph's annotation is not; and the \
               name of each but the related content's key, which brings none";
            context =
              Some
                (`Assoc
                   [
                     ( "focus",
                       `Assoc
                         [
                           ("kind", `String "resource");
                           ( "resource",
                             `Assoc
                               [
                                 ( "@context",
                                   `String "https://xynolog.dev/context/v1" );
                                 ("@id", `String "res-1");
                                 ("name", `String "Focus");
                                 ("representations", `List []);
                               ] );
                           ( "content",
                             `Assoc
                               [
                                 ("main", `String "The text of the focus.");
                                 ( "related",
                                   `Assoc
                                     [
                                       ( "res-4",
                                         `String
                                           "The text of a related resource." );
                                     ] );
                               ] );
                         ] );
                     ( "graph",
                       `Assoc
                         [
                           ( "nodes",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("id", `String "res-2");
                                     ("type", `String "resource");
                                     ("label", `String "A neighbour");
                                   ];
                                 `Assoc
                                   [
                                     ("id", `String "ann-5");
                                     ("type", `String "annotation");
                                     ("label", `String "A reference");
                                     ( "annotation",
                                       `Assoc
                                         [
                                           ( "@context",
                                             `String
                                               "http://www.w3.org/ns/anno.jsonld"
                                           );
                                           ("type", `String "Annotation");
                                           ("id", `String "ann-5");
                                           ("motivation", `String "linking");
                                           ( "created",
                                             `String "2026-01-01T00:00:00.000Z"
                                           );
                                           ( "target",
                                             `Assoc
                                               [ ("source", `String "res-1") ]
                                           );
                                         ] );
                                   ];
                               ] );
                           ("edges", `List []);
                         ] );
                     ( "semanticContext",
                       `Assoc
                         [
                           ( "similar",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("text", `String "A similar passage.");
                                     ("resourceId", `String "res-3");
                                     ("resourceName", `String "Elsewhere");
                                     ("score", `Float 0.9);
                                   ];
                                 `Assoc
                                   [
                                     ( "text",
                                       `String "A passage an annotation marked."
                                     );
                                     ("resourceId", `String "res-3");
                                     ("resourceName", `String "Elsewhere");
                                     ("score", `Float 0.8);
                                     ("annotationId", `String "ann-9");
                                   ];
                               ] );
                         ] );
                     ("metadata", `Assoc []);
                   ]);
            resource_ids = [ "res-1"; "res-2"; "res-3"; "res-4" ];
            annotation_ids = [ "ann-9" ];
            names =
              [
                ("res-1", "Focus");
                ("res-2", "A neighbour");
                ("res-3", "Elsewhere");
              ];
          };
          {
            why =
              "an annotation focus: the resource the annotation is in, with \
               its name, and no annotation: the focus is not one the model was \
               shown an id for";
            context =
              Some
                (`Assoc
                   [
                     ( "focus",
                       `Assoc
                         [
                           ("kind", `String "annotation");
                           ( "annotation",
                             `Assoc
                               [
                                 ( "@context",
                                   `String "http://www.w3.org/ns/anno.jsonld" );
                                 ("type", `String "Annotation");
                                 ("id", `String "ann-1");
                                 ("motivation", `String "linking");
                                 ("created", `String "2026-01-01T00:00:00.000Z");
                                 ( "target",
                                   `Assoc [ ("source", `String "res-1") ] );
                               ] );
                           ( "sourceResource",
                             `Assoc
                               [
                                 ( "@context",
                                   `String "https://xynolog.dev/context/v1" );
                                 ("@id", `String "res-1");
                                 ("name", `String "Source");
                                 ("representations", `List []);
                               ] );
                         ] );
                     ( "graph",
                       `Assoc [ ("nodes", `List []); ("edges", `List []) ] );
                     ("metadata", `Assoc []);
                   ]);
            resource_ids = [ "res-1" ];
            annotation_ids = [];
            names = [ ("res-1", "Source") ];
          };
          {
            why =
              "no context at all: nothing can be cited, and nothing is named";
            context = None;
            resource_ids = [];
            annotation_ids = [];
            names = [];
          };
          {
            why =
              "a resource the context names more than once is named by the \
               first name it gives, in the order the focus, the graph, the \
               similar passages; a name that is only the resource's id is \
               passed over for a later one";
            context =
              Some
                (`Assoc
                   [
                     ( "focus",
                       `Assoc
                         [
                           ("kind", `String "resource");
                           ( "resource",
                             `Assoc
                               [
                                 ( "@context",
                                   `String "https://xynolog.dev/context/v1" );
                                 ("@id", `String "res-1");
                                 ("name", `String "The focus's own");
                                 ("representations", `List []);
                               ] );
                         ] );
                     ( "graph",
                       `Assoc
                         [
                           ( "nodes",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("id", `String "res-1");
                                     ("type", `String "resource");
                                     ("label", `String "The graph's");
                                   ];
                                 `Assoc
                                   [
                                     ("id", `String "res-2");
                                     ("type", `String "resource");
                                     ("label", `String "The graph's");
                                   ];
                                 `Assoc
                                   [
                                     ("id", `String "res-3");
                                     ("type", `String "resource");
                                     ("label", `String "res-3");
                                   ];
                               ] );
                           ("edges", `List []);
                         ] );
                     ( "semanticContext",
                       `Assoc
                         [
                           ( "similar",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("text", `String "A passage.");
                                     ("resourceId", `String "res-1");
                                     ("resourceName", `String "A passage's");
                                     ("score", `Float 0.9);
                                   ];
                                 `Assoc
                                   [
                                     ("text", `String "A passage.");
                                     ("resourceId", `String "res-2");
                                     ("resourceName", `String "A passage's");
                                     ("score", `Float 0.9);
                                   ];
                                 `Assoc
                                   [
                                     ("text", `String "A passage.");
                                     ("resourceId", `String "res-3");
                                     ("resourceName", `String "A passage's");
                                     ("score", `Float 0.9);
                                   ];
                               ] );
                         ] );
                     ("metadata", `Assoc []);
                   ]);
            resource_ids = [ "res-1"; "res-2"; "res-3" ];
            annotation_ids = [];
            names =
              [
                ("res-1", "The focus's own");
                ("res-2", "The graph's");
                ("res-3", "A passage's");
              ];
          };
          {
            why =
              "a resource the context names only by its id has no name, as the \
               Librarian labels a citer whose view it could not read; nor has \
               one named by white space alone; and the white space at a name's \
               ends is no part of it, nor of what is held to the id";
            context =
              Some
                (`Assoc
                   [
                     ( "focus",
                       `Assoc
                         [
                           ("kind", `String "resource");
                           ( "resource",
                             `Assoc
                               [
                                 ( "@context",
                                   `String "https://xynolog.dev/context/v1" );
                                 ("@id", `String "res-1");
                                 ("name", `String "  Padded  ");
                                 ("representations", `List []);
                               ] );
                         ] );
                     ( "graph",
                       `Assoc
                         [
                           ( "nodes",
                             `List
                               [
                                 `Assoc
                                   [
                                     ("id", `String "res-2");
                                     ("type", `String "resource");
                                     ("label", `String "res-2");
                                   ];
                                 `Assoc
                                   [
                                     ("id", `String "res-3");
                                     ("type", `String "resource");
                                     ("label", `String " \t ");
                                   ];
                                 `Assoc
                                   [
                                     ("id", `String "res-4");
                                     ("type", `String "resource");
                                     ("label", `String " res-4 ");
                                   ];
                               ] );
                           ("edges", `List []);
                         ] );
                     ("metadata", `Assoc []);
                   ]);
            resource_ids = [ "res-1"; "res-2"; "res-3"; "res-4" ];
            annotation_ids = [];
            names = [ ("res-1", "Padded") ];
          };
        ];
    }
