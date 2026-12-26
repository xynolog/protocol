open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Identifiers_kinds

let v =
  Author.table "identifiers" "kinds" ~stamp
    {
      comment =
        "The kinds of id the protocol names, each a schema under \
         components/schemas with the rule it is held to as its `pattern`. \
         `properties` are the property names that always carry that kind, \
         wherever they appear in the spec; `accepts` and `refuses` are strings \
         the rule takes and does not, each with why. `others` are properties \
         named like an id that carry something else. The compiler's \
         Identifiers_rules holds the spec to this table: every property so \
         named refers to its kind, every case agrees with its kind's pattern, \
         and a property whose name ends in `Id` or `Ids` that is in neither \
         list fails. Each SDK's checked constructors run the same cases.";
      kinds =
        [
          {
            schema = "ResourceId";
            properties =
              [
                "resourceId";
                "parentResourceId";
                "sourceResourceId";
                "resultResourceId";
                "scope";
                "wasDerivedFrom";
                "excludeResourceId";
                "resourceIds";
                "givenResourceIds";
              ];
            accepts =
              [
                {
                  id = "5bcd259ab1464cf68a556bbad21f513f";
                  why = "as the knowledge base mints one";
                };
                {
                  id = "_res_one";
                  why = "`_` is a letter like any other, at either end too";
                };
                {
                  id = "res-one";
                  why = "how an id is made is not part of the rule";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "128 characters";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names something" };
                {
                  id = "..";
                  why =
                    "an id is one name in a file system, and this one names \
                     the directory above";
                };
                { id = "."; why = "and this one the directory itself" };
                {
                  id = "a.json";
                  why =
                    "no `.` at all: a store appends an extension to an id to \
                     name a file";
                };
                { id = "a/b"; why = "an id is one segment of a path" };
                { id = "a\\b"; why = "on any file system" };
                {
                  id =
                    "https://kb.example/resources/5bcd259ab1464cf68a556bbad21f513f";
                  why = "a URI is not an id: the id is its last segment";
                };
                { id = "a b"; why = "no whitespace" };
                {
                  id = "abc\n";
                  why = "a line end is whitespace too, at the end as anywhere";
                };
                {
                  id = "a%2Fb";
                  why =
                    "nothing that needs encoding, and nothing already encoded";
                };
                { id = "a?b"; why = "nothing a URL reads as its own" };
                { id = "a#b"; why = "nothing a URL reads as its own" };
                {
                  id = "naïve";
                  why = "ASCII only: one spelling, on every file system";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why =
                    "129 characters: a file's name has a limit, and an id is \
                     well inside it";
                };
              ];
          };
          {
            schema = "AnnotationId";
            properties =
              [
                "annotationId";
                "annotationIds";
                "sourceAnnotationId";
                "scrollToAnnotationId";
                "referenceId";
              ];
            accepts =
              [
                {
                  id = "5bcd259ab1464cf68a556bbad21f513f";
                  why = "as the knowledge base mints one";
                };
                {
                  id = "a-1";
                  why = "how an id is made is not part of the rule";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "128 characters";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names something" };
                {
                  id = "..";
                  why =
                    "an id is one name in a file system, and this one names \
                     the directory above";
                };
                { id = "."; why = "and this one the directory itself" };
                {
                  id = "a.json";
                  why =
                    "no `.` at all: a store appends an extension to an id to \
                     name a file";
                };
                { id = "a/b"; why = "an id is one segment of a path" };
                { id = "a\\b"; why = "on any file system" };
                {
                  id =
                    "https://kb.example/resources/5bcd259ab1464cf68a556bbad21f513f";
                  why = "a URI is not an id: the id is its last segment";
                };
                { id = "a b"; why = "no whitespace" };
                {
                  id = "abc\n";
                  why = "a line end is whitespace too, at the end as anywhere";
                };
                {
                  id = "a%2Fb";
                  why =
                    "nothing that needs encoding, and nothing already encoded";
                };
                { id = "a?b"; why = "nothing a URL reads as its own" };
                { id = "a#b"; why = "nothing a URL reads as its own" };
                {
                  id = "naïve";
                  why = "ASCII only: one spelling, on every file system";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why =
                    "129 characters: a file's name has a limit, and an id is \
                     well inside it";
                };
              ];
          };
          {
            schema = "JobId";
            properties = [ "jobId" ];
            accepts =
              [
                {
                  id = "job-5bcd259ab1464cf68a556bbad21f513f";
                  why = "as the dispatcher mints one";
                };
                {
                  id = "job-1";
                  why = "how an id is made is not part of the rule";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "128 characters";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names something" };
                {
                  id = "..";
                  why =
                    "an id is one name in a file system, and this one names \
                     the directory above";
                };
                { id = "."; why = "and this one the directory itself" };
                {
                  id = "a.json";
                  why =
                    "no `.` at all: a store appends an extension to an id to \
                     name a file";
                };
                { id = "a/b"; why = "an id is one segment of a path" };
                { id = "a\\b"; why = "on any file system" };
                {
                  id =
                    "https://kb.example/resources/5bcd259ab1464cf68a556bbad21f513f";
                  why = "a URI is not an id: the id is its last segment";
                };
                { id = "a b"; why = "no whitespace" };
                {
                  id = "abc\n";
                  why = "a line end is whitespace too, at the end as anywhere";
                };
                {
                  id = "a%2Fb";
                  why =
                    "nothing that needs encoding, and nothing already encoded";
                };
                { id = "a?b"; why = "nothing a URL reads as its own" };
                { id = "a#b"; why = "nothing a URL reads as its own" };
                {
                  id = "naïve";
                  why = "ASCII only: one spelling, on every file system";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why =
                    "129 characters: a file's name has a limit, and an id is \
                     well inside it";
                };
              ];
          };
          {
            schema = "UserId";
            properties =
              [ "_userId"; "userId"; "holder"; "requester"; "participant" ];
            accepts =
              [
                { id = "did:web:kb.example:users:alice"; why = "a person" };
                {
                  id = "did:web:kb.example:agents:xynolog-worker";
                  why = "a software agent";
                };
                {
                  id = "did:web:localhost%3A4000:users:a%40b.example";
                  why =
                    "a domain with a port, and a subject, both percent-encoded";
                };
                {
                  id = "did:web:kb.example:users:o'brien!";
                  why =
                    "a subject is the issuer's, and its encoding leaves these \
                     as they are";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names someone" };
                { id = "alice"; why = "a name is not an identity" };
                { id = "alice@kb.example"; why = "nor is an address" };
                { id = "user-123"; why = "nor is a row in a table" };
                { id = "did:"; why = "a DID names something" };
                { id = "did:web:kb.example:users:a b"; why = "no whitespace" };
                {
                  id = "did:web:kb.example:users:alice\n";
                  why = "a line end is whitespace too";
                };
                {
                  id = " did:web:kb.example:users:alice";
                  why = "no whitespace, before it either";
                };
              ];
          };
          {
            schema = "PrincipalDid";
            properties = [];
            accepts =
              [
                {
                  id = "did:web:example.org:kb:users:ada";
                  why = "a person's, as the gateway writes one";
                };
                {
                  id = "did:web:example.org:kb:agents:xynolog-worker";
                  why = "an agent's";
                };
                {
                  id = "did:web:localhost%3A4000:users:ada%40example.org";
                  why =
                    "a domain with a port, and a subject, both percent-encoded";
                };
                {
                  id = "did:web:example.org:users:a-b_c.d!e~f*g'h(i)j";
                  why =
                    "the punctuation encodeURIComponent leaves is written as \
                     itself";
                };
                {
                  id = "did:web:example.org:users:.";
                  why = "a subject is the issuer's, whatever it is";
                };
                {
                  id = "did:web:example.org:users:ada:agents:ada";
                  why =
                    "the last two parts say who, and a domain's part may be \
                     either word";
                };
                {
                  id =
                    "did:web:example.org:users:"
                    ^ String.concat "" (List.init 60 (fun _ -> "%E7%9F%A5"));
                  why = "as many escapes as a name needs";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names somebody" };
                { id = "ada"; why = "a name is not an identity" };
                {
                  id = "did:web:example.org:kb";
                  why = "a knowledge base's own names nobody it keeps a log of";
                };
                {
                  id = "did:web:example.org:groups:ada";
                  why = "a principal is a person or an agent";
                };
                { id = "did:web:users:ada"; why = "of a knowledge base" };
                {
                  id = "did:key:users:ada";
                  why = "a principal's DID is of the method `web`";
                };
                {
                  id = "did:web:example.org:users:";
                  why = "a subject says who";
                };
                {
                  id = "did:web:example.org:users:google-oauth2:104859221";
                  why = "a `:` in a subject is escaped, so it splits nothing";
                };
                {
                  id = "did:web:example.org:users:tenant/ada";
                  why = "and so is a `/`";
                };
                {
                  id = "did:web:example.org:users:ada@example.org";
                  why = "and an `@`";
                };
                {
                  id = "did:web:example.org:users:ada?name";
                  why = "and what a URL reads as its own";
                };
                { id = "did:web:example.org:users:a b"; why = "and a space" };
                {
                  id = "did:web:example.org:users:josé";
                  why = "and a character outside ASCII";
                };
                {
                  id = "did:web:example.org:users:jos%c3%a9";
                  why = "in upper case: one spelling";
                };
                {
                  id = "did:web:example.org:users:a%7Eb";
                  why = "and what is written as itself is never escaped";
                };
                {
                  id = "did:web:example.org:users:100%";
                  why = "a `%` begins an escape, or is one";
                };
                {
                  id = "did:web:example.org:%6Bb:users:ada";
                  why =
                    "its domain is a knowledge base's, with its one spelling";
                };
                {
                  id = "did:web:example.org:users:ada\n";
                  why = "a line end is no part of one";
                };
              ];
          };
          {
            schema = "KbDid";
            properties = [];
            accepts =
              [
                {
                  id = "did:web:example.org:test-kb";
                  why = "as xynolog init writes a domain";
                };
                { id = "did:web:kb.example"; why = "a bare domain" };
                {
                  id = "did:web:localhost%3A4000";
                  why = "a domain with a port, percent-encoded";
                };
                {
                  id = "did:web:example.org:group:deep-kb";
                  why = "a domain of several parts";
                };
                {
                  id = "did:web:Example.ORG:My_KB";
                  why = "a DID keeps its case";
                };
                {
                  id = "did:web:b%C3%BCcher.example";
                  why = "a character outside ASCII, percent-encoded";
                };
                {
                  id = "did:web:example.org:a%2Fb%3Fc%23d";
                  why =
                    "one that a URL reads as its own, which its escape keeps \
                     from being read so";
                };
                {
                  id = "did:web:example.org:%2572esearch";
                  why = "an escaped `%`, which is not unescaped again";
                };
                {
                  id = "did:web:example.org:.kb:...";
                  why = "a part that begins with a dot, and one of three";
                };
                {
                  id =
                    "did:web:example.org:"
                    ^ String.concat "" (List.init 60 (fun _ -> "%E7%9F%A5"));
                  why = "as many escapes as a name needs";
                };
                {
                  id =
                    "did:web:example.org"
                    ^ String.concat "" (List.init 200 (fun _ -> ":a"));
                  why = "as many parts as a domain has";
                };
              ];
            refuses =
              [
                { id = ""; why = "a DID names something" };
                { id = "did:web:"; why = "and names it by a domain" };
                { id = "kb.example"; why = "a domain is not its DID" };
                {
                  id = "https://kb.example";
                  why = "nor is the resource its tokens carry";
                };
                {
                  id =
                    "did:key:z6MkhaXgBZDvotDkL5257faiztiGiC2QtKLGpbnnEGta2doK";
                  why = "a knowledge base is named by did:web";
                };
                { id = "did:web:kb example"; why = "no whitespace" };
                {
                  id = "did:web:kb.example\n";
                  why = "a line end is whitespace too";
                };
                {
                  id = "did:WEB:kb.example";
                  why = "a method's name is lower case";
                };
                {
                  id = "did:web:example.org::kb";
                  why = "no part of a domain is empty";
                };
                { id = "did:web:example.org:"; why = "nor is the last" };
                { id = "did:web::kb"; why = "nor the first" };
                {
                  id = "did:web:example.org:..";
                  why = "nor is one `..`, which a path takes as a step";
                };
                { id = "did:web:."; why = "nor `.`, the host among them" };
                { id = "did:web:example.org/kb"; why = "a DID has no path" };
                { id = "did:web:example.org?kb"; why = "nor a query" };
                { id = "did:web:example.org#kb"; why = "nor a fragment" };
                { id = "did:web:a@b"; why = "nor a user before its host" };
                { id = "did:web:[::1]"; why = "nor an address in brackets" };
                {
                  id = "did:web:kb.example:a,b=c";
                  why = "nor any other punctuation, which it percent-encodes";
                };
                {
                  id = "did:web:bücher.example";
                  why = "a character outside ASCII is percent-encoded";
                };
                {
                  id = "did:web:localhost%3a4000";
                  why =
                    "an escape's digits are upper case: a DID has one spelling";
                };
                {
                  id = "did:web:example.org:%72esearch";
                  why = "a letter is written as itself, and never escaped";
                };
                { id = "did:web:kb%31.example"; why = "a digit too" };
                { id = "did:web:kb%2Eexample"; why = "a `.` too" };
                { id = "did:web:example.org:my%2Dkb"; why = "a `-` too" };
                { id = "did:web:example.org:my%5Fkb"; why = "a `_` too" };
                { id = "did:web:example.org:a~b"; why = "a DID holds no `~`" };
                {
                  id = "did:web:example.org:a%7Eb";
                  why = "nor one escaped, which a URL library may unescape";
                };
                {
                  id = "did:web:a%zz";
                  why = "`%` begins two hexadecimal digits";
                };
                { id = "did:web:a%2"; why = "two, and not one" };
              ];
          };
          {
            schema = "ConversationId";
            properties = [ "conversationId"; "conversationIds" ];
            accepts =
              [
                {
                  id = "0b7c4a52-9d1e-4f63-8a57-2f1f0c6f7e3d";
                  why = "a UUID is one";
                };
                {
                  id = "_c-1";
                  why = "whoever begins a conversation chooses its id";
                };
                {
                  id = "con-2";
                  why = "it may begin with a name Windows keeps for itself";
                };
                { id = "com10"; why = "or with a port's, and have more digits" };
                {
                  id = "com0";
                  why = "Windows keeps `com1` to `com9`, and not this";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "128 characters";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names something" };
                {
                  id = "..";
                  why =
                    "a conversation is a folder named by its id, and this \
                     names the one above";
                };
                {
                  id = "C-1";
                  why =
                    "no capital: where the file system ignores case, the \
                     folders of `C-1` and `c-1` are one";
                };
                {
                  id = "con";
                  why =
                    "Windows keeps this name for itself, and checks out no \
                     folder of it";
                };
                { id = "aux"; why = "nor of this one" };
                { id = "nul"; why = "nor of this" };
                { id = "prn"; why = "nor of this" };
                { id = "com1"; why = "nor of a port's, from `com1`" };
                { id = "com9"; why = "to `com9`" };
                { id = "lpt1"; why = "and from `lpt1`" };
                { id = "lpt9"; why = "to `lpt9`" };
                {
                  id = "lpt0";
                  why = "Git for Windows checks out no folder of this name";
                };
                { id = "a.json"; why = "no `.` at all" };
                { id = "a/b"; why = "an id is one segment of a path" };
                { id = "a b"; why = "no whitespace" };
                { id = "abc\n"; why = "a line end is whitespace too" };
                { id = "a%2Fb"; why = "nothing already encoded" };
                { id = "naïve"; why = "ASCII only: one spelling" };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "129 characters";
                };
              ];
          };
          {
            schema = "TurnId";
            properties =
              [
                "turnId";
                "priorTurnId";
                "answersTurnId";
                "shownFromTurnId";
                "callsShownFromTurnId";
              ];
            accepts =
              [
                {
                  id = "0b7c4a52-9d1e-4f63-8a57-2f1f0c6f7e3d";
                  why = "a UUID is one";
                };
                {
                  id = "T-1";
                  why = "it names no folder, so it may have a capital";
                };
                {
                  id = "1";
                  why =
                    "a turn's id is its own within its conversation, so a \
                     number will do";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "128 characters";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names something" };
                {
                  id = "..";
                  why =
                    "an id is one segment of a path, and this one is a step up";
                };
                { id = "a.json"; why = "no `.` at all" };
                { id = "a/b"; why = "an id is one segment of a path" };
                { id = "a b"; why = "no whitespace" };
                { id = "abc\n"; why = "a line end is whitespace too" };
                { id = "a%2Fb"; why = "nothing already encoded" };
                { id = "naïve"; why = "ASCII only: one spelling" };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "129 characters";
                };
              ];
          };
          {
            schema = "RunId";
            properties = [ "runId" ];
            accepts =
              [
                {
                  id = "0b7c4a52-9d1e-4f63-8a57-2f1f0c6f7e3d";
                  why = "a UUID is one";
                };
                {
                  id = "run_1";
                  why = "a run's id is its own within its conversation";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "128 characters";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names something" };
                {
                  id = "..";
                  why =
                    "an id is one segment of a path, and this one is a step up";
                };
                { id = "a.json"; why = "no `.` at all" };
                { id = "a/b"; why = "an id is one segment of a path" };
                { id = "a b"; why = "no whitespace" };
                { id = "abc\n"; why = "a line end is whitespace too" };
                { id = "a%2Fb"; why = "nothing already encoded" };
                { id = "naïve"; why = "ASCII only: one spelling" };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "129 characters";
                };
              ];
          };
          {
            schema = "CallId";
            properties = [ "callId" ];
            accepts =
              [
                {
                  id = "0b7c4a52-9d1e-4f63-8a57-2f1f0c6f7e3d";
                  why = "a UUID is one";
                };
                {
                  id = "toolu_01A09q90qw90lq917835lq9";
                  why = "a model's own id for a call, where it is of this form";
                };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "128 characters";
                };
              ];
            refuses =
              [
                { id = ""; why = "an id names something" };
                { id = ".."; why = "no `.`, however many" };
                { id = "a.json"; why = "no `.` at all" };
                { id = "a/b"; why = "an id is one segment of a path" };
                { id = "a b"; why = "no whitespace" };
                { id = "abc\n"; why = "a line end is whitespace too" };
                { id = "a%2Fb"; why = "nothing already encoded" };
                { id = "naïve"; why = "ASCII only: one spelling" };
                {
                  id =
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
                  why = "129 characters";
                };
              ];
          };
        ];
      others =
        [
          {
            property = "byId";
            docs =
              "What a graph answers to a read of each resource's description, \
               keyed by the resource's id \
               (definitions/tables/librarian/score_cases.ml): a map, not an \
               id.";
          };
          {
            property = "clientId";
            docs =
              "A connection's own name for itself: a UUID the client makes, \
               which its emits and its stream both carry so the gateway can \
               pair them.";
          };
          {
            property = "connectionId";
            docs = "The gateway's name for one open stream.";
          };
          {
            property = "contextAnnotationIds";
            docs =
              "The ids a worker's context holds of annotations a citation may \
               name, as a case gives them: one that is no AnnotationId drops a \
               citation of it, so not every one is \
               (definitions/tables/worker/citation_cases.ml).";
          };
          {
            property = "contextResourceIds";
            docs =
              "The ids a worker's context holds of resources a citation may \
               name, as a case gives them: one that is no ResourceId drops a \
               citation of it, so not every one is \
               (definitions/tables/worker/citation_cases.ml).";
          };
          {
            property = "correlationId";
            docs =
              "What pairs a reply with its request: made by whoever asks, and \
               opaque to everything between.";
          };
          {
            property = "kbId";
            docs =
              "Which knowledge base a host process has loaded, named as that \
               process names it (`LocalEndpoint`): it means nothing to anyone \
               else, and is no kind of id the protocol holds to a rule.";
          };
          {
            property = "lastEventId";
            docs =
              "The id of the last event a stream delivered, a \
               PersistedEventId: where a resumed stream begins.";
          };
          {
            property = "lastEventIds";
            docs =
              "The JSON Schema of where a knowledge base's stream was, as a \
               session stores it under `lastEventIdKeyPrefix` \
               (definitions/tables/session/stored.ml): a schema, and no id.";
          };
          {
            property = "lastSeenId";
            docs = "The same, as the gateway reports the gap it could not fill.";
          };
          {
            property = "qdrantId";
            docs =
              "The id Qdrant keys a point of the vector index by: the MD5 of \
               the point's key, in a UUID's groups \
               (definitions/tables/vectors/payload_cases.ml).";
          };
          {
            property = "requestId";
            docs =
              "Which request of the launcher's control API a notification is \
               about: the JSON-RPC id its client gave the request, a string or \
               an integer (definitions/schemas/control/request_id.ml).";
          };
          {
            property = "schemaId";
            docs =
              "A tag schema's id: a name the knowledge base's vocabulary gives \
               it.";
          };
          {
            property = "tagSchemaId";
            docs =
              "The tag schema a tagging annotation names, read from its body: \
               a schemaId (definitions/tables/annotations/reader_cases.ml).";
          };
        ];
    }
