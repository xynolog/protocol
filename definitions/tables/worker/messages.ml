open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Worker_messages

let max_generated_bytes = string_of_int Client.Timing.max_generated_bytes

let v =
  Author.table "worker" "messages" ~stamp
    {
      comment =
        "The words of a Worker service's refusals to start, of the errors it \
         fails a job with, and of the messages it logs that a reader of its \
         output relies on (WORKER-SERVICE.md), word for word. A text's \
         `{name}` is filled as the row's `situation` says, and nothing else in \
         it varies; a hole whose words the situation says vary is some text on \
         one line. `boot` is each refusal to start, written in \
         definitions/tables/service_environment/boot_refusals.ml's `line`, \
         once, to stderr, before the service exits with that table's \
         `exitCode`: a row that names `bootRefusal` is that table's refusal of \
         that name, its `{service}` `worker` and its `{schema}` \
         `WorkerConfig`; any other row is the worker's own. `job` is how an \
         error names the job, by its type, as `{job}`. `errors` is each error \
         a job is failed with whose words a clause of WORKER-SERVICE.md names; \
         an error no clause names is the implementation's to word; an error \
         that repeats what another said (the record's refusal of a resource or \
         of a commit, the claim's of a job the worker stopped holding) is that \
         one's words, not these. `factory` is each refusal of the factory that \
         makes an engine's client, carried as the `{refused}` of a refusal to \
         start, of this table's `boot` and of \
         definitions/tables/librarian/messages.ml's. `details`, `waits`, \
         `said` and `stopDetails` are the words a hole of an error is made of: \
         `unreadable`'s `{detail}`, `wait-stated`'s `{said}`, the `{source}` \
         of `limits-refused`, `limits-unanswered` and `limits-unstated` and \
         the `{said}` of `pdf-cut-off` and `pdf-uncompiled`, and the `{why}` \
         of `withheld` and `generation-failed`. `logged` is each message a \
         Worker service logs that no other service logs, at its `level`, with \
         the facts named in `fields`, each of the form given, and the facts \
         named in `carries` beside them. A message other services log too, \
         such as `confirmed`, is \
         definitions/tables/service_telemetry/messages.ml's, but for what an \
         engine's driver logs of its generations and what a limits answer logs \
         of the engines it leaves out: a Librarian asks its models through the \
         same drivers and answers its limits requests the same way, and logs \
         these rows as they are, as an error a driver fails with is one of \
         `errors` in a Librarian too.";
      boot =
        [
          Shared_boot_refusal
            {
              name = "unnamed";
              situation =
                "Started without `--config <path>` or `--config=<path>` naming \
                 a path.";
              boot_refusal = "unnamed";
            };
          Shared_boot_refusal
            {
              name = "unreadable";
              situation = "The path names no file the service can read.";
              boot_refusal = "unreadable";
            };
          Shared_boot_refusal
            {
              name = "not-json";
              situation = "The file is not JSON.";
              boot_refusal = "not-json";
            };
          Shared_boot_refusal
            {
              name = "invalid";
              situation = "The document is not a WorkerConfig.";
              boot_refusal = "invalid";
            };
          Own_boot_refusal
            {
              name = "key-unset";
              situation = "`XYNOLOG_OIDC_CLIENT_KEY` is unset or empty.";
              refusal =
                "XYNOLOG_OIDC_CLIENT_KEY is not set in the worker's \
                 environment: a worker signs in as a service account";
            };
          Own_boot_refusal
            {
              name = "key-unreadable";
              situation =
                "`XYNOLOG_OIDC_CLIENT_KEY` is not a PEM private key the \
                 service can read without a passphrase.";
              refusal =
                "XYNOLOG_OIDC_CLIENT_KEY in the worker's environment is not an \
                 unencrypted PEM private key";
            };
          Own_boot_refusal
            {
              name = "key-not-rsa";
              situation =
                "`XYNOLOG_OIDC_CLIENT_KEY` is a private key that is not RSA.";
              refusal =
                "XYNOLOG_OIDC_CLIENT_KEY in the worker's environment is not an \
                 RSA key: a worker signs its assertions with RS256";
            };
          Own_boot_refusal
            {
              name = "api-key-unset";
              situation =
                "An engine names, by its `apiKeyEnv`, a variable that is unset \
                 or empty: `{knowledgeBase}` is the index of its knowledge \
                 base in `knowledgeBases`, and `{engine}` its index in that \
                 one's `engines`, each in decimal digits.";
              refusal =
                "knowledgeBases[{knowledgeBase}].engines[{engine}].apiKeyEnv \
                 names a variable that is not set in the worker's environment";
            };
          Own_boot_refusal
            {
              name = "api-key-unnamed";
              situation =
                "An engine whose provider always takes a key \
                 (definitions/tables/inference/provider_keys.ml) names no \
                 variable for one by its `apiKeyEnv`: `{knowledgeBase}` is the \
                 index of its knowledge base in `knowledgeBases`, and \
                 `{engine}` its index in that one's `engines`, each in decimal \
                 digits, `{provider}` its provider, and `{refused}` \
                 `factory`'s `key-required`.";
              refusal =
                "knowledgeBases[{knowledgeBase}].engines[{engine}].apiKeyEnv \
                 is not stated, and \
                 knowledgeBases[{knowledgeBase}].engines[{engine}].engine.provider \
                 is {provider}: {refused}";
            };
          Own_boot_refusal
            {
              name = "catalogue-refused";
              situation =
                "An engine whose client is made with what the model catalogue \
                 says of its model, where the file `modelCatalogue` names \
                 cannot be read, states nothing of the model, or names a least \
                 reasoning effort the provider has no level for: `{catalogue}` \
                 is `modelCatalogue`, `{knowledgeBase}` the index of the \
                 engine's knowledge base in `knowledgeBases`, and `{engine}` \
                 its index in that one's `engines`, each in decimal digits, \
                 and `{refused}` `factory`'s `catalogue-unreadable`, \
                 `catalogue-lacks-model` or `effort-unsendable`.";
              refusal =
                "modelCatalogue names {catalogue}, which does not serve \
                 knowledgeBases[{knowledgeBase}].engines[{engine}]: {refused}";
            };
          Own_boot_refusal
            {
              name = "provider-unmade";
              situation =
                "An engine of a provider the implementation makes no client \
                 of, or can make none of: `{knowledgeBase}` is the index of \
                 its knowledge base in `knowledgeBases`, and `{engine}` its \
                 index in that one's `engines`, each in decimal digits, \
                 `{provider}` its provider, and `{refused}` `factory`'s \
                 `not-made` or `unready`.";
              refusal =
                "knowledgeBases[{knowledgeBase}].engines[{engine}].engine.provider \
                 is {provider}: {refused}";
            };
          Own_boot_refusal
            {
              name = "domain-twice";
              situation =
                "Two of `knowledgeBases` name one `domain`: `{later}` is the \
                 index of the later, and `{earlier}` of the earlier, each in \
                 decimal digits.";
              refusal =
                "knowledgeBases[{later}].domain is the domain of \
                 knowledgeBases[{earlier}]: a worker serves a knowledge base \
                 once";
            };
          Own_boot_refusal
            {
              name = "text-by-a-model";
              situation =
                "An engine with a model whose `jobs` name one that yields an \
                 anchored text: `{knowledgeBase}` is the index of its \
                 knowledge base in `knowledgeBases`, `{engine}` its index in \
                 that one's `engines`, and `{filter}` that of the first such \
                 filter in its `jobs`, each in decimal digits.";
              refusal =
                "knowledgeBases[{knowledgeBase}].engines[{engine}].jobs[{filter}] \
                 is for an anchored text, which is read from a file and not \
                 asked of a model: an engine that `reads` that type of file \
                 gives it";
            };
          Own_boot_refusal
            {
              name = "reader-unready";
              situation =
                "An engine that reads files, where a process the service opens \
                 them in cannot be started, or its program does not say its \
                 version: `{knowledgeBase}` is the index of its knowledge base \
                 in `knowledgeBases`, and `{engine}` its index in that one's \
                 `engines`, each in decimal digits, `{program}` the program's \
                 name, and `{why}` the system's reason, which varies.";
              refusal =
                "knowledgeBases[{knowledgeBase}].engines[{engine}] reads files \
                 with {program}, which cannot be run: {why}";
            };
          Own_boot_refusal
            {
              name = "none-admits";
              situation =
                "Every knowledge base refused the service before any was \
                 confirmed.";
              refusal =
                "No knowledge base admits this worker: each of its \
                 knowledgeBases refused it";
            };
          Own_boot_refusal
            {
              name = "cannot-listen";
              situation =
                "The service cannot listen on its `port`: `{port}` is the \
                 port, in decimal digits, and `{why}` the system's reason, \
                 which varies.";
              refusal = "Cannot listen on port {port}: {why}";
            };
        ];
      job = { mark = "mark ({motivation})"; yield = "yield ({yields})" };
      errors =
        [
          {
            name = "unextractable";
            situation =
              "A job on a resource whose media type has no text the worker can \
               read: `{resourceId}` is the resource, and `{mediaType}` its \
               media type.";
            error =
              "Cannot run {job} on resource {resourceId}: media type \
               '{mediaType}' has no extractable text to analyze";
          };
          {
            name = "text-not-yet";
            situation =
              "A mark job on a resource whose text is derived, and that has no \
               text read from its display's bytes: `{resourceId}` is the \
               resource.";
            error =
              "Cannot run {job} on resource {resourceId}: it has no anchored \
               text yet";
          };
          {
            name = "text-not-made";
            situation =
              "Such a job, where the job for that text that ended last has \
               failed (WORKER-SERVICE.md N4): `{resourceId}` is the resource, \
               and `{why}` that job's `error`.";
            error =
              "Cannot run {job} on resource {resourceId}: its text could not \
               be made: {why}";
          };
          {
            name = "job-stalled";
            situation =
              "A job a worker held that showed no activity for \
               `heldJobStallMs` of definitions/tables/client/timing.ml \
               (WORKER-SERVICE.md R3): `{minutes}` is that, in minutes, in \
               decimal digits.";
            error =
              "The job stalled: nothing was heard of it for {minutes} minutes";
          };
          {
            name = "base-in-trouble";
            situation =
              "A job a worker held when its work at the knowledge base ended \
               for any other trouble (WORKER-SERVICE.md R3): `{why}` is what \
               the trouble was.";
            error = "The worker had to start again while it did the job: {why}";
          };
          {
            name = "display-changed";
            situation =
              "A mark job on a resource whose text is derived by the \
               description the job read, and that has no derived text \
               (`no-map`) by the time the job asks for it: `{resourceId}` is \
               the resource.";
            error =
              "Cannot run {job} on resource {resourceId}: its content was \
               replaced while the job was reading it";
          };
          {
            name = "reader-unstarted";
            situation =
              "A job for a resource's anchored text, where a process that \
               reads the file cannot be started (WORKER-SERVICE.md W6): \
               `{resourceId}` is the resource, `{program}` the program's name, \
               and `{why}` the system's reason, which varies.";
            error =
              "Cannot run {job} on resource {resourceId}: {program} could not \
               be started: {why}";
          };
          {
            name = "reader-ended-again";
            situation =
              "A job for a resource's anchored text, where a process that \
               reads the file ended before its answer was whole, or was ended, \
               and so did the one started after it (WORKER-SERVICE.md W6): \
               `{resourceId}` is the resource, `{program}` the program's name, \
               and `{why}` how the second ended, which varies.";
            error =
              "Cannot run {job} on resource {resourceId}: {program} ended \
               twice before its answer was whole: {why}";
          };
          {
            name = "document-overdue";
            situation =
              "A job for a resource's anchored text, where the document was \
               not read to its end in the time it has, which goes by its pages \
               and by the size of its images (WORKER-SERVICE.md W6): \
               `{resourceId}` is the resource, and `{pages}` how many pages it \
               has, in decimal digits.";
            error =
              "Cannot run {job} on resource {resourceId}: it was not read to \
               its end in the time that its {pages} pages have";
          };
          {
            name = "not-served";
            situation =
              "A job the filters of the engine that took it do not take.";
            error = "Worker not configured for job: {job}";
          };
          {
            name = "no-processor";
            situation = "A tagging job handed over without the schema it names.";
            error = "No processor for job: {job}";
          };
          {
            name = "window-too-small";
            situation =
              "A model whose window leaves a piece 64 tokens or fewer: \
               `{contextTokens}` is the window, `{scaffoldTokens}` the tokens \
               of the prompt without its piece, and `{inputBudget}` what is \
               left, each in decimal digits.";
            error =
              "Inference window too small for detection: context \
               {contextTokens} tokens minus scaffold {scaffoldTokens} leaves \
               an input budget of {inputBudget} (need > 64). Use a model with \
               a larger context window or reduce the prompt scaffold.";
          };
          {
            name = "refused";
            situation =
              "A generation the provider refused: `{called}` is the provider's \
               `called` in definitions/tables/inference/provider_keys.ml, \
               `{status}` the refusal's status, in decimal digits, and \
               `{message}` the words of its body's `error.message`, or the \
               body as it was sent where it is not JSON whose `error` has a \
               `message` that is a text.";
            error = "{called} API error ({status}): {message}";
          };
          {
            name = "generation-unanswered";
            situation =
              "A generation that ended with no status and no whole answer, on \
               every asking it was given (WORKER-SERVICE.md F10): its \
               connection was not made, or ended first, as one that ends part \
               of the way through a stream does, or with no message in it, or \
               it held an event that is not JSON. `{model}` is the model, and \
               `{called}` is the provider's `called` in \
               definitions/tables/inference/provider_keys.ml.";
            error =
              "Failed to generate with '{model}' from {called}: no whole \
               answer came";
          };
          {
            name = "generation-failed";
            situation =
              "A generation the provider says failed, for a reason that \
               withholds nothing (WORKER-SERVICE.md F15): an OpenAI answer \
               with a `status` of `failed`, or an `error` event in the stream \
               an Anthropic answer is. `{called}` is the provider's `called` \
               in definitions/tables/inference/provider_keys.ml, `{code}` the \
               OpenAI answer's `error.code` or the Anthropic event's \
               `error.type`, or `unknown` where it states none, and `{why}` \
               `stopDetails`' `explanation`, where its situation holds.";
            error = "{called} reported that the generation failed: {code}{why}";
          };
          {
            name = "unreadable";
            situation =
              "An answer that cannot be read: `{detail}` is one of `details`, \
               and `{stopReason}` why the model stopped: `end_turn` where it \
               finished, `max_tokens` where it was cut off, the provider's own \
               word for any other reason, and `unknown` where the provider \
               states none.";
            error =
              "Structured response could not be read: {detail} (stop_reason: \
               {stopReason})";
          };
          {
            name = "wait-stated";
            situation =
              "A refusal whose stated wait is over 120 seconds: `{failure}` is \
               the refusal's error, `refused` or `limits-refused`, and \
               `{said}` one of `waits`.";
            error =
              "{failure}; the provider said to wait ({said}), which is longer \
               than the 120 seconds this driver waits";
          };
          {
            name = "withheld";
            situation =
              "An answer the provider withheld (WORKER-SERVICE.md F12): \
               `{reason}` is the provider's word for why, and `{why}` is made \
               of `stopDetails`' parts, each where its situation holds. The \
               word is `refusal` of an Anthropic answer whose `stop_reason` is \
               that, and of an OpenAI answer that holds a part of `type` \
               `refusal`; `content_filter` of an OpenAI answer that is \
               incomplete for that reason, and the `error.code` of one that \
               failed for what was asked; and of a Google answer its \
               `promptFeedback.blockReason`, or its candidate's \
               `finishReason`. A streamed Anthropic answer states its \
               `stop_details` on its `message_delta` event, beside its \
               `stop_reason`.";
            error = "The provider withheld its answer: {reason}{why}";
          };
          {
            name = "no-structured-outputs";
            situation =
              "A mark job on an Anthropic model the Models API does not report \
               strict structured outputs for: `{model}` is the model.";
            error =
              "Model '{model}' does not report support for strict structured \
               outputs (Models API capabilities.structured_outputs). It is \
               refused: a generation the provider does not hold to the schema \
               can come back unreadable. Give the agent that does this work a \
               model that reports supported: true.";
          };
          {
            name = "catalogue-no-structured-outputs";
            situation =
              "A generation of an array of objects on a Google, an OpenAI or a \
               Together engine whose model the model catalogue does not say \
               holds a reply to a schema, whether it says that it does not or \
               says nothing of it: `{model}` is the model.";
            error =
              "Model '{model}' is not known to hold a reply to a JSON Schema: \
               the model catalogue does not say that it does. It is refused: a \
               generation the provider does not hold to the schema can come \
               back unreadable. Give the agent that does this work a model the \
               catalogue says holds a reply to a schema.";
          };
          {
            name = "limits-refused";
            situation =
              "A request that learns a model's limits refused: `{model}` is \
               the model, `{source}` what was asked, `said`'s row for the \
               provider, `{status}` the status, in decimal digits, and \
               `{message}` what `refused` fills its `{message}` with.";
            error =
              "Failed to discover model limits for '{model}' from {source}: \
               refused with status {status}: {message}";
          };
          {
            name = "limits-unanswered";
            situation =
              "A request that learns a model's limits that ended with no \
               status and no whole answer, on every asking it was given: \
               `{model}` is the model, and `{source}` what was asked, `said`'s \
               row for the provider.";
            error =
              "Failed to discover model limits for '{model}' from {source}: no \
               whole answer came";
          };
          {
            name = "limits-unstated";
            situation =
              "A request that learns a model's limits answered without them: \
               `{model}` is the model, and `{source}` what was asked, `said`'s \
               row for the provider. An Ollama's `/api/show` states no context \
               length (WORKER-SERVICE.md M2). Anthropic's Models API states no \
               `max_input_tokens` or no `max_tokens`, or either as null (M5). \
               Google's `models.get` states no `inputTokenLimit` or no \
               `outputTokenLimit` (M6). Together's model list is no array, or \
               has no entry for the model (M8).";
            error =
              "Failed to discover model limits for '{model}' from {source}: \
               its answer states none";
          };
          {
            name = "unsupported-output";
            situation =
              "A yield job for a media type the worker does not generate: \
               `{mediaType}` is the job's `outputMediaType`, and \
               `{generatable}` each media type \
               definitions/tables/media_types/registry.ml says is generatable, \
               in its order, joined by ` or `.";
            error =
              "Unsupported outputMediaType for generation: {mediaType}. \
               Generation produces {generatable}.";
          };
          {
            name = "over-window";
            situation =
              "A generation on an Ollama engine whose prompt and length are \
               together over its model's window, in tokens as \
               WORKER-SERVICE.md D3 counts them, refused before it is asked: a \
               yield job's (Y2), and any other the engine's driver is asked \
               for, a Librarian's among them. `{promptTokens}` is the tokens \
               of the prompt, `{maxTokens}` the tokens asked for, a yield \
               job's `maxTokens`, `{model}` the model, and `{contextTokens}` \
               its window, each number in decimal digits.";
            error =
              "The prompt (~{promptTokens} tokens) and the {maxTokens} tokens \
               asked for are together over the context window of '{model}' \
               ({contextTokens} tokens)";
          };
          {
            name = "pdf-cut-off";
            situation =
              "A yield job to PDF whose model was cut off in a source that \
               does not compile (Y12): `{maxTokens}` is the tokens asked for, \
               in decimal digits, and `{said}` what the compiler said, which \
               varies, or `said`'s `compile-timed-out` or `compile-outgrew`.";
            error =
              "Generation stopped at the maxTokens ceiling ({maxTokens} \
               tokens) and the cut-off Typst source does not compile — repair \
               cannot help; raise maxTokens. Compile error: {said}";
          };
          {
            name = "pdf-uncompiled";
            situation =
              "A yield job to PDF whose source did not compile, and neither \
               did either repair of it (Y12): `{said}` is what the compiler \
               said of the last, which varies, or `said`'s `compile-timed-out` \
               or `compile-outgrew`.";
            error = "Typst compilation failed after 2 repair attempts: {said}";
          };
          {
            name = "output-too-large";
            situation =
              "A yield job that made a document of more than "
              ^ max_generated_bytes
              ^ " bytes (Y14): `{bytes}` is how many it is, in decimal digits.";
            error =
              "Generated artifact exceeds the output byte budget: {bytes} \
               bytes > " ^ max_generated_bytes
              ^ ". Refusing a runaway generation.";
          };
        ];
      factory =
        [
          {
            name = "key-required";
            situation =
              "A provider that always takes a key, given none: `{called}` is \
               the provider's `called` in \
               definitions/tables/inference/provider_keys.ml.";
            refused = "api_key is required for the {called} inference client";
          };
          {
            name = "catalogue-unreadable";
            situation =
              "A provider whose client is made with what the model catalogue \
               says of its model, where the catalogue's file cannot be read as \
               one: `{why}` is the reader's reason, which varies.";
            refused = "the model catalogue cannot be read: {why}";
          };
          {
            name = "catalogue-lacks-model";
            situation =
              "A provider whose client is made with what the model catalogue \
               says of its model, where the catalogue states nothing of that \
               model: `{generatedAt}` is when the catalogue says it was made, \
               as it says it, `{model}` the model, and `{provider}` the \
               provider.";
            refused =
              "the model catalogue (models.dev, {generatedAt}) states nothing \
               of the model {model} of the provider {provider}";
          };
          {
            name = "effort-unsendable";
            situation =
              "A provider whose client is made with what the model catalogue \
               says of its model, where the least reasoning effort the \
               catalogue names is one the provider's API has no level for: \
               `{effort}` is the effort, `{model}` the model, and `{called}` \
               is the provider's `called` in \
               definitions/tables/inference/provider_keys.ml.";
            refused =
              "the model catalogue names {effort} as the least reasoning \
               effort of the model {model}, which {called}'s API has no level \
               for";
          };
          {
            name = "not-made";
            situation =
              "A provider the implementation makes no client of: `{provider}` \
               is the provider.";
            refused =
              "this implementation makes no client of the provider {provider}";
          };
          {
            name = "unready";
            situation =
              "A process that can make no client to send the provider's \
               requests with, as one on a machine with no certificates to \
               trust: `{called}` is the provider's `called` in \
               definitions/tables/inference/provider_keys.ml, and `{why}` is \
               the reason, which varies.";
            refused = "no client can be made to ask {called} with: {why}";
          };
        ];
      details =
        [
          {
            name = "not-json";
            situation = "An answer that is not JSON.";
            detail = "response is not valid JSON";
          };
          {
            name = "not-array";
            situation =
              "An answer that is JSON and not an array: `{kind}` is what it \
               is, `object`, `string`, `number`, `boolean` or `null`.";
            detail = "parsed to {kind}, not an array";
          };
          {
            name = "empty";
            situation = "An answer with no text.";
            detail = "response is empty";
          };
          {
            name = "not-an-object";
            situation =
              "An answer given whole, and not as a stream, whose body is not a \
               JSON object, so that it states no text and no reason the model \
               stopped, which is then `unknown`.";
            detail = "the provider's answer is not a JSON object";
          };
          {
            name = "several";
            situation =
              "An answer that holds more than the one asked for, none of which \
               is chosen: `{count}` is how many, in decimal digits: a Google \
               answer's candidates, an OpenAI answer's final texts, or a \
               Together answer's choices.";
            detail = "the reply holds {count} answers, not one";
          };
          {
            name = "no-elements";
            situation =
              "An OpenAI engine's answer that is JSON, and is not an object \
               whose `elements` is an array (WORKER-SERVICE.md D24).";
            detail = "the reply is no object whose `elements` is an array";
          };
        ];
      waits =
        [
          {
            name = "seconds";
            situation = "A `retry-after` of `{seconds}`, as it was sent.";
            said = "retry-after: {seconds}";
          };
          {
            name = "milliseconds";
            situation =
              "A `retry-after-ms` of `{milliseconds}`, as it was sent.";
            said = "retry-after-ms: {milliseconds}";
          };
          {
            name = "delay";
            situation =
              "A `retryDelay` of `{delay}`, as it was sent, in the \
               `google.rpc.RetryInfo` of a Google refusal's body.";
            said = "retryDelay: {delay}";
          };
        ];
      said =
        [
          {
            name = "limits-from-ollama";
            situation =
              "What is asked of an Ollama model's limits (WORKER-SERVICE.md \
               M2): the `{source}` of each error of learning them.";
            said = "Ollama's /api/show";
          };
          {
            name = "limits-from-anthropic";
            situation =
              "What is asked of an Anthropic model's limits (WORKER-SERVICE.md \
               M5): the `{source}` of each error of learning them.";
            said = "the Models API";
          };
          {
            name = "limits-from-google";
            situation =
              "What is asked of a Google model's limits (WORKER-SERVICE.md \
               M6): the `{source}` of each error of learning them.";
            said = "Google's models.get";
          };
          {
            name = "limits-from-together";
            situation =
              "What is asked of a Together model's limits (WORKER-SERVICE.md \
               M8): the `{source}` of each error of learning them.";
            said = "Together's model list";
          };
          {
            name = "compile-timed-out";
            situation =
              "A PDF's source whose compile was ended for its time (Y19), in \
               the place of what the compiler says of one it refuses, wherever \
               that is said: `{seconds}` is `pdfCompileTimeoutMs` in \
               definitions/tables/client/timing.ml, in seconds, in decimal \
               digits.";
            said =
              "error: the source was still compiling after {seconds} seconds \
               and was stopped. Look for a loop that runs too long";
          };
          {
            name = "compile-outgrew";
            situation =
              "A PDF's source whose compile was ended for the memory it took \
               or for how much it wrote, or that ended by itself before it had \
               said whether the source compiles (Y19), in the place of what \
               the compiler says of one it refuses, wherever that is said.";
            said =
              "error: compiling the source took more memory, or wrote more, \
               than a compile may, and it was stopped. Look for a loop that \
               builds too much";
          };
        ];
      stop_details =
        [
          {
            name = "category";
            situation =
              "The withheld answer's `stop_details.category` is a text that is \
               not empty, as an Anthropic one's can be: `{category}` is that \
               text. It is null or absent where the refusal maps to no \
               category the provider names.";
            said = " ({category})";
          };
          {
            name = "prompt-blocked";
            situation =
              "What a Google engine's provider withheld it withheld for its \
               prompt: the answer's `promptFeedback` states a `blockReason`.";
            said = " (the prompt was blocked)";
          };
          {
            name = "explanation";
            situation =
              "The provider explains why in a text that is not empty: \
               `{explanation}` is that text. It is an Anthropic answer's \
               `stop_details.explanation`, a Google candidate's \
               `finishMessage`, the `refusal` of an OpenAI answer's part of \
               that `type`, or the `error.message` of an OpenAI answer that \
               failed or of an `error` event in an Anthropic stream.";
            said = ": {explanation}";
          };
        ];
      logged =
        [
          {
            name = "refused";
            level = Error;
            situation =
              "A knowledge base that refused the worker: `{domain}` is its \
               domain. `reason` says why.";
            message = "Knowledge base refused the worker";
            fields = [ ("domain", "{domain}") ];
            carries = [ "reason" ];
          };
          {
            name = "trouble";
            level = Warn;
            situation =
              "A knowledge base in trouble, which the worker starts again: \
               `{domain}` is its domain. `error` says what the trouble was, \
               and `waitMs` how long it waits, in milliseconds.";
            message = "Knowledge base in trouble — starting it again";
            fields = [ ("domain", "{domain}") ];
            carries = [ "error"; "waitMs" ];
          };
          {
            name = "ollama-asked";
            level = Debug;
            situation =
              "An Ollama engine's generation, before it is asked \
               (WORKER-SERVICE.md D1): `{model}` is the model, \
               `{promptLength}` the prompt's length in code points, and \
               `{maxTokens}` the tokens asked for, each number in decimal \
               digits. `temperature` is the temperature asked for, and \
               `structured` whether the answer is to be an array of objects.";
            message = "Generating text with Ollama";
            fields =
              [
                ("model", "{model}");
                ("promptLength", "{promptLength}");
                ("maxTokens", "{maxTokens}");
              ];
            carries = [ "temperature"; "structured" ];
          };
          {
            name = "ollama-thinking";
            level = Warn;
            situation =
              "An Ollama engine's answer that carries a `thinking` although it \
               was asked with `think: false`, said once for the answer: \
               `{model}` is the model, and `{thinkingChars}` the length of its \
               `thinking` in code points, in decimal digits.";
            message = "Model produced hidden thinking despite think:false";
            fields =
              [ ("model", "{model}"); ("thinkingChars", "{thinkingChars}") ];
            carries = [];
          };
          {
            name = "ollama-empty";
            level = Error;
            situation =
              "An Ollama engine's answer with no text (`details`' `empty`): \
               `{model}` is the model, and `{stopReason}` why the model \
               stopped, as `unreadable` says it. `thinkingChars` is the length \
               of its `thinking` in code points, or null where it carries \
               none.";
            message = "Empty response from Ollama";
            fields = [ ("model", "{model}"); ("stopReason", "{stopReason}") ];
            carries = [ "thinkingChars" ];
          };
          {
            name = "ollama-answered";
            level = Info;
            situation =
              "An Ollama engine's generation answered with text: `{model}` is \
               the model, `{textLength}` the text's length in code points, in \
               decimal digits, and `{stopReason}` why the model stopped, as \
               `unreadable` says it.";
            message = "Text generation completed";
            fields =
              [
                ("model", "{model}");
                ("textLength", "{textLength}");
                ("stopReason", "{stopReason}");
              ];
            carries = [];
          };
          {
            name = "asked";
            level = Debug;
            situation =
              "A generation of text on an engine of any provider but Ollama, \
               before it is asked (WORKER-SERVICE.md D20, D23, Y9): `{model}` \
               is the model, `{promptLength}` the prompt's length in code \
               points, and `{maxTokens}` the tokens asked for, each number in \
               decimal digits. `temperature` is the temperature the caller \
               asked for, whether or not it is sent.";
            message = "Generating text with inference client";
            fields =
              [
                ("model", "{model}");
                ("promptLength", "{promptLength}");
                ("maxTokens", "{maxTokens}");
              ];
            carries = [ "temperature" ];
          };
          {
            name = "asked-structured";
            level = Debug;
            situation =
              "A generation of an array of objects on an engine of any \
               provider but Ollama, once its model is known to hold a reply to \
               a schema (F13) and before it is asked (D20, D23): `{model}` is \
               the model, `{promptLength}` the prompt's length in code points, \
               and `{maxTokens}` the tokens asked for, each number in decimal \
               digits. `temperature` is the temperature the caller asked for, \
               whether or not it is sent.";
            message = "Generating structured output with inference client";
            fields =
              [
                ("model", "{model}");
                ("promptLength", "{promptLength}");
                ("maxTokens", "{maxTokens}");
              ];
            carries = [ "temperature" ];
          };
          {
            name = "answered";
            level = Info;
            situation =
              "A generation of text answered, whether asked for as a stream or \
               not, on an engine of any provider but Ollama: `{model}` is the \
               model, `{textLength}` the text's length in code points, in \
               decimal digits, and `{stopReason}` why the model stopped, as \
               `unreadable` says it. `providerRequestId` is what the provider \
               names the answer by: an Anthropic answer's `request-id` header, \
               an OpenAI answer's `x-request-id` header, a Google answer's \
               `responseId`, or a Together answer's `id`; or null where it has \
               none.";
            message = "Text generation completed";
            fields =
              [
                ("model", "{model}");
                ("textLength", "{textLength}");
                ("stopReason", "{stopReason}");
              ];
            carries = [ "providerRequestId" ];
          };
          {
            name = "answered-structured";
            level = Info;
            situation =
              "A generation of an array of objects answered with one, on an \
               engine of any provider but Ollama: `{model}` is the model, \
               `{items}` how many objects it holds, in decimal digits, and \
               `{stopReason}` why the model stopped, as `unreadable` says it. \
               `providerRequestId` is what the provider names the answer by: \
               an Anthropic answer's `request-id` header, an OpenAI answer's \
               `x-request-id` header, a Google answer's `responseId`, or a \
               Together answer's `id`; or null where it has none.";
            message = "Structured generation completed";
            fields =
              [
                ("model", "{model}");
                ("items", "{items}");
                ("stopReason", "{stopReason}");
              ];
            carries = [ "providerRequestId" ];
          };
          {
            name = "anthropic-empty";
            level = Error;
            situation =
              "An Anthropic engine's answer with no text block, or an empty \
               one (`details`' `empty`): `{model}` is the model, and \
               `{stopReason}` why the model stopped, as `unreadable` says it. \
               `contentTypes` is the `type` of each block of its `content`, in \
               order.";
            message = "Empty response from Anthropic";
            fields = [ ("model", "{model}"); ("stopReason", "{stopReason}") ];
            carries = [ "contentTypes" ];
          };
          {
            name = "google-empty";
            level = Error;
            situation =
              "A Google engine's answer with no text but the model's thoughts, \
               or none (`details`' `empty`): `{model}` is the model, and \
               `{stopReason}` why the model stopped, as `unreadable` says it. \
               `thoughtsTokens` is the answer's `thoughtsTokenCount`, or null \
               where it states none.";
            message = "Empty response from Google";
            fields = [ ("model", "{model}"); ("stopReason", "{stopReason}") ];
            carries = [ "thoughtsTokens" ];
          };
          {
            name = "openai-empty";
            level = Error;
            situation =
              "An OpenAI engine's answer with no final text, or an empty one \
               (`details`' `empty`): `{model}` is the model, and \
               `{stopReason}` why the model stopped, as `unreadable` says it. \
               `outputTypes` is the `type` of each item of its `output`, in \
               order.";
            message = "Empty response from OpenAI";
            fields = [ ("model", "{model}"); ("stopReason", "{stopReason}") ];
            carries = [ "outputTypes" ];
          };
          {
            name = "together-empty";
            level = Error;
            situation =
              "A Together engine's answer with no `content`, or an empty one \
               (`details`' `empty`): `{model}` is the model, and \
               `{stopReason}` why the model stopped, as `unreadable` says it. \
               `thinkingChars` is the length of its `reasoning`, or of its \
               `reasoning_content`, in code points, or null where it carries \
               neither.";
            message = "Empty response from Together";
            fields = [ ("model", "{model}"); ("stopReason", "{stopReason}") ];
            carries = [ "thinkingChars" ];
          };
          {
            name = "together-thinking";
            level = Warn;
            situation =
              "A Together engine's answer that carries a `reasoning` or a \
               `reasoning_content` although it was asked with \
               `reasoning.enabled` false, said once for the answer: `{model}` \
               is the model, and `{thinkingChars}` its length in code points, \
               in decimal digits.";
            message =
              "Model produced hidden thinking despite reasoning.enabled:false";
            fields =
              [ ("model", "{model}"); ("thinkingChars", "{thinkingChars}") ];
            carries = [];
          };
          {
            name = "together-window";
            level = Warn;
            situation =
              "A Together model whose entry in the model list states no \
               context length, so that its window is the model catalogue's \
               (WORKER-SERVICE.md M8): `{model}` is the model, and \
               `{contextTokens}` that window, in decimal digits.";
            message =
              "Together's model list states no context length for the model: \
               its window is the model catalogue's word";
            fields =
              [ ("model", "{model}"); ("contextTokens", "{contextTokens}") ];
            carries = [];
          };
          {
            name = "generation-refused";
            level = Error;
            situation =
              "A generation the provider refused, once it is not to be asked \
               again (`refused`): `{provider}` is the provider, `{model}` the \
               model, `{status}` the status, in decimal digits, and \
               `{message}` what `refused` fills its `{message}` with.";
            message = "The provider refused a generation";
            fields =
              [
                ("provider", "{provider}");
                ("model", "{model}");
                ("status", "{status}");
                ("said", "{message}");
              ];
            carries = [];
          };
          {
            name = "generation-unanswered";
            level = Error;
            situation =
              "A generation that ended with no status and no whole answer, \
               once it is not to be asked again (`generation-unanswered`): \
               `{provider}` is the provider, and `{model}` the model. `reason` \
               is the failure's words and those of what caused it.";
            message = "The provider left a generation unanswered";
            fields = [ ("provider", "{provider}"); ("model", "{model}") ];
            carries = [ "reason" ];
          };
          {
            name = "generation-failed";
            level = Error;
            situation =
              "A generation the provider answered as failed \
               (`generation-failed`): `{provider}` is the provider, `{model}` \
               the model, and `{code}` the code it states, or `unknown` where \
               it states none.";
            message = "The provider reported that a generation failed";
            fields =
              [
                ("provider", "{provider}");
                ("model", "{model}");
                ("code", "{code}");
              ];
            carries = [];
          };
          {
            name = "not-an-object";
            level = Error;
            situation =
              "An answer given whole, and not as a stream, whose body is not a \
               JSON object (`details`' `not-an-object`): `{provider}` is the \
               provider, and `{model}` the model.";
            message = "The provider's answer is not a JSON object";
            fields = [ ("provider", "{provider}"); ("model", "{model}") ];
            carries = [];
          };
          {
            name = "several";
            level = Error;
            situation =
              "An answer that holds more than the one asked for (`details`' \
               `several`): `{provider}` is the provider, `{model}` the model, \
               `{stopReason}` why the model stopped, as `unreadable` says it, \
               and `{count}` how many it holds, in decimal digits.";
            message =
              "The provider answered with more than the one answer asked for";
            fields =
              [
                ("provider", "{provider}");
                ("model", "{model}");
                ("stopReason", "{stopReason}");
                ("answers", "{count}");
              ];
            carries = [];
          };
          {
            name = "withheld";
            level = Error;
            situation =
              "An answer the provider withheld (`withheld`): `{model}` is the \
               model, and `{reason}` the provider's word for why, as \
               `withheld` fills it. `category` is an Anthropic answer's \
               `stop_details.category`, or null where it states none or is \
               another provider's.";
            message = "The provider withheld its answer";
            fields = [ ("model", "{model}"); ("stopReason", "{reason}") ];
            carries = [ "category" ];
          };
          {
            name = "unreadable";
            level = Error;
            situation =
              "An answer asked for as an array of objects that has a text and \
               cannot be read as one (`unreadable`): `{model}` is the model, \
               `{textLength}` the length of its text in code points, in \
               decimal digits, and `{stopReason}` why the model stopped, as \
               `unreadable` says it. `reason` is the failure's words.";
            message = "Structured response could not be read";
            fields =
              [
                ("model", "{model}");
                ("textLength", "{textLength}");
                ("stopReason", "{stopReason}");
              ];
            carries = [ "reason" ];
          };
          {
            name = "limits-unlearned";
            level = Debug;
            situation =
              "An engine whose limits could not be learned, and are not stated \
               (WORKER-SERVICE.md M3, LIBRARIAN.md § Limits): `{provider}` is \
               its provider and `{model}` its model. `reason` is the failure's \
               words.";
            message = "Limits could not be learned — the engine is without them";
            fields = [ ("engine", "{provider} {model}") ];
            carries = [ "reason" ];
          };
          {
            name = "limits-late";
            level = Debug;
            situation =
              "An engine left out of a limits answer because its limits were \
               not learned in time (LIBRARIAN.md § Limits): `{provider}` is \
               its provider and `{model}` its model, and `{budgetMs}` is \
               `inferenceLimitsTimeoutMs` of \
               definitions/tables/client/timing.ml, in decimal digits.";
            message = "Limits report: consult exceeded budget — engine left out";
            fields =
              [ ("engine", "{provider} {model}"); ("budgetMs", "{budgetMs}") ];
            carries = [];
          };
          {
            name = "limits-missed";
            level = Warn;
            situation =
              "Requests a service never read, because it fell behind the \
               stream that carries them, where it answers limits (LIBRARIAN.md \
               § Limits): `{missed}` is how many, in decimal digits. Which \
               they were is not known, so none is answered, and each asker's \
               own wait ends its request.";
            message = "Limits report fell behind the requests for limits";
            fields = [ ("missed", "{missed}") ];
            carries = [];
          };
          {
            name = "limits-unsent";
            level = Error;
            situation =
              "A limits answer the bus did not take, after which the service \
               goes on answering: `{operation}` is the request's channel, \
               `match:limits-requested` or `gather:limits-requested`. `error` \
               is the failure's words.";
            message = "Limits report could not be sent";
            fields = [ ("operation", "{operation}") ];
            carries = [ "error" ];
          };
          {
            name = "pdf-repaired";
            level = Warn;
            situation =
              "A PDF's source the compiler refused, handed back to the model \
               (Y12): `{attempt}` is which repair it is, `1` or `2`. `error` \
               is what the compiler said, or its first 500 code points.";
            message = "Typst compile failed — feeding the error back for repair";
            fields = [ ("attempt", "{attempt}") ];
            carries = [ "error" ];
          };
          {
            name = "citations-unmarked";
            level = Warn;
            situation =
              "A PDF whose source compiles, and does not with each claim's end \
               marked, so that it is uploaded without its citations (Y13): \
               `{citations}` is how many there were, in decimal digits. \
               `error` is what the compiler said, or its first 500 code \
               points.";
            message =
              "PDF citations dropped — the source does not compile with each \
               claim's end marked";
            fields = [ ("citations", "{citations}") ];
            carries = [ "error" ];
          };
          {
            name = "citation-unlanded";
            level = Warn;
            situation =
              "A citation of a PDF the compiler gives no point for (Y13): \
               `{citedResourceId}` is the resource it cites. `exactPreview` is \
               its claim, or the claim's first 80 code points.";
            message =
              "PDF citation dropped — the compiler gave no point on its page \
               for where the claim ended";
            fields = [ ("citedResourceId", "{citedResourceId}") ];
            carries = [ "exactPreview" ];
          };
          {
            name = "pdf-text-absent";
            level = Warn;
            situation =
              "A PDF the job made whose text is not to be had, so that none of \
               its citations is made (Y15): `{jobId}` is the job, \
               `{resourceId}` the PDF's resource, and `{citations}` how many \
               there were, in decimal digits. `reason` says why: the \
               decline's, or `other-content`, or the failure's words where the \
               text could not be made, added or read.";
            message =
              "PDF citations dropped — the generated artifact's text is not to \
               be had";
            fields =
              [
                ("jobId", "{jobId}");
                ("resourceId", "{resourceId}");
                ("citations", "{citations}");
              ];
            carries = [ "reason" ];
          };
          {
            name = "reader-ended";
            level = Warn;
            situation =
              "A process that reads a file for its text ended before its \
               answer was whole, or was ended, and is started again \
               (WORKER-SERVICE.md W6): `{program}` is its program's name, \
               `{jobId}` the job, and `{resourceId}` the resource. `error` is \
               how it ended.";
            message = "The process reading a file ended: it is started again";
            fields =
              [
                ("program", "{program}");
                ("jobId", "{jobId}");
                ("resourceId", "{resourceId}");
              ];
            carries = [ "error" ];
          };
          {
            name = "citation-unfound";
            level = Warn;
            situation =
              "A citation whose claim is not in the PDF's text where the \
               compiler says it ended (Y16): `{jobId}` is the job, \
               `{resourceId}` the PDF's resource, `{citedResourceId}` the \
               resource it cites, and `{landedPage}` the page the compiler \
               says, in decimal digits. `exactPreview` is the claim, or its \
               first 80 code points.";
            message =
              "PDF citation dropped — the claim is not in the rendered text \
               where the compiler says it ended";
            fields =
              [
                ("jobId", "{jobId}");
                ("resourceId", "{resourceId}");
                ("citedResourceId", "{citedResourceId}");
                ("landedPage", "{landedPage}");
              ];
            carries = [ "exactPreview" ];
          };
          {
            name = "claim-declined";
            level = Warn;
            situation =
              "A claim, or a list of the workers, refused for any reason but \
               `none-pending` (P3): `{domain}` is the knowledge base's domain. \
               `code` is the refusal's code as the SDK says it, or null where \
               the refusal was the worker's own, and `refusal` what it said.";
            message = "Claim declined";
            fields = [ ("domain", "{domain}") ];
            carries = [ "code"; "refusal" ];
          };
          {
            name = "cancel-requested";
            level = Info;
            situation =
              "A stop asked for of the job an engine holds, as the engine \
               hears of it (Q4): `{jobId}` is the job.";
            message =
              "Stop asked for of the active job — stopping at its next \
               stopping place";
            fields = [ ("jobId", "{jobId}") ];
            carries = [];
          };
          {
            name = "job-failed";
            level = Error;
            situation =
              "What stopped a job's work, or the settling of it (F1): \
               `{jobId}` is the job. `error` is the failure's words, and \
               `failureClass` its class, or null where it has none.";
            message = "Job failed";
            fields = [ ("jobId", "{jobId}") ];
            carries = [ "error"; "failureClass" ];
          };
          {
            name = "failure-unsent";
            level = Error;
            situation =
              "An end of a job that the dispatcher did not take, or that \
               nobody answered while the client was open (F1): `{jobId}` is \
               the job. `error` is why, in words.";
            message = "The end of a job could not be reported";
            fields = [ ("jobId", "{jobId}") ];
            carries = [ "error" ];
          };
          {
            name = "generation-out-of-time";
            level = Warn;
            situation =
              "A generation ended because it was not answered in its time \
               (F9): `{provider}` is the engine's provider, `{model}` its \
               model, and `{boundMs}` `inferenceTimeoutMs` in \
               definitions/tables/client/timing.ml, in decimal digits.";
            message = "Aborting in-flight inference call at the timeout bound";
            fields =
              [
                ("provider", "{provider}");
                ("model", "{model}");
                ("label", "{provider}:{model}");
                ("boundMs", "{boundMs}");
              ];
            carries = [];
          };
          {
            name = "piece-halved";
            level = Warn;
            situation =
              "A piece that is asked about again in halves (F6, F7): `{depth}` \
               is how many halvings make a half, `1` for a half of a piece of \
               the text, `{pieceChars}` the piece's length in code points, and \
               `{size}` the size its halves are cut at, in tokens, each in \
               decimal digits. `error` is why, in words.";
            message =
              "Chunk call failed at a size-shaped bound — subdividing and \
               retrying smaller";
            fields =
              [
                ("depth", "{depth}");
                ("pieceChars", "{pieceChars}");
                ("nextChunkSizeTokens", "{size}");
              ];
            carries = [ "error" ];
          };
          {
            name = "piece-asked-again";
            level = Warn;
            situation =
              "A piece that cannot be cut smaller, whose answer was cut off \
               and which is asked about once more (F5): `{pieceChars}` is its \
               length in code points, and `{pieceTokens}` its tokens (D3), \
               each in decimal digits. `error` is why, in words.";
            message =
              "Floor-size piece truncated — re-rolling once before giving up";
            fields =
              [
                ("pieceChars", "{pieceChars}"); ("pieceTokens", "{pieceTokens}");
              ];
            carries = [ "error" ];
          };
          {
            name = "piece-kept";
            level = Warn;
            situation =
              "A piece that cannot be cut smaller, whose extraction is taken \
               to have missed mentions and is kept all the same (K5): \
               `{pieceChars}` is its length in code points, `{pieceTokens}` \
               its tokens (D3), and `{mentions}` how many mentions it found, \
               each in decimal digits. `error` says what was found and what \
               was counted.";
            message =
              "Floor-size piece still flagged as collapsed — accepting its \
               under-reported salvage and continuing";
            fields =
              [
                ("pieceChars", "{pieceChars}");
                ("pieceTokens", "{pieceTokens}");
                ("salvaged", "{mentions}");
              ];
            carries = [ "error" ];
          };
          {
            name = "extraction-asked";
            level = Debug;
            situation =
              "An entity type of a linking job, before its first piece is \
               asked about (K4): `{entityType}` is the type, `{textLength}` \
               the text's length in code points, `{size}` the size its pieces \
               open at, `{ceiling}` the most that size may become (D7), and \
               `{output}` the tokens an answer is given (D3, D21), each number \
               in decimal digits.";
            message = "Sending entity extraction request";
            fields =
              [
                ("entityTypes", "{entityType}");
                ("chars", "{textLength}");
                ("openingChunkSizeTokens", "{size}");
                ("ceilingChunkSizeTokens", "{ceiling}");
                ("outputBudget", "{output}");
              ];
            carries = [];
          };
          {
            name = "extraction-answered";
            level = Debug;
            situation =
              "An extraction's answer, whatever is then made of it (K4): \
               `{at}` is where its piece of the text starts, `{textLength}` \
               the text's length, `{size}` the size the piece was cut at, in \
               tokens, `{pieceChars}` the length of what was asked about, the \
               piece or a half of it, and `{items}` how many elements the \
               answer holds, each in decimal digits, and each length and place \
               in code points.";
            message = "Got entity extraction response";
            fields =
              [
                ("at", "{at}");
                ("totalChars", "{textLength}");
                ("chunkSizeTokens", "{size}");
                ("pieceChars", "{pieceChars}");
                ("items", "{items}");
              ];
            carries = [];
          };
          {
            name = "count-failed";
            level = Warn;
            situation =
              "A count that failed, and so checked nothing (K6): \
               `{pieceChars}` is the length of its piece in code points, in \
               decimal digits. `error` is why, in words.";
            message =
              "Count-verifier call failed — yield check skipped for this chunk";
            fields = [ ("pieceChars", "{pieceChars}") ];
            carries = [ "error" ];
          };
          {
            name = "count-unanswered";
            level = Warn;
            situation =
              "A count whose answer answers no count, and so checked nothing \
               (K6): `{pieceChars}` is the length of its piece in code points, \
               and `{elements}` how many elements the answer holds, each in \
               decimal digits, and `{stopReason}` why the model stopped, as \
               `unreadable` says it.";
            message =
              "Count-verifier answer carried no count — yield check skipped \
               for this chunk";
            fields =
              [
                ("pieceChars", "{pieceChars}");
                ("stopReason", "{stopReason}");
                ("elements", "{elements}");
              ];
            carries = [];
          };
          {
            name = "proposals-read";
            level = Debug;
            situation =
              "A commenting or a tagging job's answer, read (D8): \
               `{motivation}` is the job's motivation, `{proposals}` how many \
               of the answer's elements are proposals, and `{elements}` how \
               many it holds, each number in decimal digits.";
            message = "Read the proposals of a reply";
            fields =
              [
                ("motivation", "{motivation}");
                ("proposals", "{proposals}");
                ("elements", "{elements}");
              ];
            carries = [];
          };
          {
            name = "mention-malformed";
            level = Debug;
            situation =
              "An element of an extraction's answer that is no proposal (D8). \
               `entity` is the element, as the model answered it.";
            message = "Dropped malformed LLM entity";
            fields = [];
            carries = [ "entity" ];
          };
          {
            name = "mention-of-another-type";
            level = Warn;
            situation =
              "A mention of another entity type than the one asked for (K4): \
               `{exact}` is its text as the model quoted it, and \
               `{entityType}` the type the model gave it.";
            message =
              "Mention dropped — not of an entity type that was asked for";
            fields = [ ("text", "{exact}"); ("entityType", "{entityType}") ];
            carries = [];
          };
          {
            name = "mention-unfound";
            level = Error;
            situation =
              "A mention whose text is nowhere in the resource (D8): `{exact}` \
               is its text as the model quoted it, and `{entityType}` its \
               type.";
            message = "Entity dropped — text not found in source";
            fields = [ ("text", "{exact}"); ("entityType", "{entityType}") ];
            carries = [];
          };
          {
            name = "proposal-unfound";
            level = Warn;
            situation =
              "A proposal of a highlighting, a commenting or an assessing job \
               whose text is nowhere in the resource (D8): `{motivation}` is \
               the job's motivation, and `{exact}` the text as the model \
               quoted it.";
            message = "Proposal dropped — text not found in source";
            fields = [ ("motivation", "{motivation}"); ("text", "{exact}") ];
            carries = [];
          };
          {
            name = "tag-unfound";
            level = Warn;
            situation =
              "A proposal of a tagging job whose text is nowhere in the \
               resource (D8): `{category}` is the category asked for, and \
               `{exact}` the text as the model quoted it.";
            message = "Proposal dropped — text not found in source";
            fields =
              [
                ("motivation", "tagging");
                ("category", "{category}");
                ("text", "{exact}");
              ];
            carries = [];
          };
          {
            name = "anchored-in-doubt";
            level = Warn;
            situation =
              "A span whose place may not be the one the model meant (D8): \
               `{label}` is what it is, as `xynolog.detection.anchors` counts \
               it under `detection.label` \
               (definitions/tables/service_telemetry/telemetry.ml), `{exact}` \
               its text as the model quoted it, and `{anchorMethod}` how its \
               place was found, `first-of-many` or `fuzzy-match` \
               (definitions/tables/annotations/reconcile_cases.ml).";
            message = "Annotation anchored via degraded method";
            fields =
              [
                ("label", "{label}");
                ("text", "{exact}");
                ("anchorMethod", "{anchorMethod}");
              ];
            carries = [];
          };
          {
            name = "task-unknown";
            level = Warn;
            situation =
              "A yield job whose `task` is none of the `tasks` of \
               definitions/tables/worker/generation_choices.ml, and is the \
               instruction its prompt gives, as it is written (Y2): `{task}` \
               is the task.";
            message =
              "Unknown task — using it verbatim as the framing instruction";
            fields = [ ("task", "{task}") ];
            carries = [];
          };
          {
            name = "structure-unknown";
            level = Warn;
            situation =
              "A yield job whose `structure` is not empty and none of the \
               `structures` of \
               definitions/tables/worker/generation_choices.ml, and is what \
               its prompt asks the document to be organized as, as it is \
               written (Y2): `{structure}` is the structure.";
            message =
              "Unknown structure — passing it through as freeform organization \
               guidance";
            fields = [ ("structure", "{structure}") ];
            carries = [];
          };
          {
            name = "citation-unshown";
            level = Warn;
            situation =
              "A citation of a resource the context did not show (Y4): \
               `{resourceId}` is the id the model wrote.";
            message =
              "Citation token references an id absent from the provided \
               context — dropped";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [];
          };
          {
            name = "citation-annotation-unshown";
            level = Warn;
            situation =
              "A citation of a resource the context showed, by an annotation \
               it did not (Y4): `{resourceId}` is the resource, and \
               `{annotationId}` the annotation's id as the model wrote it.";
            message =
              "Citation token references an annotation absent from the \
               provided context — dropped";
            fields =
              [
                ("resourceId", "{resourceId}");
                ("annotationId", "{annotationId}");
              ];
            carries = [];
          };
          {
            name = "citation-unnamed";
            level = Warn;
            situation =
              "A mark without a claim whose source the context named only by \
               its id (Y4): `{resourceId}` is the source.";
            message =
              "Citation token names a source the context gave no name but its \
               id — dropped";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [];
          };
          {
            name = "citation-repeated";
            level = Warn;
            situation =
              "A citation that comes to the annotation another of the \
               document's citations made, as where a claim names one source \
               twice (Y7): `{resourceId}` is the resource it cites.";
            message =
              "Citation token repeats a citation its claim already makes — \
               dropped";
            fields = [ ("resourceId", "{resourceId}") ];
            carries = [];
          };
          {
            name = "citation-passage-unread";
            level = Warn;
            situation =
              "A citation of an annotation that was not to be read when the \
               citations were made, so that its body names the cited resource \
               alone (Y7): `{resourceId}` is the resource, and \
               `{annotationId}` the annotation. `reason` is the failure's \
               words.";
            message =
              "Citation names its resource and no passage — the annotation it \
               cites was not to be read";
            fields =
              [
                ("resourceId", "{resourceId}");
                ("annotationId", "{annotationId}");
              ];
            carries = [ "reason" ];
          };
          {
            name = "extension-of-another-format";
            level = Warn;
            situation =
              "A document whose `storageUri` does not end in its media type's \
               `extension` (definitions/tables/media_types/registry.ml), in \
               capital letters or small (Y5): `{jobId}` is the job, \
               `{storageUri}` its `storageUri`, `{mediaType}` the document's \
               media type, and `{extension}` that extension.";
            message =
              "Storage URI extension does not match the generated format — \
               writing it as requested";
            fields =
              [
                ("jobId", "{jobId}");
                ("storageUri", "{storageUri}");
                ("format", "{mediaType}");
                ("expectedExtension", "{extension}");
              ];
            carries = [];
          };
        ];
    }
